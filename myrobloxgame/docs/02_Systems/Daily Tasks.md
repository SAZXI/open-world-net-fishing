---
title: Daily Tasks
status: draft
area: systems
updated: 2026-12-01
---

# Daily Tasks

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
| `CatchAny_8` | Catch 8 Fish | Starter | `1` | `CatchAny` | `8` | `350 C` | `35 XP` |
| `HaulNets_3` | Haul 3 Nets | Starter | `1` | `HaulCount` | `3` | `300 C` | `30 XP` |
| `SellFish_5` | Sell 5 Fish | Starter | `1` | `SellCount` | `5` | `325 C` | `35 XP` |
| `EarnCoins_120` | Earn 1,200 Coins from Sales | Starter | `1` | `SellCoins` | `1,200` | `450 C` | `40 XP` |
| `CatchSunny_6` | Catch 6 Fish at Sunny Island | Starter | `1` | `CatchZone` (`SunnyIsland`) | `6` | `375 C` | `35 XP` |
| `CatchHarbor_5` | Catch 5 Fish at Lantern Harbor | Stretch | `1` | `CatchZone` (`LanternHarbor`) | `5` | `700 C` | `55 XP` |
| `CatchUncommon_2` | Catch 2 Uncommon Fish | Stretch | `1` | `CatchRarity` (`Uncommon`) | `2` | `650 C` | `50 XP` |
| `CatchMutated_1` | Catch 1 Mutated Fish | Stretch | `1` | `CatchMutated` | `1` | `800 C` | `60 XP` |
| `CatchUnusual_3` | Catch 3 Unusual Fish | Mid | `5` | `CatchRarity` (`Unusual`) | `3` | `2,200 C` | `85 XP` |
| `ChallengeCatch_4` | Catch 4 Fish in Challenge Mode | Mid | `5` | `ChallengeCatch` | `4` | `1,800 C` | `75 XP` |
| `EarnCoins_8000` | Earn 8,000 Coins from Sales | Mid | `6` | `SellCoins` | `8,000` | `2,400 C` | `90 XP` |
| `DeepZoneCatch_Driftshore_6` | Catch 6 Outer-Sea Fish (Driftshore+) | Mid | `7` | `CatchZones` (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) | `6` | `2,600 C` | `95 XP` |
| `CatchRare_2` | Catch 2 Rare Fish | Endgame | `10` | `CatchRarity` (`Rare`) | `2` | `6,500 C` | `140 XP` |
| `ChallengeCatch_8` | Catch 8 Fish in Challenge Mode | Endgame | `10` | `ChallengeCatch` | `8` | `5,200 C` | `125 XP` |
| `EarnCoins_35000` | Earn 35,000 Coins from Sales | Endgame | `12` | `SellCoins` | `35,000` | `8,500 C` | `160 XP` |
| `DeepZoneCatch_DeepReef_5` | Catch 5 Deep-Water Fish (Deep Reef+) | Endgame | `14` | `CatchZones` (`DeepReef`, `SunkenReach`) | `5` | `11,000 C` | `190 XP` |

---

## 2b. Weekly Tasks (7-Day UTC Rotation)
- **UTC Week Key:** `weekKey = math.floor(os.time() / 604800)` (resets every 7 UTC days).
- **License-Gated Weekly Pool (`WeeklyTasksConfig`):** 12 longer-term objectives across Starter (`Lv. 1+`), Mid (`Lv. 5–7`), and Endgame (`Lv. 10–14`), rolling 3 distinct weekly tasks per week (Lv. 1–4: `3 Starter`; Lv. 5–9: `1 Starter + 2 Mid`; Lv. 10+: `1 Mid + 2 Endgame`) with mid-week preservation across License level-ups.
- **Weekly Rewards & Bonus (`ClaimWeeklyTaskReward`):** Claimable per task, as **Claim All**, or via the **All 3 Weekly Tasks Bonus** (`+12,000 C` + `+320 XP`), accessible via a `Daily | Weekly` tab toggle inside `DailyTasksModal` (no extra HUD pills).

---

## 3. Progress Hooks & Rewards (Server-Authoritative)
- **Progress Hooks:**
  - `PlayerInventoryService.AddCatches(player, rawCatches, zoneId?, castMode?)` (with `zoneId` and `castMode` passed from `NetCastingService`): increments `HaulCount` (`+1` per haul when catches > 0), `CatchAny` (`+#added`), `CatchZone` (when `zoneId` matches), `CatchZones` (when `zoneId` is in `ZoneIds`), `CatchRarity` (when `entry.rarity` matches), `CatchMutated` (when `#entry.mutations > 0`), and `ChallengeCatch` (when `castMode == "Challenge"`), clamped to each task's `Target`.
  - `PlayerInventoryService.SellFish`: increments `SellCount` (`+soldCount`) and `SellCoins` (`+coinsEarned`), clamped to `Target`.
- **Rewards & Claims (`ClaimDailyTaskReward`):**
  - **Per-Task Claim (`claimType = "Task"`):** Awards the task's Coin + License XP reward.
  - **All-3 Daily Bonus (`claimType = "Bonus"`):** Unlocked once all 3 daily tasks reach `progress >= target`; awards **`1,200 C` + `90 XP`**.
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
- **HUD Trigger Pill (`DailyTasksPill`):** Top-right frosted pill (`Tasks • X/3`, shortcut `T`, gold indicator dot when any task or bonus is ready to claim) positioned at `UDim2.new(1, -332, 0, 16)` cleanly beside `FishBookPill` and `CoinPill`.
- **Modal (`DailyTasksModal`, `440 × 380`, closes via `×` or `Esc`):**
  - **Header:** `"Daily Tasks"`, live `"Resets in HH:MM:SS"` UTC countdown, and a warm gold `Claim All` button when unclaimed rewards `> 0`.
  - **3 Task Cards:** Title, `progress / target` counter, rounded progress bar, `+Coins • +XP` tag, and `Claim` / `Claimed` / `In Progress` state.
  - **Daily Bonus Footer Card:** `"All 3 Daily Tasks Bonus"` (`+1,200 C • +90 XP`) with `X/3` status and `Claim` / `Claimed` / `Locked` button.
  - **Toast (`DailyTaskToast`):** Top-center payout/error feedback pill.

---

## 6. Implementation Plan Summary (Pending Approval)
1. `ReplicatedStorage/Shared/EconomyConstants`: Add `ClaimDailyTaskReward` / `DailyTaskRewardResult` remote names, the 8 task templates, daily bonus constants, `GetUtcDayKey`, and deterministic `GetDailyTaskIds(dayKey)` selector.
2. `ServerScriptService/NetCasting/NetCastingServer`: Create `ClaimDailyTaskReward` and `DailyTaskRewardResult` under `ReplicatedStorage/Remotes/Economy`.
3. `ServerScriptService/NetCasting/NetCastingService`: Pass `initialZoneId` to `PlayerInventoryService.AddCatches(player, committedRaw, initialZoneId)`.
4. `ServerScriptService/Economy/PlayerInventoryService`: Add `dailyTasks` state, UTC rollover check, progress hooks in `AddCatches` / `SellFish`, persistence reconciliation, and `ClaimDailyTaskReward`.
5. `ServerScriptService/Economy/EconomyService`: Validate `ClaimDailyTaskReward` (`0.3s` debounce, payload sanity, alive player) and emit `DailyTaskRewardResult`.
6. `StarterPlayerScripts/Economy/EconomyStateStore` + `DailyTasksUiController` + `EconomyClient`: Mirror `dailyTasks`, listen for `DailyTaskRewardResult`, and render `DailyTasksPill` (`T` shortcut), `DailyTasksModal`, and `DailyTaskToast`.
