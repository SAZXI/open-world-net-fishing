---
title: Phase 2 Fresh-Profile 45-Minute Progression Report
status: active
area: production
updated: 2026-12-13
---

# Phase 2 Fresh-Profile 45-Minute Progression Report

Observational, real-time 45-minute fresh-profile balance playthrough for **Open-World Net Fishing** (`Phase 2 — Gameplay Verification`). See [[Release Validation Phases]], [[Sprint Board]], [[Net Progression and Shop]], [[Boats and Travel]], and [[Economy and Showcase System]].

---

## 1. Run Metadata & Safety Confirmation

| Field | Recorded Value |
| --- | --- |
| **Date / Window** | `2026-12-13`, `18:31:31`–`19:16:54` (`+08:00`) (`unix 1797157891` → `1797160614`, `2,723s` / `45m23s`, `Auto` toggled off at `45m02s`) |
| **Local Place / Session** | `C:\Users\Felix\Documents\NET FISHING GAME DEV.rbxl` (`Studio PID 22672`, `studio_id: 48c6b779-869b-4ccd-8582-87991c8e2bd3`, Play Solo) |
| **GameId / PlaceId** | `GameId = 0`, `PlaceId = 0`, `persistedToCloud = false` |
| **Persistence Mode** | Confirmed **Memory-Only Studio Mode** (`memoryOnlyMode = true`, console: `[DataStorePersistence] Running in Memory-Only Studio Mode`); zero Cloud DataStore reads/writes |
| **Test Player** | `Michi4s` (`UserId = 3423150293`, temporary in-memory profile) |
| **Synced Source Parity** | Verified byte-for-byte before Play Solo: `NetCastingService = 62,699 B`, `PlayerInventoryService = 129,431 B`, `NetConfig = 10,207 B`, `BoatConfig = 7,227 B`, `EconomyConstants = 10,417 B`, `BaitConfig = 2,744 B` |
| **Pre-Test Cleanup** | Gracefully closed 3 leftover Server & Clients child processes (`PID 16464`, `11152`, `16212`) via `CloseMainWindow()`; verified single Edit Studio (`PID 22672`) remained before starting |
| **Interruptions** | `0` technical interruptions (`0s` paused/excluded); full uninterrupted `45:00` real-time run |
| **Post-Test State** | Play Solo stopped cleanly; Studio confirmed in `Edit` mode. **No code/config edits, no Cloud DataStore writes, no `save_place`, no publish, no commit, and no push occurred.** |

### Source-of-Truth Config Audit (Before Play)
All live configs under `src/ReplicatedStorage/Shared/` (`NetConfig`, `BoatConfig`, `EconomyConstants`, `BaitConfig`, `DailyTasksConfig`, `WeeklyTasksConfig`, `NpcQuestsConfig`) matched the active values documented in [[Net Progression and Shop]], [[Boats and Travel]], and [[Economy and Showcase System]]. No config discrepancy was found.

---

## 2. Starting State (`t = 0:00`) vs. Final State (`t = 45:00`)

| Metric | Fresh Baseline (`t = 0:00`) | Final Endpoint (`t = 45:00`) | Net Change |
| --- | --- | --- | --- |
| **Coins (Liquid)** | `0 C` | `33,651 C` | `+33,651 C` |
| **Unsold Bag Value** | `0 C` (`0/100`) | `668,907 C` (`63/120`, all `Fine`) | `+668,907 C` |
| **Unclaimed Fish Book** | `0 C` (`0/65`) | `55,000 C` (`5` new `Fine` × `11,000 C`) | `+55,000 C` |
| **Spent on Nets & Boats** | `0 C` | `594,000 C` (`509,000` nets + `85,000` boats) | `+594,000 C` |
| **Total Gross Value Generated** | `0 C` | **`1,351,558 C`** *(liquid + bag + unclaimed book + spend)* | `+1,351,558 C` |
| **Owned / Equipped Net** | `Twine` / `Twine` | `Twine, Rope, Reed, Bamboo` / **`Bamboo`** | `4/7` main ladder |
| **Owned / Equipped Boat** | None / `nil` | `Rowboat, Dinghy` / **`Dinghy`** | `2/6` boats |
| **License & Bag Cap** | `Lv. 1 Deckhand (0/240 XP)`, `100` cap, `0` Rebirths | **`Lv. 11 Tidecaster (3,182/3,240 XP)`**, `120` cap, `0` Rebirths | `+10` levels *(Rebirth #1 level-eligible)* |
| **Fish Book** | `0 / 65` | **`32 / 65`** (`49.2%` of launch roster) | `+32` species |
| **Daily / Weekly Tasks** | `0/3` Daily (`SellFish_5`, `CatchAny_8`, `CatchUncommon_2`), `0/3` Weekly (`Weekly_CatchAny_45`, `Weekly_HaulNets_15`, `Weekly_CatchMutated_5`) | **`3/3` Daily + Bonus claimed**; **`3/3` Weekly + Bonus claimed** | `100%` of rolled tasks |
| **NPC Quests Completed** | `0 / 14` | **`5 / 14`** (`Sunny_Perch3`, `Harbor_Anchovy3`, `Harbor_LanternFish1`, `Harbor_MutatedHarbor1`, `Harbor_DriftshoreCod3`) | `+5` quests |
| **Zones Reached** | `SunnyIsland` | **`SunnyIsland → LanternHarbor → Driftshore → Bluewide`** | `4/6` zones |
| **Bait Used** | None (`0` charges) | None (`0` charges; player saved Coins for nets/boats) | — |

---

## 3. Timestamped Progression Table (`0 / 5 / 10 / 15 / 20 / 30 / 45m`)

| Elapsed | Coins (Liquid) | Bag Count / Value | Equipped Net (Owned) | Equipped Boat (Owned) | License | Book / Tasks | Zone & How Reached | Mode, Conditions & Notable Events |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **`0m00s`** | `0 C` | `0/100` (`0 C`) | `Twine` (`Twine`) | None | `Lv. 1 Deckhand (0/240)` | `0/65` · `0/3` | Sunny Island (spawn) | Fresh profile verified (`P2_Prog_00m_Start`); walked to Barnaby (`Sunny_Perch3`), started `Auto` Easy fishing on `MainDock` (`0m50s`); `Day · Clear · High → Mid Tide`. |
| **`5m11s`** | `7,625 C` | `32/102` (`18,052 C`) | `Twine` (`Twine`) | None | `Lv. 2 Deckhand (245/378)` | `7/65` · `1/3` | Sunny Island (`SellingNpcPad`) | Liquid Coins plus bag value totaled `25,677 C` at `4m29s`, but most value remained in unsold fish and was not spendable; the player had also claimed `7` Common Book rewards (`+4,375 C`), `CatchAny_8` (`+1,750 C`), and `Lv. 2` (`+1,500 C`). `Ch. 1 · Ep. 1` story dialogue overlapped `Sell All` (`P2_Prog_05m_RopeNet`). `Night · Breezy · Mid Tide`. |
| **`10m12s`** | `6,618 C` | `23/104` (`27,350 C`) | `Rope` (`Twine, Rope`) | None | `Lv. 3 Netter (420/552)` | `10/65` · `3/3` | Sunny Island (`MainDock`) | Bought `Rope Net` (`24k C`) at `8m09s`; fished `MainDock` with `Auto` through natural **`Glowtide Surge`** (`+7` Uncommon, `6` mutated in ~90s; latest `+4 fish · 2,448 C [Frost]`, `P2_Prog_10m_Snapshot`). |
| **`15m25s`** | `50,647 C` | `18/106` (`16,167 C`) | `Rope` (`Twine, Rope`) | `Rowboat` (`Rowboat`) | `Lv. 4 Netter (526/762)` | `14/65` · `3/3` | **Lantern Harbor** (`Rowboat` Set-Course `14m26s`) | Claimed Book + all `3/3` Daily Tasks/Bonus, turned in `Sunny_Perch3` (`+3,250 C`), sold Sunny haul (`65,647 C`), bought `Rowboat` (`15k C` at `12m49s`), sailed to Lantern Harbor (`P2_Prog_14m_LanternHarbor`), `Auto` boat-fishing (`14` Common, `4` Uncommon, `4` mutated; `+4 fish · 3,313 C [Huge · 2x Moss]`); `Day · Clear · High Tide`. |
| **`19m45s`** | `193,522 C` | `60/110` (`59,153 C`) | `Rope` (`Twine, Rope`) | `Rowboat` (`Rowboat`) | `Lv. 6 Skiffhand (517/1,290)` | `18/65` · `3/3` | Lantern Harbor (swimming to `BoatPier`) | Claimed `4` Harbor Book species + `LanternHarbor Explorer` (`+22,000 C`), all `3` Weekly Tasks + `60k` Bonus (`+109,000 C`), and `Lv. 6` (`+4,500 C`) = **`+135,500 C` burst** at `18m39s`. `39` Common, `21` Uncommon, `10` mutated in bag; `Night · Misty · Mid Tide`. |
| **`29m57s`** | `78,522 C` | `101/114` (`210,167 C`) | `Reed` (`Twine, Rope, Reed`) | `Dinghy` (`Rowboat, Dinghy`) | `Lv. 8 Skiffhand (908/1,962)` | `27/65` · `3/3` | Driftshore → Lantern Harbor (`Dinghy` Set-Course) | Bought `Reed Net` (`110k C`, `21m36s`), turned in `Harbor_Anchovy3` + `Harbor_LanternFish1`, bought `Dinghy` (`70k C`, `23m08s`), reached **Driftshore** (`24m13s`), caught `45` Unusual (`+140k+ C` in ~3m), claimed `9` Unusual Book rewards (`+40,500 C`). Snagged on `DriftshoreSupplyRaft` during return auto-sail (`28m22s`, cleared manually). Natural **`Storm Surge 01:36 · Day`** active. |
| **`45m23s`** *(Auto off `45m02s`)* | `33,651 C` | `63/120` (`668,907 C`) | **`Bamboo`** (`Twine, Rope, Reed, Bamboo`) | **`Dinghy`** (`Rowboat, Dinghy`) | **`Lv. 11 Tidecaster (3,182/3,240)`** | **`32/65`** · `3/3` | **Bluewide** (`Dinghy` Set-Course `41m04s`) | Sold Driftshore bag (`+199,814 C`), completed `Harbor_MutatedHarbor1` + `Harbor_DriftshoreCod3`, closed final `39k` off Harbor Pier, bought `Bamboo Net` (`375k C`, `39m14s`), reached **Bluewide** (`41m04s`), caught `63` `Fine` fish (`668,907 C` in ~4m; best catch `Huge Star KelpEel 49,476 C`, `1 in 144,210`); `Day · Clear · High Tide` (`P2_Prog_45m_End`). |

---

## 4. Net, Boat & Zone Unlock Timeline

| Elapsed | Event Type | Milestone | Cost / Source | Balance After | Evidence |
| --- | --- | --- | --- | --- | --- |
| `0m00s` | Zone (Start) | **Sunny Island** (`Twine Net` starter) | `0 C` | `0 C` | `P2_Prog_00m_Start` |
| `4m29s` | Combined-Value Threshold | Liquid Coins plus unsold bag value reached `25,677 C` (`7,625` liquid + `18,052` bag), exceeding the `24,000 C` Rope price only when bag value is included; this was **not confirmed spendable balance** | `24,000 C` listed price | — | Server `GetProfileSummary` |
| `8m09s` | Net Unlock | **`Rope Net`** bought & auto-equipped at Sunny Island Fishmonger. Purchase time is confounded by ~`45s` of Ep. 1 story UI overlap and ~`2m50s` of MCP mouse-input calibration; exact time liquid Coins first reached `24,000 C` was not captured. | `-24,000 C` | `2,743 C` | `P2_Prog_08m_RopeNetUnlocked` |
| `12m49s` | Boat Unlock | **`Rowboat`** bought & spawned at Sunny Island Marina | `-15,000 C` | `50,647 C` | `P2_Prog_12m_RowboatUnlocked` |
| `14m26s` | Zone Reached | **Lantern Harbor** first reached via `Rowboat` Set-Course auto-sail | — | `50,647 C` | `P2_Prog_14m_LanternHarbor` |
| `21m36s` | Net Unlock | **`Reed Net`** bought & auto-equipped at Lantern Harbor Gear Stall (Pip) | `-110,000 C` | `83,522 C` | `P2_Prog_21m_ReedNetUnlocked` |
| `23m08s` | Boat Unlock | **`Dinghy`** bought & spawned at Lantern Harbor Dock | `-70,000 C` | `26,772 C` | `P2_Prog_23m_DinghyUnlocked` |
| `24m13s` | Zone Reached | **Driftshore** first reached via `Dinghy` Set-Course auto-sail | — | `26,772 C` | `P2_Prog_24m_Driftshore` |
| `39m14s` | Net Unlock | **`Bamboo Net`** bought & auto-equipped at Lantern Harbor Gear Stall (Pip) | `-375,000 C` | `17,901 C` | `P2_Prog_38m_BambooNetUnlocked` |
| `41m04s` | Zone Reached | **Bluewide** first reached via `Dinghy` Set-Course auto-sail | — | `17,901 C` | `P2_Prog_41m_Bluewide` |

*Note on `45:00` headroom:* The combined value of liquid Coins, the unsold Bluewide bag, and unclaimed Fine Fish Book rewards was `757,558 C`; only `33,651 C` was liquid at the endpoint. After selling the bag and claiming rewards, the next boat (**`Coastal Sailboat`**, `275,000 C`) would be affordable at `2.75x` its cost. **`Iron Net`** (`1,200,000 C`) / **`Fishing Skiff`** (`925,000 C`) were within ~`2–3` more minutes of Bluewide `Bamboo Net` fishing, based on the observed haul value.

---

## 5. Earnings, Spending & Key Player Choices

- **Gameplay Style:** Played entirely in **Easy (`Auto`)** mode (zero Challenge casts, zero Bait purchased, zero per-net/per-boat/enchant upgrades bought) to represent a realistic casual first-time player discovering docks, quests, Fish Book, Daily/Weekly tasks, and Set-Course sailing.
- **Major Non-Sale Coin Injections Observed:**
  - **Fish Book discoveries & milestones:** `~+73,875 C` claimed during the run (`7` Common, `11` Uncommon/Harbor + `LanternHarbor Explorer` `+15,000 C`, `9` Unusual `+40,500 C`), plus `+55,000 C` unclaimed (`5` Fine) at `45:00`.
  - **Daily Tasks (`3/3` + Bonus):** `+12,625 C` (`CatchAny_8` `1,750` + `SellFish_5` `1,625` + `CatchUncommon_2` `3,250` + `DAILY_BONUS` `6,000`).
  - **Weekly Tasks (`3/3` + Bonus) at `18m39s`:** **`+109,000 C`** (`Weekly_CatchAny_45` `15,000` + `Weekly_HaulNets_15` `13,000` + `Weekly_CatchMutated_5` `21,000` + `WEEKLY_BONUS` `60,000`).
  - **NPC Quests (`5` turned in):** `+74,000 C` (`3,250 + 4,250 + 9,000 + 15,000 + 42,500`).
  - **License Level-Up Bonuses (`Lv. 2 → Lv. 11`):** `+48,750 C` (`750 × (2+3+4+5+6+7+8+9+10+11)`).
  - **Fish Sales + Final Bag:** `~315,000 C` sold during the run + `668,907 C` unsold Bluewide bag = `~984,000 C` from fishing hauls.
- **Showcase Attempt Note:** Visited Sunny Island's West Promenade Showcase Slot 1 at `11m24s` and clicked the top picker row, but the slot remained empty through `45:00` (test UI-click interaction did not commit `SetShowcaseSlot`); therefore Showcase passive income contributed **`0 C`** in this run.

---

## 6. Runtime Errors, Gameplay Friction & Tool Limitations

- **Console Errors:** **`0` game script errors or `WaitForChild` warnings** across the full 45-minute session. The only console line was the expected `[DataStorePersistence] Running in Memory-Only Studio Mode` warning.
- **Genuine Gameplay / UX Observations:**
  1. **Set-Course Auto-Sail Snag on `DriftshoreSupplyRaft` (`28m22s`):** Selecting `Set Course → Lantern Harbor` from Driftshore (`(15, 3, -675)`) steered the Dinghy toward Lantern Harbor's east bypass leg (`X = 122, Z = -645`) directly into `DriftshoreSupplyRaft` (`(68, 2, -680)`), stopping the boat nose-first against the raft (`P2_Prog_28m_DinghyStuck`). Required manual reverse/steer clear before re-engaging Set Course.
  2. **Story UI Overlapping Active Shop/Dock Modals (Desktop):** `StoryDialogueModal` (`Ch. 1 · Ep. 1`, `P2_Prog_05m_RopeNet`) rendered directly over `MarketModal`'s `Sell All` button, and `StoryUnlockBanner` (`Ep. 04`, `Ep. 06`, `P2_Prog_12m_RowboatUnlocked`) rendered over `BoatDockModal`'s `Fast Travel` button and lower `MarketModal` cards.
  3. **Lantern Harbor `PierDeck` Water Climb Height (`31m15s`):** Swimming players (`Y = 0`) could not jump directly onto `PierDeck` (top at `Y = 4`) and had to swim over to `BoatPier`/`BoardwalkToQuay` (top at `Y = 3`) to re-enter the harbor on foot.
- **Distinguished Tool / Test-Control Overhead (Not Gameplay Gating):**
  - At `4m29s`, combined liquid Coins and unsold bag value reached `25,677 C`, but the bag value was not spendable until fish were sold. At the `5m11s` snapshot, liquid Coins were `7,625 C` and the bag was worth `18,052 C`. Rope Net was purchased at `8m09s`; story UI overlap and MCP mouse-input calibration make that purchase timestamp unsuitable as a normal-player pacing measurement. The exact time the liquid balance crossed `24,000 C` was not recorded.
  - Unfamiliar swimming/camera orientation added `~1m30s` across the two Lantern Harbor dismounts.
  - Showcase Slot 1 click did not register (`0 C` passive income tested).

---

## 7. Pacing Evaluation & Classification

| Progression Segment | Observed Result | Classification | Rationale & Caveats |
| --- | --- | --- | --- |
| **First Net (`Rope Net`, `24,000 C`) vs. `3–5 min` target** | Combined liquid + unsold bag value reached `25,677 C` at **`4m29s`**, but only `7,625 C` was liquid at the `5m11s` snapshot. Purchased at `8m09s`, with story UI and MCP input overhead; exact liquid-affordability time was not captured. | **Inconclusive** | The test did not record when spendable Coins first reached `24,000 C`, so it neither validates nor refutes the 3–5 minute purchase target. A follow-up must time the liquid balance or the actual purchase after ordinary fish sales, without MCP interaction delay. |
| **Early Boat + Harbor (`Rowboat 15k` → `Lantern Harbor`)** | `Rowboat` unlocked at **`12m49s`**; **Lantern Harbor** reached at **`14m26s`**, earlier than the documented ~`30–45m` target. | **Possible pacing concern (faster than target)** | A natural `Glowtide Surge` occurred at `~8m30s–11m30s`, and Book/task/level rewards also contributed. This is one run; review whether the intended Harbor target still applies before changing rewards or prices. |
| **Mid-Game Jump (`Reed Net 110k` + `Dinghy 70k` + `Driftshore`)** | Unlocked **`Reed Net`** (`21m36s`), **`Dinghy`** (`23m08s`), and reached **Driftshore** (`24m13s`) in rapid succession. | **Possible pacing concern** | Driven primarily by the **`+109,000 C` Weekly Tasks + Bonus burst** at `18m39s` (`45` catches / `15` hauls / `5` mutated completed naturally within `18` minutes of a brand-new profile). Combined with `LanternHarbor Explorer` (`+15k`), a brand-new player effectively skips the intended `Rope Net` Lantern Harbor farming phase and buys both `Reed Net` (`110k`) and `Dinghy` (`70k`) almost immediately upon arriving. |
| **Outer-Zone Acceleration (`Bamboo Net 375k` → `Bluewide`)** | **`Bamboo Net`** at **`39m14s`**, **Bluewide** at **`41m04s`**, and **`668,907 C` in `~4m`** of Bluewide `Auto` fishing (`~167k C/min` raw haul value, matching the same order of magnitude as the analytical `EasyShadow`/`EasyOpen` range). | **Inconclusive / Possible pacing concern** | Reached `4/7` main nets, `4/6` zones, `32/65` Fish Book, and **`Lv. 11` (Rebirth #1 eligible)** in a single `45`-minute casual `Auto`-only session without using Challenge mode, Bait, Showcase passive income, or Net/Boat Upgrades. If an active player uses Challenge mode (`~3x` EPM per the analytical model) plus Showcase slots, `Steel`/`Silver` may be reached within ~`60–90` minutes. Whether `45m → Bamboo/Bluewide/Rebirth-1` is the intended cozy pacing or too fast is a **design decision**, not a proven defect from one run. |

### Open Questions for Design Decision / Potential Second Run (No Economy Changes Applied)
1. **Starter Weekly Task Targets & `+60,000 C` Bonus:** Should `Weekly_CatchAny_45` / `Weekly_HaulNets_15` / `Weekly_CatchMutated_5` + `60k` Bonus remain completable in ~`18` minutes on Day 1 (acting as an intentional Day-1 hook into Lantern Harbor & Driftshore), or should starter weekly targets/rewards be scaled so Weekly Tasks span multiple sessions?
2. **Casual vs. Active Target Session Length:** In `45` minutes of `Auto`-only fishing (with ~`5m` of test/snag friction and `0` Challenge casts), the player reached `Bamboo Net`, `Bluewide`, and `Lv. 11`. Should a second validation run test **Challenge-active play** + **Showcase slots** + **No-Glowtide RNG** before making any balance decisions?
3. **Navigation & UI Polish Backlog Items Found During Play:**
   - Offset `DriftshoreSupplyRaft` (or adjust `BoatDriveController` bypass waypoints) so `Set Course → Lantern Harbor` from Driftshore does not collide with the raft.
   - Ensure `StoryDialogueModal` / `StoryUnlockBanner` do not occlude `MarketModal` / `BoatDockModal` action buttons.
   - Check Lantern Harbor `PierDeck` water-exit height or add a water ladder/low landing step.
