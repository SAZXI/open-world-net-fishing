---
title: Economy and Showcase System
status: draft
area: systems
updated: 2026-12-03
---

# Economy and Showcase System

## 1. Overview & MVP Scope
Players convert their hauled catches into **Coins** at Sunny Island's Fish Market or display prize catches inside **3 Showcase Slots** on the west promenade to generate passive coins over time. See [[Concept_Summary]], [[Rarity_Tiers]], [[Monetization]], [[Net Casting System]], [[Fish Spawner System]], [[Sunny Island]], and [[RemoteEvent Contracts]].

- **Server Authority:** `PlayerInventoryService` owns all player coins, caught fish instances, and showcase slot states.
- **World Anchors:** Wired directly into `Workspace.SunnyIsland.ReservedPads.SellingNpcPad` and `Workspace.SunnyIsland.ReservedPads.ShowcaseSlots` (`Slot1`–`Slot3`).

---

## 2. Server-Authoritative Inventory & Coins (`PlayerInventoryService`)
Replaces the temporary `session.inventory` array inside `NetCastingService` with a shared server service designed to serialize cleanly into future `DataStore` persistence.

- **Coins:** Stored server-side (`coins: number`, starting at `0`), mirrored to `leaderstats.Coins` (`IntValue`) and a minimal HUD coin pill.
- **Fish Bag (`MAX_BAG_CAPACITY = 100`):** Wired into `NetCastingService`'s pre-cast `INVENTORY_FULL` validation check so players cannot overfill beyond capacity.
- **Showcased Fish Separation:** Placing a fish into a showcase slot moves it from the active bag into `showcase[slotIndex]`, guaranteeing **Sell All** never sells displayed fish.

### `FishInstance` Data Structure
| Field | Type | Description |
|---|---|---|
| `uid` | `string` | Unique server-generated GUID assigned when a haul commits. |
| `fishId` | `string` | Species ID matching `FishConfig`. |
| `rarity` | `string` | `"Common"` or `"Uncommon"` in MVP. |
| `weight` | `number` | Weight in kg (rounded to 2 decimal places). |
| `mutations` | `string[]` | Zero to two MVP mutations (`"Gold"`, `"Bubble"`, `"Moss"`). |
| `value` | `number` | Authoritative server-calculated sell value in Coins. |

---

## 3. Selling NPC & Minimal Sell UI
- **World Placement:** **Fishmonger** (`FishmongerNPC`) anchored at `Workspace.SunnyIsland.ReservedPads.SellingNpcPad.SellingNpcAnchor` with a `ProximityPrompt`:
  - `ActionText = "Open Market"`, `ObjectText = "Fishmonger"`, `HoldDuration = 0`, `MaxActivationDistance = 10`.
- **Minimal Sell UI:** Sleek dark frosted modal matching `NetHudController`'s pill aesthetic (auto-closes if the player walks out of range):
  - **Header:** `"Fishmonger"`, bag count (`N / bagCapacity`), and total bag coin value.
  - **Fish List:** Scrollable list sorted highest value first showing species name, weight, mutation badges, and coin value; clicking rows toggles selection.
  - **Footer Actions:** **`Sell Selected (N • Xg)`** and **`Sell All (Yg)`**.
- **Server Validation:** Verifies the player is alive, within `16` studs of `SellingNpcAnchor`, passes `0.3s` per-player debounce, sums `FishInstance.value` strictly server-side, removes sold fish, increments `coins`, and fires `EconomyStateChanged` + `SellCompleted`.

---

## 4. 3 Showcase Slots (`Slot1`–`Slot3` on West Promenade)
- **World Wiring:** Bound to `Workspace.SunnyIsland.ReservedPads.ShowcaseSlots.Slot1`–`Slot3` (`SlotIndex = 1 | 2 | 3`).
- **Personal-View Cozy Design (MVP):** Each player owns their own 3 showcase slots server-side. The client renders the local player's showcased fish gently floating over each `PoolWater` basin (species silhouette, mutation color/shimmer, and a clean `BillboardGui` showing fish name, mutations, rate in `Coins/min`, and claimable `storedCoins`) so players never compete for starter pads.
- **Slot Interaction (`ProximityPrompt` per slot, `MaxActivationDistance = 9`):**
  - **Empty Slot:** Opens a compact Fish Picker modal to place any fish from the active bag (`SetShowcaseSlot`).
  - **Occupied Slot:** Opens a minimal Slot Action bar with **`Claim +Xg`** (enabled when `storedCoins > 0`), **`Swap Fish`**, and **`Remove`**.

### Passive Income & Auto-Claim Safety
- **Passive Rate:** `coinsPerMinute = math.max(10, math.floor(fish.value * 0.10 + 0.5))` (~10% of sell value per minute, accrued every `10s` tick on the server).
- **Storage Cap:** `maxStoredCoins = math.max(100, fish.value * 4)` per slot.
- **Auto-Claim on Swap/Remove:** Swapping or removing a showcased fish automatically claims any uncollected `storedCoins` into the player's `coins` balance so earned passive income is never lost.

---

## 5. Coin-Purchased Bait & Chum (`BaitConfig`)
Players can buy **Coin-only consumables** inside `MarketModal`'s `Upgrades` tab (`Bait & Chum` section) when within `16` studs of the Fish Market or Gear Stall (`BuyBait`), and equip or unequip owned charges anywhere (`EquipBait`):
- **Active Bait Lineup (`BaitConfig`, max `50` charges per type):**
  - `QuickChum` (`1,200 C`, `15` charges): `-15%` bite interval.
  - `TideLure` (`2,400 C`, `12` charges): `+0.14x` luck & `1.6x` `Coral`/`Bubble` mutation weight boost.
  - `LanternOil` (`4,200 C`, `10` charges): `+0.10x` luck & `Lantern`/`Star`/`Gold` mutation weight boost.
  - `PredatorChum` (`6,500 C`, `10` charges): `+0.12x` luck & `+75%` weight toward `IsResisting` predator species.
- **Charge Consumption:** `NetCastingService` consumes `1` charge of the player's `equippedBaitId` whenever a completed haul commits `>= 1` catch (`ConsumeEquippedBaitCharge`). Empty stacks automatically clear `equippedBaitId`.

---

## 6. Career Record Boards (`RecordBoardService` + `RecordBoardUiController`)
- **World Anchors (`RecordBoardAnchor`):** Greybox wooden boards on `SunnyIsland.ReservedPads.RecordBoardPad` and `LanternHarbor.ReservedPads.RecordBoardPad` displaying live `SurfaceGui` server highlights and a `RecordBoardPrompt` (`ActionText = "View Records"`, `MaxActivationDistance = 12`, auto-close `> 16` studs).
- **Zero DataStore Schema Churn:** `RecordBoardService` aggregates live session highlights strictly in memory from connected players' existing `PlayerProfile_v1.records`, `fishBook`, and `license` via `PlayerInventoryService.GetCareerBoardSummary` (throttled `>= 2.0s`).
- **Modal Tabs:**
  - **`My Records`:** Displays License rank & Rebirths, dynamic Fish Book % (`discovered / #FishConfig.Order`), total hauls, total catches, perfect Challenges, heaviest catch, and best value catch.
  - **`Server Board`:** Displays the **4 Server Crowns** (Heaviest Catch, Best Value Catch, Most Perfect Challenges, Top Fish Book Collector — deterministic lowest-`UserId` tie-breaker) plus Top-5 live server standings.

---

## 7. Photo Mode (`PhotoModeController`)
- **Toggle:** Bottom-right **`Photo [P]`** pill (placed cleanly left of `ShopPill`) or keyboard **`P`**.
- **Safe Hide & Restore:** Snapshots every other `PlayerGui` `ScreenGui.Enabled` state (plus `ChildAdded` while active), standard `CoreGui` visibility (`PlayerList`, `Backpack`, `Chat`, `EmotesMenu`), and `Camera.FieldOfView`, sets `PhotoModeActive = true` on `LocalPlayer` (suppressing `NetInputController` casts and hiding `NetAimPreview`), and restores everything cleanly on **`P`**, **`Esc`**, **Exit**, or `CharacterRemoving`.
- **Framing Strip:** Bottom bar provides `FOV -` / `Reset` / `FOV +` (`50°–85°`), **`Hide Bar [H]`** for 100% UI-free captures, and **`Exit [P]`**.
