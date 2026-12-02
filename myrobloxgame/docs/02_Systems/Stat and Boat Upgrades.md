---
title: Stat and Boat Upgrades
status: superseded
area: systems
updated: 2026-11-30
---

# Upgradeable Fishing Stats & Boat Upgrades

> [!NOTE] Superseded by [[Upgrades]]
> The temporary global `statUpgrades` / `boatUpgrades` prototype below has been refactored into per-net (`netUpgrades`), per-boat (`boatUpgrades`), and Home Dock `showcaseUpgradeLevel` tiers in [[Upgrades]]. Kept only for historical reference.

## 1. Overview & Fair Progression Goals
Players can reinvest mid-to-late-game Coins into **4 permanent Fishing Stat Upgrades** and **2 permanent Boat Upgrades** (`Lv. 0 → Lv. 5`), turning Coins into a steady, rewarding progression sink alongside Net and Boat tier unlocks. All upgrades are **100% play-earned with Coins** (never sold for Robux) and never bypass equipped net rarity caps.

See [[Concept_Summary]], [[Net Progression and Shop]], [[Boats and Travel]], [[Economy and Showcase System]], [[Fishing License]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Fishing Stat Upgrades (`MAX_LEVEL = 5`, Global Across Nets)
Purchased in the Fish Market's **`Upgrades`** tab (`<= 16` studs of `SellingNpcAnchor` / `HarborFishBuyerPad` / `HarborGearStallPad`):

| Upgrade ID | Name | Per-Level Bonus | Max (`Lv. 5`) | Level Prices (`Lv.1 → Lv.5` Coins) |
|---|---|---|---|---|
| `AnglerLuck` | Angler Luck | `+0.04x` Luck | `+0.20x` Luck | `1,800 / 3,600 / 7,200 / 14,000 / 28,000` |
| `HaulSpeed` | Haul Speed | `-5%` Catch Interval & `-6%` Haul Duration | `-25%` Interval / `-30%` Haul *(clamped `>= 0.8s` / `>= 0.6s`)* | `2,000 / 4,000 / 8,000 / 16,000 / 32,000` |
| `CastReach` | Cast Reach | `+3` studs Reach | `+15` studs Reach | `1,500 / 3,000 / 6,000 / 12,000 / 24,000` |
| `ShowcaseYield` | Showcase Yield | `+10%` Showcase Rate & `+10%` Cap | `+50%` Rate & `+50%` Cap | `1,600 / 3,200 / 6,400 / 12,800 / 25,000` |

- **Server & Client Effects:**
  - `AnglerLuck` stacks additively with Net Luck, License Luck, and World Weather/Tide Luck inside `NetCastingService`.
  - `HaulSpeed` scales `CatchInterval` and `HaulDuration` inside `NetCastingService` (and tether checks allow upgraded reach).
  - `CastReach` mirrors onto `player:SetAttribute("StatCastReachBonus", bonus)` so both `NetCastingService` and `NetAimPreview` expand the landing zone smoothly.
  - `ShowcaseYield` immediately recomputes `coinsPerMinute` and `maxStoredCoins` on all occupied `showcaseSlots`.

---

## 3. Boat Upgrades (`MAX_LEVEL = 5`, Global Across Owned Boats)
Requires owning at least **1 boat** (`Rowboat` or `Dinghy`) so upgrades carry cleanly across every boat you own. Purchased in the Boat Dock's **`Upgrades`** tab (`<= 16` studs of a registered Boat Dock):

| Upgrade ID | Name | Per-Level Bonus | Max (`Lv. 5`) | Level Prices (`Lv.1 → Lv.5` Coins) |
|---|---|---|---|---|
| `BoatSpeed` | Engine & Oars | `+8%` Top Speed & Reverse Speed | `+40%` (`Rowboat 22 → 30.8`, `Dinghy 34 → 47.6`) | `2,200 / 4,400 / 8,800 / 17,500 / 35,000` |
| `BoatHandling` | Rudder & Handling | `+8%` Turn Rate | `+40%` (`Rowboat 1.8 → 2.52`, `Dinghy 2.3 → 3.22`) | `2,000 / 4,000 / 8,000 / 16,000 / 32,000` |

- **Live Boat Sync:** `BoatService` writes `EffectiveTopSpeed`, `EffectiveReverseSpeed`, and `EffectiveTurnRate` attributes onto spawned boat models (updating live if the player buys a boat upgrade while a boat is parked nearby) and `BoatDriveController` drives directly from those effective stats.

---

## 4. Persistence (`PlayerProfile_v1`)
- Stored additively in `PlayerProfile_v1`:
  - `statUpgrades: { AnglerLuck: number, HaulSpeed: number, CastReach: number, ShowcaseYield: number }` (`0..5`, default `0`)
  - `boatUpgrades: { BoatSpeed: number, BoatHandling: number }` (`0..5`, default `0`)
- **Safe Load Reconciliation:** Defaults missing keys to `0`, strips unknown keys, clamps finite integers to `[0, 5]`, recomputes Showcase slot rates/caps using `ShowcaseYield`, and mirrors `StatCastReachBonus` on the `Player` instance.

---

## 5. Zero-Clutter UI Integration
No new HUD pills or screen clutter are added—upgrades extend the two existing station modals:
- **Fish Market Modal (`EconomyUiController`):** Gains a 3rd tab **`Upgrades`** (`Sell` | `Nets` | `Upgrades`) displaying the 4 stat upgrade cards with 5-pip level meters, current → next bonus readout, and `Upgrade • <Price> C` / `MAX` CTAs.
- **Boat Dock Modal (`BoatUiController`):** Gains 2 sleek tabs (**`Boats`** | **`Upgrades`**) displaying the 2 boat upgrade cards with 5-pip level meters, current → next speed/turn bonus, and `Upgrade • <Price> C` / `Own a Boat` / `MAX` CTAs.

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/UpgradesConfig` + `EconomyConstants` + `NetCastingServer`: Frozen upgrade tables (`4` stats + `2` boat upgrades, 5 levels each), helper getters/formulas, and `BuyStatUpgrade` / `BuyBoatUpgrade` / `UpgradeActionResult` remotes.
2. `PlayerInventoryService` + `EconomyService`: Additive `statUpgrades` / `boatUpgrades` persistence/reconciliation, `ShowcaseYield` recomputation, `StatCastReachBonus` attribute mirroring, `BuyStatUpgrade` / `BuyBoatUpgrade` (`0.3s` debounce, `<= 16` stud Market/Dock checks, `NO_BOAT_OWNED` check), and `EconomyStateChanged` sync.
3. Gameplay Wiring (`NetCastingService`, `NetAimPreview`, `BoatService`, `BoatDriveController`): Apply `AnglerLuck`, `HaulSpeed`, `CastReach`, `BoatSpeed`, and `BoatHandling` cleanly on server & client.
4. Client UI (`EconomyStateStore`, `EconomyUiController`, `BoatUiController`, `EconomyClient`, `BoatsClient`): Mirror upgrade maps, handle `UpgradeActionResult` toasts, and render `Upgrades` tabs inside `MarketModal` and `BoatDockModal`.
