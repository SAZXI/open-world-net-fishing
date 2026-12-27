---
title: All Mechanics Reference
status: active
area: systems
updated: 2026-12-27
---

# Fishnett — All Mechanics Reference (Live `src/` Audit)

> See [[Current Build and Next Steps]] for the distinction between code, saved Studio content, and runtime verification. The Plot 01 catch crate and Rare art are not evidence that the pilot or Rare models have been tested in gameplay.

Complete master technical reference of every implemented mechanic in **Fishnett**, audited directly from the live Luau source tree (`src/ReplicatedStorage/Shared/`, `src/ServerScriptService/`, and `src/StarterPlayer/StarterPlayerScripts/`).

> [!NOTE] Related System & Architecture Docs
> Cross-linked with [[Concept_Summary]], [[Net Casting System]], [[Fish Spawner System]], [[Fish_Roster]], [[Rarity_Tiers]], [[Net Progression and Shop]], [[Upgrades]], [[Economy and Showcase System]], [[Fishing License]], [[Fish Book]], [[Daily Tasks]], [[Island NPC Quests]], [[Story System]], [[Cosmetic Shop]], [[Monetization]], [[Boats and Travel]], [[Tides, Day-Night, and Weather]], [[World Events]], [[Island Blockout and Map Spec]], [[RemoteEvent Contracts]], and [[DataStore Persistence]].

---

## 1. Core Net Casting, Modes & Pity

**Primary Source Files:**
- `src/ReplicatedStorage/Shared/CastingConstants.luau`
- `src/ServerScriptService/NetCasting/NetCastingService.luau`
- `src/StarterPlayer/StarterPlayerScripts/NetCasting/NetAimPreview.luau`
- `src/StarterPlayer/StarterPlayerScripts/NetCasting/NetInputController.luau`
- `src/StarterPlayer/StarterPlayerScripts/NetCasting/NetHudController.luau`

### 1.1 Cast Lifecycle State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Casting : RequestCast validated
    Casting --> Soaking : CAST_DURATION 0.5s
    Soaking --> Hauling : MaxSoakTime or pendingCatches >= effectiveCapacity
    Hauling --> Cooldown : HaulDuration scaled
    Cooldown --> Idle : COOLDOWN_DURATION 0.6s
    Casting --> Idle : Cancel / ValidationFailed / TetherBroken
    Soaking --> Idle : Cancel / ValidationFailed / TetherBroken
    Hauling --> Idle : Cancel / BoatDespawned / FastTravel
```

### 1.2 Core Casting Constants & Validation Rules
| Constant / Rule | Exact Live Value | Source |
| :--- | :--- | :--- |
| `CAST_DURATION` | `0.5s` | `CastingConstants.luau` |
| `COOLDOWN_DURATION` | `0.6s` | `CastingConstants.luau` |
| `DEBOUNCE_SECONDS` | `0.3s` | `CastingConstants.luau` |
| `MONITOR_STEP_SECONDS` | `0.1s` | `CastingConstants.luau` |
| `TETHER_MULTIPLIER` | `1.5×` effective reach (`TETHER_BROKEN` cancel if exceeded) | `CastingConstants.luau` |
| `MAX_BOAT_SPEED` | `6 studs/s` (`BOAT_MOVING_TOO_FAST` rejection above limit) | `CastingConstants.luau` |
| `MIN_CAST_DISTANCE` | `3` studs | `CastingConstants.luau` |
| `REACH_LATENCY_TOLERANCE` | `+3` studs server grace on requested/suggested targets | `CastingConstants.luau` |
| `AIM_SHADOW_SNAP_RADIUS` | `6` studs cursor soft-snap radius | `CastingConstants.luau` |
| `SHADOW_BITE_CHANCE` | `0.85` (`85%` per catch tick on shadow; `95%` on Trophy) | `CastingConstants.luau` / `FishConfig.luau` |
| `OPEN_WATER_BITE_CHANCE` | `0.65` (`65%` per catch tick in open water) | `CastingConstants.luau` |
| `OPEN_WATER_INTERVAL_MULTIPLIER` | `1.25×` catch interval (reduced to `1.0×` by `MagnetNet` or `StormNet` in Squall/StormSurge) | `CastingConstants.luau` / `NetCastingService.luau` |
| Global Catch Interval Floor | `0.65s` minimum `scaledBaseInterval` | `NetCastingService.luau` |
| Net Soak Capture Radius | `netData.RingDiameter * 0.5 + 1.5` studs | `NetCastingService.luau` |
| Error Codes | `NO_WATER_IN_RANGE`, `BOAT_MOVING_TOO_FAST`, `BUSY`, `INVALID_NET`, `INVENTORY_FULL`, `TETHER_BROKEN` | `CastingConstants.luau` |

### 1.3 Aim Preview, Shadow Soft-Snap & Open-Water Fallback
1. **Explicit Aim (`requestedTargetPos`):** Horizontal offset from player/seat origin is clamped to `[3, effectiveReach]` studs. Server checks `FishSpawnerService.FindNearestShadow` within `AIM_SHADOW_SNAP_RADIUS = 6` studs (`effectiveReach + 3` latency tolerance, prioritizing `suggestedShadowId`). If no shadow matches, raycasts downward to `"Water"`-tagged tiles (`topY = 0`) and resolves `zoneId` via `ZoneMapConfig.GetZoneAtPosition(hitPos.X, hitPos.Z)`.
2. **Auto-Aim (`requestedTargetPos == nil`):** Calls `FindBestAutoAimShadow` prioritizing catchable (`rarityRank <= effectiveCapRank`) → Trophy → highest `rarityRank` → lowest score `dist - dot * 4 - (2 if suggested) - (3 if hotspot)`.
3. **Open-Water Fallback Grid:** If no shadow is in range, probes `OPEN_WATER_RATIOS = { 0.65, 0.50, 0.85, 0.35, 1.00 }` across `OPEN_WATER_ANGLES_DEG = { 0, 15, -15, 30, -30, 45, -45, 60, -60, 90, -90, 135, -135, 180 }` until valid water is found.

### 1.4 Auto Mode (`Easy`) vs. Challenge Mode (`Challenge`)
- **Auto Mode (`Easy`):** Zero timing mini-game; `SetAutoCast` chains continuous casts automatically while idle.
- **Challenge Mode (`Challenge`):** Opens a `1.4s` (`CHALLENGE_TIMING_DURATION`) server-validated timing bar during `Casting`/`Soaking` with randomized `targetCenter ∈ [0.48, 0.78]` and `+0.12s` (`CHALLENGE_LATENCY_GRACE`) latency grace:
  - Base half-widths: `Perfect = ±0.08`, `Good = ±0.19`.
  - Effective half-widths: `min(0.14, 0.08 * windowScale * eventWindowScale)` and `min(0.30, 0.19 * windowScale * eventWindowScale)` where `StormSurge` grants `eventWindowScale = 1.20`.
  - **Resisting Predator Fish (`IsResisting = true`):** Tightens timing window by `CHALLENGE_RESISTING_WINDOW_SCALE = 0.80×`; landing `Good` or `Perfect` adds **`+1` bonus catch roll** (`CHALLENGE_RESISTING_BONUS_ROLLS`) and **`+0.25x` bonus luck** (`CHALLENGE_RESISTING_BONUS_LUCK`).

| Challenge Grade | Catch Interval Mult | Haul Duration Mult | Bonus Luck | Bonus Catch Rolls | Extra Mutation Modifiers (`FishSpawnerService`) |
| :--- | :---: | :---: | :---: | :---: | :--- |
| **`Perfect`** | `0.75×` | `0.90×` | `+0.30x` | `+2` (`+3` if Resisting) | `+8%` additive first-mutation base (`+0.08`) & `+3%` additive dual-mutation chance (`+0.03`) |
| **`Good`** | `0.86×` | `0.94×` | `+0.15x` | `+1` (`+2` if Resisting) | Standard mutation roll |
| **`Miss`** | `1.00×` | `1.00×` | `+0.00x` | `0` | Standard mutation roll |

- **Complete Resisting Predator Species List (12 Species in `FishConfig.luau`):**
  - *Fine (2):* `Pike`, `Barracuda`
  - *Rare (1):* `Swordfish`
  - *Double Rare (3):* `Marlin`, `Hammerhead`, `PearlShark`
  - *Super Rare (6):* `GreatWhite`, `WhaleShark`, `TigerShark`, `MakoShark`, `ThresherShark`, `Sawfish`

### 1.5 Fair-Odds Pity Timer (`M5`)
Persisted per player in `profile.pity = { rarityDryStreak, mutationDryStreak }` (capped at `PITY_MAX_STORED_STREAK = 999`):
- **Target-Rarity Pity:** Evaluates whenever the cast's zone + equipped net cap has a target rarity rank `> 1` (`targetRank = GetZoneTargetRarityRank(zoneId, effectiveCapRank)`):
  - **Soft Ramp (`rarityDryStreak > 12`):** Each dry catch past `12` adds `+0.06x` effective luck (capped at `+1.20x` at streak `32`) and `+8%` multiplicative weight (`1 + extra * 0.08`) to species at `>= targetRank`.
  - **Hard Floor (`rarityDryStreak >= 35`):** Filters candidates exclusively to the highest available rarity `<= targetRank` — guaranteeing a target-tier catch on or before catch 35.
  - **Reset:** Resets `rarityDryStreak = 0` upon catching any species with `caughtRank >= targetRank`.
- **Mutation Pity:**
  - **Soft Ramp (`mutationDryStreak > 8`):** Adds `+3.5%` (`+0.035`) per dry catch to `firstChance`, clamped to `<= 0.95`.
  - **Hard Floor (`mutationDryStreak >= 20`):** Sets `firstChance = 1.00` (100% guaranteed mutation).
  - **Reset:** Resets `mutationDryStreak = 0` upon catching any fish with `#mutations > 0`.

---

## 2. Fish Roster, Sizes, Mutations, Odds & Spawner

**Primary Source Files:**
- `src/ReplicatedStorage/Shared/FishConfig.luau`
- `src/ServerScriptService/NetCasting/FishSpawnerService.luau`
- `src/StarterPlayer/StarterPlayerScripts/NetCasting/FishShadowVisualController.luau`

### 2.1 Complete 65-Species Roster Across 7 Active Rarity Tiers

| Rarity Tier (Rank) | Count | Tier Baseline | `RARITY_ODDS_DENOM` | Base Value Range |
| :--- | :---: | :---: | :---: | :--- |
| **Common** (`1`) | 10 | `500` | `2` | `400 – 600` (mean `500`) |
| **Uncommon** (`2`) | 10 | `1,250` | `5` | `1,100 – 1,400` (mean `1,245`) |
| **Unusual** (`3`) | 9 | `3,000` | `15` | `2,700 – 3,300` (mean `3,000`) |
| **Fine** (`4`) | 9 | `7,500` | `40` | `6,750 – 8,250` (mean `7,556`) |
| **Rare** (`5`) | 9 | `20,000` | `120` | `18,500 – 21,250` (mean `20,000`) |
| **DoubleRare** (`6`) | 9 | `50,000` | `400` | `46,000 – 54,000` (mean `50,000`) |
| **SuperRare** (`7`) | 9 | `120,000` | `1,500` | `110,000 – 127,500` (mean `120,000`) |

#### Common (10 Species — Rank 1)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `Minnow` | Minnow | SunnyIsland | `400` | `0.2–0.6` | `24` | `S` | — |
| `Sardine` | Sardine | SunnyIsland | `450` | `0.3–0.8` | `22` | `S` | — |
| `Goby` | Goby | SunnyIsland | `450` | `0.3–0.9` | `20` | `S` | — |
| `Sunfish` | Sunfish | SunnyIsland | `500` | `0.5–1.4` | `18` | `S` | — |
| `Perch` | Perch | SunnyIsland | `550` | `0.7–2.0` | `16` | `M` | — |
| `Bluegill` | Bluegill | SunnyIsland, LanternHarbor | `500` | `0.4–1.3` | `18` | `S` | — |
| `Carp` | Carp | SunnyIsland, LanternHarbor | `600` | `1.2–3.2` | `14` | `M` | — |
| `Anchovy` | Anchovy | LanternHarbor | `450` | `0.2–0.6` | `24` | `S` | — |
| `Smelt` | Smelt | LanternHarbor | `500` | `0.3–0.9` | `22` | `S` | — |
| `Herring` | Herring | LanternHarbor | `600` | `0.6–1.8` | `18` | `M` | — |

#### Uncommon (10 Species — Rank 2)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `Mullet` | Mullet | SunnyIsland, LanternHarbor | `1,100` | `1.0–2.6` | `9` | `M` | — |
| `Butterfish` | Butterfish | SunnyIsland, LanternHarbor | `1,150` | `0.8–2.2` | `9` | `M` | — |
| `Bass` | Bass | SunnyIsland | `1,200` | `1.4–3.8` | `8` | `M` | — |
| `Trout` | Trout | SunnyIsland | `1,250` | `1.3–3.5` | `8` | `M` | — |
| `Catfish` | Catfish | SunnyIsland | `1,350` | `2.2–5.6` | `6` | `L` | — |
| `SunCarp` | Sun Carp | SunnyIsland | `1,400` | `1.8–4.6` | `6` | `L` | — |
| `Mackerel` | Mackerel | LanternHarbor | `1,200` | `1.4–3.8` | `8` | `M` | — |
| `Garfish` | Garfish | LanternHarbor | `1,250` | `1.2–3.4` | `8` | `M` | — |
| `Snapper` | Snapper | LanternHarbor | `1,300` | `2.0–5.0` | `7` | `L` | — |
| `LanternFish` | Lantern Fish | LanternHarbor | `1,300` | `1.5–4.0` | `6` | `M` | — |

#### Unusual (9 Species — Rank 3)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `Tilapia` | Tilapia | Driftshore | `2,700` | `0.9–2.6` | `15` | `M` | — |
| `Crappie` | Crappie | Driftshore | `2,850` | `0.7–2.1` | `15` | `S` | — |
| `Whitefish` | Whitefish | Driftshore | `3,000` | `1.4–3.8` | `14` | `M` | — |
| `Grayling` | Grayling | Driftshore | `3,150` | `1.2–3.4` | `13` | `M` | — |
| `Pickerel` | Pickerel | Driftshore | `3,300` | `1.8–4.8` | `12` | `M` | — |
| `Shad` | Shad | Driftshore | `2,750` | `1.8–4.5` | `16` | `M` | — |
| `Flounder` | Flounder | Driftshore | `2,900` | `2.0–5.2` | `15` | `M` | — |
| `Cod` | Cod | Driftshore | `3,100` | `3.2–7.8` | `14` | `L` | — |
| `Sole` | Sole | Driftshore | `3,250` | `2.4–6.0` | `13` | `M` | — |

#### Fine (9 Species — Rank 4)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `Pike` | Pike | Driftshore | `7,500` | `3.5–9.5` | `7` | `L` | **Yes** |
| `Salmon` | Salmon | Driftshore, Bluewide | `7,250` | `3.0–8.5` | `8` | `L` | — |
| `Walleye` | Walleye | Driftshore | `7,000` | `2.2–6.0` | `8` | `M` | — |
| `Clownfish` | Clownfish | Driftshore | `6,750` | `0.5–1.4` | `9` | `S` | — |
| `Angelfish` | Angelfish | Driftshore | `7,250` | `1.2–3.0` | `8` | `M` | — |
| `ReefRay` | Reef Ray | Driftshore, Bluewide | `7,750` | `4.5–11.0` | `7` | `L` | — |
| `KelpEel` | Kelp Eel | Driftshore, Bluewide | `7,750` | `2.5–6.8` | `7` | `M` | — |
| `Pufferfish` | Pufferfish | Driftshore, Bluewide | `8,000` | `1.0–2.8` | `7` | `S` | — |
| `Barracuda` | Barracuda | Driftshore, Bluewide | `8,250` | `5.0–12.5` | `6` | `L` | **Yes** |

#### Rare (9 Species — Rank 5)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `Tuna` | Tuna | Bluewide | `18,500` | `18.0–46.0` | `8` | `L` | — |
| `MahiMahi` | Mahi Mahi | Bluewide | `19,500` | `10.0–26.0` | `7` | `L` | — |
| `Swordfish` | Swordfish | Bluewide | `20,750` | `25.0–65.0` | `6` | `L` | **Yes** |
| `Sturgeon` | Sturgeon | Bluewide | `21,250` | `22.0–58.0` | `5` | `L` | — |
| `MoonCarp` | Moon Carp | Bluewide | `19,000` | `6.0–16.0` | `7` | `M` | — |
| `MorayEel` | Moray Eel | Bluewide, DeepReef | `19,750` | `8.0–22.0` | `7` | `L` | — |
| `Stingray` | Stingray | Bluewide, DeepReef | `20,000` | `14.0–36.0` | `6` | `L` | — |
| `Halibut` | Halibut | Bluewide, DeepReef | `20,500` | `20.0–52.0` | `6` | `L` | — |
| `ArcticChar` | Arctic Char | Bluewide | `20,750` | `5.5–14.5` | `6` | `M` | — |

#### Double Rare (9 Species — Rank 6)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `Marlin` | Marlin | DeepReef | `46,000` | `45.0–120.0` | `8` | `L` | **Yes** |
| `Sailfish` | Sailfish | DeepReef | `48,000` | `35.0–95.0` | `8` | `L` | — |
| `MantaRay` | Manta Ray | DeepReef | `50,000` | `80.0–210.0` | `7` | `L` | — |
| `Hammerhead` | Hammerhead | DeepReef, SunkenReach | `52,000` | `90.0–240.0` | `6` | `L` | **Yes** |
| `Oarfish` | Oarfish | DeepReef, SunkenReach | `54,000` | `65.0–180.0` | `5` | `L` | — |
| `StormEel` | Storm Eel | DeepReef | `47,000` | `24.0–65.0` | `7` | `L` | — |
| `PearlShark` | Pearl Shark | DeepReef | `49,000` | `55.0–145.0` | `7` | `L` | **Yes** |
| `GiantGrouper` | Giant Grouper | DeepReef, SunkenReach | `51,000` | `70.0–185.0` | `6` | `L` | — |
| `Anglerfish` | Anglerfish | DeepReef, SunkenReach | `53,000` | `18.0–48.0` | `5` | `M` | — |

#### Super Rare (9 Species — Rank 7)
| ID | Display Name | Zones | BaseValue | Weight (kg) | SpawnWt | Size | Resisting |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `BluefinTuna` | Bluefin Tuna | SunkenReach | `110,000` | `110.0–290.0` | `6` | `L` | — |
| `MolaMola` | Mola Mola | SunkenReach | `115,000` | `140.0–360.0` | `6` | `L` | — |
| `GreatWhite` | Great White | SunkenReach | `122,500` | `220.0–540.0` | `5` | `L` | **Yes** |
| `WhaleShark` | Whale Shark | SunkenReach | `125,000` | `320.0–780.0` | `4` | `L` | **Yes** |
| `Coelacanth` | Coelacanth | SunkenReach | `127,500` | `55.0–140.0` | `4` | `L` | — |
| `TigerShark` | Tiger Shark | SunkenReach | `115,000` | `180.0–440.0` | `5` | `L` | **Yes** |
| `MakoShark` | Mako Shark | SunkenReach | `117,500` | `150.0–370.0` | `5` | `L` | **Yes** |
| `ThresherShark` | Thresher Shark | DeepReef, SunkenReach | `122,500` | `130.0–320.0` | `5` | `L` | **Yes** |
| `Sawfish` | Sawfish | SunkenReach | `125,000` | `160.0–400.0` | `4` | `L` | **Yes** |

- **Legacy ID Migrations (`FishConfig.LegacyIdMigrations`):** `SunnyMinnow → Minnow`, `HarborSardine → Sardine`, `BreezeAnchovy → Anchovy`, `PebbleGoby → Goby`, `DriftwoodPerch → Perch`, `LanternBream → LanternFish`, `AmberFlounder → SunCarp`, `TidepoolSnapper → Snapper`, `CoralMackerel → Mackerel`.

### 2.2 Species Weighting & Value Formula
- **Rarity Weight Tilt (`pickWeightedFish`):** For species with `RarityRank > 1`:
  $$w = \text{SpawnWeight} \times \max(1.0, \text{effectiveLuck})^{(\text{RarityRank}-1) \times 0.45} \times \text{boost}$$
  where `boost = 1.35` on shadow catch and `0.75` on open-water catch. `PredatorChum` multiplies `IsResisting` species weights by `1.75×`.
- **Catch Value (`FishConfig.ComputeEstimatedValue`):**
  $$\text{withinTierMult} = 0.90 + 0.20 \cdot \text{clamp}\!\left(\frac{\text{weight} - \text{tierMin}}{\text{tierMax} - \text{tierMin}},\,0,\,1\right)$$
  $$\text{Value} = \max\!\big(1,\,\text{round}(\text{BaseValue} \times \text{withinTierMult} \times \text{sizeSpec.ValueMult} \times \text{mutationMultiplier})\big)$$

### 2.3 Five Size Tiers (`FishConfig.SizeTiers` & `rollSizeTier`)
Let $\Delta L = \max(0, \text{effectiveLuck} - 1.0)$. Total base weight = `1,000`.

| Size Tier | Base Weight (Base %) | Luck Weight Formula | Weight Mult | Value Mult | Visual Scale | `OddsDenom` |
| :--- | :---: | :--- | :---: | :---: | :---: | :---: |
| **`Small`** | `200` (`20.0%`) | $200 / (1 + 0.35\Delta L)$ *(0 on Trophy)* | `0.65–0.85×` | `0.85×` | `0.80×` | `5` |
| **`Normal`** | `640` (`64.0%`) | $640$ *(0 on Trophy)* | `0.85–1.15×` | `1.00×` | `1.00×` | `1` |
| **`Big`** | `120` (`12.0%`) | $120 \cdot (1 + 0.45\Delta L)$ | `1.15–1.55×` | `1.35×` | `1.22×` | `8.33` |
| **`Huge`** | `35` (`3.5%`) | $35 \cdot (1 + 0.85\Delta L)$ | `1.55–2.15×` | `2.00×` | `1.50×` | `28.57` |
| **`Colossal`** | `5` (`0.5%`) | $5 \cdot \min(5.0,\, 1 + 1.40\Delta L)$ | `2.15–3.00×` | `3.50×` | `1.85×` | `200` |

### 2.4 Ten Mutations & Dual-Mutation Rolls
Total base mutation weight = **`212`**. Stacked mutation weight multipliers cap at **`5.0×`**, and rare mutations (`Weight <= 16`) gain a restrained luck tilt factor: $\min(1.4,\, 1 + \Delta L \cdot (16 / \text{Weight}) \cdot 0.025)$ using soft-compressed effective luck (`compressEffectiveLuck`: linear `1:1` up to `2.5`, then `2.5 + excess / (1 + excess * 0.25)`).

| Mutation | Value Mult | Base Weight | Contextual World/Zone Weight Boosts (`buildContextualMutationMults`) |
| :--- | :---: | :---: | :--- |
| **`Moss`** | `1.50×` | `40` | Low Tide `1.10×`, DeepFrenzy `2.4×` (`×1.3` outer) |
| **`Bubble`** | `1.75×` | `34` | LightRain `1.50×`, Squall `1.50×`, NightDrift `2.8×` |
| **`Frost`** | `2.00×` | `26` | DeepReef `1.8×`, SunkenReach `2.4×`, NightDrift `3.0×` |
| **`Coral`** | `2.00×` | `26` | Driftshore `1.9×`, DeepReef `2.3×`, DeepFrenzy `2.6×` (`×1.4` outer) |
| **`Lantern`** | `2.25×` | `24` | Night `2.2×`, Dusk `1.6×`, GlowtideSurge `2.5×`, Galleon `1.35×` |
| **`Gold`** | `2.50×` | `22` | Misty `1.35×`, ShimmeringSchool `2.0×` |
| **`Storm`** | `3.00×` | `16` | Squall `3.20×`, LightRain `2.2×`, Bluewide `1.8×`, SunkenReach `2.0×`, StormSurge `3.8×` |
| **`Star`** | `3.50×` | `12` | Night `2.5×`, Dusk `1.5×`, GlowtideSurge `4.0×` (`×1.5` SunkenReach) |
| **`Shadow`** | `4.00×` | `10` | Night `2.0×`, SunkenReach `2.4×` |
| **`Rainbow`** | `10.00×` | `2` | GlowtideSurge `2.2×` (`×1.2` SunkenReach), ShimmeringSchool `1.35×` |

- **Single & Dual Roll Formulas (`rollMutations`):**
  - First mutation chance: `firstChance = clamp((0.14 * compressedLuck + (0.08 if Perfect else 0)) * chanceScale, 0, 0.45)` (then pity ramp up to `0.95`, or `1.00` at `mutationDryStreak >= 20`).
  - Dual mutation chance (only if first succeeds; second mutation cannot duplicate first):
    - `highLuckDual = clamp(0.02 + (compressedLuck - 1.25) * 0.03, 0.02, 0.06)` if `compressedLuck >= 1.25` else `0`
    - `perfectDual = 0.03` if `isPerfectChallenge` else `0`
    - `secondChance = clamp((highLuckDual + perfectDual) * chanceScale, 0, 0.10)`
    - Value multipliers multiply together (e.g., `Rainbow × Shadow = 40.0×`).

### 2.5 Exact 1-in-X Catch Odds (`ComputeCatchOdds` & `FormatOdds`)
$$\text{oddsDenom} = \max\!\Big(1,\,\text{round}\big(\text{RARITY\_ODDS\_DENOM}[\text{rarity}] \times \text{mutDenom} \times \text{SizeTiers}[\text{sizeTier}].\text{OddsDenom}\big)\Big)$$
where for 1 mutation ($w_1$) and optional 2nd mutation ($w_2$, with $W = 212$):
$$p = 0.14 \cdot \frac{w_1}{W} \cdot \left[0.04 \cdot \frac{w_2}{\max(1, W - w_1)}\right]_{\text{if dual}}, \qquad \text{mutDenom} = \frac{1}{\max(10^{-9},\, p)}$$
- **Formatting (`FormatOdds`):** `>= 1B` → `"1 in %.2fB"`, `>= 1M` → `"1 in %.2fM"`, `>= 10K` → `"1 in %.1fK"`, `< 10K` → comma-formatted `"1 in X,XXX"`.
- **Worked Examples:**
  1. *Normal unmutated Common Minnow:* $2 \times 1 \times 1 = 2$ → **`1 in 2`** (`1 C/s` showcase).
  2. *Huge Gold Rare Tuna:* $120 \times (1 / (0.14 \cdot 22/212)) \times 28.57 = 235{,}981$ → **`1 in 236.0K`** (`486 C/s` showcase).
  3. *Colossal Rainbow + Shadow Super Rare Coelacanth:* $5000 \times 382{,}357 \times 200 \approx 382{,}357{,}142{,}857$ → **`1 in 382.36B`** (`618,350 C/s` uncapped base showcase).

### 2.6 D2 Dynamic Hotspots & Roaming Trophy Shadows
- **Dynamic Fishing Hotspots (`FishConfig.HotspotSettings`):**
  - `MAX_ACTIVE = 2` (`+1` during active M4 Ocean Surge), initial spawn `15–25s`, cadence `75–110s` (scaled by surge `HotspotIntervalMult`), duration `90s` (expiry deferred while any hotspot shadow has `soakLocks > 0`), radius `14` studs (starter) / `16` studs (outer), minimum separation `40` studs, `EXTRA_STOCK_CAP = 6`, player-near weight `3` vs base `1` within `220` studs.
  - **`FeedingFrenzy` (weight `65`):** `0.80×` catch interval, `+0.30x` luck, `1.20×` mutation chance, `2–3` extra shadows, `+1` bonus stock.
  - **`ShimmeringSchool` (weight `35`):** `0.90×` catch interval, `+0.45x` luck, `1.50×` mutation chance, `2.0×` weight for `Gold`/`Bubble`/`Star` (`1.35×` `Rainbow`), `2` extra shadows, `MinRarityRankBias = 2`.
- **Roaming Trophy Shadows (`FishConfig.TrophySettings`):**
  - `MAX_ACTIVE = 1`, initial spawn `45–65s`, respawn `120–165s`, lifetime `120s`, `STOCK = 1`, forced max zone rarity (`SizeClass = "L"`, `IsResisting = true`), sweeping leg length `22–42` studs at `2.6–3.4 studs/s` (`0.8–1.4s` pause), `BITE_CHANCE = 0.95`, `+0.60x` luck, `1.65×` mutation chance, **guaranteed `Big`/`Huge`/`Colossal` size tier** (`Small` and `Normal` weights forced to `0`), base weight floor `WEIGHT_MIN_T = 0.65`, `VISUAL_SCALE = 1.45×`, `LOCK_CATCH_GRACE_STUDS = 4.5`.
- **Spawner Budget & Hero Cap:** `82` total ambient shadows across the 6 `ZoneMapConfig` polygons (`FishShadowVisualController` caps rendered 3D hero swimmers to `6` within `95` studs).

---

## 3. Nets, Enchants, Bait & Tier-Capped Upgrades

**Primary Source Files:** `NetConfig.luau`, `UpgradesConfig.luau`, `EnchantsConfig.luau`, `BaitConfig.luau`, `NetCastingService.luau`

### 3.1 Seven-Tier Main Net Ladder (`NetConfig.Nets`)
| Net ID | Display Name | Shop Zone | Price (C) | Rarity Cap (Rank) | Cap | Reach | MaxSoak | Interval | Haul | Luck | Ring Ø |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| `Twine` | Twine Net | Sunny Island | `0` | Common (`1`) | `5` | `28` | `10s` | `2.20s` | `1.60s` | `1.00x` | `6.5` |
| `Rope` | Rope Net | Sunny Island | `24,000` | Uncommon (`2`) | `8` | `36` | `12s` | `2.00s` | `1.40s` | `1.15x` | `7.5` |
| `Reed` | Reed Net | Lantern Harbor | `110,000` | Unusual (`3`) | `11` | `44` | `14s` | `1.80s` | `1.20s` | `1.30x` | `8.5` |
| `Bamboo` | Bamboo Net | Lantern Harbor | `375,000` | Fine (`4`) | `14` | `52` | `16s` | `1.65s` | `1.10s` | `1.48x` | `9.5` |
| `Iron` | Iron Net | Driftshore Raft | `1,200,000` | Rare (`5`) | `18` | `60` | `18s` | `1.50s` | `1.00s` | `1.68x` | `10.5` |
| `Steel` | Steel Net | Bluewide Raft | `3,600,000` | DoubleRare (`6`) | `23` | `68` | `20s` | `1.38s` | `0.92s` | `1.90x` | `11.5` |
| `Silver` | Silver Net | Sunken Reach Raft | `11,000,000` | SuperRare (`7`) | `30` | `78` | `22s` | `1.25s` | `0.85s` | `2.20x` | `12.5` |

### 3.2 Eight Special Side Nets (Inherit Highest Owned Main Net Rarity Cap)
| Net ID | Shop Zone | Price (C) | Cap | Reach | MaxSoak | Interval | Haul | Luck | Exact Live Special Perk (`computeSpecialNetPerks`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `LanternNet` | Lantern Harbor | `190,000` | `10` | `46` | `14s` | `1.75s` | `1.15s` | `1.32x` | `Lantern 3.0×`; `+0.25x` luck at Dusk/Night |
| `NightNet` | Deep Reef Raft | `475,000` | `13` | `50` | `15s` | `1.65s` | `1.10s` | `1.42x` | `Star 2.8×`, `Shadow 2.8×`; at Dusk/Night: `0.80×` interval & `+0.20x` luck |
| `TideNet` | Lantern Harbor | `700,000` | `14` | `54` | `16s` | `1.60s` | `1.05s` | `1.45x` | `Coral 2.5×`, `Bubble 2.5×`; High Tide `+0.25x` luck; Low Tide `0.82×` interval & `Moss 2.2×` |
| `BubbleNet` | Driftshore Raft | `900,000` | `15` | `54` | `16s` | `1.52s` | `0.98s` | `1.50x` | `Bubble 4.0×`, `Coral 2.2×`, `1.25×` mut chance; Day/Clear/Breezy `0.88×` interval |
| `MagnetNet` | Driftshore Raft | `1,600,000` | `18` (`+2`) | `58` | `17s` | `1.50s` | `1.00s` | `1.55x` | `+2` haul capacity, `1.0×` open-water interval (no `1.25×` penalty), `Storm 2.0×` |
| `StormNet` | Bluewide Raft | `2,400,000` | `20` | `62` | `18s` | `1.45s` | `0.96s` | `1.68x` | `Storm 4.0×`; Squall/StormSurge: `0.78×` interval, `+0.30x` luck, `1.0×` open-water; LightRain: `0.88×` interval & `+0.14x` luck |
| `ChainNet` | Deep Reef Raft | `3,100,000` | `21` | `60` | `18s` | `1.46s` | `0.96s` | `1.72x` | `28%` chain-pull bonus fish per catch, `Shadow 2.2×`, `Frost 2.0×`; `+0.15x` luck in Hotspot / Bluewide / DeepReef / SunkenReach |
| `GoldenNet` | Sunken Reach Raft | `95,000,000` | `22` | `64` | `18s` | `1.40s` | `0.95s` | `1.85x` | `+0.20x` luck, `Gold 3.5×`, `Rainbow 2.0×` |

### 3.3 Tier-Capped Upgrades (`UpgradesConfig.luau`)
- **Price Formula:** $\text{Price} = \max\!\big(250,\,\text{round}(\text{BasePrice} \times \text{CostMult} \times 1.5^{\text{currentLevel}} / 250) \times 250\big)$.
- **Rebirth Cap Scaling:** Every rebirth adds `+1` extra max level (`sanitizeExtraLevels` up to `+20`) to every Net stat, Boat upgrade, and Showcase Pool cap.
- **Per-Net Stats (4 stats):**
  - `Size` (`BasePrice = 3,500`): `+1` haul capacity/lv
  - `Reach` (`BasePrice = 2,500`): `+3` studs reach/lv
  - `HaulSpeed` (`BasePrice = 3,250`): `-5%` bite interval/lv (floor `0.4×`) & `-6%` haul duration/lv (floor `0.4×`; `MIN_CATCH_INTERVAL = 0.8`, `MIN_HAUL_DURATION = 0.6`)
  - `Luck` (`BasePrice = 3,000`): `+0.04x` luck/lv
- **Per-Net Tier Caps & `CostMult`:** `Twine` (`2`, `1.0×`), `Rope` (`3`, `2.2×`), `Reed` (`4`, `4.5×`), `Bamboo` (`5`, `9.0×`), `Iron` (`6`, `18.0×`), `Steel` (`7`, `36.0×`), `Silver` (`8`, `72.0×`), `LanternNet` (`4`, `5.0×`), `NightNet` (`5`, `8.0×`), `TideNet` (`5`, `10.0×`), `BubbleNet` (`5`, `12.0×`), `MagnetNet` (`6`, `16.0×`), `StormNet` (`6`, `22.0×`), `ChainNet` (`6`, `26.0×`), `GoldenNet` (`7`, `32.0×`).
- **Per-Boat Upgrades (3 stats):**
  - `Engine` (`BasePrice = 6,000`): `+8%` speed/lv & `+6%` turn rate/lv (also improves wave stability by `max(0.55, 1 - 0.05 * lv)`)
  - `CargoHold` (`BasePrice = 5,000`): `+15` bag slots/lv while boat is equipped
  - `Cabin` (`BasePrice = 5,500`): `+0.04x` luck/lv & `-4%` bite interval/lv (floor `0.5×`) while boat-fishing
- **Per-Boat Tier Caps & `CostMult`:** `Rowboat` (`2`, `1.0×`), `Dinghy` (`4`, `2.2×`), `Sailboat` (`5`, `5.0×`), `FishingSkiff` (`6`, `11.0×`), `Trawler` (`7`, `24.0×`), `LanternGalleon` (`8`, `52.0×`).
- **Showcase Pools Upgrade (`ShowcasePools`):** `BasePrice = 6,000`, `CostMult = 1.0×`, `SHOWCASE_MAX_LEVEL = 5` (`+1`/rebirth), `+10%` passive `Coins/sec` & storage cap per level.

### 3.4 Net Enchants (`EnchantsConfig.luau`)
- **Slot Unlocks (`MAX_SLOTS = 3`):** Slot 1 = `12,500 C`, Slot 2 = `90,000 C`, Slot 3 = `425,000 C`.
- **Max Slots by Net:** `1` (`Twine`, `Rope`); `2` (`Reed`, `Bamboo`, all 8 Special Side Nets); `3` (`Iron`, `Steel`, `Silver`).
- **Roll Cost by Net:** `Twine` `5,000`, `Rope` `10,000`, `Reed` `22,500`, `LanternNet` `25,000`, `NightNet` `42,500`, `Bamboo` `45,000`, `TideNet` `52,500`, `BubbleNet` `65,000`, `MagnetNet` `80,000`, `Iron` `90,000`, `StormNet` `110,000`, `ChainNet` `130,000`, `GoldenNet` `150,000`, `Steel` `175,000`, `Silver` `325,000`.
- **6 Enchants (total weight `100`; duplicate enchants excluded when rolling other slots on same net):**
  | Enchant ID | Display Name | Weight | Effect |
  | :--- | :--- | :---: | :--- |
  | `SwiftMesh` | Swift Mesh | `20` | `0.94×` (`-6%`) bite interval |
  | `LongLine` | Long Line | `20` | `+4` studs cast reach |
  | `DeepSinker` | Deep Sinker | `16` | `+0.08x` luck in `Bluewide`, `DeepReef`, `SunkenReach` |
  | `GildedThread` | Gilded Thread | `16` | `1.20×` (`+20%`) mutation roll chance |
  | `HeavyHaul` | Heavy Haul | `16` | `+2` net haul capacity |
  | `AutoSellWeave` | Auto-Sell Weave | `12` | Auto-sells **unmutated** `Common` and `Uncommon` catches on haul (`ShouldAutoSellFish` protects all mutated fish & `Unusual+`) |

### 3.5 Coin-Purchased Bait & Chum (`BaitConfig.luau`)
Max stack `50` charges per bait; consumes `1` charge per completed haul with catches.

| Bait ID | Display Name | Price (C) | Pack Size | Effect |
| :--- | :--- | :---: | :---: | :--- |
| `QuickChum` | Quick Chum | `4,500` | `15` | `0.90×` (`-10%`) bite interval & `+0.06x` luck |
| `TideLure` | Tide Lure | `12,000` | `12` | `+0.30x` luck; `Coral 2.0×`, `Bubble 2.0×` |
| `LanternOil` | Lantern Oil | `35,000` | `10` | `+0.25x` luck; `Lantern 2.2×`, `Star 1.8×`, `Gold 1.5×` |
| `PredatorChum` | Predator Chum | `85,000` | `10` | `+0.28x` luck; `2.0×` resisting predator species weight |

---

## 4. Economy, Showcase Slots, Cosmetics & Persistence

**Primary Source Files:** `EconomyConstants.luau`, `CosmeticsConfig.luau`, `MonetizationService.luau`, `PlayerInventoryService.luau`, `EconomyService.luau`, `DataStorePersistenceService.luau`, `ProfileSessionStore.luau`

### 4.1 Bag Capacity, Selling & Non-P2W Cosmetics
- **Effective Bag Capacity (`getProfileBagCapacity`):**
  $$\text{BagCapacity} = 100 + \big(\max(\text{license.level},\, \text{highestLicenseLevel}) - 1\big) \times 2 + \text{EquippedBoatCargoHoldLevel} \times 15$$
- **Shop & Interaction Proximities:** Fish Market / Harbor Buyer / Gear Stall / Quest NPC / Record Board = `16` studs; Floating Supply Rafts = `36` studs; Showcase Slots = `14` studs; action debounce `0.3s`; sync debounce `2.0s`.
- **Cosmetics & Monetization (`CosmeticsConfig.luau` + `MonetizationService.luau`):** 100% cosmetic (zero stat boosts). 9 items across 3 slots (`netSkin`, `boatTrim`, `title`):
  - *Coins (6):* `NetSkin_CoralWeave` (`12,500`), `NetSkin_SeafoamGlow` (`22,500`), `BoatTrim_SunburstOak` (`17,500`), `BoatTrim_HarborTeal` (`30,000`), `Title_CoveRegular` (`10,000`), `Title_TideWatcher` (`25,000`).
  - *Robux GamePasses (3):* `NetSkin_LanternGold` (`149 R$`), `BoatTrim_MidnightLantern` (`199 R$`), `Title_HarborSupporter` (`99 R$`). Studio mock purchase allowed only when `RunService:IsStudio() and ALLOW_STUDIO_MOCK_ROBUX`; production strictly rejects `GamePassId == 0` (`PASS_NOT_CONFIGURED`).

### 4.2 Three Personal Showcase Slots
- **Base Passive Rate:** $\text{baseCPS} = \max(1,\, \lfloor \sqrt{\max(1, \text{oddsDenom})} + 0.5 \rfloor)$ *(uncapped for long-term rarity/economy scaling)*.
- **Upgraded Rate & Storage Cap (`SHOWCASE_CAP_SECONDS = 2,400s` = 40 minutes):**
  - $\text{rate} = \max(1, \lfloor \text{baseCPS} \times (1 + 0.10 \times \text{showcaseUpgradeLevel}) + 0.5 \rfloor)$
  - $\text{maxStoredCoins} = \max(500,\, \text{rate} \times 2{,}400)$
- **Accrual & Auto-Claim:** Live server ticks every `PASSIVE_TICK_SECONDS = 2s`. On profile hydration, offline accrual runs from `lastSavedAt` clamped to `SHOWCASE_MAX_OFFLINE_SECONDS = 86,400s` (24h) and capped at `maxStoredCoins`. Swapping or removing a fish from a slot automatically claims its `storedCoins` into `profile.coins`.

### 4.3 `PlayerProfile_v1` Persistence & Session Leases
- **DataStore:** `GlobalDataStore("PlayerProfile_v1")`, key `"Player_" .. userId`, `CURRENT_SCHEMA_VERSION = 1`.
- **Persisted Schema Fields (25 keys in `serializeProfile`):** `schemaVersion`, `coins`, `fishBag`, `showcaseSlots` (`slotIndex`, `fish`, `storedCoins`, `lastSavedAt`), `ownedNets`, `equippedNetId`, `ownedBoats`, `equippedBoatId`, `fishBook`, `license` (`level`, `xp`), `highestLicenseLevel`, `rebirths`, `dailyTasks`, `weeklyTasks`, `quests`, `cosmetics`, `netUpgrades`, `boatUpgrades`, `showcaseUpgradeLevel`, `netEnchants`, `baitCharges`, `equippedBaitId`, `records`, `pity` (`rarityDryStreak`, `mutationDryStreak`), `story` (`unlockedIds`, `completedIds`), `savedAt`.
- **Atomic Session Leases (`ProfileSessionStore.luau`):** Stores `__sessionLock = { jobId, token, expiresAt }` (`SESSION_LOCK_SECONDS = 180s`) inside `UpdateAsync` transforms (`Acquire`, `Write`, `Renew`, `Release`). Foreign servers cannot overwrite an active lease; stale tokens cannot write/renew/release.
- **Retries, Guards & Lifecycle (`DataStorePersistenceService.luau`):**
  - `pcall` + 3-attempt retry backoff (`0.5s`, `1.5s`, `3.0s`).
  - Pre-hydration mutation guard (`profile.loaded` / `IsProfileLoaded`) and `loadFailed` anti-wipe guard block writes if load failed.
  - `60s` autosave loop renews leases and flushes dirty profiles; `PlayerRemoving` and `game:BindToClose` (`25s` live / `10s` Studio timeout) run `RunShutdownFlush` (flushes before releasing lease; retains lease until 180s expiry on flush failure; coordinates concurrent releases via `releasingUsers`).
  - **Memory-Only Studio Mode:** Activates strictly in Studio when `game.GameId == 0` or Studio API access errors occur (never in live production).

---

## 5. Progression: License, Rebirths, Fish Book, Tasks, Quests & Story

**Primary Source Files:** `EconomyConstants.luau`, `DailyTasksConfig.luau`, `WeeklyTasksConfig.luau`, `NpcQuestsConfig.luau`, `StoryEpisodesConfig.luau`, `PlayerInventoryService.luau`, `StoryService.luau`

### 5.1 Fishing License (Lv. 1–50)
- **XP to Next Level (`GetLicenseXpToNext`):** For level $L \in [1, 49]$ ($o = L - 1$):
  $$\text{XpToNext}(L) = \lfloor 240 + 120 o + 18 o^2 \rfloor$$
- **Passive Scaling:** `+2` bag slots per level (`ComputeBagCapacity`), `+0.01x` passive luck every 2 levels ($\lfloor (L-1)/2 \rfloor \times 0.01$, max `+0.24x` at Lv. 49–50), and `750 × newLevel` Coins on every level-up.
- **XP Sources:**
  - *Catch XP:* $\text{round}(\text{base} \times (1 + 0.5 \times \min(2, \text{mutCount})))$ where base = Common `10`, Uncommon `25`, Unusual `55`, Fine `110`, Rare `220`, DoubleRare `450`, SuperRare `900`.
  - *Fish Book Discovery XP:* Common `15`, Uncommon `35`, Unusual `65`, Fine `110`, Rare `180`, DoubleRare `300`, SuperRare `500`.
  - *Fish Book Milestone XP:* `SunnyIsland` `100`, `LanternHarbor` `150`, `AllStarter` `300`.
  - *Daily/Weekly Tasks & NPC Quests:* See tables below.
- **All 10 License Rank Bands:** `1` **Deckhand**, `3` **Netter**, `6` **Skiffhand**, `9` **Tidecaster**, `13` **Seaweaver**, `17` **Driftfarer**, `21` **Current Runner**, `26` **Squallhand**, `33` **Wayfinder**, `41` **Open-Sea Hand**.

### 5.2 Rebirths (`PerformRebirth`)
- **Requirements:**
  - License Level $\ge \min(50,\, 10 + 5r)$ (Lv. `10, 15, 20, 25, 30, 35, 40, 45, 50`).
  - Lifetime Total Catches $\ge$ `REBIRTH_CATCH_MILESTONES`: `120, 350, 750, 1350, 2200` (beyond 5th rebirth, each step grows by `+300` over previous step).
- **Resets:** `coins = 0`, `license = { level = 1, xp = 0 }`.
- **Preserved Permanently:** `highestLicenseLevel` (keeps peak bag capacity!), all owned nets/boats, all net/boat/showcase upgrades, enchants, bait charges, Fish Book, Showcase Slots, quests, daily/weekly tasks, story, career records, and cosmetics.
- **Permanent Stacking Rewards:** **`+0.03x` luck per rebirth** and **`+1` extra max upgrade level cap per rebirth** across all Net, Boat, and Showcase upgrades.

### 5.3 Fish Book (`X/65`), Daily & Weekly Tasks
- **Fish Book Discovery Coins:** Common `625`, Uncommon `1,750`, Unusual `4,500`, Fine `11,000`, Rare `27,500`, DoubleRare `70,000`, SuperRare `160,000`.
- **Fish Book Milestones:** `SunnyIsland` (`10,000 C` + `100 XP`, warms Sunny Dock lantern), `LanternHarbor` (`15,000 C` + `150 XP`, flares/sweeps Lighthouse beacon), `AllStarter` (`30,000 C` + `300 XP`, unlocks Glowtide horizon beam).
- **Daily Tasks (`DailyTasksConfig.luau`):** `16` templates across 4 pools (`Starter` 5, `Stretch` 3, `Mid` 4 [Lv. 5–7], `Endgame` 4 [Lv. 10–14]); deterministic UTC day key `floor(os.time() / 86400)` picks `3` distinct tasks/day; All-3 completion bonus = **`6,000 C` + `90 XP`**.
- **Weekly Tasks (`WeeklyTasksConfig.luau`):** `12` templates across 3 pools (`Starter` 4, `Mid` 4 [Lv. 5–7], `Endgame` 4 [Lv. 10–14]); deterministic 7-day UTC key `floor(os.time() / 604800)` picks `3` distinct tasks/week; All-3 completion bonus = **`60,000 C` + `320 XP`**.

### 5.4 Fourteen Island NPC Quests (`NpcQuestsConfig.luau`)
Sequential delivery chains (prized-catch protection selects unmutated/lowest-value matching bag fish first):
- **OldManBarnaby (Sunny Island — 7 Quests):**
  1. `Sunny_Perch3` (3 Perch → `3,250 C`, `45 XP`) → 2. `Sunny_Bass2` (2 Bass → `7,500 C`, `75 XP`) → 3. `Sunny_Mutated1` (1 Mutated → `10,000 C`, `100 XP`) → 4. `Sunny_DriftshoreUnusual3` (3 Unusual Driftshore → `37,500 C`, `160 XP`) → 5. `Sunny_BluewideTuna2` (2 Tuna → `140,000 C`, `260 XP`) → 6. `Sunny_DeepReefDoubleRare2` (2 Double Rare DeepReef → `425,000 C`, `420 XP`) → 7. `Sunny_SunkenSuperRare1` (1 Super Rare SunkenReach → `1,100,000 C`, `700 XP`).
- **HarborKeeperMira (Lantern Harbor — 7 Quests):**
  1. `Harbor_Anchovy3` (3 Anchovy → `4,250 C`, `55 XP`) → 2. `Harbor_LanternFish1` (1 Lantern Fish → `9,000 C`, `90 XP`) → 3. `Harbor_MutatedHarbor1` (1 Mutated Harbor → `15,000 C`, `130 XP`) → 4. `Harbor_DriftshoreCod3` (3 Cod → `42,500 C`, `175 XP`) → 5. `Harbor_BluewideFineRare3` (3 Fine Bluewide → `90,000 C`, `230 XP`) → 6. `Harbor_DeepReefMarlin1` (1 Marlin → `360,000 C`, `380 XP`) → 7. `Harbor_SunkenMutated1` (1 Mutated SunkenReach → `1,300,000 C`, `800 XP`).

### 5.5 Twenty-Four-Episode Season 1 Story Engine (`StoryEpisodesConfig.luau`, `StoryService.luau`)
7 Chapters across `S1_E01`–`S1_E24` triggered by hauls, species, zones, weather/time, License/Fish Book milestones, boats, nets, or world events; replayable via Story Journal (`SYNC_DEBOUNCE = 2.0s`, `COMPLETE_DEBOUNCE = 0.3s`, `REPLAY_DEBOUNCE = 0.5s`):
- **Ch. 1 Sunny Island:** `E01` Driftwood, `E02` The List, `E03` Not Past the Pier
- **Ch. 2 Lantern Harbor:** `E04` The Boat, `E05` Harbor Lights
- **Ch. 3 Willowbend River (Driftshore):** `E06` Slow Water, `E07` Rain Day
- **Ch. 4 Driftshore:** `E08` Open Water, `E09` The One That Got Away
- **Ch. 5 Coral Gardens & Kelpwood (Driftshore):** `E10` Color, `E11` Nori's Corner, `E12` Lost in Green
- **Ch. 6 Bluewide & Outer Straits:** `E13` The Big Blue, `E14` Moonlit, `E15` Cold Shoulder, `E16` Thaw
- **Ch. 7 Deep Reef & The Glowtide:** `E17` Braving the Storm, `E18` Captain Nori, `E19` The Old Cove, `E20` Sable's Night, `E21` Welcome Back, `E22` The Hum, `E23` The Glowtide, `E24` Torn Net

---

## 6. Boats, World Zones & Travel

**Primary Source Files:** `BoatConfig.luau`, `BoatService.luau`, `BoatDriveController.luau`, `ZoneMapConfig.luau`

### 6.1 Six Drivable Boats (`BoatConfig.Boats`)
| Boat ID | Display Name | Price (C) | Top / Rev Speed | Turn Rate | Seats | Hull `(L×W×H)` | FloatY | Sway Scale | Signature Passive Perk |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `Rowboat` | Rowboat | `15,000` | `22 / 10` | `1.8` | `2` | `11 × 5.2 × 1.2` | `0.25` | `1.00×` | — |
| `Dinghy` | Dinghy | `70,000` | `34 / 14` | `2.3` | `3` | `13.5 × 6.2 × 1.3` | `0.30` | `0.88×` | — |
| `Sailboat` | Coastal Sailboat | `275,000` | `44 / 16` | `2.5` | `4` | `16.5 × 7.2 × 1.5` | `0.35` | `0.74×` | `+0.06x` luck while boat-fishing |
| `FishingSkiff` | Fishing Skiff | `925,000` | `54 / 20` | `2.7` | `4` | `18.5 × 8.0 × 1.65` | `0.40` | `0.62×` | `-8%` (`0.92×`) bite interval while boat-fishing |
| `Trawler` | Trawler | `2,900,000` | `60 / 22` | `2.6` | `5` | `22.0 × 9.2 × 1.9` | `0.45` | `0.48×` | `+3` haul capacity while boat-fishing |
| `LanternGalleon` | Galleon | `9,750,000` | `72 / 26` | `2.8` | `6` | `26.5 × 10.6 × 2.2` | `0.52` | `0.36×` | `+0.12x` Dusk/Night luck & `+35%` `Lantern` mut weight |

- **Non-Owner `DriverSeat` Safety & Anti-Cheat (`BoatService.luau`):** Only `owner` receives `hull:SetNetworkOwner(owner)`; any non-owner sitting in `DriverSeat` has their `SeatWeld` removed and is deferred-seated into the first open `PassengerSeat`. Server monitors every `0.5s`: horizontal limit `EffectiveTopSpeed * 1.8 + 14 studs/s`, vertical limit `36 studs/s`, ocean bounds `X ∈ [-1100, +2500]`, `Z ∈ [-4320, +80]`, `Y ∈ [-20, 30]` (pivoting back to last safe `CFrame` on violation).
- **Set-Course Auto-Sail (`BoatDriveController.luau`):** Slowdown radius `55` studs, arrival dead-stop `14` studs, intermediate leg radius `24` studs; 4 padded `ISLAND_OBSTACLES` (`LanternHarbor`, `DriftIsland`, `RiftRingIsland`, `SunkenIsland`) insert automatic east/west bypass legs.
- **Fast-Travel Docks (`FastTravelDock`):** `1.5s` debounce, `<= 16` stud dock proximity (`SunnyIsland` ↔ `LanternHarbor`), cancels active casts (`FastTravel`), cleanly unseats/despawns active boat before teleporting.

### 6.2 Six World Zones & `3,600 × 4,400` Polygon Map (`ZoneMapConfig.luau`)
- **Authoritative Surface:** Flat `topY = 0` (`BoatConfig.WATER_SURFACE_Y = 0`) across 14 flush `<= 1800`-stud `"Water"`-tagged tiles (`SunnyCoveWater` + `LanternHarborWater` + 12 `OceanWaterTiles`) covering `X ∈ [-1100, +2500]`, `Z ∈ [-4320, +80]`.
- **Shared Curved Polygon Seams (`S1`–`S5`):** Exact 6-zone planar partition with `LAND_CUTOUTS` around all 5 islands (`SunnyIsland`, `LanternHarbor`, `DriftIsland (0, -1120)`, `RiftRingIsland (-520, -2700)`, `SunkenIsland (+1450, -3550)`).

| ZoneId | `MaxShadows` | Spawn Bias | Set-Course Waypoint | Paired Supply Raft (`MaxBuyDistance = 36`) |
| :--- | :---: | :--- | :--- | :--- |
| `SunnyIsland` | `14` | `70%` starter cove | `(36, 0, -98)` | Sunny Island Market (`16` studs) |
| `LanternHarbor` | `14` | `70%` harbor cove | `(18, 0, -432)` | Harbor Gear Stall (`16` studs) |
| `Driftshore` | `13` | `60%` player-near (`45–240` studs) | `(180, 0, -1120)` | `(98, 1.6, -1110)` (`Iron`, `BubbleNet`, `MagnetNet`) |
| `Bluewide` | `15` | `60%` player-near (`45–240` studs) | `(1620, 0, -1240)` | `(1560, 1.6, -1100)` (`Steel`, `StormNet`) |
| `DeepReef` | `13` | `60%` player-near (`45–240` studs) | `(-260, 0, -2700)` | `(-390, 1.6, -2700)` (`NightNet`, `ChainNet`) |
| `SunkenReach` | `13` | `60%` player-near (`45–240` studs) | `(1180, 0, -3550)` | `(1320, 1.6, -3550)` (`Silver`, `GoldenNet`) |

---

## 7. Environment, Weather, Ocean Surges & Hybrid Waves

**Primary Source Files:** `WorldEnvironmentConfig.luau`, `WorldEventConfig.luau`, `OceanWaveMath.luau`, `WorldEnvironmentController.luau`, `OceanWaveVisualController.luau`, `BoatDriveController.luau`

### 7.1 Day/Night, Tides & Weighted Weather
- **Day/Night (`DAY_LENGTH_SECONDS = 900s` = 15 min):** `Dawn` (`05:30–07:30`, Brightness `2.1`), `Day` (`07:30–17:30`, Brightness `3.0`), `Dusk` (`17:30–19:30`, Brightness `1.9`), `Night` (`19:30–05:30`, Brightness `1.15`).
- **Tides (`TIDE_CYCLE_SECONDS = 450s` = 7.5 min):** `Low` (`[0, 0.25)`, `Moss 1.10×`), `Mid` (`[0.25, 0.50)` & `[0.75, 1.0)`, neutral), `High` (`[0.50, 0.75)`, `+0.08x` luck).
- **5 Weighted Weather States (`240–420s` normal; `180–270s` Squall; outer storm ramp `Z = -560 → -650`):**
  | Weather | Weight | Bonus Luck | Mutation Weight Mults | Wave Profile `(Amp / Steep / UvSpeed)` |
  | :--- | :---: | :---: | :--- | :---: |
  | `Clear` | `40%` | `+0.00x` | — | `0.25 / 0.20 / 0.05` |
  | `Breezy` | `23%` | `+0.04x` | — | `0.55 / 0.42 / 0.11` |
  | `LightRain` | `16%` | `+0.06x` | `Bubble 1.50×` (+ `Storm 2.2×` contextual) | `0.75 / 0.52 / 0.15` |
  | `Misty` | `11%` | `+0.05x` | `Gold 1.35×` | `0.18 / 0.15 / 0.03` |
  | `Squall` | `10%` | `+0.14x` | `Storm 3.50×`, `Bubble 1.35×` | `2.20 / 0.85 / 0.28` |

### 7.2 Four M4 Ocean Surges (`WorldEventConfig.luau`)
Initial delay `420–540s`; cooldown `900–1200s`; wave overlap uses a **non-downgrading envelope** (`math.max(weather, surge)` for Amp/Steep/UvSpeed while blending surge `EmissiveStrength` & `EmissiveTint`):

| Surge ID | Wt | Warn / Active | Base Luck & MutMult | Special Modifiers | Wave `(Amp / Steep / Uv / Emissive W→A)` |
| :--- | :---: | :---: | :---: | :--- | :---: |
| `GlowtideSurge` | `30` | `20s / 180s` | `+0.35x` / `1.45×` | `Star 4.0×`, `Rainbow 2.2×`, `Lantern 2.5×`; SunkenReach extra `+0.20x` luck, `Star 1.5×`, `Rainbow 1.2×`; Hotspot `0.5×` cd, `2.0×` Shimmer | `0.90 / 0.55 / 0.14` (`0.35 → 1.00`) |
| `NightDrift` | `25` | `15s / 150s` | `+0.20x` / `1.25×` | `Bubble 2.8×`, `Frost 3.0×`; `0.92×` interval (`0.85×` outer, `+0.10x` outer luck); Hotspot `0.75×` cd, `1.5×` outer | `0.65 / 0.46 / 0.12` (`0.20 → 0.55`) |
| `DeepFrenzy` | `25` | `15s / 150s` | `+0.18x` / `1.20×` | `Coral 2.6×`, `Moss 2.4×`; outer extra `+0.22x` luck, `0.90×` interval, `Coral 1.4×`, `Moss 1.3×`; Hotspot `0.65×` cd, `2.5×` outer | `1.25 / 0.65 / 0.18` (`0.25 → 0.70`) |
| `StormSurge` | `20` | `15s / 150s` | `+0.22x` / `1.30×` | `Storm 3.8×`, `0.95×` interval, `ForceSquallVisuals = true`, `+20%` Challenge window (`1.20×`) & `+0.18x` Challenge luck | `3.00 / 0.92 / 0.36` (`0.25 → 0.65`) |

### 7.3 Gerstner Wave Math, 3-Tier Mobile LOD & 4-Point Boat Coupling
- **4-Wave Locked-Frequency Spectrum (`g = 32.0`, `q <= 0.85`, `sum(k·A·q) <= 0.90`, `tMod = serverTime % Period`):**
  1. Primary Swell: `L = 120`, `Dir = (0.866, 0.500)`, `Weight = 0.48`, `SteepRatio = 0.30`
  2. Cross Swell: `L = 72`, `Dir = (0.422, 0.906)`, `Weight = 0.28`, `SteepRatio = 0.25`
  3. Wind Chop 1: `L = 38`, `Dir = (-0.500, 0.866)`, `Weight = 0.16`, `SteepRatio = 0.20`
  4. Wind Chop 2: `L = 20`, `Dir = (0.940, -0.342)`, `Weight = 0.08`, `SteepRatio = 0.15`
- **Spatial Attenuation & 5 Shelters:** C1 smoothstep `Z = -560 → -650` (`0.08 + 0.92 * smoothOuter`); inside any shelter `InnerRadius` damps to `0.04`. `DepressCove = true` (`-0.35` studs) on `SunnyIsland` (`(0, -25)`, `120/190`) and `LanternHarbor` (`(0, -495)`, `105/160`); `DepressCove = false` on `DriftIsland` (`(0, -1120)`, `88/140`), `RiftRingIsland` (`(-520, -2700)`, `118/180`), and `SunkenIsland` (`(1450, -3550)`, `110/170`).
- **3-Tier Mobile LOD (`OceanWaveVisualController.luau`):**
  - `High`: `40×40` `EditableMesh` (`280`-stud half-extent) @ `60 Hz`
  - `Medium`: `24×24` `EditableMesh` (`180`-stud half-extent) @ `30 Hz` (default on touch)
  - `Low` / Fallback: flat dual-scrolling plane at `Y = -0.20` + restores `OceanWaterTiles` (`Transparency = 0.32`). Hysteresis: downgrade after `2.0s` below `36 FPS`, upgrade after `6.0s` above `56 FPS`. Includes underwater camera tint/blur (`Blur.Size = 8`) and `45`-stud rain ripple emitter.
- **4-Point Boat Coupling (`BoatDriveController.luau` on `PreSimulation`):** Samples `Bow`, `Stern`, `Starboard`, `Port` via `OceanWaveMath.SampleHeight`, scales by `BOAT_SWAY_SCALE[boatId] * max(0.55, 1 - 0.05 * EngineLv)`, clamps to **`±5.0°` pitch / `±7.5°` roll** on `AntiFlipStabilizer.CFrame`, and applies attenuated average heave to `WaterBuoyancy` (`AlignPosition`) when `outerWaveFactor > 0.1`, damping cleanly to `0` near docks, at `targetSpeed <= 8`, or during autopilot slowdown.

---

## 8. Co-Op, Social & Utility Systems

**Primary Source Files:** `NetCastingService.luau`, `RecordBoardService.luau`, `PhotoModeController.luau`

### 8.1 D3 Co-Op Crew Aura & Shared Net Synergy (Same-Boat Only)
- **Strict Isolation Rule:** Zero co-op bonuses on foot, on docks, on separate boats, or from idle/non-fishing boatmates. Both players must be seated on the **same `Workspace.ActiveBoats` vessel** and in an active fishing state (`Casting`, `Soaking`, or `Hauling`).
- **Crew Aura (Same Boat):** `+12%` (`+0.12x`) luck & `-6%` bite interval per active boatmate, capped at **`+36%` luck** and **`-18%` interval** (3 allies), subject to global `0.65s` interval floor.
- **Shared Net Synergy (Same Boat + Both `Soaking`):** Triggers if both nets soak in the same active hotspot OR within `COOP_SHARED_NET_RADIUS = 14` studs XZ: **`+12%` luck** (cap **`+24%`**) and **`+15%` mutation chance** (cap **`+30%`**) per qualifying ally.

### 8.2 D5 Career Record Board (`RecordBoardService.luau`)
- In-memory aggregation of connected players' profiles (zero extra DataStore fields), updating world `SurfaceGui` boards and firing `RecordBoardUpdated` throttled to `>= 2.0s` (`BROADCAST_THROTTLE_SECONDS = 2.0`, sync debounce `2.0s`).
- **4 Live Server Crowns:** `heaviest` (kg + species), `bestValue` (Coins + label), `perfectChallenges`, `fishBook` (`X/65`). Ties broken deterministically by lower `userId`.
- **Top-5 Server Standings:** Sorted descending by `discoveredCount → heaviestWeightKg → totalCatches → ascending userId`.

### 8.3 Photo Mode (`PhotoModeController.luau`)
- **Hotkeys & Controls:** `P` (or bottom-right `Photo [P]` pill) enters/exits, `Esc` exits, `H` hides/shows control bar (tap screen to restore bar on touch), `FOV -` / `FOV +` adjusts `Camera.FieldOfView` in `5°` steps across **`50°–85°`** (default `70°`).
- **State Protection:** Sets `localPlayer:SetAttribute("PhotoModeActive", true)` (guards net casting input), snapshots and hides all other `PlayerGui` `ScreenGui`s + CoreGui (`PlayerList`, `Backpack`, `Chat`, `EmotesMenu`), hides any dynamically added `ScreenGui` while active, and restores everything cleanly on exit or `CharacterRemoving`.

### 8.4 Interactive Fish Pull-Out (`HeldFishService.luau` + `HeldFishController.luau`)
- **Pull-Out & Stow:** Players can tap any fish row in **Fish Bag** (`HudBagPanel`) or use the compact **`Hold Fish` / `Tap to put away`** HUD pill (`HeldFishHUD`) to hold a fish in 3D in their hand.
- **Server-Replicated Visuals:** `NetCasting/SetHeldFish` (`0.20s` debounce) validates species, size tier, weight bounds, and mutations and replicates via `Player` attributes (`HeldFishUid`, `HeldFishId`, `HeldFishSizeTier`, `HeldFishWeight`, `HeldFishMutations`). All clients render the real rigged species model (`FishVisualRigUtil.CloneHeroFish`) scaled by `SizeClass × SizeTier.VisualScale`, with mutation VFX and an eased R15 right-arm raise (two-handed cradle for `Huge`/`Colossal`). Stays visible in Photo Mode; auto-stows on cast, boat seat, death/respawn, or selling/moving the fish.

---

## 9. Complete RemoteEvent Directory (`65` Active Remotes)

All 65 `RemoteEvent` instances are created at server startup in `src/ServerScriptService/NetCasting/NetCastingServer.server.luau` under `ReplicatedStorage/Remotes/`:

| Folder | RemoteEvent Name | Direction | Debounce / Throttle | Purpose |
| :--- | :--- | :---: | :---: | :--- |
| `NetCasting` | `RequestCast` | `C → S` | `0.3s` | Request net cast (mode, target/aim, suggested shadow) |
| `NetCasting` | `RequestCancelCast` | `C → S` | — | Cancel active cast / soak / haul |
| `NetCasting` | `SetAutoCast` | `C → S` | `0.3s` | Toggle continuous Auto Mode casting |
| `NetCasting` | `SubmitChallengeTiming` | `C → S` | Per-window | Submit Challenge Mode timing press |
| `NetCasting` | `CastStateChanged` | `S → C` | State transitions | Sync cast state, challenge window/grade, & `coop` payload |
| `NetCasting` | `HaulCompleted` | `S → C` | Per-haul | Deliver committed/auto-sold catches & haul summary |
| `NetCasting` | `NetVisualSync` | `S → C` | All clients | Broadcast Cast/Splash/Haul/Cancel 3D net VFX |
| `NetCasting` | `SetHeldFish` | `C → S` | `0.2s` | Pull out or stow a fish in hand (replicated via `Player` attributes) |
| `FishShadows` | `RequestShadowSnapshot` | `C → S` | `2.0s` | Request full active shadow & hotspot snapshot |
| `FishShadows` | `ShadowSnapshot` | `S → C` | On request | Initial list of active shadows & hotspots |
| `FishShadows` | `ShadowSpawned` | `S → C` | All clients | Replicate newly spawned shadow or Trophy |
| `FishShadows` | `ShadowUpdated` | `S → C` | All clients | Replicate next calm/Trophy swim waypoint |
| `FishShadows` | `ShadowDespawned` | `S → C` | All clients | Remove depleted or expired shadow |
| `FishShadows` | `HotspotSpawned` | `S → C` | All clients | Replicate active Feeding Frenzy / Shimmering School |
| `FishShadows` | `HotspotDespawned` | `S → C` | All clients | Remove expired hotspot |
| `Economy` | `RequestEconomySync` | `C → S` | `2.0s` | Request full client economy/progression snapshot |
| `Economy` | `EconomyStateChanged` | `S → C` | On mutation | Push updated coins, bag, showcase, license, tasks, etc. |
| `Economy` | `SellFish` | `C → S` | `0.3s` | Sell single fish or all un-showcased fish at Buyer (`<= 16` studs) |
| `Economy` | `SellCompleted` | `S → C` | Per-sale | Sale confirmation & earned Coins |
| `Economy` | `SetShowcaseSlot` | `C → S` | `0.3s` | Place, swap, or remove fish in Showcase Slot 1–3 (`<= 14` studs) |
| `Economy` | `ClaimShowcaseCoins` | `C → S` | `0.3s` | Claim accrued passive Coins from Showcase Slot(s) |
| `Economy` | `BuyNet` | `C → S` | `0.3s` | Purchase Main or Special Side Net at matching shop/raft |
| `Economy` | `EquipNet` | `C → S` | `0.3s` | Equip owned net |
| `Economy` | `NetShopResult` | `S → C` | Per-action | Buy/Equip net result & error code |
| `Economy` | `ClaimFishBookReward` | `C → S` | `0.3s` | Claim species discovery or zone milestone reward |
| `Economy` | `FishBookRewardResult` | `S → C` | Per-action | Fish Book claim result |
| `Economy` | `LicenseLevelUp` | `S → C` | On level-up | Notify new License level, rank title, & Coins bonus |
| `Economy` | `ClaimDailyTaskReward` | `C → S` | `0.3s` | Claim completed Daily Task or 3/3 Daily Bonus |
| `Economy` | `DailyTaskRewardResult` | `S → C` | Per-action | Daily Task claim result |
| `Economy` | `ClaimWeeklyTaskReward` | `C → S` | `0.3s` | Claim completed Weekly Task or 3/3 Weekly Bonus |
| `Economy` | `WeeklyTaskRewardResult` | `S → C` | Per-action | Weekly Task claim result |
| `Economy` | `AcceptNpcQuest` | `C → S` | `0.3s` | Accept next sequential quest from Barnaby or Mira |
| `Economy` | `TurnInNpcQuest` | `C → S` | `0.3s` | Deliver required fish & claim quest reward |
| `Economy` | `NpcQuestActionResult` | `S → C` | Per-action | NPC Quest accept/turn-in result |
| `Economy` | `BuyCosmetic` | `C → S` | `0.3s` | Buy Coin cosmetic or initiate Robux GamePass check/prompt |
| `Economy` | `EquipCosmetic` | `C → S` | `0.3s` | Equip or unequip owned cosmetic slot |
| `Economy` | `CosmeticActionResult` | `S → C` | Per-action | Cosmetic buy/prompt/equip result |
| `Economy` | `BuyNetUpgrade` | `C → S` | `0.3s` | Upgrade `Size`/`Reach`/`HaulSpeed`/`Luck` on owned net |
| `Economy` | `BuyBoatUpgrade` | `C → S` | `0.3s` | Upgrade `Engine`/`CargoHold`/`Cabin` on owned boat |
| `Economy` | `BuyShowcaseUpgrade` | `C → S` | `0.3s` | Upgrade `ShowcasePools` rate & storage cap |
| `Economy` | `UpgradeActionResult` | `S → C` | Per-action | Net/Boat/Showcase upgrade result |
| `Economy` | `BuyBait` | `C → S` | `0.3s` | Purchase Coin Bait/Chum pack (up to 50 stack) |
| `Economy` | `EquipBait` | `C → S` | `0.3s` | Equip or unequip owned bait |
| `Economy` | `BaitActionResult` | `S → C` | Per-action | Bait buy/equip result |
| `Economy` | `UnlockNetEnchantSlot` | `C → S` | `0.3s` | Unlock Enchant Slot 1–3 on owned net |
| `Economy` | `RollNetEnchant` | `C → S` | `0.3s` | Roll random non-duplicate enchant into unlocked slot |
| `Economy` | `EnchantActionResult` | `S → C` | Per-action | Enchant unlock/roll result |
| `Economy` | `RequestRebirth` | `C → S` | `0.3s` | Trigger Fishing License Rebirth when milestones met |
| `Economy` | `RebirthResult` | `S → C` | Per-action | Rebirth confirmation & updated permanent bonuses |
| `Economy` | `RequestRecordBoardSync` | `C → S` | `2.0s` | Request latest live Career Record Board snapshot |
| `Economy` | `RecordBoardUpdated` | `S → C` | `>= 2.0s` | Broadcast live 4 Server Crowns & Top-5 standings |
| `Boats` | `BuyBoat` | `C → S` | `0.3s` | Purchase boat at registered dock (`<= 16` studs) |
| `Boats` | `EquipBoat` | `C → S` | `0.3s` | Equip owned boat |
| `Boats` | `SpawnBoat` | `C → S` | `0.5s` | Spawn equipped boat at nearest dock marker |
| `Boats` | `DespawnBoat` | `C → S` | `0.5s` | Safely unseat passengers, cancel casts, & despawn boat |
| `Boats` | `FastTravelDock` | `C → S` | `1.5s` | Fast-travel between Sunny Island & Lantern Harbor docks |
| `Boats` | `BoatActionResult` | `S → C` | Per-action | Boat buy/equip/spawn/despawn/fast-travel result |
| `World` | `RequestWorldState` | `C → S` | `2.0s` | Request current clock, tide, & weather anchor |
| `World` | `WorldStateChanged` | `S → C` | On change | Broadcast clock anchor, tide, & weather state |
| `World` | `RequestWorldEventSync` | `C → S` | `2.0s` | Request current M4 Ocean Surge phase/countdown |
| `World` | `WorldEventStateChanged` | `S → C` | On phase | Broadcast Ocean Surge Idle/Warning/Active state |
| `Story` | `RequestStorySync` | `C → S` | `2.0s` | Request player's unlocked/completed Story Episode state |
| `Story` | `StoryStateChanged` | `S → C` | On unlock | Push updated Story state & newly unlocked/replayed episode |
| `Story` | `CompleteStoryEpisode` | `C → S` | `0.3s` | Mark an unlocked Story Episode completed |
| `Story` | `ReplayStoryEpisode` | `C → S` | `0.5s` | Replay a completed Story Episode from Journal |
