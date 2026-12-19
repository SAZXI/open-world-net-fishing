---
title: Release Validation Phases
status: active
area: production
updated: 2026-12-15
---

# Release Validation Phases

This is the single status overview for the four stabilization and release-readiness phases from the repository audit. [[Sprint Board]] holds the task-level queue; this note groups the work by exit goal. Feature development in [[Season 1 Mechanics Plan]] and post-launch content in [[Roadmap]] remain separate.

## Phase 1 — Stability

**Goal:** Make persistence, server-authoritative systems, and the project build safe and repeatable.

**Status: In progress — core fixes and controlled verification are complete; final independent-server and real-player shutdown checks remain open.**

### Completed
- Fixed production persistence fail-closed behavior, profile readiness gating, and cross-server session lease protections.
- Passed `14/14` isolated persistence unit tests, profile serialization/migration checks, staging profile round-trip/reconnect, 68-second autosave and lease renewal, controlled lease conflict/recovery checks, and a `BindToClose` flush using a dedicated staging proxy key. See [[DataStore Persistence]].
- Passed Play Solo boat movement correction and finite ocean-bound checks. See [[Boats and Travel]].
- Passed the local Argon build with `59/59` source scripts included; added the root developer README, reconciled asset inventory, and read-only GitHub validation workflow.

### Remaining
- [ ] Test a real lease conflict between **two independent live staging servers** with distinct `JobId`s.
- [ ] Verify controlled real-player server shutdown and cloud flush ordering on the latest staging build.
- [ ] Push the `.github/workflows/validate.yml` fix and record the first passing GitHub Actions run. Earlier runs (including run `49338816507` / job `151828004692` on `7fa996d`) passed Luau compilation but failed in `Build place with Argon` with exit code `127` because Argon 2.0.29 treated `$RUNNER_TEMP/argon/argon` (no `bin/` path segment) as unmanaged and self-deleted it during `--version`.
- [ ] Decide whether to configure a meaningful Roblox-aware semantic Luau analysis toolchain; standalone analyzer output without Roblox definitions is not a valid substitute.
- [ ] Reconstruct and verify Studio-only world/assets from a clean checkout, if clean-clone reconstruction is required for release.

**Exit when:** Both live staging checks pass on the latest approved build, the validation workflow has a recorded successful run, and the release build/world reconstruction path is documented.

## Phase 2 — Gameplay Verification

**Goal:** Verify the existing fishing loop, progression, multiplayer behavior, and supported device input.

**Status: In progress — Play Solo, 2-player co-op, bounded 2-player remote stress, Studio local-server Luau RNG telemetry, and the uninterrupted 45-minute fresh-profile progression playtest passed/completed; mobile `TouchGui`/modal overlaps found in Device Simulator, physical touch-gesture playtest, and deployed-server RNG telemetry remain open.**

### Completed
- Play Solo coverage passed for Easy, Auto-Cast, Challenge outcomes, cancellation and rejection cases, all `15` nets, all `6` zones, and all `6` boats. The seeded economy simulator passed `18/18` source-parity checks; it models expected results and is not deployed-server RNG telemetry. See [[Net Casting System]], [[Fish Spawner System]], and [[Economy and Showcase System]].
- A Server & Clients test with two players ran in memory-only Studio (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, `PlaceId = 0`, `memoryOnlyMode = true`):
  - **A — separate profiles and simultaneous casts:** Pass.
  - **D — seating and player-leave cleanup:** Pass; the non-owner left during a cast and the owner later left, with expected seat/boat cleanup.
  - **E — profile isolation and Career Record Board:** Pass for the temporary in-memory players.
  - **B — same-boat crew aura (retested after status-sync fix):** Pass; both clients symmetrically reported `crewAllies = 1`, `sameBoatAllies = 1`, `sharedAllies = 0`, `bonusLuckPct = 12`, `intervalReductionPct = 6`, `mutChanceBonusPct = 0` when fishing on the same boat (`>14` studs apart and during `Hauling` transitions) in both cast orders.
  - **C — shared-net synergy & boundary checks (retested after status-sync fix):** Pass; both clients symmetrically reported `sharedAllies = 1`, `bonusLuckPct = 24`, `intervalReductionPct = 6`, `mutChanceBonusPct = 15` when both were `Soaking` within `14` studs XZ (`6.0` studs and `13.5` studs) in both cast orders, cleared `sharedAllies` to `0` on both clients as soon as either entered `Hauling`, and returned `0` bonuses for `14.5` studs XZ (`>14`), idle boatmate, unseated/on-foot teammate (`3.0` studs away), and separate boats (`Rowboat_-1` vs `Rowboat_-2`, `9.3` studs away). Zero game script errors across Server, Client 1, and Client 2.
- **Retest provenance:** The synced server script matched disk byte-for-byte (`62,699` bytes; blob `5dce85e`). Test used local players `-1` and `-2`; no cloud experience or Cloud DataStore was touched. Source fix remained uncommitted and unpublished.
- **Bounded 2-player multi-client remote/load stress (memory-only Server & Clients, `GameId = 0`):** Pass — sent `2,254` bounded requests across all `37` client-to-server remote entries (`214` Stage 1 control+malformed + `240` Step 2A + `600` Step 2B + `1,200` Step 2C across 2 concurrent clients). Every `2.0s`-debounced sync remote responded once per client per burst, malformed payloads (NaN/Inf/bad Vector3/oversized strings/invalid enums) caused `0` profile mutations (`P1`/`P2` coins, fish, nets, boats invariant), server Heartbeat stayed smooth (`5,366` frames, `maxDt = 0.0213s`), `0` game script errors, and post-stress valid casts passed cleanly on both clients.
- **Roblox Studio local-server Luau RNG telemetry (`FishSpawnerService` live `Random.new()`, non-mutating, chunked):** Pass — sampled `220,000` live Luau server rolls (`N = 20,000`/case across all `6` zones, Open-Water vs. Shadow boost, `Luck = 1.00 / 2.20 / 2.65`, size tiers, and single/dual mutations; fixed `Day/Clear/NoBait`). All `14/14` goodness-of-fit checks passed at $\alpha = 0.01$ ($\chi^2 \in [0.00, 4.17]$, $\max|z| = 1.64$). *Note: Studio local-server VM sampling only—not deployed public-server telemetry.*
- **Uninterrupted 45-minute fresh-profile progression playtest (Play Solo, `NET FISHING GAME DEV.rbxl`, `GameId = 0`, memory-only):** Completed — full real-time Easy/`Auto` playthrough (`0` errors, `0` interruptions) from `0 C` / `Twine` / `Lv. 1` to `Bamboo Net`, `Dinghy`, **Bluewide** (`4/6` zones), `32/65` Fish Book, `5/14` NPC quests, `Lv. 11 Tidecaster`, and `1,351,558 C` total gross value (`33,651 C` liquid + `668,907 C` bag + `55,000 C` unclaimed book + `594,000 C` spent). At `4m29s`, liquid Coins plus unsold bag value totaled `25,677 C`, but the test did not capture when spendable Coins first reached the `24,000 C` Rope Net price; purchase at `8m09s` was confounded by UI and MCP input overhead, so the `3–5m` purchase target remains unverified. The run flagged a `+109,000 C` Day-1 weekly task/bonus burst at `18m39s`, Lantern Harbor reached at `14m26s` versus the documented `30–45m` target, Set Course snagging on `DriftshoreSupplyRaft` (`28m22s`), and desktop Story modal overlaps. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].

### Remaining
- [ ] **Fix mobile `TouchGui`/modal UI defects caught in Device Simulator (`iPhone 17 Pro` `750×381` & `iPhone 7` `666×374`, landscape) and run a real physical touch-gesture playtest:**
  - `TouchGui.JumpButton` overlaps `CosmeticShopHUD.ShopPill` (`47×14px` on `iPhone 17 Pro`; `46×14px` on `iPhone 7`) and `PhotoModeHUD.PhotoPill` (`19×14px` on `iPhone 7`).
  - `FishBookModal` header & close `X` button are overlapped by higher-`DisplayOrder` top pills (`WorldStatusPill`, `Tasks · 1/3`), and `StoryUnlockBanner` overlaps the bottom of `FishBookModal` and the haul summary toast (`+2 fish · 905 C` on `iPhone 7`).
  - `17` visible interactive buttons scale below `44px` height (`17–27px` tall); all `12` game `ScreenGui`s use `ScreenInsets = CoreUISafeInsets` instead of `DeviceSafeInsets`; desktop hotkey hints (`Photo [P]`, `Manual Helm (WASD)`) remain visible when `TouchEnabled = true`.
  - Studio Device Simulator resizes the viewport and enables `TouchGui` but does not inject real physical touch gestures; real touch-device playtesting remains open.
- [ ] **Blocked (requires approved publish):** Gather deployed public-server Roblox RNG/economy telemetry on an approved staging/release server (Studio local-server Luau VM sampling passed `14/14` checks above, but deployed-server telemetry cannot run without publishing).
- [ ] **Design decision / optional follow-up:** Review [[Phase 2 Fresh-Profile 45-Minute Progression Report]] findings (starter Weekly Tasks `+109k C` Day-1 burst, `DriftshoreSupplyRaft` auto-sail snag, Story modal overlap over shop/dock modals, and Lantern Harbor `PierDeck` water-exit height) before deciding on any economy/UX adjustments.

**Exit when:** Mobile `TouchGui`/modal overlap defects are fixed and verified on a real touch device, deployed-server RNG telemetry is collected (if required for balance decisions), and any economy changes are based on an explicit design decision plus runtime evidence. The co-op status-sync retest, bounded 2-player remote stress, Studio local-server Luau RNG checks, and the 45-minute fresh-profile progression playtest are complete.

## Phase 3 — Presentation

**Goal:** Complete the visual, animation, audio, and optional narrative layers that make the implemented mechanics feel finished.

**Status: In progress for fish art; other presentation work remains planned or parked.**

### Completed
- Common fish and shadow batch rebuilt and wired into the Studio workflow.
- Uncommon fish and `Shadow_Spear` batch imported and integrated.
- Core world blockout and mechanics polish pass completed.

### Remaining
- [ ] Finish and import the nine Unusual Driftshore fish and `Shadow_Flat` batch.
- [ ] Publish final live `Swim_Loop` and `Flop_Loop` animation assets, replace placeholder IDs, and verify permissions/loading in a live server.
- [ ] Complete the custom island, harbor, boat, and environmental art polish pass.
- [ ] Decide when to resume parked audio work (`D1`), Nori companion/ritual (`M2`), sub-zone anchors (`M6`), climax story scenes, and home-dock keepsakes/helper pets (`D4`).
- [ ] Review UI, visual effects, and asset performance on target devices.

**Exit when:** Required launch assets and animations have verified live IDs and permissions, launch-critical visual/audio feedback is complete, and optional story work is either completed or explicitly kept out of launch scope.

## Phase 4 — Release Preparation

**Goal:** Prepare an approved, reproducible release candidate and verify its live configuration.

**Status: Not started; gated by Phase 1/2 sign-off and explicit publishing approval.**

### Remaining
- [ ] Confirm Fishnett as the final title and finalize release scope.
- [ ] Verify Creator Dashboard ownership/permissions for imported asset IDs and resolve animation IDs and GamePass placeholders.
- [ ] Configure and verify live GamePass IDs, purchase ownership behavior, and Paid Random Items compliance.
- [ ] Complete production DataStore and server-shutdown sign-off on the latest staging build.
- [ ] Reconstruct the release place from documented source/assets, then create a clean release build and rollback plan.
- [ ] Run final multi-player, mobile, persistence, monetization, and visual QA against the release candidate.
- [ ] Publish only after the release checklist is reviewed and publishing is explicitly approved.

**Exit when:** The release candidate has a reproducible build path, all production services and monetization settings are verified, final QA is recorded, and a rollback path is ready.

## Current Next Task

1. Fix the mobile `TouchGui`/modal UI overlap defects caught in Device Simulator (`JumpButton` vs `ShopPill`/`PhotoPill`, `FishBookModal` z-order vs top HUD pills & `StoryUnlockBanner`, `<44px` tap targets, `DeviceSafeInsets`), then re-verify in Device Simulator and on a physical touch device.
2. Push the `.github/workflows/validate.yml` Argon `bin/` path fix to record the first passing GitHub Actions CI run, and keep the Phase 1 live-server checks (two-server lease conflict, controlled real-player shutdown) and deployed-server RNG telemetry tracked as blockers until publishing is approved.
3. Review [[Phase 2 Fresh-Profile 45-Minute Progression Report]] to decide whether starter Weekly Task targets/rewards, `DriftshoreSupplyRaft` auto-sail clearance, Story modal z-order over shop/dock modals, and Lantern Harbor `PierDeck` water climb height warrant follow-up fixes.

See [[Sprint Board]] for current ownership and task status. Post-launch expansions remain listed in [[Roadmap]].
