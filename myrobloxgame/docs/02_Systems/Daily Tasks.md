---
title: Daily Tasks
status: active
area: systems
updated: 2026-12-13
---

# Daily & Weekly Tasks

## 1. Overview & Fair-Play Principles
**Daily Tasks** give players 3 bite-sized, cozy fishing objectives every UTC day, awarding **Coins** and **Fishing License XP** per task plus a completion bonus for finishing all 3. All tasks are selected deterministically by UTC day, tracked server-side, and 100% play-earned (no paid rerolls or skips).

See [[Concept_Summary]], [[Roadmap]], [[Fishing License]], [[Fish Book]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Daily Rotation, License-Gated Pool & UTC Reset

### Deterministic UTC Reset
- **Day Key:** `dayKey = math.floor(os.time() / 86400)` (resets at `00:00 UTC`).
- **License-Gated Daily Selection:** Each UTC day deterministically selects 3 distinct tasks seeded by `dayKey` (`Random.new(dayKey)`) and gated by the player's current Fishing License level (`MinLicenseLevel`):
  - **Lv. 1–4:** `2 Starter` + `1 Stretch` (keeps brand-new players on immediately reachable cove/harbor tasks).
  - **Lv. 5–9:** `1 Starter` + `1 eligible Mid` + `1 remaining eligible (Mid + Stretch)`.
  - **Lv. 10+:** `1 eligible Mid` + `1 eligible Endgame` + `1 remaining eligible (Endgame + Mid + Stretch)`.
- **Mid-Day Rejoin Preservation & Rollover:** Active tasks rolled for today are preserved in order on rejoin so leveling up mid-day never discards in-flight progress; `dayKey` rollover is checked on profile load (`hydrateProfile`), before every progress/claim mutation, and during the server's `10s` periodic tick loop.

### Expanded Task Pool (16 Templates)
| Task ID | Title | Pool | Min Lv. | Objective | Target | Coins | License XP |
|---|---|---|---|---|---|---|---|
| `CatchAny_8` | Catch 8 Fish | Starter | `1` | `CatchAny` | `8` | `1,750 C` | `35 XP` |
| `HaulNets_3` | Haul 3 Nets | Starter | `1` | `HaulCount` | `3` | `1,500 C` | `30 XP` |
| `SellFish_5` | Sell 5 Fish | Starter | `1` | `SellCount` | `5` | `1,625 C` | `35 XP` |
| `EarnCoins_120` | Earn 6,000 Coins from Sales | Starter | `1` | `SellCoins` | `6,000` | `2,250 C` | `40 XP` |
| `CatchSunny_6` | Catch 6 Fish at Sunny Island | Starter | `1` | `CatchZone` (`SunnyIsland`) | `6` | `1,875 C` | `35 XP` |
| `CatchHarbor_5` | Catch 5 Fish at Lantern Harbor | Stretch | `1` | `CatchZone` (`LanternHarbor`) | `5` | `3,500 C` | `55 XP` |
| `CatchUncommon_2` | Catch 2 Uncommon Fish | Stretch | `1` | `CatchRarity` (`Uncommon`) | `2` | `3,250 C` | `50 XP` |
| `CatchMutated_1` | Catch 1 Mutated Fish | Stretch | `1` | `CatchMutated` | `1` | `4,000 C` | `60 XP` |
| `CatchUnusual_3` | Catch 3 Unusual Fish | Mid | `5` | `CatchRarity` (`Unusual`) | `3` | `11,000 C` | `85 XP` |
| `ChallengeCatch_4` | Catch 4 Fish in Challenge Mode | Mid | `5` | `ChallengeCatch` | `4` | `9,000 C` | `75 XP` |
| `EarnCoins_8000` | Earn 40,000 Coins from Sales | Mid | `6` | `SellCoins` | `40,000` | `12,000 C` | `90 XP` |
| `DeepZoneCatch_Driftshore_6` | Catch 6 Outer-Sea Fish (Driftshore+) | Mid | `7` | `CatchZones` (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) | `6` | `13,000 C` | `95 XP` |
| `CatchRare_2` | Catch 2 Rare Fish | Endgame | `10` | `CatchRarity` (`Rare`) | `2` | `32,500 C` | `140 XP` |
| `ChallengeCatch_8` | Catch 8 Fish in Challenge Mode | Endgame | `10` | `ChallengeCatch` | `8` | `26,000 C` | `125 XP` |
| `EarnCoins_35000` | Earn 175,000 Coins from Sales | Endgame | `12` | `SellCoins` | `175,000` | `42,500 C` | `160 XP` |
| `DeepZoneCatch_DeepReef_5` | Catch 5 Deep-Water Fish (Deep Reef+) | Endgame | `14` | `CatchZones` (`DeepReef`, `SunkenReach`) | `5` | `55,000 C` | `190 XP` |

---

## 2b. Weekly Tasks (`WeeklyTasksConfig`, 7-Day UTC Rotation)
- **UTC Week Key:** `weekKey = math.floor(os.time() / 604800)` (resets every 7 UTC days).
- **License-Gated Selection:** Rolls 3 distinct weekly tasks deterministically by `weekKey` and License level (`Lv. 1–4`: `3 Starter`; `Lv. 5–9`: `1 Starter + 2 Mid`; `Lv. 10+`: `1 Mid + 2 Endgame`), preserving active weekly progress mid-week on level-ups.
- **All-3 Weekly Bonus:** **`+60,000 C` + `+320 XP`** (`ClaimWeeklyTaskReward` supports `"Task"`, `"Bonus"`, or `"All"` via the `Daily | Weekly` tab toggle inside `DailyTasksModal`).

### Weekly Task Pool (12 Templates)
| Task ID | Title | Pool | Min Lv. | Objective | Target | Coins | License XP |
|---|---|---|---|---|---|---|---|
| `Weekly_CatchAny_45` | Catch 45 Fish | Starter | `1` | `CatchAny` | `45` | `15,000 C` | `140 XP` |
| `Weekly_HaulNets_15` | Complete 15 Net Hauls | Starter | `1` | `HaulCount` | `15` | `13,000 C` | `125 XP` |
| `Weekly_CatchMutated_5` | Catch 5 Mutated Fish | Starter | `1` | `CatchMutated` | `5` | `21,000 C` | `165 XP` |
| `Weekly_ChallengeCatch_12` | Catch 12 Fish in Challenge Mode | Starter | `1` | `ChallengeCatch` | `12` | `19,000 C` | `155 XP` |
| `Weekly_CatchUnusual_10` | Catch 10 Unusual Fish | Mid | `5` | `CatchRarity` (`Unusual`) | `10` | `42,500 C` | `240 XP` |
| `Weekly_EarnCoins_45000` | Earn 225,000 Coins from Sales | Mid | `6` | `SellCoins` | `225,000` | `47,500 C` | `260 XP` |
| `Weekly_ChallengeCatch_25` | Catch 25 Fish in Challenge Mode | Mid | `6` | `ChallengeCatch` | `25` | `45,000 C` | `250 XP` |
| `Weekly_DeepZone_25` | Catch 25 Outer-Sea Fish (Driftshore+) | Mid | `7` | `CatchZones` (`Driftshore`+) | `25` | `52,500 C` | `275 XP` |
| `Weekly_CatchRare_8` | Catch 8 Rare Fish | Endgame | `10` | `CatchRarity` (`Rare`) | `8` | `120,000 C` | `380 XP` |
| `Weekly_CatchMutated_12` | Catch 12 Mutated Fish | Endgame | `10` | `CatchMutated` | `12` | `140,000 C` | `400 XP` |
| `Weekly_CatchDoubleRare_4` | Catch 4 Double Rare Fish | Endgame | `12` | `CatchRarity` (`DoubleRare`) | `4` | `210,000 C` | `480 XP` |
| `Weekly_DeepReef_20` | Catch 20 Deep-Water Fish (Deep Reef+) | Endgame | `14` | `CatchZones` (`DeepReef`+) | `20` | `240,000 C` | `520 XP` |

### Fresh-Profile Playtest Observation (2026-12-13)
- A memory-only 45-minute Easy/Auto playthrough completed the three rolled Starter weekly tasks (`Weekly_CatchAny_45`, `Weekly_HaulNets_15`, `Weekly_CatchMutated_5`) and claimed all task rewards plus the weekly bonus at `18m39s`, receiving `+109,000 C` in total (`15,000 + 13,000 + 21,000 + 60,000`). The payout materially accelerated the mid-game unlock sequence; this is flagged for a design decision, not treated as proof that the configured reward is incorrect. No task values were changed. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].

---

## 3. Progress Hooks & Rewards (Server-Authoritative)
- **Progress Hooks:**
  - `PlayerInventoryService.AddCatches(player, rawCatches, zoneId?, castMode?)` (with `zoneId` and `castMode` passed from `NetCastingService`): increments `HaulCount` (`+1` per haul when catches > 0), `CatchAny` (`+#added`), `CatchZone` (when `zoneId` matches), `CatchZones` (when `zoneId` is in `ZoneIds`), `CatchRarity` (when `entry.rarity` matches), `CatchMutated` (when `#entry.mutations > 0`), and `ChallengeCatch` (when `castMode == "Challenge"`), clamped to each task's `Target`.
  - `PlayerInventoryService.SellFish`: increments `SellCount` (`+soldCount`) and `SellCoins` (`+coinsEarned`), clamped to `Target`.
- **Rewards & Claims (`ClaimDailyTaskReward`):**
  - **Per-Task Claim (`claimType = "Task"`):** Awards the task's Coin + License XP reward.
  - **All-3 Daily Bonus (`claimType = "Bonus"`):** Unlocked once all 3 daily tasks reach `progress >= target`; awards **`6,000 C` + `90 XP`**.
  - **One-Click Claim All (`claimType = "All"`):** Atomically claims every completed, unclaimed task and the Daily Bonus (if unlocked).
  - Claimable anywhere on the map (no proximity requirement); Coins mirror to `leaderstats.Coins` and XP flows through `PlayerInventoryService`'s Fishing License leveling loop.

---

## 4. DataStore Persistence (`PlayerProfile_v1`)
- Additive `dailyTasks = { dayKey: number, tasks: { { id: string, progress: number, claimed: boolean } }, bonusClaimed: boolean }` field inside `schemaVersion = 1`.
- When `dayKey` is absent or differs from the current UTC `dayKey`, load reconciliation generates a fresh 3-task set for today (`bonusClaimed = false`). Otherwise it validates task IDs against today's deterministic 3-task rotation and clamps `progress` to `[0, target]`.
- See [[DataStore Persistence]] for full schema and reconciliation details.

---

## 5. Minimal UI (`DailyTasksHUD` & `DailyTasksModal`)
Matches the dark frosted pill aesthetic of `CoinPill`, `FishBookPill`, and `LicensePill`:
- **HUD Trigger Pill (`DailyTasksPill`):** Top-right frosted pill (`Tasks • X/3`, shortcut `T`, gold indicator dot when any Daily or Weekly task/bonus is ready to claim) positioned cleanly beside `FishBookPill` and `CoinPill`.
- **Modal (`DailyTasksModal`, `440 × 380`, closes via `×` or `Esc`):**
  - **Tabs & Header:** `Daily | Weekly` switcher, live `"Resets in ..."` UTC countdown, and warm gold `Claim All` button when unclaimed rewards `> 0`.
  - **3 Task Cards:** Title, `progress / target` counter, rounded progress bar, `+Coins • +XP` tag, and `Claim` / `Claimed` / `In Progress` state.
  - **Bonus Footer Card:** `"All 3 Daily Tasks Bonus"` (`+6,000 C • +90 XP`) or `"All 3 Weekly Tasks Bonus"` (`+60,000 C • +320 XP`).
  - **Toast (`DailyTaskToast`):** Top-center payout/error feedback pill.

---

## 6. Architecture Summary (Active)
1. `ReplicatedStorage/Shared/DailyTasksConfig` & `WeeklyTasksConfig`: 16 Daily templates + 12 Weekly templates, license-gated deterministic UTC selectors, and All-3 bonus constants (`EconomyConstants` remote names).
2. `ServerScriptService/NetCasting/NetCastingServer` & `NetCastingService`: Exposes `ClaimDailyTaskReward` / `DailyTaskRewardResult` and `ClaimWeeklyTaskReward` / `WeeklyTaskRewardResult`, and forwards `initialZoneId` + `castMode` into `PlayerInventoryService.AddCatches`.
3. `ServerScriptService/Economy/PlayerInventoryService` & `EconomyService`: Tracks `dailyTasks` and `weeklyTasks` in `PlayerProfile_v1`, checks UTC rollovers, advances progress in `AddCatches` / `SellFish` (including `AutoSellWeave`), and enforces `0.3s` claim debounces.
4. `StarterPlayerScripts/Economy/EconomyStateStore` & `DailyTasksUiController`: Mirrors both task lists and renders `DailyTasksPill` (`T`), `Daily | Weekly` modal tabs, and `DailyTaskToast`.
