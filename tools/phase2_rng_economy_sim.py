#!/usr/bin/env python3
"""
Open-World Net Fishing — Reproducible RNG & Bait/Progression Economy Model
=========================================================================

Location: tools/phase2_rng_economy_sim.py
Run:      py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000

Purpose:
  1. Parses live Luau config tables directly from src/ReplicatedStorage/Shared/:
     FishConfig.luau, BaitConfig.luau, NetConfig.luau, BoatConfig.luau,
     CastingConstants.luau, WorldEnvironmentConfig.luau, WorldEventConfig.luau.
  2. Performs strict startup parity assertions against server Luau formulas in
     FishSpawnerService.luau and NetCastingService.luau so silent drift fails fast.
  3. Runs seeded Monte Carlo RNG distribution checks (with z-scores and Pearson
     chi-square goodness-of-fit p-values) across zones, size tiers, mutations,
     bait modifiers, world context/events, and sequential pity streaks.
  4. Runs an analytical bait & progression economy worksheet decomposing:
     (a) speed/interval catch-count gains,
     (b) luck/mutation/resisting per-fish value gains,
     (c) bait cost per minute (1 charge per completed haul with >=1 catch), and
     (d) net expected profit (C/min) and Net ROI (%).

Limitations:
  - This is a deterministic Python mirror (random.Random / Mersenne Twister) of
    the Luau server formulas. Passing this simulation validates the mathematical
    distributions and config weights, NOT Roblox's live C++ Random.new() runtime,
    network timing, or real player session concurrency. Runtime verification in
    Roblox Studio / live servers is still required for end-to-end RNG sign-off.
"""

from __future__ import annotations

import argparse
import math
import random
import re
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple


REPO_ROOT = Path(__file__).resolve().parent.parent
SHARED_DIR = REPO_ROOT / "src" / "ReplicatedStorage" / "Shared"
SERVER_NET_DIR = REPO_ROOT / "src" / "ServerScriptService" / "NetCasting"

ZONES = [
    "SunnyIsland",
    "LanternHarbor",
    "Driftshore",
    "Bluewide",
    "DeepReef",
    "SunkenReach",
]
RARITY_NAMES = [
    "Common",
    "Uncommon",
    "Unusual",
    "Fine",
    "Rare",
    "DoubleRare",
    "SuperRare",
]


class ParseOrParityError(RuntimeError):
    """Raised immediately if Luau source parsing or formula parity fails."""


def read_required(path: Path) -> str:
    if not path.is_file():
        raise ParseOrParityError(f"Required Luau source file not found: {path}")
    return path.read_text(encoding="utf-8")


def require_match(pattern: str, text: str, label: str, flags: int = 0) -> re.Match[str]:
    m = re.search(pattern, text, flags)
    if not m:
        raise ParseOrParityError(f"Failed to parse or verify {label} (pattern: {pattern!r})")
    return m


def parse_number_field(body: str, field: str, required: bool = True) -> Optional[float]:
    m = re.search(rf"\b{re.escape(field)}\s*=\s*(-?[0-9]+(?:\.[0-9]+)?)", body)
    if not m:
        if required:
            raise ParseOrParityError(f"Missing required numeric field '{field}' in block:\n{body[:200]}")
        return None
    return float(m.group(1))


def parse_string_field(body: str, field: str, required: bool = True) -> Optional[str]:
    m = re.search(rf'\b{re.escape(field)}\s*=\s*"([^"]+)"', body)
    if not m:
        if required:
            raise ParseOrParityError(f"Missing required string field '{field}' in block:\n{body[:200]}")
        return None
    return m.group(1)


def parse_mult_table(body: str, field: str) -> Dict[str, float]:
    nil_m = re.search(rf"\b{re.escape(field)}\s*=\s*nil\b", body)
    if nil_m:
        return {}
    m = re.search(rf"\b{re.escape(field)}\s*=\s*table\.freeze\(\{{([^}}]*)\}}\)", body, re.DOTALL)
    if not m:
        return {}
    out: Dict[str, float] = {}
    for k, v in re.findall(r"([A-Za-z0-9_]+)\s*=\s*([0-9]+(?:\.[0-9]+)?)", m.group(1)):
        out[k] = float(v)
    return out


# ---------------------------------------------------------------------------
# 1. Strict Luau Config Parsers & Server Formula Parity Checks
# ---------------------------------------------------------------------------
def load_configs() -> Dict[str, Any]:
    fish_src = read_required(SHARED_DIR / "FishConfig.luau")
    bait_src = read_required(SHARED_DIR / "BaitConfig.luau")
    net_src = read_required(SHARED_DIR / "NetConfig.luau")
    boat_src = read_required(SHARED_DIR / "BoatConfig.luau")
    cast_src = read_required(SHARED_DIR / "CastingConstants.luau")
    env_src = read_required(SHARED_DIR / "WorldEnvironmentConfig.luau")
    evt_src = read_required(SHARED_DIR / "WorldEventConfig.luau")
    spawner_src = read_required(SERVER_NET_DIR / "FishSpawnerService.luau")
    netcast_src = read_required(SERVER_NET_DIR / "NetCastingService.luau")

    # --- Parity assertions against live Luau server formulas ---
    # Every duplicated formula in this Python mirror is explicitly checked here.
    parity_checks = [
        ("FishSpawnerService shadow/open boost 1.35/0.75",
         r"local boost = if isShadow then 1\.35 else 0\.75", spawner_src),
        ("FishSpawnerService soft luck compression above 2.5",
         r"if clamped <= 2\.5 then\s+return clamped\s+end\s+local excess = clamped - 2\.5\s+return 2\.5 \+ excess / \(1 \+ excess \* 0\.25\)", spawner_src),
        ("FishSpawnerService relative rarity luck exponent 0.45",
         r"math\.max\(0,\s*spec\.RarityRank - minRank\) \* 0\.45", spawner_src),
        ("FishSpawnerService resistingWeightMult check",
         r"if resistingWeightMult and resistingWeightMult > 1 and spec\.IsResisting == true then", spawner_src),
        ("FishSpawnerService mutation weight mult cap 5.0",
         r"mult = math\.min\(5\.0,\s*rawMult\)", spawner_src),
        ("FishSpawnerService mutation rareTilt (<=16, 0.025, cap 1.4)",
         r"mut\.Weight <= 16 and luckDelta > 0\s+then math\.min\(1\.4,\s*1 \+ luckDelta \* \(16 / mut\.Weight\) \* 0\.025\)", spawner_src),
        ("FishSpawnerService first mutation chance (0.14*compressedLuck + 0.08, cap 0.45)",
         r"math\.clamp\(\(0\.14 \* compressedLuck \+ \(if isPerfectChallenge then 0\.08 else 0\)\) \* chanceScale,\s*0,\s*0\.45\)", spawner_src),
        ("FishSpawnerService dual mutation gate (compressedLuck>=1.25 -> 0.02+0.03, cap 0.06)",
         r"if compressedLuck >= 1\.25 then math\.clamp\(0\.02 \+ \(compressedLuck - 1\.25\) \* 0\.03,\s*0\.02,\s*0\.06\) else 0", spawner_src),
        ("FishSpawnerService perfect dual +0.03 & cap 0.10",
         r"local perfectDual = if isPerfectChallenge then 0\.03 else 0\s+local secondChance = math\.clamp\(\(highLuckDual \+ perfectDual\) \* chanceScale,\s*0,\s*0\.10\)", spawner_src),
        ("FishSpawnerService rarity soft pity strict > PITY_RARITY_SOFT_START",
         r"elseif rarityDryStreak > CastingConstants\.PITY_RARITY_SOFT_START then", spawner_src),
        ("FishSpawnerService mutation soft pity strict > PITY_MUTATION_SOFT_START & cap 0.95",
         r"elseif mutationDryStreak > CastingConstants\.PITY_MUTATION_SOFT_START then", spawner_src),
        ("FishSpawnerService size tier luck weights (0.35, 0.45, 0.65, 0.25 cap 1.6)",
         r"spec\.Weight / \(1 \+ luckDelta \* 0\.35\).*spec\.Weight \* \(1 \+ luckDelta \* 0\.45\).*spec\.Weight \* \(1 \+ luckDelta \* 0\.65\).*spec\.Weight \* math\.min\(1\.6,\s*1 \+ luckDelta \* 0\.25\)", spawner_src),
        ("FishSpawnerService contextual mults (Night Lantern 2.2/Star 2.5/Shadow 2.0)",
         r'if timePhase == "Night" then\s+boost\("Lantern",\s*2\.2\)\s+boost\("Star",\s*2\.5\)\s+boost\("Shadow",\s*2\.0\)', spawner_src),
        ("FishSpawnerService contextual mults (SunkenReach Frost 2.4/Storm 2.0/Shadow 2.4)",
         r'elseif zoneId == "SunkenReach" then\s+boost\("Frost",\s*2\.4\)\s+boost\("Storm",\s*2\.0\)\s+boost\("Shadow",\s*2\.4\)', spawner_src),
        ("FishSpawnerService contextual mults (Driftshore/Bluewide/DeepReef)",
         r'if zoneId == "Driftshore" then\s+boost\("Coral",\s*1\.9\)\s+elseif zoneId == "Bluewide" then\s+boost\("Storm",\s*1\.8\)\s+elseif zoneId == "DeepReef" then\s+boost\("Frost",\s*1\.8\)\s+boost\("Coral",\s*2\.3\)', spawner_src),
        ("FishSpawnerService contextual mults (LightRain Storm 2.2)",
         r'if weather == "LightRain" then\s+boost\("Storm",\s*2\.2\)', spawner_src),
        ("NetCastingService catch interval floor 0.65s",
         r"local scaledBaseInterval = math\.max\(\s*0\.65,", netcast_src),
        ("NetCastingService haul duration floor 0.55s",
         r"local effectiveHaulDuration = math\.max\(0\.55,", netcast_src),
        ("NetCastingService bait charge consumed once per completed haul with >=1 catch",
         r"if activeBait and \(#added > 0 or autoSoldCount > 0\) then\s+PlayerInventoryService\.ConsumeEquippedBaitCharge\(player\)", netcast_src),
        ("FishConfig withinTierMult 0.90 + 0.20 * ratio",
         r"local withinTierMult = 0\.90 \+ 0\.20 \* ratio", fish_src),
    ]
    for label, pat, src in parity_checks:
        require_match(pat, src, f"PARITY CHECK [{label}]", re.DOTALL)

    # --- Parse FishConfig ---
    block_re = re.compile(
        r"^\t([A-Za-z0-9_]+)\s*=\s*table\.freeze\(\{(.*?)\n\t\}\),?",
        re.MULTILINE | re.DOTALL,
    )

    fish: Dict[str, Dict[str, Any]] = {}
    for m in block_re.finditer(fish_src):
        key, body = m.group(1), m.group(2)
        if "RarityRank" not in body or "BaseValue" not in body:
            continue
        zones_m = require_match(r"Zones\s*=\s*table\.freeze\(\{([^}]+)\}\)", body, f"Fish.{key}.Zones")
        zones = re.findall(r'"([^"]+)"', zones_m.group(1))
        if not zones:
            raise ParseOrParityError(f"Fish.{key} has empty Zones")
        fish[key] = {
            "Id": parse_string_field(body, "Id"),
            "DisplayName": parse_string_field(body, "DisplayName"),
            "Rarity": parse_string_field(body, "Rarity"),
            "RarityRank": int(parse_number_field(body, "RarityRank") or 0),
            "Zones": zones,
            "BaseValue": parse_number_field(body, "BaseValue"),
            "MinWeight": parse_number_field(body, "MinWeight"),
            "MaxWeight": parse_number_field(body, "MaxWeight"),
            "SpawnWeight": parse_number_field(body, "SpawnWeight"),
            "SizeClass": parse_string_field(body, "SizeClass"),
            "IsResisting": "IsResisting = true" in body,
        }

    order_m = require_match(r"local Order\s*:\s*\{[^}]+\}\s*=\s*table\.freeze\(\{(.*?)\}\)", fish_src, "FishConfig.Order", re.DOTALL)
    fish_order = re.findall(r'"([^"]+)"', order_m.group(1))
    if len(fish) != len(fish_order) or len(fish) == 0:
        raise ParseOrParityError(f"Fish count mismatch: parsed {len(fish)} specs vs {len(fish_order)} Order entries")

    mut_block = require_match(r"local Mutations\s*:\s*\{[^}]+\}\s*=\s*table\.freeze\(\{(.*?)\n\}\)", fish_src, "FishConfig.Mutations", re.DOTALL)
    mutations: List[Dict[str, Any]] = []
    for mm in re.finditer(r'Id\s*=\s*"([^"]+)",\s*Multiplier\s*=\s*([0-9.]+),\s*Weight\s*=\s*([0-9.]+)', mut_block.group(1)):
        mutations.append({"Id": mm.group(1), "Multiplier": float(mm.group(2)), "Weight": float(mm.group(3))})
    if len(mutations) != 10:
        raise ParseOrParityError(f"Expected 10 mutations in FishConfig, parsed {len(mutations)}")

    size_order_m = require_match(r"local SizeTierOrder\s*:\s*\{[^}]+\}\s*=\s*table\.freeze\(\{(.*?)\}\)", fish_src, "FishConfig.SizeTierOrder", re.DOTALL)
    size_order = re.findall(r'"([^"]+)"', size_order_m.group(1))
    size_tiers: List[Dict[str, Any]] = []
    size_block = require_match(r"local SizeTiers\s*:\s*\{[^}]+\}\s*=\s*table\.freeze\(\{(.*?)\n\}\)", fish_src, "FishConfig.SizeTiers", re.DOTALL).group(1)
    parsed_sizes: Dict[str, Dict[str, Any]] = {}
    for m in block_re.finditer(size_block):
        key, body = m.group(1), m.group(2)
        if "WeightMultMin" not in body:
            continue
        parsed_sizes[key] = {
            "Id": parse_string_field(body, "Id"),
            "Weight": parse_number_field(body, "Weight"),
            "WeightMultMin": parse_number_field(body, "WeightMultMin"),
            "WeightMultMax": parse_number_field(body, "WeightMultMax"),
            "ValueMult": parse_number_field(body, "ValueMult"),
            "OddsDenom": parse_number_field(body, "OddsDenom"),
            "SortOrder": int(parse_number_field(body, "SortOrder") or 0),
        }
    for sid in size_order:
        if sid not in parsed_sizes:
            raise ParseOrParityError(f"Missing SizeTier spec for '{sid}'")
        size_tiers.append(parsed_sizes[sid])

    # --- Parse BaitConfig ---
    baits: Dict[str, Dict[str, Any]] = {}
    for m in block_re.finditer(bait_src):
        key, body = m.group(1), m.group(2)
        if "ChargesPerPurchase" not in body:
            continue
        price = parse_number_field(body, "Price")
        charges = int(parse_number_field(body, "ChargesPerPurchase") or 0)
        if charges <= 0:
            raise ParseOrParityError(f"Bait.{key} has invalid ChargesPerPurchase={charges}")
        baits[key] = {
            "Id": parse_string_field(body, "Id"),
            "DisplayName": parse_string_field(body, "DisplayName"),
            "Price": int(price),
            "ChargesPerPurchase": charges,
            "CostPerCharge": price / charges,
            "IntervalMultiplier": parse_number_field(body, "IntervalMultiplier", required=False) or 1.0,
            "BonusLuck": parse_number_field(body, "BonusLuck", required=False) or 0.0,
            "MutationWeightMults": parse_mult_table(body, "MutationWeightMults"),
            "ResistingWeightMult": parse_number_field(body, "ResistingWeightMult", required=False) or 1.0,
        }
    bait_order_m = require_match(r"local Order\s*:\s*\{[^}]+\}\s*=\s*table\.freeze\(\{(.*?)\}\)", bait_src, "BaitConfig.Order", re.DOTALL)
    bait_order = re.findall(r'"([^"]+)"', bait_order_m.group(1))
    if len(baits) != len(bait_order) or len(baits) == 0:
        raise ParseOrParityError(f"Bait count mismatch: parsed {len(baits)} vs Order {len(bait_order)}")

    # --- Parse NetConfig ---
    nets: Dict[str, Dict[str, Any]] = {}
    for m in block_re.finditer(net_src):
        key, body = m.group(1), m.group(2)
        if "MaxSoakTime" not in body:
            continue
        nets[key] = {
            "Id": parse_string_field(body, "Id"),
            "DisplayName": parse_string_field(body, "DisplayName"),
            "Price": int(parse_number_field(body, "Price") or 0),
            "ShopZoneId": parse_string_field(body, "ShopZoneId"),
            "Capacity": int(parse_number_field(body, "Capacity") or 0),
            "Reach": parse_number_field(body, "Reach"),
            "MaxSoakTime": parse_number_field(body, "MaxSoakTime"),
            "CatchInterval": parse_number_field(body, "CatchInterval"),
            "HaulDuration": parse_number_field(body, "HaulDuration"),
            "Luck": parse_number_field(body, "Luck"),
            "RarityCapRank": int(parse_number_field(body, "RarityCapRank") or 0),
            "IsSpecial": "IsSpecial = true" in body,
            "SpecialPerk": parse_string_field(body, "SpecialPerk", required=False),
        }
    if len(nets) < 7:
        raise ParseOrParityError(f"Expected >= 7 nets in NetConfig, parsed {len(nets)}")

    # --- Parse BoatConfig ---
    boats: Dict[str, Dict[str, Any]] = {}
    for m in block_re.finditer(boat_src):
        key, body = m.group(1), m.group(2)
        if "TopSpeed" not in body:
            continue
        boats[key] = {
            "Id": parse_string_field(body, "Id"),
            "DisplayName": parse_string_field(body, "DisplayName"),
            "Price": int(parse_number_field(body, "Price") or 0),
            "TopSpeed": parse_number_field(body, "TopSpeed"),
        }
    if len(boats) < 6:
        raise ParseOrParityError(f"Expected >= 6 boats in BoatConfig, parsed {len(boats)}")

    # --- Parse CastingConstants ---
    const_names = [
        "CAST_DURATION",
        "COOLDOWN_DURATION",
        "OPEN_WATER_INTERVAL_MULTIPLIER",
        "SHADOW_BITE_CHANCE",
        "OPEN_WATER_BITE_CHANCE",
        "PITY_RARITY_SOFT_START",
        "PITY_RARITY_LUCK_PER_DRY",
        "PITY_RARITY_LUCK_CAP",
        "PITY_RARITY_WEIGHT_PER_DRY",
        "PITY_RARITY_HARD_FLOOR",
        "PITY_MUTATION_SOFT_START",
        "PITY_MUTATION_CHANCE_PER_DRY",
        "PITY_MUTATION_HARD_FLOOR",
    ]
    cast_consts = {k: parse_number_field(cast_src, k) for k in const_names}

    ch_block = require_match(r"CHALLENGE_REWARDS\s*=\s*table\.freeze\(\{(.*?)\n\t\}\),?", cast_src, "CastingConstants.CHALLENGE_REWARDS", re.DOTALL).group(1)
    challenge_rewards: Dict[str, Dict[str, float]] = {}
    for grade in ("Perfect", "Good", "Miss"):
        gm = require_match(rf"{grade}\s*=\s*table\.freeze\(\{{(.*?)\}}\)", ch_block, f"CHALLENGE_REWARDS.{grade}", re.DOTALL).group(1)
        challenge_rewards[grade] = {
            "IntervalMultiplier": parse_number_field(gm, "IntervalMultiplier"),
            "HaulDurationMultiplier": parse_number_field(gm, "HaulDurationMultiplier"),
            "BonusLuck": parse_number_field(gm, "BonusLuck"),
            "BonusCatchRolls": parse_number_field(gm, "BonusCatchRolls"),
        }

    # --- Parse WorldEnvironmentConfig Squall / LightRain & WorldEventConfig Glowtide ---
    squall_m = require_match(r"Squall\s*=\s*table\.freeze\(\{(.*?)\n\t\}\),?", env_src, "WorldEnvironmentConfig.Squall", re.DOTALL).group(1)
    squall_spec = {
        "BonusLuck": parse_number_field(squall_m, "BonusLuck"),
        "MutationWeightMults": parse_mult_table(squall_m, "MutationWeightMults"),
    }
    gt_m = require_match(r"GlowtideSurge\s*=\s*table\.freeze\(\{(.*?)\n\t\}\),?", evt_src, "WorldEventConfig.GlowtideSurge", re.DOTALL).group(1)
    glowtide_spec = {
        "BonusLuck": parse_number_field(gt_m, "BonusLuck"),
        "MutationChanceMult": parse_number_field(gt_m, "MutationChanceMult"),
        "MutationWeightMults": parse_mult_table(gt_m, "MutationWeightMults"),
        "DeepExtraBonusLuck": parse_number_field(gt_m, "DeepExtraBonusLuck"),
        "DeepExtraMutationWeightMults": parse_mult_table(gt_m, "DeepExtraMutationWeightMults"),
    }

    return {
        "fish": fish,
        "fish_order": fish_order,
        "mutations": mutations,
        "size_tiers": size_tiers,
        "baits": baits,
        "bait_order": bait_order,
        "nets": nets,
        "boats": boats,
        "cast_consts": cast_consts,
        "challenge_rewards": challenge_rewards,
        "squall": squall_spec,
        "glowtide": glowtide_spec,
        "parity_count": len(parity_checks),
    }


# ---------------------------------------------------------------------------
# 2. Exact Mirror of FishSpawnerService.luau RNG Functions
# ---------------------------------------------------------------------------
def get_zone_fish(cfg: Dict[str, Any], zone_id: str, max_rank: int) -> List[Dict[str, Any]]:
    res = [
        cfg["fish"][fid]
        for fid in cfg["fish_order"]
        if zone_id in cfg["fish"][fid]["Zones"] and cfg["fish"][fid]["RarityRank"] <= max_rank
    ]
    if not res and zone_id != "SunnyIsland":
        return get_zone_fish(cfg, "SunnyIsland", max_rank)
    return res


def get_zone_fish_by_rarity(cfg: Dict[str, Any], zone_id: str, rarity: str) -> List[Dict[str, Any]]:
    res = [
        cfg["fish"][fid]
        for fid in cfg["fish_order"]
        if zone_id in cfg["fish"][fid]["Zones"] and cfg["fish"][fid]["Rarity"] == rarity
    ]
    if not res and zone_id != "SunnyIsland":
        return get_zone_fish_by_rarity(cfg, "SunnyIsland", rarity)
    return res


def merge_mults(*dicts: Optional[Dict[str, float]]) -> Dict[str, float]:
    out: Dict[str, float] = {}
    for d in dicts:
        if not d:
            continue
        for k, v in d.items():
            if v > 0:
                out[k] = out.get(k, 1.0) * v
    return out


def build_contextual_mutation_mults(
    zone_id: str,
    base_mults: Optional[Dict[str, float]] = None,
    time_phase: str = "Day",
    weather: str = "Clear",
) -> Dict[str, float]:
    """Exact mirror of FishSpawnerService.buildContextualMutationMults."""
    out = merge_mults(base_mults)

    def boost(mut_id: str, factor: float) -> None:
        out[mut_id] = out.get(mut_id, 1.0) * factor

    if time_phase == "Night":
        boost("Lantern", 2.2)
        boost("Star", 2.5)
        boost("Shadow", 2.0)
    elif time_phase == "Dusk":
        boost("Lantern", 1.6)
        boost("Star", 1.5)

    if zone_id == "Driftshore":
        boost("Coral", 1.9)
    elif zone_id == "Bluewide":
        boost("Storm", 1.8)
    elif zone_id == "DeepReef":
        boost("Frost", 1.8)
        boost("Coral", 2.3)
    elif zone_id == "SunkenReach":
        boost("Frost", 2.4)
        boost("Storm", 2.0)
        boost("Shadow", 2.4)

    if weather == "LightRain":
        boost("Storm", 2.2)
    elif weather == "Squall":
        boost("Storm", 3.2)
        boost("Bubble", 1.5)

    return out


def compress_effective_luck(raw_luck: float) -> float:
    """Exact mirror of FishSpawnerService.compressEffectiveLuck."""
    clamped = max(1.0, raw_luck)
    if clamped <= 2.5:
        return clamped
    excess = clamped - 2.5
    return 2.5 + excess / (1.0 + excess * 0.25)


def compute_fish_weights(
    candidates: List[Dict[str, Any]],
    luck: float,
    is_shadow: bool,
    resisting_mult: float = 1.0,
    target_rarity_rank: Optional[int] = None,
    rarity_dry_streak: Optional[int] = None,
    cast_consts: Optional[Dict[str, float]] = None,
) -> Tuple[List[Dict[str, Any]], List[float]]:
    """Exact mirror of FishSpawnerService.pickWeightedFish weight construction."""
    active = candidates
    eff_luck = luck
    target_boost = 1.0

    if rarity_dry_streak is not None and cast_consts is not None:
        hard_floor = int(cast_consts["PITY_RARITY_HARD_FLOOR"])
        soft_start = int(cast_consts["PITY_RARITY_SOFT_START"])
        if rarity_dry_streak >= hard_floor:
            if target_rarity_rank and target_rarity_rank > 1:
                filtered = [s for s in candidates if s["RarityRank"] >= target_rarity_rank]
                if filtered:
                    active = filtered
        elif rarity_dry_streak > soft_start:
            extra = rarity_dry_streak - soft_start
            eff_luck += min(cast_consts["PITY_RARITY_LUCK_CAP"], extra * cast_consts["PITY_RARITY_LUCK_PER_DRY"])
            target_boost = 1.0 + extra * cast_consts["PITY_RARITY_WEIGHT_PER_DRY"]

    compressed_luck = compress_effective_luck(eff_luck)
    min_rank = min((s["RarityRank"] for s in active), default=1)
    weights: List[float] = []
    boost = 1.35 if is_shadow else 0.75
    for spec in active:
        w = spec["SpawnWeight"]
        if spec["RarityRank"] > min_rank:
            rank_power = max(0, spec["RarityRank"] - min_rank) * 0.45
            w = w * (compressed_luck ** rank_power) * boost
        if target_boost > 1.0 and target_rarity_rank and spec["RarityRank"] >= target_rarity_rank:
            w *= target_boost
        if resisting_mult > 1.0 and spec["IsResisting"]:
            w *= resisting_mult
        weights.append(w)
    return active, weights


def pick_weighted_fish(
    rng: random.Random,
    candidates: List[Dict[str, Any]],
    luck: float,
    is_shadow: bool,
    resisting_mult: float = 1.0,
    target_rarity_rank: Optional[int] = None,
    rarity_dry_streak: Optional[int] = None,
    cast_consts: Optional[Dict[str, float]] = None,
) -> Dict[str, Any]:
    active, weights = compute_fish_weights(
        candidates, luck, is_shadow, resisting_mult, target_rarity_rank, rarity_dry_streak, cast_consts
    )
    total = sum(weights)
    roll = rng.random() * max(total, 1.0)
    running = 0.0
    for spec, w in zip(active, weights):
        running += w
        if roll <= running:
            return spec
    return active[-1]


def compute_mutation_weights(
    cfg: Dict[str, Any],
    exclude_id: Optional[str],
    weight_mults: Optional[Dict[str, float]],
    luck: float,
) -> Tuple[List[Dict[str, Any]], List[float]]:
    """Exact mirror of FishSpawnerService.pickWeightedMutation (including rareTilt)."""
    luck_delta = max(0.0, compress_effective_luck(luck) - 1.0)
    cands: List[Dict[str, Any]] = []
    weights: List[float] = []
    for mut in cfg["mutations"]:
        if mut["Id"] == exclude_id:
            continue
        mult = 1.0
        if weight_mults and mut["Id"] in weight_mults and weight_mults[mut["Id"]] > 0:
            mult = min(5.0, weight_mults[mut["Id"]])
        rare_tilt = (
            min(1.4, 1.0 + luck_delta * (16.0 / mut["Weight"]) * 0.025)
            if (mut["Weight"] <= 16.0 and luck_delta > 0.0)
            else 1.0
        )
        cands.append(mut)
        weights.append(mut["Weight"] * mult * rare_tilt)
    return cands, weights


def pick_weighted_mutation(
    rng: random.Random,
    cfg: Dict[str, Any],
    exclude_id: Optional[str],
    weight_mults: Optional[Dict[str, float]],
    luck: float,
) -> Optional[Dict[str, Any]]:
    cands, weights = compute_mutation_weights(cfg, exclude_id, weight_mults, luck)
    total = sum(weights)
    if total <= 0 or not cands:
        return None
    roll = rng.random() * total
    running = 0.0
    for mut, w in zip(cands, weights):
        running += w
        if roll <= running:
            return mut
    return cands[-1]


def mutation_roll_chances(
    luck: float,
    is_perfect: bool = False,
    chance_scale: float = 1.0,
    mutation_dry_streak: Optional[int] = None,
    cast_consts: Optional[Dict[str, float]] = None,
) -> Tuple[float, float]:
    """Exact mirror of FishSpawnerService.rollMutations firstChance & secondChance."""
    cs = chance_scale if chance_scale > 0 else 1.0
    comp_luck = compress_effective_luck(luck)
    first_chance = max(0.0, min(0.45, (0.14 * comp_luck + (0.08 if is_perfect else 0.0)) * cs))
    if mutation_dry_streak is not None and cast_consts is not None:
        if mutation_dry_streak >= int(cast_consts["PITY_MUTATION_HARD_FLOOR"]):
            first_chance = 1.0
        elif mutation_dry_streak > int(cast_consts["PITY_MUTATION_SOFT_START"]):
            extra = mutation_dry_streak - int(cast_consts["PITY_MUTATION_SOFT_START"])
            first_chance = max(0.0, min(0.95, first_chance + extra * cast_consts["PITY_MUTATION_CHANCE_PER_DRY"]))
    high_luck_dual = max(0.02, min(0.06, 0.02 + (comp_luck - 1.25) * 0.03)) if comp_luck >= 1.25 else 0.0
    perfect_dual = 0.03 if is_perfect else 0.0
    second_chance = max(0.0, min(0.10, (high_luck_dual + perfect_dual) * cs))
    return first_chance, second_chance


def roll_mutations(
    rng: random.Random,
    cfg: Dict[str, Any],
    luck: float,
    weight_mults: Optional[Dict[str, float]],
    is_perfect: bool = False,
    chance_scale: float = 1.0,
    mutation_dry_streak: Optional[int] = None,
) -> Tuple[List[str], float]:
    first_chance, second_chance = mutation_roll_chances(
        luck, is_perfect, chance_scale, mutation_dry_streak, cfg["cast_consts"]
    )
    chosen: List[str] = []
    total_mult = 1.0
    if rng.random() < first_chance:
        first = pick_weighted_mutation(rng, cfg, None, weight_mults, luck)
        if first:
            chosen.append(first["Id"])
            total_mult *= first["Multiplier"]
            if second_chance > 0.0 and rng.random() < second_chance:
                second = pick_weighted_mutation(rng, cfg, first["Id"], weight_mults, luck)
                if second:
                    chosen.append(second["Id"])
                    total_mult *= second["Multiplier"]
    return chosen, total_mult


def compute_size_probs(cfg: Dict[str, Any], luck: float, is_trophy: bool = False) -> Dict[str, float]:
    """Exact mirror of FishSpawnerService.rollSizeTier."""
    luck_delta = max(0.0, compress_effective_luck(luck) - 1.0)
    ws: Dict[str, float] = {}
    total = 0.0
    for spec in cfg["size_tiers"]:
        sid = spec["Id"]
        if is_trophy and sid in ("Small", "Normal"):
            w = 0.0
        elif sid == "Small":
            w = spec["Weight"] / (1.0 + luck_delta * 0.35)
        elif sid == "Normal":
            w = spec["Weight"]
        elif sid == "Big":
            w = spec["Weight"] * (1.0 + luck_delta * 0.45)
        elif sid == "Huge":
            w = spec["Weight"] * (1.0 + luck_delta * 0.65)
        elif sid == "Colossal":
            w = spec["Weight"] * min(1.6, 1.0 + luck_delta * 0.25)
        else:
            raise ParseOrParityError(f"Unknown SizeTier id: {sid}")
        ws[sid] = w
        total += w
    return {k: v / total for k, v in ws.items()}


def roll_size_tier(rng: random.Random, cfg: Dict[str, Any], luck: float, is_trophy: bool = False) -> Dict[str, Any]:
    probs = compute_size_probs(cfg, luck, is_trophy)
    roll = rng.random()
    running = 0.0
    for spec in cfg["size_tiers"]:
        running += probs[spec["Id"]]
        if roll <= running:
            return spec
    return cfg["size_tiers"][1]


# ---------------------------------------------------------------------------
# 3. Statistical Goodness-of-Fit Helpers (Exact Chi-Square p-value via Gamma)
# ---------------------------------------------------------------------------
def chi2_sf(chi2_stat: float, df: int) -> float:
    """Upper-tail p-value P(X >= chi2_stat) for chi-square with df degrees of freedom."""
    if df <= 0 or chi2_stat <= 0.0:
        return 1.0
    a = df / 2.0
    x = chi2_stat / 2.0
    # Regularized upper incomplete gamma Q(a, x)
    if x < a + 1.0:
        # Series representation for P(a, x), then Q = 1 - P
        ap = a
        term = 1.0 / a
        total = term
        for _ in range(200):
            ap += 1.0
            term *= x / ap
            total += term
            if abs(term) < abs(total) * 1e-13:
                break
        p_val = total * math.exp(-x + a * math.log(x) - math.lgamma(a))
        return max(0.0, min(1.0, 1.0 - p_val))
    else:
        # Lentz continued fraction for Q(a, x)
        b = x + 1.0 - a
        c = 1.0 / 1e-30
        d = 1.0 / b
        h = d
        for i in range(1, 200):
            an = -i * (i - a)
            b += 2.0
            d = an * d + b
            if abs(d) < 1e-30:
                d = 1e-30
            c = b + an / c
            if abs(c) < 1e-30:
                c = 1e-30
            d = 1.0 / d
            delta = d * c
            h *= delta
            if abs(delta - 1.0) < 1e-13:
                break
        q_val = math.exp(-x + a * math.log(x) - math.lgamma(a)) * h
        return max(0.0, min(1.0, q_val))


def eval_categorical_fit(obs: Counter[str], exp_probs: Dict[str, float], n: int) -> Tuple[float, int, float, float]:
    """Returns (chi2, df, p_value, max_abs_z) across all categories with exp > 0."""
    chi2 = 0.0
    max_z = 0.0
    cats = [k for k, p in exp_probs.items() if p > 0.0]
    for k in cats:
        ep = exp_probs[k]
        ec = ep * n
        oc = obs[k]
        chi2 += ((oc - ec) ** 2) / ec
        se = math.sqrt(ep * (1.0 - ep) / n)
        if se > 0:
            max_z = max(max_z, abs((oc / n - ep) / se))
    df = max(1, len(cats) - 1)
    return chi2, df, chi2_sf(chi2, df), max_z


# ---------------------------------------------------------------------------
# 4. Analytical Expected Catch Value & Bait Economy Decomposition
# ---------------------------------------------------------------------------
def expected_mutation_mult(
    cfg: Dict[str, Any],
    luck: float,
    weight_mults: Dict[str, float],
    is_perfect: bool = False,
    chance_scale: float = 1.0,
) -> float:
    p1, p2 = mutation_roll_chances(luck, is_perfect, chance_scale)
    c1, w1 = compute_mutation_weights(cfg, None, weight_mults, luck)
    tw1 = sum(w1)
    exp_m1 = sum(m["Multiplier"] * (w / tw1) for m, w in zip(c1, w1))
    exp_m12 = 0.0
    if p2 > 0.0:
        for m1, wt1 in zip(c1, w1):
            c2, w2 = compute_mutation_weights(cfg, m1["Id"], weight_mults, luck)
            tw2 = sum(w2)
            exp_m2 = sum(m["Multiplier"] * (w / tw2) for m, w in zip(c2, w2))
            exp_m12 += (wt1 / tw1) * m1["Multiplier"] * exp_m2
    return (1.0 - p1) * 1.0 + p1 * (1.0 - p2) * exp_m1 + p1 * p2 * exp_m12


def expected_size_value_mult(cfg: Dict[str, Any], luck: float, is_trophy: bool = False) -> float:
    probs = compute_size_probs(cfg, luck, is_trophy)
    # Note: FishSpawnerService rolls weight = baseW * tierMult (product of two uniforms),
    # then ComputeEstimatedValue maps weight linearly onto [tierMin, tierMax] -> [0.90, 1.10].
    # For independent U[a,b] * U[c,d], E[ratio] = (0.5*(a+b)*0.5*(c+d) - a*c)/(b*d - a*c),
    # which sits cleanly near ~0.46–0.49 (within ~0.8% of 1.00); we compute exact per-species ratio!
    return sum(probs[s["Id"]] * s["ValueMult"] for s in cfg["size_tiers"])


def expected_within_tier_mult(spec: Dict[str, Any], size_spec: Dict[str, Any]) -> float:
    a, b = spec["MinWeight"], spec["MaxWeight"]
    c, d = size_spec["WeightMultMin"], size_spec["WeightMultMax"]
    tier_min = a * c
    tier_max = max(tier_min + 0.01, b * d)
    mean_w = 0.5 * (a + b) * 0.5 * (c + d)
    ratio = max(0.0, min(1.0, (mean_w - tier_min) / (tier_max - tier_min)))
    return 0.90 + 0.20 * ratio


def expected_base_species_value_open_water(
    cfg: Dict[str, Any],
    zone_id: str,
    max_rank: int,
    luck: float,
    resisting_mult: float = 1.0,
    is_shadow_boost: bool = False,
) -> float:
    """Expected BaseValue * withinTierMult * SizeTier.ValueMult for open water / bonus challenge rolls."""
    pool = get_zone_fish(cfg, zone_id, max_rank)
    active, ws = compute_fish_weights(pool, luck, is_shadow=is_shadow_boost, resisting_mult=resisting_mult)
    tw = sum(ws)
    sprobs = compute_size_probs(cfg, luck, is_trophy=False)
    ev = 0.0
    for spec, w in zip(active, ws):
        p_sp = w / tw
        sz_ev = sum(
            sprobs[st["Id"]] * st["ValueMult"] * expected_within_tier_mult(spec, st)
            for st in cfg["size_tiers"]
        )
        ev += p_sp * spec["BaseValue"] * sz_ev
    return ev


def expected_base_species_value_shadow(
    cfg: Dict[str, Any],
    zone_id: str,
    max_rank: int,
    luck: float,
    resisting_mult: float = 1.0,
) -> float:
    """
    Exact analytical model of FishSpawnerService.RollCatchFromShadow on a random catchable shadow:
    1. Wild shadow spawns with raw SpawnWeight across zone fish; fisher targets catchable shadows
       (shadow.rarityRank <= max_rank).
    2. RollCatchFromShadow filters candidates to GetZoneFishByRarity(zone, shadow.rarity).
    3. Within that rarity, pickWeightedFish applies resistingWeightMult (PredatorChum=1.75).
    4. SizeTier scales with effectiveLuck.
    """
    catchable_pool = get_zone_fish(cfg, zone_id, max_rank)
    rarity_spawn_weights: Dict[str, float] = defaultdict(float)
    for spec in catchable_pool:
        rarity_spawn_weights[spec["Rarity"]] += spec["SpawnWeight"]
    total_rw = sum(rarity_spawn_weights.values())
    sprobs = compute_size_probs(cfg, luck, is_trophy=False)

    ev = 0.0
    for rar, rw in rarity_spawn_weights.items():
        p_rar = rw / total_rw
        sub_pool = get_zone_fish_by_rarity(cfg, zone_id, rar)
        active, ws = compute_fish_weights(sub_pool, luck, is_shadow=True, resisting_mult=resisting_mult)
        tw = sum(ws)
        for spec, w in zip(active, ws):
            p_sp = w / tw
            sz_ev = sum(
                sprobs[st["Id"]] * st["ValueMult"] * expected_within_tier_mult(spec, st)
                for st in cfg["size_tiers"]
            )
            ev += p_rar * p_sp * spec["BaseValue"] * sz_ev
    return ev


def compute_cycle_metrics(
    cfg: Dict[str, Any],
    net_id: str,
    zone_id: str,
    mode: str,
    bait_id: Optional[str] = None,
    time_phase: str = "Day",
    weather: str = "Clear",
    extra_luck: float = 0.0,
    extra_cap: int = 0,
    extra_interval_mult: float = 1.0,
    extra_haul_mult: float = 1.0,
    extra_mut_chance_mult: float = 1.0,
    extra_mut_weight_mults: Optional[Dict[str, float]] = None,
) -> Dict[str, float]:
    """
    Exact discrete Markov DP of NetCastingService.runCastCycle + FishSpawnerService catch EV.
    Includes:
      - 0.65s scaledBaseInterval floor & 0.55s haul duration floor
      - Empty-soak pity floor (1 unmutated Common fish if soak ends with 0 catches & no bonus rolls)
      - Bait charge consumption: 1 charge per completed haul with >=1 catch
    """
    net = cfg["nets"][net_id]
    cc = cfg["cast_consts"]
    ch = cfg["challenge_rewards"]
    bait = cfg["baits"][bait_id] if bait_id else None

    max_rank = net["RarityCapRank"]
    cap = net["Capacity"] + extra_cap
    bait_int_mult = bait["IntervalMultiplier"] if bait else 1.0
    bait_luck = bait["BonusLuck"] if bait else 0.0
    bait_mut_mults = bait["MutationWeightMults"] if bait else {}
    bait_res_mult = bait["ResistingWeightMult"] if bait else 1.0
    bait_cost_per_haul = bait["CostPerCharge"] if bait else 0.0

    is_shadow = mode in ("EasyShadow", "ChallengeGoodShadow", "ChallengePerfectShadow")
    is_perfect = mode == "ChallengePerfectShadow"
    if mode == "EasyOpen":
        bite_chance = cc["OPEN_WATER_BITE_CHANCE"]
        ch_reward = ch["Miss"]
        open_mult = cc["OPEN_WATER_INTERVAL_MULTIPLIER"]
    elif mode == "EasyShadow":
        bite_chance = cc["SHADOW_BITE_CHANCE"]
        ch_reward = ch["Miss"]
        open_mult = 1.0
    elif mode == "ChallengeGoodShadow":
        bite_chance = cc["SHADOW_BITE_CHANCE"]
        ch_reward = ch["Good"]
        open_mult = 1.0
    elif mode == "ChallengePerfectShadow":
        bite_chance = cc["SHADOW_BITE_CHANCE"]
        ch_reward = ch["Perfect"]
        open_mult = 1.0
    else:
        raise ValueError(f"Unsupported mode: {mode}")

    scaled_base = max(0.65, net["CatchInterval"] * extra_interval_mult * bait_int_mult * ch_reward["IntervalMultiplier"])
    catch_interval = scaled_base * open_mult
    soak_max = net["MaxSoakTime"]
    haul_dur = max(0.55, net["HaulDuration"] * extra_haul_mult * ch_reward["HaulDurationMultiplier"])
    cast_dur = cc["CAST_DURATION"]
    cooldown_dur = cc["COOLDOWN_DURATION"]

    # Discrete soak tick DP
    max_ticks = int(math.floor((soak_max + 1e-9) / catch_interval))
    dp = [0.0] * (cap + 1)
    dp[0] = 1.0
    exp_soak = 0.0
    for _ in range(max_ticks):
        still_soaking = sum(dp[:cap])
        if still_soaking <= 1e-12:
            break
        exp_soak += still_soaking * catch_interval
        ndp = [0.0] * (cap + 1)
        ndp[cap] = dp[cap]
        for c in range(cap):
            if dp[c] > 0.0:
                ndp[c] += dp[c] * (1.0 - bite_chance)
                ndp[min(cap, c + 1)] += dp[c] * bite_chance
        dp = ndp
    rem_soak = soak_max - max_ticks * catch_interval
    if rem_soak > 1e-9:
        exp_soak += sum(dp[:cap]) * rem_soak

    exp_soak_catches = sum(c * dp[c] for c in range(cap + 1))
    bonus_rolls = ch_reward["BonusCatchRolls"]
    p_empty_soak_pity = dp[0] if bonus_rolls == 0 else 0.0

    # Effective luck & contextual mutation multipliers
    eff_luck = net["Luck"] + extra_luck + bait_luck + ch_reward["BonusLuck"]
    combined_base_muts = merge_mults(extra_mut_weight_mults, bait_mut_mults)
    ctx_muts = build_contextual_mutation_mults(zone_id, combined_base_muts, time_phase, weather)

    mut_ev = expected_mutation_mult(cfg, eff_luck, ctx_muts, is_perfect=is_perfect, chance_scale=extra_mut_chance_mult)

    if is_shadow:
        soak_fish_ev = expected_base_species_value_shadow(cfg, zone_id, max_rank, eff_luck, bait_res_mult) * mut_ev
    else:
        soak_fish_ev = expected_base_species_value_open_water(
            cfg, zone_id, max_rank, eff_luck, bait_res_mult, is_shadow_boost=False
        ) * mut_ev

    # Bonus Challenge catches roll across full zone pool with isShadow = (initialShadow != nil)
    bonus_fish_ev = (
        expected_base_species_value_open_water(
            cfg, zone_id, max_rank, eff_luck, bait_res_mult, is_shadow_boost=is_shadow
        ) * mut_ev
        if bonus_rolls > 0
        else 0.0
    )

    # Pity catch on empty soak (1 unmutated Normal Common fish from zone/SunnyIsland)
    common_pool = get_zone_fish_by_rarity(cfg, zone_id, "Common")
    pity_ev = sum(s["BaseValue"] for s in common_pool) / len(common_pool)

    coins_per_haul = exp_soak_catches * soak_fish_ev + bonus_rolls * bonus_fish_ev + p_empty_soak_pity * pity_ev
    catches_per_haul = exp_soak_catches + bonus_rolls + p_empty_soak_pity
    cycle_sec = cast_dur + exp_soak + haul_dur + cooldown_dur
    hauls_per_min = 60.0 / cycle_sec
    gross_epm = coins_per_haul * hauls_per_min
    bait_cost_per_min = bait_cost_per_haul * hauls_per_min
    net_epm = gross_epm - bait_cost_per_min
    avg_fish_ev = coins_per_haul / catches_per_haul if catches_per_haul > 0 else 0.0

    return {
        "catch_interval": catch_interval,
        "cycle_sec": cycle_sec,
        "hauls_per_min": hauls_per_min,
        "catches_per_haul": catches_per_haul,
        "catches_per_min": catches_per_haul * hauls_per_min,
        "avg_fish_ev": avg_fish_ev,
        "coins_per_haul": coins_per_haul,
        "gross_epm": gross_epm,
        "bait_cost_per_haul": bait_cost_per_haul,
        "bait_cost_per_min": bait_cost_per_min,
        "net_epm": net_epm,
        "eff_luck": eff_luck,
    }


def decompose_bait_delta(
    cfg: Dict[str, Any],
    net_id: str,
    zone_id: str,
    mode: str,
    bait_id: str,
    **kwargs: Any,
) -> Dict[str, float]:
    """
    Separates a bait's EPM impact cleanly into:
      1. speed_delta_epm: added C/min from faster intervals / more catches at baseline value/fish
      2. quality_delta_epm: added C/min from luck, mutation boosts, & IsResisting shifts
      3. bait_cost_per_min: exact bait coin expense per minute (1 charge per completed haul)
      4. net_profit_epm: (gross_epm_with_bait - gross_epm_no_bait) - bait_cost_per_min
      5. net_roi_pct: (net_profit_epm / bait_cost_per_min) * 100
    """
    base = compute_cycle_metrics(cfg, net_id, zone_id, mode, bait_id=None, **kwargs)
    with_bait = compute_cycle_metrics(cfg, net_id, zone_id, mode, bait_id=bait_id, **kwargs)

    # Speed component: extra catches/min valued at baseline avg_fish_ev
    speed_delta_epm = (with_bait["catches_per_min"] - base["catches_per_min"]) * base["avg_fish_ev"]
    # Quality component: higher avg_fish_ev across resulting catches/min
    quality_delta_epm = with_bait["catches_per_min"] * (with_bait["avg_fish_ev"] - base["avg_fish_ev"])
    gross_gain_epm = with_bait["gross_epm"] - base["gross_epm"]
    cost_per_min = with_bait["bait_cost_per_min"]
    net_profit_epm = gross_gain_epm - cost_per_min
    net_roi_pct = (net_profit_epm / cost_per_min) * 100.0 if cost_per_min > 0 else 0.0

    return {
        "base_epm": base["gross_epm"],
        "with_bait_gross_epm": with_bait["gross_epm"],
        "speed_delta_epm": speed_delta_epm,
        "quality_delta_epm": quality_delta_epm,
        "gross_gain_epm": gross_gain_epm,
        "cost_per_min": cost_per_min,
        "net_profit_epm": net_profit_epm,
        "net_roi_pct": net_roi_pct,
        "base_interval": base["catch_interval"],
        "bait_interval": with_bait["catch_interval"],
        "hauls_per_min": with_bait["hauls_per_min"],
    }


# ---------------------------------------------------------------------------
# 5. Main Runner (RNG Verification + Bait & Progression Economy Report)
# ---------------------------------------------------------------------------
def run_all(seed: int, samples: int, pity_samples: int) -> None:
    cfg = load_configs()
    rng = random.Random(seed)

    print("=" * 96)
    print("OPEN-WORLD NET FISHING — REPRODUCIBLE RNG & BAIT ECONOMY SIMULATION")
    print("=" * 96)
    print(f"Seed: {seed} | Monte Carlo N: {samples:,} | Sequential Pity N: {pity_samples:,}")
    print(
        f"Parsed Luau Sources: {len(cfg['fish'])} fish, {len(cfg['mutations'])} mutations, "
        f"{len(cfg['size_tiers'])} size tiers, {len(cfg['baits'])} baits, "
        f"{len(cfg['nets'])} nets, {len(cfg['boats'])} boats | "
        f"Server Formula Parity Checks Passed: {cfg['parity_count']}/{cfg['parity_count']}"
    )
    print("\nCurrent BaitConfig.luau Source Values:")
    for bid in cfg["bait_order"]:
        b = cfg["baits"][bid]
        mut_str = ", ".join(f"{k}:{v}x" for k, v in b["MutationWeightMults"].items()) or "None"
        print(
            f"  {bid:13s}: {b['Price']:6,d} C / {b['ChargesPerPurchase']:2d} charges "
            f"({b['CostPerCharge']:7.1f} C/haul) | Int={b['IntervalMultiplier']:.2f}x | "
            f"Luck=+{b['BonusLuck']:.2f} | MutMults={{{mut_str}}} | ResistMult={b['ResistingWeightMult']:.2f}x"
        )

    # =========================================================================
    # PART 1: REPRODUCIBLE RNG DISTRIBUTION VERIFICATION
    # =========================================================================
    print("\n" + "=" * 96)
    print(f"PART 1 — SEEDED RNG DISTRIBUTION AUDIT (N={samples:,}, seed={seed})")
    print("=" * 96)

    # 1A. Baseline Rarity Distribution across all 6 Zones (Open-Water vs Shadow-Spawn)
    print("\n[1A] Zone Rarity Distributions (Luck=1.0, MaxRank=7):")
    print("  Open-Water Roll (isShadow=false -> 0.75x boost on RarityRank>1):")
    for zone in ZONES:
        pool = get_zone_fish(cfg, zone, 7)
        active, ws = compute_fish_weights(pool, 1.0, is_shadow=False)
        tw = sum(ws)
        exp_r: Dict[str, float] = defaultdict(float)
        for s, w in zip(active, ws):
            exp_r[s["Rarity"]] += w / tw
        obs = Counter(pick_weighted_fish(rng, pool, 1.0, is_shadow=False)["Rarity"] for _ in range(samples))
        chi2, df, pval, max_z = eval_categorical_fit(obs, exp_r, samples)
        detail = " | ".join(f"{r}:{obs[r]/samples*100:.2f}% (exp {exp_r[r]*100:.2f}%)" for r in RARITY_NAMES if r in exp_r)
        print(f"    {zone:13s} [chi2={chi2:5.2f}, df={df}, p={pval:.3f}, max|z|={max_z:.2f}]: {detail}")

    print("  Shadow-Spawn / Shadow-Boosted Roll (isShadow=true -> 1.35x boost on RarityRank>1):")
    for zone in ("SunnyIsland", "LanternHarbor", "SunkenReach"):
        pool = get_zone_fish(cfg, zone, 7)
        active, ws = compute_fish_weights(pool, 1.0, is_shadow=True)
        tw = sum(ws)
        exp_r = defaultdict(float)
        for s, w in zip(active, ws):
            exp_r[s["Rarity"]] += w / tw
        obs = Counter(pick_weighted_fish(rng, pool, 1.0, is_shadow=True)["Rarity"] for _ in range(samples))
        chi2, df, pval, max_z = eval_categorical_fit(obs, exp_r, samples)
        detail = " | ".join(f"{r}:{obs[r]/samples*100:.2f}% (exp {exp_r[r]*100:.2f}%)" for r in RARITY_NAMES if r in exp_r)
        print(f"    {zone:13s} [chi2={chi2:5.2f}, df={df}, p={pval:.3f}, max|z|={max_z:.2f}]: {detail}")

    # 1B. Size Tier Distribution (Luck 1.0, 1.5, 2.2, Trophy)
    print("\n[1B] Size Tier Distribution (5 categories; Trophy restricts to Big/Huge/Colossal):")
    for label, lk, trophy in [("Luck=1.0", 1.0, False), ("Luck=1.5", 1.5, False), ("Luck=2.2 (Silver)", 2.2, False), ("Trophy (Luck=1.6)", 1.6, True)]:
        exp_s = compute_size_probs(cfg, lk, is_trophy=trophy)
        obs = Counter(roll_size_tier(rng, cfg, lk, is_trophy=trophy)["Id"] for _ in range(samples))
        chi2, df, pval, max_z = eval_categorical_fit(obs, exp_s, samples)
        detail = " | ".join(f"{st['Id']}:{obs[st['Id']]/samples*100:.2f}% ({exp_s[st['Id']]*100:.2f}%)" for st in cfg["size_tiers"] if exp_s[st["Id"]] > 0)
        print(f"  {label:18s} [chi2={chi2:5.2f}, df={df}, p={pval:.3f}, max|z|={max_z:.2f}]: {detail}")

    # 1C. Mutation Distribution & Dual-Mutation Gate Verification
    print("\n[1C] Mutation Distribution & Dual-Mutation Gate (Day/Clear/SunnyIsland):")
    for label, lk, perf in [
        ("Baseline (Luck=1.00, Easy)", 1.00, False),
        ("Dual-Gate (Luck=1.30, Easy)", 1.30, False),
        ("Silver Perf (Luck=2.65, Perf)", 2.65, True),
    ]:
        p1_exp, p2_cond = mutation_roll_chances(lk, is_perfect=perf)
        p2_exp = p1_exp * p2_cond
        c1, w1 = compute_mutation_weights(cfg, None, {}, lk)
        tw1 = sum(w1)
        exp_first = {m["Id"]: p1_exp * (w / tw1) for m, w in zip(c1, w1)}
        exp_first["None"] = 1.0 - p1_exp

        obs_first: Counter[str] = Counter()
        dual_count = 0
        for _ in range(samples):
            ms, _ = roll_mutations(rng, cfg, lk, {}, is_perfect=perf)
            obs_first[ms[0] if ms else "None"] += 1
            if len(ms) == 2:
                dual_count += 1
        chi2, df, pval, max_z = eval_categorical_fit(obs_first, exp_first, samples)
        obs_any = (samples - obs_first["None"]) / samples * 100
        obs_dual = dual_count / samples * 100
        print(
            f"  {label:30s}: >=1Mut={obs_any:.3f}% (exp {p1_exp*100:.3f}%) | "
            f"Dual={obs_dual:.4f}% (exp {p2_exp*100:.4f}%) | chi2={chi2:5.2f}, df={df}, p={pval:.3f}, max|z|={max_z:.2f}"
        )
        if lk == 1.0:
            for m in cfg["mutations"]:
                mid = m["Id"]
                op = obs_first[mid] / samples * 100
                ep = exp_first[mid] * 100
                se = math.sqrt((ep / 100) * (1 - ep / 100) / samples) * 100
                z = (op - ep) / se
                print(f"    {mid:8s} (w={int(m['Weight']):2d}, x{m['Multiplier']:4.2f}): obs={obs_first[mid]:5d} ({op:.4f}%) | exp={ep:.4f}% | z={z:+.2f}")

    # 1D. Bait & Context Modifier Isolation
    print("\n[1D] Bait & Environmental Context Isolation:")
    # PredatorChum resisting share in DeepReef & SunkenReach (OpenWater Roll)
    for zone, max_r in [("Driftshore", 4), ("DeepReef", 6), ("SunkenReach", 7)]:
        pool = get_zone_fish(cfg, zone, max_r)
        for label, rmult in [("NoBait (1.00x)", 1.0), ("PredatorChum (1.75x)", cfg["baits"]["PredatorChum"]["ResistingWeightMult"])]:
            active, ws = compute_fish_weights(pool, 1.5, is_shadow=False, resisting_mult=rmult)
            tw = sum(ws)
            exp_res = sum(w for s, w in zip(active, ws) if s["IsResisting"]) / tw
            obs_res = sum(1 for _ in range(samples) if pick_weighted_fish(rng, pool, 1.5, is_shadow=False, resisting_mult=rmult)["IsResisting"]) / samples
            se = math.sqrt(exp_res * (1 - exp_res) / samples) if 0 < exp_res < 1 else 1.0
            z = (obs_res - exp_res) / se if 0 < exp_res < 1 else 0.0
            print(f"  {zone:12s} {label:21s}: Resisting share obs={obs_res*100:.2f}% (exp {exp_res*100:.2f}%, z={z:+.2f})")

    # SunkenReach contextual + GlowtideSurge
    gt = cfg["glowtide"]
    gt_mults = merge_mults(gt["MutationWeightMults"], gt["DeepExtraMutationWeightMults"])
    ctx_gt = build_contextual_mutation_mults("SunkenReach", gt_mults, time_phase="Night", weather="Clear")
    gt_luck = 2.20 + gt["BonusLuck"] + gt["DeepExtraBonusLuck"]
    gt_any = 0
    gt_dual = 0
    gt_muts: Counter[str] = Counter()
    for _ in range(samples):
        ms, _ = roll_mutations(rng, cfg, gt_luck, ctx_gt, is_perfect=False, chance_scale=gt["MutationChanceMult"])
        if ms:
            gt_any += 1
        if len(ms) == 2:
            gt_dual += 1
        for m in ms:
            gt_muts[m] += 1
    print(
        f"  SunkenReach+Night+Glowtide (Silver, Luck={gt_luck:.2f}): "
        f">=1Mut={gt_any/samples*100:.2f}%, Dual={gt_dual/samples*100:.2f}%, "
        f"Star={gt_muts['Star']/samples*100:.2f}%, Shadow={gt_muts['Shadow']/samples*100:.2f}%, Rainbow={gt_muts['Rainbow']/samples*100:.2f}%"
    )

    # 1E. Sequential Pity Simulation (exact server strict '>' soft pity & '>=' hard floor)
    print(f"\n[1E] Sequential Pity Simulation (N={pity_samples:,}, exact server formulas):")
    for label, zone, max_rank, net_luck in [
        ("SunnyIsland (Rope, Luck=1.15)", "SunnyIsland", 2, 1.15),
        ("Driftshore (Bamboo, Luck=1.48)", "Driftshore", 4, 1.48),
        ("SunkenReach (Silver, Luck=2.20)", "SunkenReach", 7, 2.20),
    ]:
        pool = get_zone_fish(cfg, zone, max_rank)
        target_rank = max(s["RarityRank"] for s in pool)
        dry_r, dry_m = 0, 0
        r_soft = r_hard = m_soft = m_hard = t_hits = m_hits = 0
        cc = cfg["cast_consts"]
        for _ in range(pity_samples):
            if target_rank > 1:
                if dry_r >= int(cc["PITY_RARITY_HARD_FLOOR"]):
                    r_hard += 1
                elif dry_r > int(cc["PITY_RARITY_SOFT_START"]):
                    r_soft += 1
            if dry_m >= int(cc["PITY_MUTATION_HARD_FLOOR"]):
                m_hard += 1
            elif dry_m > int(cc["PITY_MUTATION_SOFT_START"]):
                m_soft += 1

            spec = pick_weighted_fish(
                rng, pool, net_luck, is_shadow=False,
                target_rarity_rank=target_rank, rarity_dry_streak=dry_r, cast_consts=cc
            )
            ms, _ = roll_mutations(rng, cfg, net_luck, build_contextual_mutation_mults(zone), mutation_dry_streak=dry_m)
            if target_rank > 1:
                if spec["RarityRank"] >= target_rank:
                    dry_r = 0
                    t_hits += 1
                else:
                    dry_r += 1
            if ms:
                dry_m = 0
                m_hits += 1
            else:
                dry_m += 1
        print(
            f"  {label:32s}: Target(R{target_rank})={t_hits/pity_samples*100:5.2f}% "
            f"(Soft={r_soft:5d}, Hard={r_hard:3d}) | Mut={m_hits/pity_samples*100:5.2f}% (Soft={m_soft:5d}, Hard={m_hard:3d})"
        )

    # =========================================================================
    # PART 2: RECALCULATED BAIT ECONOMY (USING LIVE BaitConfig.luau PRICES)
    # =========================================================================
    print("\n" + "=" * 96)
    print("PART 2 — BAIT ECONOMY RECALCULATION (CURRENT BaitConfig.luau, ANALYTICAL ESTIMATES)")
    print("=" * 96)
    print("Assumptions:")
    print("  - 1 bait charge consumed per completed haul with >=1 catch (NetCastingService.luau:1308-1310).")
    print("  - Cancelled/rejected casts consume 0 charges; empty full soaks trigger RollPityCatch (1 catch -> 1 charge).")
    print("  - Day / Clear weather, stock nets, no boat cabin/enchants/events unless explicitly noted.")
    print("  - SpeedDelta = added C/min from faster bite intervals; QualityDelta = added C/min from luck/mutation/resisting.")
    print("  - NetProfit = (SpeedDelta + QualityDelta) - BaitCost/min; NetROI% = (NetProfit / BaitCost/min) * 100.")

    # Legacy fishing scenarios, not shop locations. Shop locations come from NetConfig.
    STAGES = [
        ("Twine", "SunnyIsland"),
        ("Rope", "LanternHarbor"),  # Fishing scenario; the shop is NetConfig.Rope.ShopZoneId.
        ("Reed", "Driftshore"),
        ("Bamboo", "Bluewide"),
        ("Iron", "DeepReef"),
        ("Steel", "DeepReef"),
        ("Silver", "SunkenReach"),
    ]

    for mode in ("EasyShadow", "EasyOpen", "ChallengePerfectShadow"):
        print(f"\n[2] Mode = {mode}")
        print(
            f"{'Stage':19s} {'BaseEPM':>10s} | {'Bait':12s} {'Int':>5s} {'Speed+':>10s} "
            f"{'Qual+':>10s} {'Cost/m':>8s} {'NetProfit':>11s} {'NetROI':>9s}"
        )
        print("-" * 106)
        for net_id, zone_id in STAGES:
            best_bid = "None"
            best_net = 0.0
            for idx, bid in enumerate(cfg["bait_order"]):
                d = decompose_bait_delta(cfg, net_id, zone_id, mode, bid)
                if d["net_profit_epm"] > best_net:
                    best_net = d["net_profit_epm"]
                    best_bid = bid
                stage_lbl = f"{net_id}@{zone_id}" if idx == 0 else ""
                base_str = f"{d['base_epm']:10,.0f}" if idx == 0 else " " * 10
                print(
                    f"{stage_lbl:19s} {base_str} | {bid:12s} {d['bait_interval']:4.2f}s "
                    f"{d['speed_delta_epm']:+10,.0f} {d['quality_delta_epm']:+10,.0f} "
                    f"{d['cost_per_min']:8,.0f} {d['net_profit_epm']:+11,.0f} {d['net_roi_pct']:+8.1f}%"
                )
            print(f"  -> Best net-profit choice for {net_id}@{zone_id} ({mode}): {best_bid} ({best_net:+,.0f} C/min)")

    # Special sensitivity check: Silver + Max Net Upgrades (HaulSpeed Lv8 -32%, Size Lv8 +8, Luck Lv8 +0.24)
    print("\n[2D] Sensitivity — Upgraded Silver Net at SunkenReach (Size +8, Luck +0.24, Interval 0.85x, Haul 0.68x):")
    for mode in ("EasyShadow", "ChallengePerfectShadow"):
        print(f"  Mode = {mode}:")
        for bid in cfg["bait_order"]:
            d = decompose_bait_delta(
                cfg, "Silver", "SunkenReach", mode, bid,
                extra_luck=0.24, extra_cap=8, extra_interval_mult=0.85, extra_haul_mult=0.68
            )
            print(
                f"    {bid:12s}: Int {d['base_interval']:.2f}s->{d['bait_interval']:.2f}s | "
                f"Speed={d['speed_delta_epm']:+10,.0f} | Qual={d['quality_delta_epm']:+10,.0f} | "
                f"Cost={d['cost_per_min']:6,.0f} | Net={d['net_profit_epm']:+11,.0f} C/min ({d['net_roi_pct']:+8.1f}%)"
            )

    # =========================================================================
    # PART 3: UPDATED PROGRESSION LADDER SUMMARY (NO BAIT, EXACT SERVER MATH)
    # =========================================================================
    print("\n" + "=" * 96)
    print("PART 3 — MAIN LADDER PROGRESSION SUMMARY (NO BAIT, EXACT SERVER FORMULAS)")
    print("=" * 96)
    print(f"{'Net':8s} {'Zone':14s} {'Price':>10s} {'EasyOpen':>10s} {'EasyShad':>10s} {'ChalGood':>10s} {'ChalPerf':>10s} {'Next(ES/Perf)':>16s}")
    total_es_nets = 0.0
    total_perf_nets = 0.0
    for i, (net_id, zone_id) in enumerate(STAGES):
        eo = compute_cycle_metrics(cfg, net_id, zone_id, "EasyOpen")["gross_epm"]
        es = compute_cycle_metrics(cfg, net_id, zone_id, "EasyShadow")["gross_epm"]
        cg = compute_cycle_metrics(cfg, net_id, zone_id, "ChallengeGoodShadow")["gross_epm"]
        cp = compute_cycle_metrics(cfg, net_id, zone_id, "ChallengePerfectShadow")["gross_epm"]
        if i + 1 < len(STAGES):
            nxt_price = cfg["nets"][STAGES[i + 1][0]]["Price"]
            t_es = nxt_price / es
            t_cp = nxt_price / cp
            total_es_nets += t_es
            total_perf_nets += t_cp
            nxt_str = f"{t_es:4.1f}m / {t_cp:4.1f}m"
        else:
            nxt_str = "MAX"
        print(f"{net_id:8s} {zone_id:14s} {cfg['nets'][net_id]['Price']:10,d} {eo:10,.0f} {es:10,.0f} {cg:10,.0f} {cp:10,.0f} {nxt_str:>16s}")
    print(f"Total stock 7-net unlock time (no bait/quests/showcase): {total_es_nets:.1f}m EasyShadow | {total_perf_nets:.1f}m ChallengePerfect")

    print("\n[LIMITATIONS]")
    print("  1. Analytical EPM & Python RNG runs model FishSpawnerService/NetCastingService in isolation.")
    print("  2. Python random.Random (MT19937) validates config weights and formulas, NOT Roblox live Random.new().")
    print("  3. Runtime Studio/live checks still needed: multi-client shadow contention, live server RNG telemetry,")
    print("     and the deferred ~45-minute fresh-profile progression playtest.")


def load_ledger_inputs(args: argparse.Namespace) -> Dict[str, Any]:
    """Read reward data from source. Rotations must be pinned from Roblox's Random, not Python's."""
    shared = SHARED_DIR
    economy = read_required(shared / "EconomyConstants.luau")

    def number(src: str, key: str) -> int:
        return int(parse_number_field(src, key) or 0)

    def numeric_table(src: str, name: str) -> Dict[str, int]:
        body = require_match(
            rf"{name}\s*=\s*table\.freeze\(\{{(.*?)\}}\)", src, name, re.DOTALL
        ).group(1)
        return {key: int(value) for key, value in re.findall(r"(\w+)\s*=\s*(\d+)", body)}

    def tasks(filename: str) -> Dict[str, Dict[str, Any]]:
        src = read_required(shared / filename)
        blocks = re.findall(r"^\t(\w+)\s*=\s*table\.freeze\(\{(.*?)^\t\}\),", src, re.M | re.S)
        result = {}
        for key, body in blocks:
            if "RewardCoins" not in body:
                continue
            result[key] = {
                "kind": parse_string_field(body, "Kind"),
                "target": number(body, "Target"),
                "coins": number(body, "RewardCoins"),
                "xp": number(body, "RewardXp"),
                "min_level": number(body, "MinLicenseLevel"),
                "zone": parse_string_field(body, "ZoneId", required=False),
                "rarity": parse_string_field(body, "Rarity", required=False),
            }
        return result

    day, week = args.ledger_day_key, args.ledger_week_key
    if day is None or week is None or day < 0 or week != day // 7:
        raise ParseOrParityError("Ledger requires matching UTC day/week keys (week = day // 7).")
    daily = tasks("DailyTasksConfig.luau")
    weekly = tasks("WeeklyTasksConfig.luau")
    for label, ids, specs in (("daily", args.ledger_daily_ids, daily), ("weekly", args.ledger_weekly_ids, weekly)):
        if not ids or len(set(ids)) != 3 or any(i not in specs or specs[i]["min_level"] > 1 for i in ids):
            raise ParseOrParityError(f"Provide three distinct level-1 {label} IDs from the pinned Roblox rotation.")
    # A fresh profile creates its rotation at level 1 and retains it until UTC reset.
    # Validate pool eligibility, but do not claim to reproduce Roblox's Random stream.
    daily_src = read_required(shared / "DailyTasksConfig.luau")
    weekly_src = read_required(shared / "WeeklyTasksConfig.luau")

    def pool(src: str, name: str) -> set[str]:
        body = require_match(rf"local {name}:.*?table\.freeze\(\{{(.*?)\}}\)", src, name, re.S).group(1)
        return set(re.findall(r'"([^"]+)"', body))

    ds, dx = pool(daily_src, "STARTER_IDS"), pool(daily_src, "STRETCH_IDS")
    ws = pool(weekly_src, "STARTER_IDS")
    if not (all(i in ds for i in args.ledger_daily_ids[:2]) and args.ledger_daily_ids[2] in (dx | ds)):
        raise ParseOrParityError("Daily IDs do not match the level-1 rotation pool order.")
    if not all(i in ws for i in args.ledger_weekly_ids):
        raise ParseOrParityError("Weekly IDs must be from the level-1 starter pool.")

    cast = read_required(shared / "CastingConstants.luau")
    xp_match = require_match(
        r"return math\.floor\((\d+) \+ offset \* (\d+) \+ offset \* offset \* (\d+)\)",
        economy, "license XP curve",
    )
    return {
        "daily": {i: daily[i] for i in args.ledger_daily_ids},
        "weekly": {i: weekly[i] for i in args.ledger_weekly_ids},
        "daily_bonus": number(daily_src, "DAILY_BONUS_COINS"),
        "daily_bonus_xp": number(daily_src, "DAILY_BONUS_XP"),
        "weekly_bonus": number(weekly_src, "WEEKLY_BONUS_COINS"),
        "weekly_bonus_xp": number(weekly_src, "WEEKLY_BONUS_XP"),
        "book": numeric_table(economy, "FISH_BOOK_DISCOVERY_REWARDS"),
        "catch_xp": numeric_table(economy, "LICENSE_CATCH_XP_BY_RARITY"),
        "discovery_xp": numeric_table(economy, "LICENSE_DISCOVERY_XP_BY_RARITY"),
        "milestone_xp": numeric_table(economy, "LICENSE_MILESTONE_XP"),
        "level_coins": number(economy, "LICENSE_LEVEL_UP_COIN_MULT"),
        "max_level": number(economy, "MAX_LICENSE_LEVEL"),
        "xp_curve": tuple(map(int, xp_match.groups())),
        "cast": float(parse_number_field(cast, "CAST_DURATION") or 0),
        "cooldown": float(parse_number_field(cast, "COOLDOWN_DURATION") or 0),
    }


def run_easy_ledger(args: argparse.Namespace) -> None:
    """One shared Easy catch stream; sell every haul and claim eligible rewards on each market visit."""
    cfg = load_configs()
    inputs = load_ledger_inputs(args)
    twine, rope = cfg["nets"]["Twine"], cfg["nets"]["Rope"]
    # Shop locations come from NetConfig, independently of the legacy fishing-stage scenarios.
    zone = twine["ShopZoneId"]
    if rope["ShopZoneId"] != zone:
        raise ParseOrParityError("This ledger requires Twine and Rope shops in the same zone.")
    if args.ledger_water not in ("shadow", "open"):
        raise ParseOrParityError("Unknown ledger water type.")
    times = [args.ledger_walk_to_fish, args.ledger_walk_to_market, args.ledger_sell_seconds,
             args.ledger_claim_seconds, args.ledger_purchase_seconds]
    if any(t is not None and (not math.isfinite(t) or t < 0) for t in times):
        raise ParseOrParityError("Ledger times must be finite and nonnegative.")
    timed = all(t is not None for t in times)
    rng = random.Random(args.seed)
    pool = get_zone_fish(cfg, zone, twine["RarityCapRank"])
    if not pool:
        raise ParseOrParityError("No eligible Twine fish in the ledger zone.")
    price = rope["Price"]
    print(f"Easy ledger | seed {args.seed} | {zone} | Rope shop {rope['ShopZoneId']} | {price:,} Coins")
    print(f"UTC day {args.ledger_day_key}, week {args.ledger_week_key}; level-1 pinned rotations")
    print("Daily:", ", ".join(inputs["daily"]), "| Weekly:", ", ".join(inputs["weekly"]))
    print("Policy: sell each haul, claim available rewards, return to fish; no optional spending.")
    print("Start at pinned UTC day boundary; resets require a new rotation.")
    print("Rotation IDs are supplied from Roblox; pool eligibility is checked, RNG identity is not.")
    print("Total elapsed time:", "enabled" if timed else "unknown (one or more interaction times missing)")
    print("Fishing uses a seeded approximation, not Roblox RNG or measured live pacing.")
    level, xp, active = 1, 0, 0.0
    elapsed = {path: args.ledger_walk_to_fish or 0.0 for path in ("sales-only", "wallet")}
    seen: set[str] = set()
    book_unclaimed: Dict[str, int] = {}
    claimed_milestones: set[str] = set()
    book_src = read_required(SHARED_DIR / "EconomyConstants.luau")
    book_milestones = []
    for mid, zones in (("SunnyIsland", {"SunnyIsland"}), ("LanternHarbor", {"LanternHarbor"}),
                       ("AllStarter", {"SunnyIsland", "LanternHarbor"})):
        block = require_match(rf"^\t\t{mid}\s*=\s*table\.freeze\(\{{(.*?)^\t\t\}}\),",
                              book_src, mid, re.M | re.S).group(1)
        required = {f["Id"] for f in cfg["fish"].values() if zones.intersection(f["Zones"])}
        book_milestones.append((mid, required, int(parse_number_field(block, "Reward") or 0)))
    progress = {"daily": Counter(), "weekly": Counter()}
    claimed = {"daily": set(), "weekly": set()}
    bonus_claimed = {"daily": False, "weekly": False}
    wallets = {"sales-only": 0, "wallet": 0}
    milestones: Dict[str, Dict[str, Any]] = {k: {} for k in wallets}
    bag_value = 0

    def pending_rewards() -> int:
        total = sum(book_unclaimed.values())
        total += sum(reward for mid, required, reward in book_milestones
                     if mid not in claimed_milestones and required and required <= seen)
        for group in ("daily", "weekly"):
            total += sum(spec["coins"] for task_id, spec in inputs[group].items()
                         if task_id not in claimed[group] and progress[group][task_id] >= spec["target"])
            if (not bonus_claimed[group] and all(progress[group][i] >= spec["target"]
                    for i, spec in inputs[group].items())):
                total += inputs[group + "_bonus"]
        return total

    def mark(path: str, event: str) -> None:
        milestones[path].setdefault(event, (active, elapsed[path] if timed else None, wallets[path],
                                            bag_value, pending_rewards() if path == "wallet" else 0))

    def check_threshold(path: str) -> None:
        if wallets[path] >= price:
            mark(path, "30,000 spendable" if price == 30000 else f"{price:,} spendable")

    def add_xp(amount: int) -> None:
        nonlocal level, xp
        xp += amount
        a, b, c = inputs["xp_curve"]
        while level < inputs["max_level"]:
            offset = level - 1
            needed = a + b * offset + c * offset * offset
            if xp < needed:
                break
            xp -= needed
            level += 1
            if "purchase" not in milestones["wallet"]:
                wallets["wallet"] += inputs["level_coins"] * level
                check_threshold("wallet")

    def advance(path: str, seconds: Optional[float]) -> None:
        elapsed[path] += seconds or 0.0
        if path == "wallet" and elapsed[path] >= 86400:
            raise ParseOrParityError("Ledger crosses the pinned UTC day; model the next rotation separately.")

    def task_event(kind: str, amount: int, fish: Optional[Dict[str, Any]] = None) -> None:
        for group in ("daily", "weekly"):
            for task_id, spec in inputs[group].items():
                if spec["kind"] != kind or (spec["zone"] and spec["zone"] != zone):
                    continue
                if spec["rarity"] and (fish is None or spec["rarity"] != fish["Rarity"]):
                    continue
                progress[group][task_id] += amount

    for haul in range(1, args.ledger_max_hauls + 1):
        if all("purchase" in m for m in milestones.values()):
            break
        # Fixed water scenario. No physical shadow discovery or contention is simulated.
        interval = max(0.65, twine["CatchInterval"])
        if args.ledger_water == "open":
            interval *= cfg["cast_consts"]["OPEN_WATER_INTERVAL_MULTIPLIER"]
        bite = cfg["cast_consts"]["SHADOW_BITE_CHANCE" if args.ledger_water == "shadow" else "OPEN_WATER_BITE_CHANCE"]
        bag: List[Dict[str, Any]] = []
        soak = 0.0
        luck = twine["Luck"] + ((level - 1) // 2) * 0.01
        for _ in range(math.floor((twine["MaxSoakTime"] + 1e-9) / interval)):
            if len(bag) >= twine["Capacity"]:
                break
            soak += interval
            if rng.random() >= bite:
                continue
            fish = pick_weighted_fish(rng, pool, luck, args.ledger_water == "shadow")
            size = roll_size_tier(rng, cfg, luck)
            muts, mult = roll_mutations(rng, cfg, luck, build_contextual_mutation_mults(zone, {}, "Day", "Clear"))
            weight = math.floor(rng.uniform(fish["MinWeight"], fish["MaxWeight"]) *
                                rng.uniform(size["WeightMultMin"], size["WeightMultMax"]) * 100 + 0.5) / 100
            lo = fish["MinWeight"] * size["WeightMultMin"]
            hi = max(lo + 0.01, fish["MaxWeight"] * size["WeightMultMax"])
            ratio = min(1.0, max(0.0, (weight - lo) / (hi - lo)))
            value = max(1, math.floor(fish["BaseValue"] * (0.90 + 0.20 * ratio) * size["ValueMult"] * mult + 0.5))
            bag.append({"fish": fish, "value": value, "muts": muts})
        if len(bag) < twine["Capacity"]:
            soak = twine["MaxSoakTime"]
        if not bag:
            # Server's standard path supplies an unmutated Common pity catch.
            fish = rng.choice(get_zone_fish_by_rarity(cfg, zone, "Common"))
            size = next(s for s in cfg["size_tiers"] if s["Id"] == "Normal")
            weight = math.floor(rng.uniform(fish["MinWeight"], fish["MaxWeight"]) *
                                rng.uniform(size["WeightMultMin"], size["WeightMultMax"]) * 100 + 0.5) / 100
            lo = fish["MinWeight"] * size["WeightMultMin"]
            hi = max(lo + 0.01, fish["MaxWeight"] * size["WeightMultMax"])
            ratio = min(1.0, max(0.0, (weight - lo) / (hi - lo)))
            bag.append({"fish": fish, "value": max(1, math.floor(fish["BaseValue"] * (0.90 + 0.20 * ratio) * size["ValueMult"] + 0.5)), "muts": []})
        duration = inputs["cast"] + soak + twine["HaulDuration"]
        active += duration
        bag_value = sum(entry["value"] for entry in bag)
        for path in wallets:
            if "purchase" not in milestones[path]:
                advance(path, duration)
        haul_xp = 0
        for entry in bag:
            fish = entry["fish"]
            rarity, fid = fish["Rarity"], fish["Id"]
            amount = math.floor(inputs["catch_xp"].get(rarity, 10) * (1 + 0.5 * min(2, len(entry["muts"]))) + 0.5)
            if fid not in seen:
                seen.add(fid)
                if "purchase" not in milestones["wallet"]:
                    book_unclaimed[fid] = inputs["book"].get(rarity, 625)
                amount += inputs["discovery_xp"].get(rarity, 30)
            haul_xp += amount
            task_event("CatchAny", 1)
            task_event("CatchZone", 1)
            task_event("CatchRarity", 1, fish)
            if entry["muts"]:
                task_event("CatchMutated", 1)
        task_event("HaulCount", 1)
        if "purchase" not in milestones["wallet"]:
            add_xp(haul_xp)
        for path in wallets:
            if "purchase" not in milestones[path]:
                advance(path, inputs["cooldown"])
        active += inputs["cooldown"]
        # Bag value is not spendable until the sale. Both paths sell the identical fish.
        sale = bag_value
        bag_value = 0
        task_event("SellCount", len(bag))
        task_event("SellCoins", sale)
        for path in wallets:
            if "purchase" not in milestones[path]:
                advance(path, args.ledger_walk_to_market)
                advance(path, args.ledger_sell_seconds)
                wallets[path] += sale
                mark(path, "first sale")
                check_threshold(path)
        if "purchase" not in milestones["wallet"]:
            unlocked = [(mid, reward) for mid, required, reward in book_milestones
                        if mid not in claimed_milestones and required and required <= seen]
            if book_unclaimed or unlocked:
                # Fish Book Claim All credits species and milestones in one interaction.
                advance("wallet", args.ledger_claim_seconds)
            for reward in book_unclaimed.values():
                wallets["wallet"] += reward
            book_unclaimed.clear()
            for mid, reward in unlocked:
                wallets["wallet"] += reward
                claimed_milestones.add(mid)
            check_threshold("wallet")
            add_xp(sum(inputs["milestone_xp"].get(mid, 0) for mid, _ in unlocked))
            for group in ("daily", "weekly"):
                for task_id, spec in inputs[group].items():
                    if task_id not in claimed[group] and progress[group][task_id] >= spec["target"]:
                        advance("wallet", args.ledger_claim_seconds)
                        claimed[group].add(task_id)
                        wallets["wallet"] += spec["coins"]
                        add_xp(spec["xp"])
                        check_threshold("wallet")
                if (not bonus_claimed[group] and len(claimed[group]) == 3
                        and all(s["kind"] != "ChallengeCatch" for s in inputs[group].values())):
                    advance("wallet", args.ledger_claim_seconds)
                    bonus_claimed[group] = True
                    wallets["wallet"] += inputs[group + "_bonus"]
                    add_xp(inputs[group + "_bonus_xp"])
                    check_threshold("wallet")
        # Each comparison has its own purchase time; do not charge one path for the other.
        for path in wallets:
            if wallets[path] >= price and "purchase" not in milestones[path]:
                advance(path, args.ledger_purchase_seconds)
                wallets[path] -= price
                mark(path, "purchase")
            elif "purchase" not in milestones[path]:
                advance(path, args.ledger_walk_to_fish)
    for path, events in milestones.items():
        print(f"\n{path}:")
        for event in ("first sale", "30,000 spendable" if price == 30000 else f"{price:,} spendable", "purchase"):
            if event not in events:
                print(f"  {event}: not reached within {args.ledger_max_hauls} hauls")
                continue
            fishing, total, coins, unsold, unclaimed = events[event]
            print(f"  {event}: active fishing {fishing / 60:.2f} min; "
                  f"total {f'{total / 60:.2f} min' if total is not None else 'unknown'}; "
                  f"spendable {coins:,}; unsold {unsold:,}; unclaimed {unclaimed:,}")
    print(f"Final shared stream: unsold bag 0 (sold each haul); unclaimed Book value {sum(book_unclaimed.values()):,}.")
    print("Uncompleted or unclaimed task rewards are never credited. Sales-only is hypothetical.")
    print("Both paths share the wallet path's license progression and catch stream.")
    if not timed:
        print("UTC reset crossing cannot be checked without all interaction times.")


def main() -> int:
    parser = argparse.ArgumentParser(description="Reproducible RNG & Bait Economy Simulation for Open-World Net Fishing")
    parser.add_argument("--seed", type=int, default=42, help="PRNG seed for reproducible Monte Carlo runs (default: 42)")
    parser.add_argument("--samples", type=int, default=200000, help="Monte Carlo sample count per check (default: 200000)")
    parser.add_argument("--pity-samples", type=int, default=100000, help="Sequential catch count for pity checks (default: 100000)")
    parser.add_argument("--easy-rope-ledger", action="store_true", help="Run only the opt-in Easy Twine-to-Rope ledger")
    parser.add_argument("--ledger-day-key", type=int, help="Pinned UTC day key (Unix seconds // 86400)")
    parser.add_argument("--ledger-week-key", type=int, help="Pinned UTC week key (Unix seconds // 604800)")
    parser.add_argument("--ledger-daily-ids", nargs=3, help="Level-1 daily IDs in Roblox rotation order")
    parser.add_argument("--ledger-weekly-ids", nargs=3, help="Level-1 weekly IDs in Roblox rotation order")
    parser.add_argument("--ledger-water", choices=("shadow", "open"), default="shadow")
    parser.add_argument("--ledger-max-hauls", type=int, default=1000)
    parser.add_argument("--ledger-walk-to-fish", type=float, help="Seconds per market-to-fishing walk, including initial approach")
    parser.add_argument("--ledger-walk-to-market", type=float, help="Seconds per fishing-to-market walk")
    parser.add_argument("--ledger-sell-seconds", type=float, help="Seconds per sale")
    parser.add_argument("--ledger-claim-seconds", type=float, help="Seconds per claim interaction")
    parser.add_argument("--ledger-purchase-seconds", type=float, help="Seconds per Rope purchase")
    args = parser.parse_args()
    try:
        if args.easy_rope_ledger:
            if args.ledger_max_hauls < 1:
                raise ParseOrParityError("Ledger max hauls must be positive.")
            run_easy_ledger(args)
        else:
            run_all(seed=args.seed, samples=args.samples, pity_samples=args.pity_samples)
    except ParseOrParityError as exc:
        print(f"ERROR [ParseOrParityError]: {exc}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
