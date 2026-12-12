---
title: Economy and Showcase System
status: active
area: systems
updated: 2026-12-03
---

# Economy and Showcase System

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
- **Odds-Linked Passive Rate & Cap:** Base passive rate scales with each fish's `1 in X` catch odds (`oddsDenom` from rarity × mutation × size, with `FishConfig.ComputeCatchOdds` fallback if absent): `baseRate = math.clamp(math.floor(math.sqrt(oddsDenom) + 0.5), 1, 25000)` (`SHOWCASE_MAX_BASE_CPS = 25000`). Final rate applies `UpgradesConfig.GetShowcaseYieldMultiplier(showcaseUpgradeLevel)` (`1 + 0.10 * level`), accrued every `PASSIVE_TICK_SECONDS = 2` online and per second offline clamped to `SHOWCASE_MAX_OFFLINE_SECONDS = 86400` (`24h`), with `maxStoredCoins = math.max(500, rate * 2400)` (`SHOWCASE_CAP_SECONDS = 2400`, a `40`-minute fill window).
- **Sample Odds → Base Showcase Rates (Lv. 0 `ShowcasePools`):**
  - `Common`, `Normal` (`1 in 2`): **`1 C/sec`** (cap `2,400 C`)
  - `Rare`, `Normal` (`1 in 120`): **`11 C/sec`** (cap `26,400 C`)
  - `SuperRare`, `Normal` (`1 in 1,500`): **`39 C/sec`** (cap `93,600 C`)
  - `Rare`, `Huge`, `Gold` (`1 in 236.0K`): **`486 C/sec`** (cap `1,166,400 C`)
  - `SuperRare`, `Colossal`, `Rainbow` (`1 in 227.14M`): **`15,071 C/sec`** (cap `36,170,400 C`)
  - Dual-Mutation Ultra Catch (`≥ 625M`): **`25,000 C/sec`** base cap (`60,000,000 C` cap before `ShowcasePools`)
- **Showcase Pools Upgrade & Rebirth Sync:** `ShowcasePools` Lv. `0 → 5` (`+1` max level per Rebirth) multiplies yield rate and scales storage cap proportionally (`rate * 2400`). Both `BuyShowcaseUpgrade` and `PerformRebirth` recompute occupied slot rates/caps immediately while preserving existing `storedCoins` up to the new cap ([[Upgrades]]).
- **Auto-Claim on Swap/Remove:** Swapping or removing a showcased fish automatically claims any uncollected `storedCoins` into the player's `coins` balance so earned passive income is never lost.

---

## 5. Coin-Purchased Bait & Chum (`BaitConfig`)
Players can buy **Coin-only consumables** inside `MarketModal`'s `Upgrades` tab (`Bait & Chum` section) when within `16` studs of the Fish Market or Gear Stall (`BuyBait`), and equip or unequip owned charges anywhere (`EquipBait`):
- **Active Bait Lineup (`BaitConfig`, max `50` charges per type):**
  - `QuickChum` (`6,000 C`, `15` charges): `-15%` bite interval.
  - `TideLure` (`12,000 C`, `12` charges): `+0.14x` luck & `1.6x` `Coral`/`Bubble` mutation weight boost.
  - `LanternOil` (`21,000 C`, `10` charges): `+0.10x` luck & `Lantern`/`Star`/`Gold` mutation weight boost.
  - `PredatorChum` (`32,500 C`, `10` charges): `+0.12x` luck & `+75%` weight toward `IsResisting` predator species.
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

## Phase 2 RNG & Progression Economy Verification (2026-12-12)

Verified via seeded Python mirror of `FishSpawnerService` (`N = 200,000`, `seed = 42`) cross-checked against Play Solo catches in Memory-Only Studio Mode:

- **RNG Distribution Audit (PASS):** All 6 zones (`max|z| <= 1.39`), all 5 size tiers at `Luck = 1.0` & `2.0` (`max|z| <= 2.01`), and all 10 mutations + dual-mutation rate (`14.122%` obs vs `14.000%` exp; dual `0.548%` obs vs `0.560%` exp; `max|z| = 2.34`) match configured analytical weights with zero bias. Server pity (`GetZoneTargetRarityRank`) raises effective mutation rate gently from `14.0%` to `16.3%` without distorting zone rarity pools.
- **Main Net & Boat Progression EPM (Stock, Day/Clear):**
  - `Twine` (`SunnyIsland`): `5,629` EasyOpen / `9,815` EasyShadow / `29,570` ChallengePerfect C/min -> `Rope` (`24k`) in `2.4m` / `0.8m`.
  - `Rope` (`LanternHarbor`): `20,774` EasyShadow / `52,097` Perf C/min -> `Reed` (`110k`) in `5.3m` / `2.1m`.
  - `Reed` (`Driftshore`): `87,444` EasyShadow / `227,506` Perf C/min -> `Bamboo` (`375k`) in `4.3m` / `1.6m`.
  - `Bamboo` (`Bluewide`): `270,875` EasyShadow / `655,750` Perf C/min -> `Iron` (`1.2M`) in `4.4m` / `1.8m`.
  - `Iron` (`DeepReef`): `874,753` EasyShadow / `1.90M` Perf C/min -> `Steel` (`3.6M`) in `4.1m` / `1.9m`.
  - `Steel` (`DeepReef`): `2.12M` EasyShadow / `4.74M` Perf C/min -> `Silver` (`11M`) in `5.2m` / `2.3m`.
  - `Silver` (`SunkenReach`): `5.77M` EasyShadow / `12.81M` Perf C/min (up to `14.62M` maxed / `24.52M` during `GlowtideSurge`).
- **Evidence-Backed Balance Observations (Deferred — Not Yet Rebalanced):**
  1. **Flat Bait Pricing vs. `+5x` Economy:** `QuickChum` (`350 C / 15 = 23.3 C/cast`) costs `58–113 C/min` while adding `+2,626 C/min` (`Twine`) to `+1.02M C/min` (`Silver`, `>17,500x` ROI), strictly dominating `TideLure` at every tier.
  2. **`SunkenReach` Pool Weighting:** At `Luck = 1.0`, `SunkenReach` spawns `66.7%` `SuperRare` vs `33.3%` `DoubleRare` (`73.2%` `SuperRare` at `Luck = 2.0`), making `SuperRare` catches the majority roll once `Silver` is owned.
  3. **Core Ladder Pacing:** Total stock net + boat ladder takes ~`45 min` EasyShadow (~`18.5 min` ChallengePerfect) before Fish Book / Daily Task / Showcase boosts; consider widening mid/late prices if a multi-session grind is desired.
