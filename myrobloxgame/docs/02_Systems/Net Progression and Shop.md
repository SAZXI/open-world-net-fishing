---
title: Net Progression and Shop
status: active
area: systems
updated: 2026-12-27
---

# Net Progression and Shop

> **Shop UI:** Sunny Market, My Nets and Cosmetics use the Harbor Signal palette and `ShopTheme` for tagged controls, with hover/press feedback and a compact-wallet layout. Existing prices and purchase rules are not changed by styling. Device and transaction QA is tracked in [[Current Build and Next Steps]].

## 1. Overview & Launch Scope
Gives players a clear Coin sink and progression ladder across the **7 active main-ladder nets** (`Twine` → `Rope` → `Reed` → `Bamboo` → `Iron` → `Steel` → `Silver`) plus **8 Special Side Nets** (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`), with an intended first net upgrade (`Rope Net`) target of roughly 3–5 minutes of casual fishing. In the 2026-12-13 fresh-profile run, combined liquid Coins and unsold bag value crossed the `24,000 C` price at `4m29s`, but spendable balance at that time was not verified; Rope was purchased at `8m09s` after story UI and test-control overhead. The run therefore does not confirm the purchase-time target. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]]. See [[Concept_Summary]], [[Rarity_Tiers]], [[Net Casting System]], [[Upgrades]], [[Economy and Showcase System]], [[Sunny Island]], and [[RemoteEvent Contracts]].

---

## 2. Active Net Unlock Ladder & Stats (`NetConfig`)

| NetId | Display Name | Shop Zone | Price (Coins) | Rarity Cap | Capacity | Reach (studs) | Max Soak | Catch Interval | Haul Duration | Luck |
|---|---|---|---|---|---|---|---|---|---|---|
| `Twine` | Twine Net | Sunny Island | `0` *(Starter)* | Common | `5` | `28` | `10s` | `2.2s` | `1.6s` | `1.00x` |
| `Rope` | Rope Net | Sunny Island | `30,000` | Uncommon | `8` | `36` | `12s` | `2.0s` | `1.4s` | `1.15x` |
| `Reed` | Reed Net | Lantern Harbor | `160,000` | Unusual | `11` | `44` | `14s` | `1.8s` | `1.2s` | `1.30x` |
| `Bamboo` | Bamboo Net | Lantern Harbor | `950,000` | Fine | `14` | `52` | `16s` | `1.65s` | `1.1s` | `1.48x` |
| `Iron` | Iron Net | Driftshore Raft | `4,200,000` | Rare | `18` | `60` | `18s` | `1.50s` | `1.0s` | `1.68x` |
| `Steel` | Steel Net | Bluewide Raft | `16,500,000` | Double Rare | `23` | `68` | `20s` | `1.38s` | `0.92s` | `1.90x` |
| `Silver` | Silver Net | Sunken Reach Raft | `60,000,000` | Super Rare | `30` | `78` | `22s` | `1.25s` | `0.85s` | `2.20x` |

- `ReplicatedStorage/Shared/NetConfig` serves as the single source of truth for net pricing, `ShopZoneId` / `ShopZoneLabel`, stats, and special perks across all **7 main ladder nets** (`Twine` → `Silver`) and **8 active side nets** (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`).
- Future prestige net tiers (`Coral`, `Pearl`, `Starweave`, `Ancient`, `GhostNet`) are documented in [[Upgrades]] and [[Rarity_Tiers]].

---

## 2b. Special Side Nets (8 Active)
Side nets (`IsSpecial = true`) are situational alternatives outside the main ladder. Each dynamically inherits the player's **highest owned main-ladder `RarityCapRank`** (`Twine`..`Silver`) so switching to a niche net never gates you out of rare catches.

| NetId | Display Name | Shop Zone | Price (Coins) | Capacity | Reach | Interval | Haul | Luck | Niche Perk |
|---|---|---|---|---|---|---|---|---|---|
| `LanternNet` | Lantern Net | Lantern Harbor | `250,000` | `10` | `46` | `1.75s` | `1.15s` | `1.32x` | `+3.0x` `Lantern` mutation odds & `+0.25x` luck during Night/Dusk |
| `NightNet` | Night Net | Deep Reef Raft | `10,000,000` | `13` | `50` | `1.65s` | `1.10s` | `1.42x` | `-20%` bite interval & `+0.20x` luck at Night/Dusk + `+2.8x` `Star`/`Shadow` odds |
| `TideNet` | Tide Net | Lantern Harbor | `850,000` | `14` | `54` | `1.60s` | `1.05s` | `1.45x` | `+0.25x` luck at High Tide / `-18%` interval & `+2.2x` `Moss` at Low Tide + `+2.5x` `Coral`/`Bubble` |
| `BubbleNet` | Bubble Net | Driftshore Raft | `1,400,000` | `15` | `54` | `1.52s` | `0.98s` | `1.50x` | `+4.0x` `Bubble` & `+2.2x` `Coral` odds, `+25%` overall mutation roll chance & `-12%` bite interval in Clear/Breezy/Day |
| `MagnetNet` | Magnet Net | Driftshore Raft | `2,800,000` | `18` *(+2)* | `58` | `1.50s` | `1.00s` | `1.55x` | `+2` haul capacity, full-speed open-water soaking & `+2.0x` `Storm` odds |
| `StormNet` | Storm Net | Bluewide Raft | `7,500,000` | `20` | `62` | `1.45s` | `0.96s` | `1.68x` | `+4.0x` `Storm` odds; `-22%` bite interval, `+0.30x` luck & full-speed open water in `Squall` (`-12%` / `+0.14x` in `LightRain`) |
| `ChainNet` | Chain Net | Deep Reef Raft | `22,000,000` | `21` | `60` | `1.46s` | `0.96s` | `1.72x` | `28%` chance per soak catch (with spare capacity) to chain-pull `+1` bonus catch, `+2.2x` `Shadow`/`Frost` & `+0.15x` Hotspot/Deep luck |
| `GoldenNet` | Golden Net | Sunken Reach Raft | `95,000,000` | `22` | `64` | `1.40s` | `0.95s` | `1.85x` | `+0.20x` bonus luck & `+3.5x` `Gold` / `+2.0x` `Rainbow` mutation odds |

---

## 2c. Per-Net Enchant Slots (1–3)
- Owned nets can unlock `1`–`3` passive **Enchant Slots** (see [[Upgrades]]): `1` slot for `Twine`/`Rope`, `2` slots for `Reed`/`Bamboo`/Special Side Nets, and `3` slots for `Iron`/`Steel`/`Silver`.
- Enchant slots are unlocked and rolled from the **`Upgrades` tab** of the Fish Market / Harbor Gear Stall (`<= 16` studs). Each net tracks its own unlocked slots and rolled perks (`EnchantsConfig`).

---

## 3. Ownership Tracking & Equip Flow
- **Profile State (`PlayerInventoryService`):** Tracks `ownedNets: { [string]: boolean }` (default `{ Twine = true }`) and `equippedNetId: string` (default `"Twine"`) alongside `coins`, `fish`, and `showcase`.
- **Auto-Equip on Purchase:** Buying a net immediately sets `equippedNetId = netId` and updates `player:SetAttribute("EquippedNet", netId)`.
- **Reactive Downstream Sync:** Updating `EquippedNet` triggers `NetCastingService`'s attribute listener to cancel any active cast/soak/haul session cleanly back to `Idle`, while `NetHudController` (net badge name, color, capacity) and `NetAimPreview` (reach & ring diameter) update automatically.

---

## 4. Shop Access, Zone Gating & Floating Supply Rafts
- **Zone-Gated Net Purchasing (`ShopZoneId`):** Each net in `NetConfig` defines `ShopZoneId` and `ShopZoneLabel` and can only be purchased at a `"NetShopAnchor"` matching its zone (`SellingNpcPad` = `SunnyIsland`, `HarborGearStallPad` = `LanternHarbor`, plus 4 greybox Floating Supply Rafts under `Workspace.OuterWaters`).
- **4 Greybox Outer-Zone Floating Supply Rafts (`MaxBuyDistance = 36` studs):** Anchored at water level (`Y = 0`, off the autopilot/casting centerline) with boat-friendly `NetShopPrompt` (`MaxActivationDistance = 30`):
  - `DriftshoreSupplyRaft` (`ShopZoneId = "Driftshore"`) — `Iron`, `BubbleNet`, `MagnetNet`
  - `BluewideSupplyRaft` (`ShopZoneId = "Bluewide"`) — `Steel`, `StormNet`
  - `DeepReefSupplyRaft` (`ShopZoneId = "DeepReef"`) — `NightNet`, `ChainNet`
  - `SunkenReachSupplyRaft` (`ShopZoneId = "SunkenReach"`) — `Silver`, `GoldenNet`
- **Fish Market & Harbor Gear Stall (`Sell` | `Nets` | `Upgrades`):** Players sell catches, buy zone-stocked nets, and manage per-net stat upgrades, Enchant Slots (`1`–`3`), Showcase Pools, and Coin-purchased Bait & Chum from the island stalls (`MaxBuyDistance = 16` studs). Outer-zone Supply Rafts open `MarketModal` directly to the single-tab `Nets` view (`hideSellTab = true`, `hideUpgradesTab = true`, `36`-stud auto-close radius).
- **Owned-Net Quick Switcher:** Clicking the bottom **`NetBadge`** HUD pill opens the owned-net drawer so players can swap between already-owned nets anywhere on the map (`Buy` remains gated to the net's `ShopZoneId` anchor).
- **Per-Net Shop State:** When opened at a zone shop, nets stocked at `activeShopZoneId` sort cleanly to the top with `Buy • <Price> C`; unowned nets from other zones remain visible with a disabled location badge (`Sold at <ShopZoneLabel>`).

---

## 5. Server-Authoritative Validation Rules
- **`BuyNet` (`Client → Server`):**
  - Validates `0.3s` per-player debounce, alive player, valid `NetConfig` entry (`INVALID_NET`), and proximity within an anchor's `MaxBuyDistance` (`16` studs for island stalls, `36` studs for outer-zone Supply Rafts) to a `"NetShopAnchor"` matching `netSpec.ShopZoneId` (`WRONG_SHOP_ZONE` if at another zone's net shop; `TOO_FAR` if not near any net shop).
  - Validates `not ownedNets[netId]` (`ALREADY_OWNED`) and `profile.coins >= netSpec.Price` (`INSUFFICIENT_COINS`).
  - Deducts `netSpec.Price`, mirrors to `leaderstats.Coins`, unlocks and equips `netId`, updates `EquippedNet`, and fires `EconomyStateChanged` + `NetShopResult`.
- **`EquipNet` (`Client → Server`):**
  - Validates `0.3s` per-player debounce, alive player, valid `NetConfig` entry (`INVALID_NET`), and `ownedNets[netId] == true` (`NOT_OWNED`). Allowed anywhere on the map.
  - Updates `equippedNetId` and `EquippedNet`, then fires `EconomyStateChanged` + `NetShopResult`.
