---
title: Season 1 Mechanics Plan
status: approved
area: production
updated: 2026-12-27
---

# Season 1 Mechanics Plan (*Nori's List* — 1-Month Sprint)

> **Release scope:** Story-facing UI remains deferred. The Plot 01 pilot is the scope of current base work; there is no all-plot rollout or new claim interaction. See [[Current Build and Next Steps]] for the current order.

> [!NOTE] Pure Gameplay Mechanics Pivot (Story & Audio Paused)
> **Option A**, **M3** (`Squall` + `StormNet`), **M5** (Fair-Odds Pity), **M1** (Story Episode Engine & Replay Journal), **D2** (Dynamic Hotspots & Roaming Trophy Schools), **M4-Lite** (Glowtide Surge Mechanics), **D3** (Co-op Crew Bonuses & Shared Net Casting), **D5** (Career Record Board, Photo Mode & `BubbleNet`/`ChainNet`), and **Core Blockout & Mechanics Polish Passes** are implemented. **M4** Multi-Event Ocean Surges (`Glowtide Surge`, `Night Drift`, `Deep Frenzy`, `Storm Surge`) remains in progress. The two-player verification run and follow-up co-op status-sync retest passed for simultaneous casts/profile isolation, seating/leave cleanup, record-board updates, symmetric Crew Aura and Shared Net results, both cast orders, and distance/seating boundaries in memory-only Studio. Bounded two-player remote/load stress (`2,254` requests across `37` client-to-server remotes), Studio local-server Luau RNG telemetry (`220,000` rolls; `14/14` checks), and the 45-minute fresh-profile progression run also completed in memory-only Studio. Mobile HUD/modal defects found in Device Simulator, physical touch-device playtesting, and deployed public-server RNG telemetry remain open. The progression run flagged the Day-1 Weekly Task reward burst and navigation/UI/world-access issues; economy and UX decisions remain open pending review of [[Phase 2 Fresh-Profile 45-Minute Progression Report]]. All story/dialogue work (**M2**, **M6**, **M4 climax story scenes**, **D4**) and audio (**D1**) remain parked. See [[Release Validation Phases]], [[Sprint Board]], [[Story_Bible]], [[Roadmap]], [[RemoteEvent Contracts]], and [[DataStore Persistence]].

## 1. Goal & Guardrails
- **Target:** Finish all gameplay mechanics required to play **Season 1 (*Nori's List*, Episodes 1–24)** start-to-finish within **1 month**.
- **Firm Commitment vs. Stretch:** **M1–M6 + D1 + D2** were scoped as the core Season 1 commitment, alongside stretch items **D3–D5**. In the current pure-mechanics baseline, **Option A**, **M1**, **M3**, **M4-Lite**, **M5**, **D2**, **D3**, **D5**, and **Polish** are complete; **M2**, **M4 Climax Story**, **M6**, **D1**, and **D4** remain parked.
- **Scope Boundary:** Publishing setup, live monetization/GamePass wiring, and 3D/voice art polish are **paused** for this sprint—focus strictly on server-authoritative gameplay systems, blockout anchors, and clean UI/audio hooks.
- **Architecture Guardrail:** Keep `PlayerInventoryService.luau` thin (additive `PlayerProfile_v1` fields + minimal accessors only); isolate new mechanics in dedicated modules (`StoryService.luau`, `CompanionService.luau`, `WorldEventService.luau`, `SoundController.luau`).
- **Asset & Placeholder Guardrail:** Keep `AudioConfig.luau` tolerant of blank/placeholder `SoundId`s, and keep **M2**, **M6**, and **D4** strictly greybox blockout parts.
- **Compatibility:** Keep all existing `PlayerProfile_v1` save keys and IDs backwards-compatible using additive schema updates.

---

## 2. Already Built Baseline (`src/` Audit)
- **Core Loop & Modes:** Easy (AFK) + Challenge mode (aim/timing bar + 12 resisting fish), 7 active rarity tiers (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`–`Colossal`) + `1 in X` odds + unified **Luck** alignment, all **65 launch species** across 6 zones (`SunnyIsland` → `SunkenReach`), and all **10 mutations** (with dual-mutation rolls).
- **Progression & Economy (`+5x` scale):** All 7 main nets (`Twine` → `Silver`) + 8 special side nets (`LanternNet` → `GoldenNet`), 6 boats (`Rowboat` → `LanternGalleon`) with passive perks, set-course auto-sail & fast-travel docks, per-net/per-boat/per-second Showcase (`Coins/sec`) upgrades, 1–3 Enchant slots + Auto-Sell Weave, Bait/Chum, Fishing License Lv. 1–50 (10 ranks) + Rebirths (Lv. 10+), **Fish Book**, Daily/Weekly tasks, 14 Barnaby/Mira quests (with `TurnInDialogue` & `VoiceLineId` hooks), Cosmetic Shop, Career Record Boards, Photo Mode, and `PlayerProfile_v1` persistence.
- **World Baseline:** Day/Night (`Dawn`/`Day`/`Dusk`/`Night`), Tides (`Low`/`Mid`/`High`), 4 calm weathers (`Clear`, `Breezy`, `LightRain`, `Misty`), and waypoint-roaming fish shadows.

---

## 3. Must-Have Mechanics *(Required to Play Season 1 Start-to-Finish)*

- [x] **M1 — Story Episode Engine & Replay Journal (S1 Eps 1–24)**
  - **Why:** Zero story progression or dialogue-beat code exists yet; [[Story_Bible]] requires optional, skippable 20–40s episodes unlocked via gameplay milestones (first haul → License/Fish Book/zone milestones → Ep 24).
  - **Scope:** `StoryEpisodesConfig.luau` (all 24 S1 beats mapped onto the 6 existing zones + optional `VoiceLineId` keys), `StoryService.luau` (unlock triggers & server validation), `PlayerProfile_v1.story` additive persistence, and `StoryUiController.luau` (compact skippable dialogue bubble overlay + Journal replay tab).
- [ ] **M2 — Nori Companion & Ritual Loop *(Parked · Story Pending)***
  - **Why:** Nori is the emotional core of Season 1 (*Nori's List*, Eps 1–24), yet has no companion/behavioral system in `src/`.
  - **Scope:** `CompanionService.luau` + `CompanionVisualController.luau` (blockout rig/marker that follows on docks & rides on boats), **The Ritual** (2 float taps + *"Cast it, Knots!"* on first cast of a trip), reactive quips/bubbles on rare catches, mutations, rain, and night, plus stat-free **Bond levels** unlocking emotes and *Nori's Corner* keepsakes.
- [x] **M3 — Squall / Storm Weather, Outer-Sea Feel & `StormNet`**
  - **Why:** `WorldEnvironmentConfig.luau` currently stops at `LightRain` / `Misty`; Season 1 needs storms for Ep 7 (*Rain Day*), Ep 17 (*Braving the Storm* Marlin), Ep 18 (*Storm Eel*), and `Storm` mutation gating, plus a storm-tuned side net.
  - **Scope:** Add `Squall` weather state to `WorldEnvironmentConfig` & `WorldEnvironmentService` (lightning flash/thunder cues, stronger boat wave sway in outer zones while keeping `SunnyIsland` / `LanternHarbor` cozy/safe, boosted `Storm` mutation & luck), and ship **`StormNet`** in `NetConfig.luau` alongside it in Week 1.
- [ ] **M4 — Multi-Event Ocean Surges (`In Progress`) & S1 Climax (Surge Mechanics *In Progress* / Story Scenes *Parked · Story Pending*)**
  - **Why:** [[Story_Bible]] §12 & Eps 22–24 center on **Glowtide Surge** (`Star` + `Rainbow` mutation surge) plus **The Hum**, and expanding M4 with rotating ocean surges (`Night Drift`, `Deep Frenzy`, `Storm Surge`) gives every server cycle distinct biome/gameplay boosts.
  - **Scope:** Expand `WorldEventConfig.luau`, `WorldEventService.luau`, `FishSpawnerService.luau`, `NetCastingService.luau`, and `WorldStatusPill` / `WorldStatusPopover` with `GlowtideSurge`, `NightDrift`, `DeepFrenzy`, and `StormSurge` (reusing `Remotes/World` with zero new RemoteEvents or `PlayerProfile_v1` changes; `M4_Glowtide` triggers strictly on `GlowtideSurge`); **S1 Climax Story Scenes (Eps 22–24)** remain parked.
- [x] **M5 — Fair-Odds Pity Timer**
  - **Why:** Promised in [[Concept_Summary]] & [[Roadmap]] and currently missing (`0` refs in `src/`); essential so players can reliably finish late-S1 catches (`Marlin`, `Coelacanth`, `SuperRare`) without RNG walls.
  - **Scope:** Server-tracked dry-streak counters in `NetCastingService` / `PlayerInventoryService` (gradual luck ramp toward higher-tier/mutated catches, reset on hit, persisted or session-safe).
- [ ] **M6 — Season 1 Sub-Zone Anchors & Supporting Cast Triggers *(Parked · Story Pending)***
  - **Why:** Season 1's 12 story zones map onto the 6 existing water zones ([[Story_Bible]] §6 note); episodes referencing sub-areas (e.g., Pike Challenge in Ep 9, Moon Carp at night in Ep 14, wreck spot in Ep 19) need lightweight zone/time/weather hooks.
  - **Scope:** Add lightweight water-buoy sub-zone markers and condition checks (time-of-day/weather tags on specific S1 milestone catches + minimal blockout NPCs or postcard/radio beats for key S1 cast like Juno & Captain Ro) without building 6 new islands.

---

## 4. High-Impact Depth Mechanics *(Pure Mechanics Active + Parked Audio/Story)*

### Pure-Mechanics Queue (`D2`, `D3`, `D5`)
- [ ] **D1 — Core Audio / SFX & Ambient Soundscape *(Parked · Skipped for Now)***
  - **Why:** `src/` currently has `0` `Sound` instances; audio feedback drastically improves casting/hauling feel without 3D art changes.
  - **Scope:** `SoundController.luau` + `AudioConfig.luau` (centralized `SoundId` table tolerant of blank/placeholder `SoundId`s for cast splash, float-tap ritual, bite chime, Challenge tick/perfect ding, haul pop, coin clink, rain/thunder, and **The Hum**, with mute/volume toggle).
- [x] **D2 — Dynamic Fish Hotspots & Roaming Trophy Schools *(Done)***
  - **Why:** Rewards active boat sailing & scouting beyond static zone farming; matches Update 2 roadmap cleanly.
  - **Scope:** Extend `FishSpawnerService.luau`, `FishShadowVisualController.luau`, and `NetCastingService.luau` with timed **`FeedingFrenzy`** and **`ShimmeringSchool`** hotspots (Neon water rings, extra stock, faster bites, boosted luck/mutation odds) and rare **Roaming Trophy Shadows** (`isTrophy`, long sweeping paths, boosted rarity/weight/mutation rolls, Challenge resisting timing).
- [x] **D3 — Co-op Crew Bonuses & Shared Net Casting *(Done)***
  - **Why:** Boats already support 2–6 seats (`BoatConfig.luau`), and crew synergy/shared nets directly expand multiplayer gameplay.
  - **Scope:** Proximity/same-boat crew aura (`+haul speed` / `+luck` scaling with nearby casters) + lightweight **Shared Net** bonus when 2+ players cast into the same hotspot/school simultaneously.
- [ ] **D4 — *Nori's Corner* Home Dock Keepsakes & Helper Pets *(Parked · Story Pending)***
  - **Why:** Directly supports Ep 11 (*Nori's Corner*) and cozy retention from [[Concept_Summary]].
  - **Scope:** Unlockable greybox dock keepsake toggles/slots on `SunnyIsland` dock tied to S1 episodes/bond levels, plus 1–2 lightweight greybox helper pets (seagull/otter blockout) for cozy haul/flavor animations.
- [x] **D5 — Career Record Board, Photo Mode & Remaining Side Nets *(Done)***
  - **Why:** Career records are already saved in `PlayerProfile_v1`; surfacing them and rounding out remaining side nets adds late-month replayability.
  - **Scope:** In-world/HUD **Record Board** (heaviest catch, Challenge streaks, Fish Book %), **Photo Mode** toggle (hide HUD + camera framing), and `BubbleNet` / `ChainNet` in `NetConfig.luau`.

---

## 5. Explicitly Deferred to Season 2+ *(Cut to Protect the 1-Month Timeline)*
- **Season 2–6 Story, Antagonists & Endgame Bosses:** *The Dredge* (16 eps), Vane & Edda, Dredgeport / Ember Shoals / Crystal Reach / Glowtide Gate, *The First Weavers*, **The Keeper** co-op world boss (S4), *Skyward* (S5), and *The Last Net* (S6).
- **Reserved Rarity Tiers (#8–#37), Gear & Boats:** `UltraRare` through `Glitch/Paradox/Unobtainable`, Coral/Pearl/Starweave/Ancient nets, Boats #7–#12 (beyond `Rowboat` → `LanternGalleon`), and reserved mutations (`Ember`, `Crystal`, `Pearl`, `Ghost`, `Neon`, `Candy`, `Sand`, `Ink`).
- **Separate Sculpted Islands for Sub-Zones:** Building 6 brand-new 3D islands (`Willowbend`, `Coral Gardens`, `Kelpwood`, `Moonwake Bay`, `Icebreak Strait`, `Stormwake Sea`, `Pearl Deep`) — keep S1 mapped onto the 6 existing zones + lightweight buoy sub-spots during this mechanics sprint.
- **Net Crafting & Player Trading:** Recipe/material crafting loops and player-to-player trade systems.
- **Publishing, Live Monetization & 3D/Voice Art Polish:** Live DataStore API Services publish setup, live Robux GamePass IDs / Paid Random Items compliance cleanup ([[Monetization]]), Season Pass, Blender meshes/animations, and recorded voice clips (keep `VoiceLineId` hooks ready).

---

## 6. Pure-Mechanics Execution Queue
- [x] **Completed:** **Option A** (Zone-gated `ShopZoneId` net unlocks + 4 greybox Floating Supply Rafts) + **M3** (`Squall` weather + `StormNet`) + **M5** (Fair-Odds Pity Timer) + **M1** (Story Episode Engine & Journal Replay UI, S1 Eps 1–24) + **D2** (Dynamic Fish Hotspots & Roaming Trophy Schools) + **M4-Lite** (Server-Wide Glowtide Surge Mechanics) + **D3** (Co-op Crew Bonuses & Shared Net Casting) + **D5** (Career Record Board, Photo Mode & `BubbleNet`/`ChainNet`) + **Core Blockout & Mechanics Polish Passes**
- [ ] **In Progress:** **M4 — Multi-Event Ocean Surges (`Glowtide Surge`, `Night Drift`, `Deep Frenzy`, `Storm Surge`)** ([[Release Validation Phases]], [[Sprint Board]])
- [ ] **Parked *(Story & Audio Pending)*:** **M2** (Nori Companion), **M6** (Sub-Zone Cast Triggers), **M4 S1 Climax Story Scenes**, **D4** (*Nori's Corner*/Pets), **D1** (Core Audio/SFX)
- [ ] **Post-Mechanics:** **3D World Art & Blender Asset Polish Pass** → **Pre-Publish Setup** (`.rbxl` save, Studio API Services, live Robux GamePass IDs, Paid Random Items compliance, final title)
