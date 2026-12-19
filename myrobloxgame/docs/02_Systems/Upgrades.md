---
title: Upgrades
status: active
area: systems
updated: 2026-12-19
---

# Upgrades

Three upgrade families: **nets**, **boats**, and the **home dock** (plus Coin-purchased **Bait & Chum** consumables under `[[Economy and Showcase System]]`). See [[Sprint Board]], [[Net Progression and Shop]], [[Boats and Travel]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

## General Rules
- Upgrade costs rise about **1.5x per level** (rounded to the nearest `250 C`).
- Cheap early, costly late, following the economy curve.
- Each item has a **tier upgrade cap**, so players are pushed to buy the next tier instead of overspending on an old one.
- Gates (net tier, zone access, license level) come from play only, never Robux.
- One cash sink per stage: each new zone adds something new to buy.

---

## Launch Implementation (`UpgradesConfig`)

### 1A. Per-Net Stat Upgrades (`netUpgrades[netId][statId]`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab), applying per-net to the **currently equipped net**. Each **Rebirth** adds **`+1` extra max upgrade level** to every net tier cap (`ComputeRebirthExtraUpgradeLevels`).
- **Tier Caps & Cost Multipliers:**
  - **Twine Net** (`Twine`): Max **Lv. 2** (`1.0x` base price) — upgrade cap nudges players toward **Rope Net**.
  - **Rope Net** (`Rope`): Max **Lv. 3** (`2.5x` base price) — upgrade cap nudges players toward **Reed Net**.
  - **Reed Net** (`Reed`): Max **Lv. 4** (`8.0x` base price) — upgrade cap nudges players toward **Bamboo Net**.
  - **Bamboo Net** (`Bamboo`): Max **Lv. 5** (`25.0x` base price) — upgrade cap nudges players toward **Iron Net**.
  - **Iron Net** (`Iron`): Max **Lv. 6** (`80.0x` base price) — upgrade cap nudges players toward **Steel Net**.
  - **Steel Net** (`Steel`): Max **Lv. 7** (`240.0x` base price) — upgrade cap nudges players toward **Silver Net**.
  - **Silver Net** (`Silver`): Max **Lv. 8** (`700.0x` base price).
  - **Special Side Nets (`IsSpecial = true`):** **Lantern Net** (Max **Lv. 4**, `10.0x`), **Tide Net** (Max **Lv. 5**, `22.0x`), **Bubble Net** (Max **Lv. 5**, `36.0x`), **Magnet Net** (Max **Lv. 6**, `60.0x`), **Storm Net** (Max **Lv. 6**, `120.0x`), **Night Net** (Max **Lv. 5**, `160.0x`), **Chain Net** (Max **Lv. 6**, `300.0x`), **Golden Net** (Max **Lv. 7**, `900.0x`).

| Stat ID | Display Name | Effect / Level | Base Price (Twine Lv. 1) | Twine (Cap Lv. 2) | Rope (Cap Lv. 3) | Reed (Cap Lv. 4) |
|---|---|---|---|---|---|---|
| `Size` | Net Size | `+1` haul capacity / lv | `3,500 C` | `3,500` → `5,250` | `7,750` → `11,500` → `17,250` | `15,750` → `23,750` → `35,500` → `53,250` |
| `Reach` | Cast Reach | `+3` studs reach / lv | `2,500 C` | `2,500` → `3,750` | `5,500` → `8,250` → `12,500` | `11,250` → `17,000` → `25,250` → `38,000` |
| `HaulSpeed` | Haul Speed | `-5%` bite interval & `-6%` haul duration / lv (min `0.8s` / `0.6s`) | `3,250 C` | `3,250` → `5,000` | `7,250` → `10,750` → `16,000` | `14,750` → `22,000` → `33,000` → `49,500` |
| `Luck` | Net Luck | `+0.04x` rarity, mutation & size luck / lv | `3,000 C` | `3,000` → `4,500` | `6,500` → `10,000` → `14,750` | `13,500` → `20,250` → `30,500` → `45,500` |

### 1B. Per-Boat Upgrades (`boatUpgrades[boatId][upgradeId]`)
- **Where:** Sunny Island Marina & Lantern Harbor Boat Dock (`Upgrades` tab), applying per-boat to each owned boat (drive/cargo/cabin bonuses reflect the currently equipped/driven boat).
- **Tier Caps & Cost Multipliers (+1 max level per Rebirth):**
  - **Rowboat** (`Rowboat`): Max **Lv. 2** (`1.0x` base price) — upgrade cap nudges players toward **Dinghy**.
  - **Dinghy** (`Dinghy`): Max **Lv. 4** (`2.8x` base price) — upgrade cap nudges players toward **Coastal Sailboat**.
  - **Coastal Sailboat** (`Sailboat`): Max **Lv. 5** (`10.0x` base price) — upgrade cap nudges players toward **Fishing Skiff**.
  - **Fishing Skiff** (`FishingSkiff`): Max **Lv. 6** (`32.0x` base price) — upgrade cap nudges players toward **Trawler**.
  - **Trawler** (`Trawler`): Max **Lv. 7** (`110.0x` base price) — upgrade cap nudges players toward **Galleon**.
  - **Galleon** (`LanternGalleon`): Max **Lv. 8** (`360.0x` base price).

| Upgrade ID | Display Name | Effect / Level | Base Price (Rowboat Lv. 1) | Rowboat (Cap Lv. 2) | Dinghy (Cap Lv. 4) |
|---|---|---|---|---|---|
| `Engine` | Engine & Oars | `+8%` Top & Reverse Speed, `+6%` Turn Rate / lv | `6,000 C` | `6,000` → `9,000` | `13,250` → `19,750` → `29,750` → `44,500` |
| `CargoHold` | Cargo Hold | `+15` Bag Capacity while equipped / lv | `5,000 C` | `5,000` → `7,500` | `11,000` → `16,500` → `24,750` → `37,250` |
| `Cabin` | Cabin Comfort | `+0.04x` Luck & `-4%` Bite Interval while boat-fishing / lv | `5,500 C` | `5,500` → `8,250` | `12,000` → `18,250` → `27,250` → `40,750` |

### 1C. Home Dock Showcase Pools (`showcaseUpgradeLevel`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab, under Home Dock section).
- **Effect:** `ShowcasePools` (base Lv. `0 → 5`, plus `+1` max level per Rebirth) increases all Showcase Slots' passive **`Coins/sec`** yield and maximum storage cap by `+10%` per level (up to `+50%` base, scaling higher after Rebirth), recomputed live when upgraded and persisted for offline accrual.
- **Cost (`3.5x` scaling from `20,000 C`):** `20,000` → `70,000` → `245,000` → `857,500` → `3,001,250 C` (and continued `3.5x` scaling for Rebirth-unlocked levels: `10.5M`, `36.8M`, ...).

### 1D. Per-Net Enchant Slots (`EnchantsConfig`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab), applying per-net to the currently equipped net.
- **Slot Caps by Net Tier:**
  - `Twine`, `Rope`: **1 slot** max
  - `Reed`, `Bamboo`, & all 8 Special Side Nets (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`): **2 slots** max
  - `Iron`, `Steel`, `Silver`: **3 slots** max
- **Sequential Unlock & Roll Costs (`EnchantsConfig`):**
  - Unlocking Slot 1 (`15,000 C`), Slot 2 (`200,000 C`), and Slot 3 (`2,500,000 C`).
  - Rolling/rerolling an unlocked slot excludes enchants already equipped on other slots of the same net (no duplicate enchants per net):
    - **Main Ladder:** `Twine` `5,000 C` • `Rope` `12,000 C` • `Reed` `40,000 C` • `Bamboo` `175,000 C` • `Iron` `600,000 C` • `Steel` `1,800,000 C` • `Silver` `5,000,000 C`.
    - **Side Nets:** `LanternNet` `45,000 C` • `TideNet` `120,000 C` • `BubbleNet` `200,000 C` • `MagnetNet` `350,000 C` • `StormNet` `900,000 C` • `NightNet` `1,200,000 C` • `ChainNet` `2,400,000 C` • `GoldenNet` `7,500,000 C`.
- **Enchant Pool (`6` Passive Perks & Weights):**
  - `SwiftMesh` *(W = 20)*: `-6%` bite interval during soaking
  - `LongLine` *(W = 20)*: `+4` studs cast reach
  - `DeepSinker` *(W = 16)*: `+0.08x` luck in `Bluewide`, `DeepReef`, and `SunkenReach`
  - `GildedThread` *(W = 16)*: `+20%` mutation roll chance
  - `HeavyHaul` *(W = 16)*: `+2` net haul capacity
  - `AutoSellWeave` *(W = 12)*: automatically sells **unmutated `Common` and `Uncommon`** catches at haul completion (`SellCount` / `SellCoins` tasks still advance) while keeping **all mutated catches and `Unusual+` rarities** safe in the bag.

> [!NOTE] Design Rule (Merged from Legacy Upgrade Audit)
> All net stat upgrades, enchant slots, and boat upgrades are strictly **per-net** (`netUpgrades[netId]`, `netEnchants[netId]`) and **per-boat** (`boatUpgrades[boatId]`) inside `UpgradesConfig` and `EnchantsConfig`—preventing global stat carryover that would trivialize newly purchased higher-tier gear.

---

## 2. Reserved Net & Boat Roadmap (Update 1+)

### Main Net Ladder Overview (Launch + Reserved Tiers)
| # | Net | Rarity cap | Capacity | Status |
|---|---|---|---|---|
| 1 | Twine Net | Common | 5 | Launch |
| 2 | Rope Net | Uncommon | 8 | Launch |
| 3 | Reed Net | Unusual | 11 | Launch |
| 4 | Bamboo Net | Fine | 14 | Launch |
| 5 | Iron Net | Rare | 18 | Launch |
| 6 | Steel Net | Double Rare | 23 | Launch |
| 7 | Silver Net | Super Rare | 30 | Launch |

Reserved for Update 1+ tiers: Coral, Pearl, Starweave, Ancient (and `GhostNet` side net).

### Reserved Net Stats & Extras (Update 1+)
| Stat | Effect | Status |
|---|---|---|
| Size, Reach, Haul Speed, Luck | Core launch stat upgrades (`netUpgrades`) | **Launch** |
| Auto-sell | Sends unmutated Common/Uncommon catches straight to market on haul | **Launch (`AutoSellWeave` enchant)** |
| Mesh | Finer mesh catches smaller, rarer fish | Reserved (Update 1+) |
| Strength | Resists big fish tearing the net | Reserved (Update 1+) |
| Durability | Net wears down in dangerous zones and needs repair | Reserved (Update 1+) |
| Sink speed | Reaches deeper water faster | Reserved (Update 1+) |
| Crafting | Combine fish parts and materials for unique nets | Reserved (Update 1+) |

### Special Nets Summary (`8` Active, Remaining Update 3+)
- **Active (`NetConfig`):** `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet` (dynamic `RarityCapRank` matching best owned main-ladder net; upgradeable per-net in `UpgradesConfig`).
- **Reserved (Update 3+):** `GhostNet`, Frost, Coral, Moss special nets.

---

## 3. Boats Roadmap (`BoatConfig` + Reserved Update 1+ Vessels)

| # | Boat | Speed | Hull | Cargo | Range | Net slots | Unlock | Status |
|---|---|---|---|---|---|---|---|---|
| 1 | Rowboat | 2 | 2 | 2 | 1 | 1 | Sunny Island | Launch |
| 2 | Dinghy | 3 | 2 | 3 | 2 | 1 | Sunny Island / Harbor | Launch |
| 3 | Coastal Sailboat (`Sailboat`) | 4 | 3 | 3 | 3 | 2 | Lantern Harbor | Launch |
| 4 | Canoe | 4 | 2 | 2 | 3 | 1 | River zone | Reserved (Update 1+) |
| 5 | Fishing Skiff | 5 | 4 | 5 | 4 | 2 | Mid game docks | Launch |
| 6 | Trawler | 4 | 6 | 8 | 5 | 3 | Mid/Late docks | Launch |
| 7 | Speedboat | 8 | 3 | 3 | 5 | 2 | Mid game | Reserved (Update 1+) |
| 8 | Catamaran | 6 | 6 | 6 | 6 | 3 | Reef and beyond | Reserved (Update 1+) |
| 9 | Storm Cutter | 7 | 8 | 6 | 7 | 3 | Storm zones | Reserved (Update 3+) |
| 10 | Ice Breaker | 5 | 9 | 7 | 8 | 3 | Cold waters | Reserved (Update 3+) |
| 11 | Deep Diver | 6 | 9 | 7 | 9 | 4 | Trench and wrecks | Reserved (Update 3+) |
| 12 | Galleon (`LanternGalleon`) | 7 | 10 | 10 | 10 | 5 | End-game trophy | Launch |

### Signature Boat Perks & Reserved Updates
- **Active (`BoatConfig.PassivePerk` while boat-fishing):** `Sailboat` (`+0.06x` luck), `FishingSkiff` (`-8%` bite interval), `Trawler` (`+3` haul capacity), `LanternGalleon` (`+0.12x` Dusk/Night luck & `+35%` `Lantern` mutation weight).
- **Reserved Boat Upgrades (Update 1+):** Hull plating, Fuel/sail range tank, extra Net rig slot, and `Speedboat` sprint burst perk.
- **Boat Cosmetics & Travel Notes:** Boat Trim cosmetics supported via [[Cosmetic Shop]]; Set-Course Auto-Sail scales with upgraded `Engine` multipliers; Fast-Travel Docks link `SunnyIsland` and `LanternHarbor`.
- **Home Dock Additions (Update 1+):** Additional Showcase slots beyond 3, dock furniture/lights/plants, extra dock plots, and relax items (`hammock, campfire, music`).

---

## 4. Pacing & Pricing Formula (`UpgradesConfig`)
- **Upgrade Price Formula:** `math.max(250, math.floor(BasePrice * CostMult * (1.5 ^ currentLevel) / 250 + 0.5) * 250)`.
- **Active Launch Footprint:** All **7 main ladder nets**, **8 Special Side Nets**, **6 drivable boats**, **6 Net Enchants (1–3 slots)**, and **`ShowcasePools` (Lv. 0–5, +1/Rebirth)** are active in `src/ReplicatedStorage/Shared/`.
- **First-Hour Pacing:** First `TwineNet` upgrade within ~5 minutes (`2,500–3,500 C`), capped at Lv. 2 so advancing to `Rope Net` (`24,000 C`) feels natural; reaching `LanternHarbor` within ~30–45 minutes.
- **Observed Fresh-Profile Comparison (2026-12-13):** The 45-minute Easy/Auto run reached Lantern Harbor at `14m26s`, Reed Net at `21m36s`, and Bamboo Net at `39m14s`. A natural Glowtide Surge, Book/task rewards, and a `+109,000 C` Day-1 weekly payout influenced the pace. This is faster than the current Lantern Harbor target, but one run does not establish a typical rate; review intended pacing before changing prices or rewards. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
- **AFK vs Active Balance:** Easy mode delivers steady ~40% baseline efficiency while active Challenge casts, Hotspots, and Trophy schools reward active play.
