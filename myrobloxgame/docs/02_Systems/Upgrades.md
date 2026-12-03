---
title: Upgrades
status: active
area: systems
updated: 2026-12-03
---

# Upgrades

Three upgrade families: **nets**, **boats**, and the **home dock** (plus Coin-purchased **Bait & Chum** consumables under `[[Economy and Showcase System]]`). See [[Sprint Board]], [[Net Progression and Shop]], [[Boats and Travel]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

## General Rules
- Upgrade costs rise about **1.5x per level** (rounded to the nearest `50 C`).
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
  - **Rope Net** (`Rope`): Max **Lv. 3** (`2.2x` base price) — upgrade cap nudges players toward **Reed Net**.
  - **Reed Net** (`Reed`): Max **Lv. 4** (`4.5x` base price) — upgrade cap nudges players toward **Bamboo Net**.
  - **Bamboo Net** (`Bamboo`): Max **Lv. 5** (`9.0x` base price) — upgrade cap nudges players toward **Iron Net**.
  - **Iron Net** (`Iron`): Max **Lv. 6** (`18.0x` base price) — upgrade cap nudges players toward **Steel Net**.
  - **Steel Net** (`Steel`): Max **Lv. 7** (`36.0x` base price) — upgrade cap nudges players toward **Silver Net**.
  - **Silver Net** (`Silver`): Max **Lv. 8** (`72.0x` base price).
  - **Special Side Nets (`IsSpecial = true`):** **Lantern Net** (Max **Lv. 4**, `5.0x`), **Night Net** (Max **Lv. 5**, `8.0x`), **Tide Net** (Max **Lv. 5**, `10.0x`), **Bubble Net** (Max **Lv. 5**, `12.0x`), **Magnet Net** (Max **Lv. 6**, `16.0x`), **Storm Net** (Max **Lv. 6**, `22.0x`), **Chain Net** (Max **Lv. 6**, `26.0x`), **Golden Net** (Max **Lv. 7**, `32.0x`).

| Stat ID | Display Name | Effect / Level | Base Price (Twine Lv. 1) | Twine (Cap Lv. 2) | Rope (Cap Lv. 3) | Reed (Cap Lv. 4) |
|---|---|---|---|---|---|---|
| `Size` | Net Size | `+1` haul capacity / lv | `700 C` | `700` → `1,050` | `1,550` → `2,300` → `3,450` | `3,150` → `4,750` → `7,100` → `10,650` |
| `Reach` | Cast Reach | `+3` studs reach / lv | `500 C` | `500` → `750` | `1,100` → `1,650` → `2,500` | `2,250` → `3,400` → `5,050` → `7,600` |
| `HaulSpeed` | Haul Speed | `-5%` bite interval & `-6%` haul duration / lv (min `0.8s` / `0.6s`) | `650 C` | `650` → `1,000` | `1,450` → `2,150` → `3,200` | `2,950` → `4,400` → `6,600` → `9,900` |
| `Luck` | Net Luck | `+0.04x` rarity/mutation luck / lv | `600 C` | `600` → `900` | `1,300` → `2,000` → `2,950` | `2,700` → `4,050` → `6,100` → `9,100` |

### 1B. Per-Boat Upgrades (`boatUpgrades[boatId][upgradeId]`)
- **Where:** Sunny Island Marina & Lantern Harbor Boat Dock (`Upgrades` tab), applying per-boat to each owned boat (drive/cargo/cabin bonuses reflect the currently equipped/driven boat).
- **Tier Caps & Cost Multipliers (+1 max level per Rebirth):**
  - **Rowboat** (`Rowboat`): Max **Lv. 2** (`1.0x` base price) — upgrade cap nudges players toward **Dinghy**.
  - **Dinghy** (`Dinghy`): Max **Lv. 4** (`2.2x` base price) — upgrade cap nudges players toward **Coastal Sailboat**.
  - **Coastal Sailboat** (`Sailboat`): Max **Lv. 5** (`5.0x` base price) — upgrade cap nudges players toward **Fishing Skiff**.
  - **Fishing Skiff** (`FishingSkiff`): Max **Lv. 6** (`11.0x` base price) — upgrade cap nudges players toward **Trawler**.
  - **Trawler** (`Trawler`): Max **Lv. 7** (`24.0x` base price) — upgrade cap nudges players toward **Galleon**.
  - **Galleon** (`LanternGalleon`): Max **Lv. 8** (`52.0x` base price).

| Upgrade ID | Display Name | Effect / Level | Base Price (Rowboat Lv. 1) | Rowboat (Cap Lv. 2) | Dinghy (Cap Lv. 4) |
|---|---|---|---|---|---|
| `Engine` | Engine & Oars | `+8%` Top & Reverse Speed, `+6%` Turn Rate / lv | `1,200 C` | `1,200` → `1,800` | `2,650` → `3,950` → `5,950` → `8,900` |
| `CargoHold` | Cargo Hold | `+15` Bag Capacity while equipped / lv | `1,000 C` | `1,000` → `1,500` | `2,200` → `3,300` → `4,950` → `7,450` |
| `Cabin` | Cabin Comfort | `+0.04x` Luck & `-4%` Bite Interval while boat-fishing / lv | `1,100 C` | `1,100` → `1,650` | `2,400` → `3,650` → `5,450` → `8,150` |

### 1C. Home Dock Showcase Pools (`showcaseUpgradeLevel`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab, under Home Dock section).
- **Effect:** `ShowcasePools` (base Lv. `0 → 5`, plus `+1` max level per Rebirth) increases all Showcase Slots' passive Coins/min yield and maximum storage cap by `+10%` per level (up to `+50%` base, scaling higher after Rebirth), recomputed live when upgraded and persisted for offline accrual.
- **Cost (~1.5x scaling from `1,200 C`):** `1,200` → `1,800` → `2,700` → `4,050` → `6,100 C` (and continued `1.5x` scaling for Rebirth-unlocked levels).

### 1D. Per-Net Enchant Slots (`EnchantsConfig`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab), applying per-net to the currently equipped net.
- **Slot Caps by Net Tier:**
  - `Twine`, `Rope`: **1 slot** max
  - `Reed`, `Bamboo`, & all 8 Special Side Nets (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`): **2 slots** max (`BubbleNet` `13,000 C`, `StormNet` `22,000 C`, `ChainNet` `26,000 C`)
  - `Iron`, `Steel`, `Silver`: **3 slots** max
- **Sequential Unlock & Roll Costs:**
  - Unlocking Slot 1 (`2,500 C`), Slot 2 (`18,000 C`), and Slot 3 (`85,000 C`).
  - Rolling or rerolling an unlocked slot scales by net tier (`1,000 C` on `Twine` up to `65,000 C` on `Silver`) and excludes enchants already equipped on other slots of the same net (no duplicates per net).
- **Enchant Pool (`6` Passive Perks):**
  - `SwiftMesh`: `-6%` bite interval
  - `LongLine`: `+4` studs cast reach
  - `DeepSinker`: `+0.08x` luck in `Bluewide`, `DeepReef`, and `SunkenReach`
  - `GildedThread`: `+20%` mutation roll chance
  - `HeavyHaul`: `+2` net haul capacity
  - `AutoSellWeave`: automatically sells **unmutated `Common` and `Uncommon`** catches at haul completion (`SellCount` / `SellCoins` tasks still advance) while keeping **all mutated catches and `Unusual+` rarities** safe in the bag.

---

## 1. Net Upgrades Roadmap

### Main Net Ladder (one net per rarity tier)
Each net has a **rarity cap**, the highest tier it can catch. Higher nets still catch lower fish, but tier odds shift toward rare fish.

| # | Net | Rarity cap | Capacity | Status |
|---|---|---|---|---|
| 1 | Twine Net | Common | 5 | Launch |
| 2 | Rope Net | Uncommon | 8 | Launch |
| 3 | Reed Net | Unusual | 11 | Launch |
| 4 | Bamboo Net | Fine | 14 | Active |
| 5 | Iron Net | Rare | 18 | Active |
| 6 | Steel Net | Double Rare | 23 | Active |
| 7 | Silver Net | Super Rare | 30 | Active |

Reserved for later tiers: Coral, Pearl, Starweave, Ancient.

### Net Stats (Full Design Reference)
| Stat | Effect | Status |
|---|---|---|
| Size | More fish per haul | **Launch** |
| Reach | Longer cast range | **Launch** |
| Haul speed | Shorter wait between casts & faster haul | **Launch** |
| Luck | Small boost to rare-fish & mutation odds | **Launch** |
| Mesh | Finer mesh catches smaller, rarer fish | Reserved (Update 1+) |
| Strength | Resists big fish tearing the net | Reserved (Update 1+) |
| Durability | Net wears down in dangerous zones and needs repair | Reserved (Update 1+) |
| Sink speed | Reaches deeper water faster | Reserved (Update 1+) |
| Auto-sell | Sends unmutated Common/Uncommon catches straight to market on haul | **Active (`AutoSellWeave` enchant)** |

### Net Extras
- **Crafting:** combine fish parts and materials for unique nets *(Reserved — Update 1+)*.
- **Enchant slots:** **Active (`EnchantsConfig`)** — 1 to 3 passive perks per net (`Twine`/`Rope`: 1, `Reed`/`Bamboo`/Special nets: 2, `Iron`/`Steel`/`Silver`: 3).
- **Cosmetics:** net colors, floaters, cast trails *(Net Skins supported via [[Cosmetic Shop]])*.

### Special Nets *(8 Active, Remaining Update 3+)*
- **Active (`NetConfig`):** `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet` (dynamic `RarityCapRank` matching best owned main-ladder net; upgradeable per-net in `UpgradesConfig`).
- **Reserved (Update 3+):** Ghost, Frost, Coral, Moss. Each is strong in its niche and matches your highest earned net rarity cap.

---

## 2. Boat Upgrades Roadmap

### Boats (rated 1 to 10)
| # | Boat | Speed | Hull | Cargo | Range | Net slots | Unlock | Status |
|---|---|---|---|---|---|---|---|---|
| 1 | Rowboat | 2 | 2 | 2 | 1 | 1 | Start (Sunny Island) | Launch |
| 2 | Dinghy | 3 | 2 | 3 | 2 | 1 | Sunny Island / Harbor | Launch |
| 3 | Sailboat | 4 | 3 | 3 | 3 | 2 | Lantern Harbor | Active |
| 4 | Canoe | 4 | 2 | 2 | 3 | 1 | River zone | Reserved (Update 1+) |
| 5 | Fishing Skiff | 5 | 4 | 5 | 4 | 2 | Mid game | Active |
| 6 | Trawler | 4 | 6 | 8 | 5 | 3 | Mid/Late game | Active |
| 7 | Speedboat | 8 | 3 | 3 | 5 | 2 | Mid game | Reserved (Update 1+) |
| 8 | Catamaran | 6 | 6 | 6 | 6 | 3 | Reef and beyond | Reserved (Update 1+) |
| 9 | Storm Cutter | 7 | 8 | 6 | 7 | 3 | Storm zones | Reserved (Update 3+) |
| 10 | Ice Breaker | 5 | 9 | 7 | 8 | 3 | Cold waters | Reserved (Update 3+) |
| 11 | Deep Diver | 6 | 9 | 7 | 9 | 4 | Trench and wrecks | Reserved (Update 3+) |
| 12 | Lantern Galleon | 7 | 10 | 10 | 10 | 5 | End game trophy | Active |

### Boat Upgrades (Full Design Reference)
| Upgrade | Effect | Status |
|---|---|---|
| Engine | More speed & turn responsiveness | **Launch** |
| Cargo hold | More bag storage | **Launch** |
| Cabin | Comfort perks: luck & soak bite boost while boat-fishing | **Launch** |
| Hull plating | More hull strength | Reserved (Update 1+) |
| Fuel or sail tank | More range | Reserved (Update 1+) |
| Net rig | Extra net slot, up to the boat's cap | Reserved (Update 1+) |

### Signature Boat Perks (4 Active, Remaining Update 1+)
- **Active (`BoatConfig.PassivePerk`, active while boat-fishing):**
  - `Sailboat`: `+0.06x` luck while boat-fishing
  - `FishingSkiff`: `-8%` bite interval while boat-fishing
  - `Trawler`: `+3` haul capacity while boat-fishing
  - `LanternGalleon`: `+0.12x` luck at Dusk/Night & `+35%` `Lantern` mutation weight while boat-fishing
- **Reserved (Update 1+):** `Speedboat` sprint burst.

### Boat Cosmetics & Travel Notes
- Boat Trim cosmetics supported via [[Cosmetic Shop]]; crew pet slots & paint/sails/flags reserved.
- Early waters are safe: no damage, can't get lost or sink. Hazards, fog/currents, and storm hull requirements begin in mid zones (Update 1+).
- **Set-Course Auto-Sail** scales with each boat's upgraded `Engine` speed & turn multipliers, and **Fast-Travel Docks** provide free instant dock-to-dock travel between Sunny Island Marina and Lantern Harbor Dock.

---

## 3. Home Dock Upgrades
- **Showcase pools:** **Launch (`ShowcasePools` Lv. 0→5)** — start with 3 slots, upgrade yield & storage cap (+10%/lv, capped so passive income complements active play). Expanding beyond 3 slots reserved for Update 1+.
- **Decor:** furniture, lights, plants *(Reserved — Update 1+)*.
- **Plots:** extra dock plots / comfort pass *(Reserved — Update 1+)*.
- **Relax items:** hammock, campfire, music *(Reserved — Update 1+)*.

---

## Pacing Targets (tune in playtest)
- All **7 main ladder nets**, **6 Special Side Nets**, **6 active boats**, and **per-net Enchant Slots (`1`–`3`)** are active in shared configs (`NetConfig`, `BoatConfig`, `UpgradesConfig`, `EnchantsConfig`).
- First Twine Net upgrade in about 5 minutes of play (`500–700 C`), capped at Lv. 2 so buying Rope Net feels natural.
- Second zone (`Lantern Harbor`) worth visiting by 30 to 45 minutes.
- AFK earns about 40% of active play.
- If pacing runs long, lower prices or raise haul size, not both.
