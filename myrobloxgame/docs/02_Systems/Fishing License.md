---
title: Fishing License
status: draft
area: systems
updated: 2026-12-01
---

# Fishing License

## 1. Overview & Fair-Play Principles
The **Fishing License** tracks long-term angler mastery across **Levels 1–50** (and supports **Rebirth** resets at Lv. 15+ alongside preserved peak Bag Capacity and permanent perks). All XP, levels, and Rebirths are **100% earned through gameplay** (catching fish, discovering species, completing Fish Book milestones, Daily/Weekly Tasks, and NPC quests)—never sold for Robux or bypassed via paid skips.

See [[Concept_Summary]], [[Roadmap]], [[Fish Book]], [[Rarity_Tiers]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Server-Authoritative XP Sources
All XP awards happen exclusively on the server inside `PlayerInventoryService`:
- **Catch XP (`AddCatches`):**
  - Base XP by rarity: `Common = 10 XP`, `Uncommon = 25 XP` (scaling cleanly up to `SuperRare = 900 XP`).
  - Mutation multiplier: `1 + 0.5 * #mutations` (`1.0x` base, `1.5x` for 1 mutation, `2.0x` for 2 mutations, rounded).
- **Fish Book First-Discovery Bonus:** Automatic bonus XP granted the first time a species is recorded (`+15 XP` Common through `+500 XP` Super Rare).
- **Fish Book Milestone Bonus:** Bonus XP awarded alongside Coins when claiming a Fish Book milestone (`SunnyIsland = +100 XP`, `LanternHarbor = +150 XP`, `AllStarter = +300 XP`).

---

## 3. Level Curve, Ranks & Level-Up Rewards (`Levels 1–50`)

### XP Curve (`MAX_LICENSE_LEVEL = 50`)
- Required XP to advance from `level` to `level + 1`:
  `xpToNext(level) = math.floor(240 + (level - 1) * 120 + (level - 1)^2 * 18)`
- Sample thresholds: `Lv.1 → 2 = 240 XP`, `Lv.2 → 3 = 378 XP`, `Lv.5 → 6 = 1,008 XP`, `Lv.10 → 11 = 2,778 XP`, `Lv.49 → 50 = 49,218 XP`.
- Overflow XP carries across multiple level-ups cleanly; at `Lv.50`, `xpToNext = 0` and `xp` clamps to `0`.

### License Ranks
| Levels | Rank Title |
|---|---|
| `1–2` | **Deckhand** |
| `3–5` | **Netter** |
| `6–8` | **Skiffhand** |
| `9–12` | **Tidecaster** |
| `13–16` | **Seaweaver** |
| `17–20` | **Driftfarer** |
| `21–25` | **Current Runner** |
| `26–32` | **Squallhand** |
| `33–40` | **Wayfinder** |
| `41–50` | **Open-Sea Hand** |

### Automatic Level-Up Rewards & Passive Perks
- **Coin Bonus:** `150 * newLevel` Coins awarded automatically on every level-up (`300 C` at Lv.2 up to `7,500 C` at Lv.50), mirrored to `leaderstats.Coins`.
- **Preserved Bag Capacity Perk (`highestLicenseLevel`):** `+2` bag slots per peak level above Lv.1 (`100 + (highestLicenseLevel - 1) * 2`, scaling from `100` at Lv.1 to `198` at Lv.50, plus equipped boat `CargoHold`), preserved across Rebirths.
- **Passive Luck Perk:** `+0.01x` (`+1%`) luck per 2 current License levels above Lv.1 (`math.floor((level - 1) / 2) * 0.01`, up to `+0.24x` at Lv.50), stacked with Rebirth passive luck during catch/mutation rolls without bypassing net rarity caps.

---

## 4. Rebirth System (`EconomyConstants` & `PlayerInventoryService`)
- **Requirements for Rebirth `r → r + 1` (0-indexed current `rebirths`):**
  - **License Level:** `15, 20, 25, 30, 35, 40, 45, 50...` (`math.min(50, 15 + rebirths * 5)`).
  - **Total Fish Caught (`records.totalCatches`):** `250, 650, 1250, 2100, 3250...` (`REBIRTH_CATCH_MILESTONES`, continuing smoothly past Rebirth 5).
- **Resets on Rebirth:** `coins = 0` (`leaderstats.Coins = 0`) and `license = { level = 1, xp = 0 }`.
- **Preserved on Rebirth:** Current net/boat/showcase upgrade levels (`netUpgrades`, `boatUpgrades`, `showcaseUpgradeLevel`), `ownedNets`, `ownedBoats`, `netEnchants`, `baitCharges`, `fishBag`, `showcaseSlots`, `fishBook`, `quests`, `cosmetics`, `dailyTasks`, `weeklyTasks`, `records`, and peak bag capacity (`highestLicenseLevel`).
- **Permanent Rewards per Rebirth:** **`+0.03x` permanent Luck** (`ComputeRebirthLuckBonus`) and **`+1` extra max upgrade level** (`ComputeRebirthExtraUpgradeLevels`) on all net stat tier caps, boat upgrade tier caps, and Home Dock `ShowcasePools` max level.

---

## 5. DataStore Persistence (`PlayerProfile_v1`)
- Stores `license = { level: number, xp: number }` (`default { level = 1, xp = 0 }`), `highestLicenseLevel: number` (`default 1`), and `rebirths: number` (`default 0`) inside `schemaVersion = 1`.
- On load, legacy profiles without `license` default cleanly to `{ level = 1, xp = 0 }`; existing records clamp `level` to `[1, 50]` and `xp` to `[0, xpToNext - 1]`, reconcile `rebirths` (`0..20`) before upgrades, set `highestLicenseLevel = math.clamp(math.max(level, savedHighest or 1), 1, 50)`, recompute peak-level-scaled `bagCapacity`, and mirror `LicenseLevel`, `HighestLicenseLevel`, and `Rebirths` on the `Player` instance.
- See [[DataStore Persistence]] for schema and reconciliation details.

---

## 6. Minimal UI (`LicenseHUD` & Level-Up Toast)
Matches the dark frosted pill aesthetic of `CoinPill` and `FishBookPill`:
- **Top-Left Frosted Pill (`LicensePill`):** Positioned top-left (`204 × 42` at `(18, 16)`) so the top-right remains uncluttered, displaying rank-colored `Lv. X`, Rank Title, `xp / xpToNext` (or `MAX`), and a sleek rounded XP progress bar along the bottom edge. Clicking toggles `LicensePopover` (Perks summary + **Career Records** block + **Rebirth** status, requirements & two-click confirmation button — zero new HUD pills) that closes on click or `Esc`.
- **Level-Up & Rebirth Toast (`LicenseLevelUpToast`):** Celebratory top-center frosted banner showing `"License Level X! • +Y C • Bag Z"` (plus `"New Rank: <Rank>!"` on rank transitions) and Rebirth confirmations, auto-dismissing after `4.0s`.

---

## 7. Implementation Status (Active)
1. `ReplicatedStorage/Shared/EconomyConstants`: `MAX_LICENSE_LEVEL = 50`, 10 rank tiers (`Deckhand`–`Open-Sea Hand`), Rebirth milestone/bonus helpers, and `RequestRebirth` / `RebirthResult` remote names.
2. `ServerScriptService/NetCasting/NetCastingServer`: Creates `LicenseLevelUp`, `RequestRebirth`, and `RebirthResult` under `ReplicatedStorage/Remotes/Economy`.
3. `ServerScriptService/Economy/PlayerInventoryService` & `EconomyService`: Server-authoritative XP/level-ups, `highestLicenseLevel`-preserved Bag Capacity, `PerformRebirth`, and `RequestRebirth` debounce/handler.
4. `ServerScriptService/NetCasting/NetCastingService`: Stacks `PlayerInventoryService.GetLicenseLuckBonus(player)` + `GetRebirthLuckBonus(player)` during catch & mutation rolls.
5. `StarterPlayerScripts/Economy/EconomyStateStore` + `LicenseUiController` + `EconomyClient`: Mirrors `license`, `highestLicenseLevel`, and `rebirths`, renders `LicensePill` + Rebirth-enabled `LicensePopover`, and fires `RequestRebirth`.
