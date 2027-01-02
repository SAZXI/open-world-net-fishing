---
title: Economy and Showcase System
status: active
area: systems
updated: 2026-12-27
---

# Economy and Showcase System

> **Plot 01 pilot:** One glass-front aquarium presents the existing three logical showcase slots. The owner can add, swap, or remove fish; visitors can view the display. The owner-only bench opens the existing Nets menu, and the 20-fish Fish Crate transfers existing fish between the bag and player storage. Pilot runtime and rejoin tests remain open. See [[Current Build and Next Steps]] and [[RemoteEvent Contracts]].

> **Revised base design (not implemented):** Keep the Aquarium, Net Bench and Fish Crate. The owner sign beside the centered entrance gives visitors a read-only career profile; plots are still assigned on join, not claimed from the sign. Cosmetic equipping and net crafting are future Net Bench functions. Separate space is reserved for relic crafting (Update 1) and pets (Update 2). See [[Sunny Island Player Base Layout Study]].

## 1. Overview & Launch Scope
Players convert hauled catches into **Coins** at Sunny Island's and Lantern Harbor's Fish Markets, display prize catches inside **3 Showcase Slots** on Sunny Island's west promenade for passive Coin income, buy Coin-only **Bait & Chum** consumables, track server crowns on **Career Record Boards**, and capture clean shots in **Photo Mode**. See [[Concept_Summary]], [[Rarity_Tiers]], [[Upgrades]], [[Fishing License]], [[Monetization]], [[Net Casting System]], [[Fish Spawner System]], [[Sunny Island]], [[Lantern Harbor]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

- **Server Authority:** `PlayerInventoryService` owns player coins, caught fish instances, showcase slot states, bait charges, and career records.
- **World Anchors:** Wired to `SunnyIsland.ReservedPads.SellingNpcPad`, `LanternHarbor` `HarborFishBuyerPad`, `SunnyIsland.ReservedPads.ShowcaseSlots` (`Slot1`–`Slot3`), and both `RecordBoardPad` installations (`SunnyIsland` & `LanternHarbor`).

---

## 2. Server-Authoritative Inventory & Coins (`PlayerInventoryService`)
- **Coins:** Stored server-side (`coins: number`, starting at `0`), mirrored to `leaderstats.Coins` (`IntValue`) and the top-right `CoinPill`.
- **Dynamic Fish Bag Capacity:** Base `100` slots, expanded permanently by `+2` per peak Fishing License level (`100 + (highestLicenseLevel - 1) * 2`, up to `198` at Lv. 50) plus equipped boat `CargoHold` upgrades (`+15/lv`). Wired into `NetCastingService`'s pre-cast `INVENTORY_FULL` check and `AutoSellWeave` enchant flow.
- **Showcased Fish Separation:** Placing a fish into a showcase slot moves it from the active bag into `showcase[slotIndex]`, guaranteeing **Sell All** never sells displayed fish.

### `FishInstance` Data Structure
| Field | Type | Description |
|---|---|---|
| `uid` | `string` | Unique server-generated GUID assigned when a haul commits. |
| `fishId` | `string` | Species ID matching `FishConfig` (`65` active species). |
| `rarity` | `string` | Any of the `7` active tiers (`"Common"` through `"SuperRare"`). |
| `weight` | `number` | Weight in kg (rounded to 2 decimal places). |
| `sizeTier` | `string` | Size tier ID (`"Small" \| "Normal" \| "Big" \| "Huge" \| "Colossal"`). |
| `oddsDenom` | `number` | Rounded catch prestige denominator (`1 in X` = `rarity × mutation × size`). |
| `mutations` | `string[]` | Zero to two mutations across the `10`-mutation pool (`Gold`, `Bubble`, `Moss`, `Frost`, `Lantern`, `Coral`, `Storm`, `Star`, `Shadow`, `Rainbow`). |
| `value` | `number` | Authoritative server-calculated sell value in Coins (`+5x` scale). |

---

## 3. Fish Buyer NPCs & Market Modal (`MarketModal`)
- **World Anchors:** **Fishmonger** at `SunnyIsland.ReservedPads.SellingNpcPad` (`SellingNpcAnchor`) and **Harbor Fish Buyer** at `LanternHarbor` (`HarborFishBuyerPad`), both with `ProximityPrompt` (`ActionText = "Open Market"`, `HoldDuration = 0`, `MaxActivationDistance = 10`).
- **Market UI (`Sell` | `Nets` | `Upgrades`):** Sleek dark frosted modal matching `NetHudController`'s pill aesthetic (auto-closes if the player walks `> 16` studs away):
  - **Sell Tab:** Bag count (`N / bagCapacity`), total bag value, scrollable catch list sorted highest value first, row selection, **`Sell Selected (N • X C)`**, and **`Sell All (Y C)`**.
  - **Nets & Upgrades Tabs:** Zone-stocked net purchases ([[Net Progression and Shop]]), per-net upgrades & Enchant Slots (`1`–`3`), Showcase Pool upgrades (`[[Upgrades]]`), and Bait & Chum packs (§5).
- **Server Validation:** Verifies alive player, `<= 16` stud proximity to a Fish Buyer / Market anchor, `0.3s` per-player debounce, server-recomputed `FishInstance.value`, removes sold fish, increments `coins`, updates Daily/Weekly sell counters, and fires `EconomyStateChanged` + `SellCompleted`.

---

## 4. 3 Showcase Slots (`Slot1`–`Slot3` on West Promenade)
- **World Wiring:** Bound to `Workspace.SunnyIsland.ReservedPads.ShowcaseSlots.Slot1`–`Slot3` (`SlotIndex = 1 | 2 | 3`).
- **Personal-View Cozy Design:** Each player owns their own 3 showcase slots server-side. The client renders the local player's showcased fish gently floating over each `PoolWater` basin (size-scaled species silhouette by `SizeTier.VisualScale`, mutation color/shimmer, and a clean `220×48` `BillboardGui` showing size + fish name, mutations, compact `Coins/sec`, `1 in X` odds, and claimable `storedCoins`) so players never compete for starter pads.
- **Slot Interaction (`ProximityPrompt` per slot, `MaxActivationDistance = 9`):**
  - **Empty Slot:** Opens a compact Fish Picker modal sorted descending by Showcase `rate` → `oddsDenom` → `value` → `weight` to place any fish from the active bag (`SetShowcaseSlot`).
  - **Occupied Slot:** Opens a minimal Slot Action bar with **`Claim +X C`** (enabled when `storedCoins > 0`), **`Swap Fish`**, and **`Remove`**.

### Passive Income, Upgrades & Auto-Claim Safety (`Coins/sec`)
- **Odds-Linked Passive Rate (Value-Proportional, Uncapped):** Base passive rate scales directly with each fish's `1 in X` catch odds (`oddsDenom` from species `BaseOddsDenom × mutation × size`, with `Small.OddsDenom = 0.85` so smaller fish scale down cleanly and `FishConfig.ComputeCatchOdds` fallback if absent): `baseRate = math.max(1, math.floor(2.0 * (oddsDenom ^ 0.885) + 0.5))` up to `1 in 5,000`, with a smooth `^0.45` taper above `5,000` (`baseAt5k * ((oddsDenom / 5000) ^ 0.45)`) so trophy mutated catches stay exciting without breaking endgame pacing. Final rate applies `UpgradesConfig.GetShowcaseYieldMultiplier(showcaseUpgradeLevel)` (`1 + 0.10 * level`), accrued every `PASSIVE_TICK_SECONDS = 2` online and per second offline clamped to `SHOWCASE_MAX_OFFLINE_SECONDS = 86400` (`24h`), with `maxStoredCoins = math.max(500, rate * 2400)` (`SHOWCASE_CAP_SECONDS = 2400`, a `40`-minute fill window).
- **Sample Odds → Base Showcase Rates (Lv. 0 `ShowcasePools`):**
  - `Minnow`, `Normal` (`1 in 2`): **`4 C/sec`** (cap `9,600 C`)
  - `Goby`, `Small` (`1 in 5`) / `Normal` (`1 in 6`): **`8 C/sec`** / **`10 C/sec`**
  - `Carp`, `Normal` (`1 in 11`): **`17 C/sec`** (cap `40,800 C`)
  - `Sturgeon`, `Normal` (`1 in 620`): **`592 C/sec`** (cap `1,420,800 C`)
  - `Coelacanth`, `Normal` (`1 in 5,000`): **`3,755 C/sec`** (cap `9,012,000 C`)
  - `Huge Star KelpEel` (`1 in 144,210`): **`17,046 C/sec`** (cap `40,910,400 C`)
  - `Rainbow Coelacanth` (`1 in 500,000`): **`29,828 C/sec`** (cap `71,587,200 C`)
- **Showcase Pools Upgrade & Rebirth Sync:** `ShowcasePools` Lv. `0 → 5` (`+1` max level per Rebirth) multiplies yield rate and scales storage cap proportionally (`rate * 2400`). Both `BuyShowcaseUpgrade` and `PerformRebirth` recompute occupied slot rates/caps immediately while preserving existing `storedCoins` up to the new cap ([[Upgrades]]).
- **Auto-Claim on Swap/Remove:** Swapping or removing a showcased fish automatically claims any uncollected `storedCoins` into the player's `coins` balance so earned passive income is never lost.

---

## 5. Coin-Purchased Bait & Chum (`BaitConfig`)
Players can buy **Coin-only consumables** inside `MarketModal`'s `Upgrades` tab (`Bait & Chum` section) when within `16` studs of the Fish Market or Gear Stall (`BuyBait`), and equip or unequip owned charges anywhere (`EquipBait`):
- **Active Bait Lineup (`BaitConfig`, max `50` charges per type):**
  - `QuickChum` (`4,500 C`, `15` charges): `-10%` bite interval & `+0.06x` luck.
  - `TideLure` (`12,000 C`, `12` charges): `+0.30x` luck & `2.0x` `Coral`/`Bubble` mutation weight boost.
  - `LanternOil` (`35,000 C`, `10` charges): `+0.25x` luck & `Lantern`/`Star`/`Gold` mutation weight boost.
  - `PredatorChum` (`85,000 C`, `10` charges): `+0.28x` luck & `2.0x` weight toward `IsResisting` predator species.
- **Charge Consumption:** `NetCastingService` consumes `1` charge of the player's `equippedBaitId` whenever a completed haul commits `>= 1` catch (`ConsumeEquippedBaitCharge`). Empty stacks automatically clear `equippedBaitId`.

---

## 6. Career Record Boards (`RecordBoardService` + `RecordBoardUiController`)
- **World Anchors (`RecordBoardAnchor`):** Greybox wooden boards on `SunnyIsland.ReservedPads.RecordBoardPad` (`(-11.0, 3.5, -4.0)` facing `+Z`) and `LanternHarbor.ReservedPads.RecordBoardPad` (`(12.0, 4.0, -511.5)` facing `+Z`) displaying live `SurfaceGui` server highlights and a `RecordBoardPrompt` (`ActionText = "View Records"`, `MaxActivationDistance = 12`, auto-close `> 16` studs).
- **Zero DataStore Schema Churn:** `RecordBoardService` aggregates live session highlights strictly in memory from connected players' existing `PlayerProfile_v1.records`, `fishBook`, and `license` via `PlayerInventoryService.GetCareerBoardSummary` (broadcasts throttled `>= 2.0s`).
- **Modal Tabs:**
  - **`My Records`:** Displays License rank & Rebirths, dynamic Fish Book % (`discovered / #FishConfig.Order`), total hauls, total catches, perfect Challenges, heaviest catch, and best value catch.
  - **`Server Board`:** Displays the **4 Server Crowns** (`Heaviest`, `Best Catch`, `Most Perfects`, `Fish Book` — deterministic lowest-`UserId` tie-breaker) plus Top-5 live server standings.

---

## 7. Photo Mode (`PhotoModeController`)
- **Toggle:** Bottom-right **`Photo [P]`** pill (`PhotoModeHUD`, `DisplayOrder = 40`, placed cleanly left of `ShopPill`) or keyboard **`P`**.
- **Safe Hide & Restore:** Snapshots every other `PlayerGui` `ScreenGui.Enabled` state (plus `ChildAdded` while active), standard `CoreGui` visibility (`PlayerList`, `Backpack`, `Chat`, `EmotesMenu`), and `Camera.FieldOfView`, sets `PhotoModeActive = true` on `LocalPlayer` (suppressing `NetInputController` casts and hiding `NetAimPreview`), and restores everything cleanly on **`P`**, **`Esc`**, **`Exit`**, or `CharacterRemoving`.
- **Framing Strip:** Bottom bar provides `FOV -` / `Reset` / `FOV +` (`50°–85°`), **`Hide Bar [H]`** (or **`Hide Bar`** on touch-only devices, tap anywhere to restore) for 100% UI-free captures, and **`Exit [P]`** (or **`Exit`** on touch-only devices).

---

## Phase 2 RNG & Bait/Progression Economy Verification (2026-12-13)

Reproducible in-repo model: `tools/phase2_rng_economy_sim.py` (`py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`). Parses live configs directly from `src/ReplicatedStorage/Shared/*.luau` and runs `18/18` startup parity checks against `FishSpawnerService.luau` and `NetCastingService.luau` (verified bit-for-bit identical across repeated `--seed 42` runs).

> [!NOTE] Analytical Model vs. Live Runtime
> These figures are **analytical / Python MT19937 model estimates** derived from current Luau configs and server formulas—separate from Play Solo spot observations (`Twine` `SunnyIsland` Challenge hauls: `9,920 C` Perfect / `2,308 C` Good / `1,872 C` Miss / `1,331 C` Timeout). Passing the Python simulation validates config weights and math, **not** Roblox's live `Random.new()` server runtime or multi-player shadow contention.

### 1. RNG Distribution Audit (`N = 200,000`, `seed = 42` & cross-check `seed = 123`)
- **Zones (Open-Water `0.75x` & Shadow `1.35x` non-Common boost):** All 6 zones passed chi-square goodness-of-fit (`p = 0.141–0.760`, `max|z| <= 1.47`).
- **Size Tiers (`Luck = 1.0, 1.5, 2.2`, Trophy `Big+`):** Matched analytical weights across both seeds (initial `seed = 42` `Luck = 2.2` variance `p = 0.002` resolved cleanly on `seed = 123` with `p = 0.685, max|z| = 1.21`).
- **Mutations & Dual-Mutation Gate:** Verified `luck >= 1.25` dual-mutation unlock (`0.000%` dual at `Luck = 1.0` Easy; `0.753%` obs vs `0.801%` exp at `Luck = 1.30` Easy, `p = 0.885`; `14.805%` obs vs `14.973%` exp on `Silver` Perfect `Luck = 2.65`, `p = 0.189`), `rareTilt` on `Weight <= 16` mutations, `PredatorChum` `1.75x` `IsResisting` species weight, and exact sequential pity (`N = 100,000`).

### 2. Recalculated Bait Economy (Current `BaitConfig.luau`)
- **Current Source Costs & Charge Rule:** `QuickChum` (`6,000 C / 15 = 400 C/haul`, `0.85x` interval), `TideLure` (`12,000 C / 12 = 1,000 C/haul`, `+0.14` luck, `1.6x` Coral/Bubble), `LanternOil` (`21,000 C / 10 = 2,100 C/haul`, `+0.10` luck, `2.2x` Lantern / `1.8x` Star / `1.5x` Gold), `PredatorChum` (`32,500 C / 10 = 3,250 C/haul`, `+0.12` luck, `1.75x` `IsResisting`). `NetCastingService` consumes `1` charge per completed haul with `>= 1` catch (including empty-soak pity catches; `0` charges on cancelled/rejected casts).
- **Corrected Findings (Supersedes Stale `350–2,200 C` Scratch Estimate):**
  - **Early Game (`Twine`–`Rope`) Is Properly Cost-Gated:** On `Twine@SunnyIsland`, all 4 baits are **net-negative** in `EasyOpen` (`QuickChum -125 C/min`, others `-4.6k` to `-15.2k C/min`); only `QuickChum` is modestly positive in `EasyShadow` (`+736 C/min`, `+38.1%` ROI) and `ChallengePerfect` (`+1,822 C/min`, `+63.4%` ROI). `TideLure`, `LanternOil`, and `PredatorChum` remain net-negative through `Rope@LanternHarbor` and reach break-even around `Reed@Driftshore` (`ChallengePerfect`) / `Bamboo@Bluewide` (`EasyShadow`).
  - **`QuickChum` Is NOT Strictly Dominant:** While `QuickChum` leads net profit across `Easy` modes (`+23.6k` at `Reed` → `+1.11M C/min` at `Silver` `EasyShadow`), `NetCastingService`'s **`0.65s` interval floor** caps `QuickChum` on `Silver@SunkenReach` `ChallengePerfect` (`0.6875s → 0.65s`), where **`PredatorChum` (`+824,785 C/min`)** and **`LanternOil` (`+706,866 C/min`)** both beat `QuickChum` (`+650,361 C/min`). On an upgraded `Silver` net (`0.85x` interval), `QuickChum` yields **`-1,015 C/min` (`-100%` ROI)** in `ChallengePerfect`, while `PredatorChum` nets `+907,616 C/min`.
  - **`TideLure` Lacks a Coin-Farming Niche:** Across every tested stage and mode, `TideLure` never ranks #1 in net profit (useful primarily for targeted `Coral`/`Bubble` collection).

### 3. Main Ladder EPM (No Bait, Exact Server Formulas) & Open Design Options
- **Rebalanced 2026-12-19 Main Ladder Verification (`seed = 42`, `N = 200,000`, `18/18` parity checks passed):** `Twine → Rope` (`30K`, `3.1m` ES / `0.8m` Perf) → `Reed` (`160K`, `7.9m` / `2.5m`) → `Bamboo` (`950K`, `10.8m` / `3.3m`) → `Iron` (`4.2M`, `15.0m` / `4.7m`) → `Steel` (`16.5M`, `18.2m` / `6.5m`) → `Silver` (`60M`, `27.7m` / `9.6m`); **`82.9m` EasyShadow / `27.4m` ChallengePerfect** total stock unlock time (excluding Showcase, baits, and quests). `TideLure` (`+212.5%` ROI at `Bamboo@Bluewide`), `LanternOil` (`+492.9%` at `Iron@DeepReef`), and `PredatorChum` (`+795,042 C/min` #1 at `Silver@SunkenReach`) all deliver strong positive ROI in their target tiers.
- **Observed Fresh-Profile Run (2026-12-13; separate from the analytical model):** In `45` real-time minutes of Easy/Auto play with no bait, upgrades, Challenge casts, or Showcase income, the player reached Bamboo Net and Bluewide. At `4m29s`, liquid Coins plus unsold bag value exceeded the Rope Net's `24,000 C` price, but the exact time spendable Coins reached the price was not captured; the actual purchase at `8m09s` was confounded by story UI and MCP input overhead. The player claimed a `+109,000 C` Day-1 weekly task/bonus payout at `18m39s`. Total gross value was `1,351,558 C`, including `33,651 C` liquid, `668,907 C` unsold fish, `55,000 C` unclaimed Fish Book rewards, and `594,000 C` already spent. Treat this as one observed casual run, not a guaranteed rate or balance verdict; no economy values were changed. Details and caveats: [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
- **Design Choices / Options (No Balance Edits Applied):**
  1. **Bait:** Keep current `BaitConfig` as-is (early game is already well-gated and endgame Challenge naturally shifts to `PredatorChum`/`LanternOil`), OR optionally nudge `TideLure` (`BonusLuck +0.14 → +0.22` or slight interval perk) if a mid-game coin-farming niche is desired.
  2. **`SunkenReach` `66.7%` Baseline `SuperRare` Share (`73.9%` at `Silver` Luck `2.20`):** Intentional endgame design choice (rewards `11M C` `Silver` unlock and makes chasing `Huge`/`Colossal` + dual-mutation `SuperRare` catches feasible); leave unchanged unless a slower endgame chase is chosen.
