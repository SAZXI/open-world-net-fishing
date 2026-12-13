---

kanban-plugin: board

---

## Backlog

- [ ] [Stability · P1] Reproducible project validation — **Completed:** Argon 2.0.29 build verified (`59/59` `src/` `.luau` scripts included, `0` omitted), local seeded simulator run passed (`py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`, `18/18` parity checks, Python 3.13.13), root `README.md`, reconciled `ASSET_OWNERSHIP.md` (35 FBX + terrain sources + Studio-only asset/world gap inventory), and `.github/workflows/validate.yml` (verified pinned Argon 2.0.29 & Luau 0.750 URLs/SHA-256 digests, read-only). **Pending:** first remote GitHub Actions pass (requires push), local `luau-compile` (not installed locally), semantic Luau type analysis (needs `luau-lsp` + `globalTypes.d.luau` + `sourcemap.json`; 54/59 scripts use Roblox APIs), Creator Dashboard asset ownership verification & animation/GamePass ID resolution, and Studio-only world reconstruction if clean-clone builds are required ([[DataStore Persistence]])
- [ ] [Stability · QA] Persistence regression verification — live cloud `DataStoreService` sign-off — **Completed on staging (`Universe 10786649887` / `Place 91883509902622`):** `14/14` isolated Studio unit tests (`0` failed, incl. shutdown ordering, in-flight save coordination, and retaining the lease after a failed flush), VM serialization/migration round-trip, real staging cloud player-profile round-trip & `PlayerRemoving` reconnect (`Player_3423150293` at `coins = 2185`, `2` Perch, `UNLOCKED`), real 60s cloud autosave & lease renewal (`68s` run: `coins 2125 -> 2185`, `savedAt 1797144520 -> 1797144821`, `lockExpiresAt 1797144940 -> 1797145001`), Studio `game:BindToClose` callback flushing a dedicated proxy key (`Player_-902413`, `coins = 902`, `UNLOCKED`), and Play Solo join-conflict kick + active-session `onSessionLost` kick + expired-lease recovery + stale-token write rejection (`P1C2_2c44578a`, `UNLOCKED`). **Pending (blocked on publish + live servers):** (A) true two-server lease test — launching a 2nd local `RobloxStudioBeta.exe` on `91883509902622` handed off to the existing Studio process (`PID 18684`), so two distinct server `JobId`s require publishing to staging and running two live servers; (B) controlled real-player server shutdown — published staging place (`06:07:42Z`) predates latest fixes, publishing is not approved yet, and Open Cloud server-management scopes are not granted ([[DataStore Persistence]])
- [ ] [Deferred · Balance · QA] Progression economy decision — recalculated bait ROI from live `BaitConfig` (`6k/12k/21k/32.5k C`) and moved reproducible RNG/economy simulator into repo (`tools/phase2_rng_economy_sim.py`, `18/18` Luau parity checks, identical seeded runs verified; early baits are net-negative on `Twine`/`Rope`, and `PredatorChum`/`LanternOil` beat `QuickChum` on `Silver` `ChallengePerfect` due to the `0.65s` interval floor). Proposed ~45-minute fresh-profile net + boat progression playtest remains intentionally **deferred**, live Roblox server runtime RNG telemetry check remains open, and no economy changes have been applied yet (pending decision on `TideLure` niche & `SunkenReach` `66.7%` baseline `SuperRare` feel) ([[Net Progression and Shop]], [[Economy and Showcase System]], [[Fish Spawner System]])
- [ ] [Deferred · Phase 2 · Mechanics QA] 2-Player Stress Test — postpone the manual Studio *Test -> Local Server -> 2 Players* run. When resumed, verify co-op crew/shared-net bonuses, simultaneous casts, boat seating and player-leave cleanup, profile isolation, and record-board updates ([[Season 1 Mechanics Plan]], [[Boats and Travel]], [[Net Casting System]], [[DataStore Persistence]])
- [ ] [QA · Mobile & Remotes] Real touch-device mobile playtest & remote flood stress — Play Solo UI layout checks passed (`0` overlaps/clipping/oversized modals at `844x390` & `667x375`). Bounded Play Solo remote check sent `900` requests: `100` each malformed `SellFish`, `BuyBait`, `BuyBoat`, `RequestCast` (NaN/invalid mode), and `SubmitChallengeTiming` payloads, plus `100` each economy/record/shadow/world sync requests; each sync endpoint returned once, malformed mutation/cast requests returned no result events, and Studio console had no errors. Still **pending**: true high-rate multi-client load and real touch-gesture device playtest ([[RemoteEvent Contracts]], [[Net Casting System]])

- [ ] [Parked · Story Pending · M2] Nori Companion, Ritual & Stat-Free Bond Loop (greybox rig, `CompanionService`) ([[Season 1 Mechanics Plan]], [[Story_Bible]])
- [ ] [Parked · Story Pending · M6] Season 1 Sub-Zone Anchors & Supporting Cast Triggers (greybox buoys & milestone hooks) ([[Season 1 Mechanics Plan]], [[Story_Bible]])
- [ ] [Parked · Story Pending · M4 Story] Season 1 Climax Story Scenes & Glowtide Narrative Hooks (Eps 22–24) ([[Season 1 Mechanics Plan]], [[Story_Bible]], [[Story System]])
- [ ] [Parked · Story Pending · D4] Nori's Corner Home Dock Keepsakes & Greybox Helper Pets ([[Season 1 Mechanics Plan]], [[Story_Bible]])
- [ ] [Parked · Skipped for Now · D1] Core Audio / SFX & Hum framework (`AudioConfig` tolerant of blank SoundIds + `SoundController`) ([[Season 1 Mechanics Plan]])
- [ ] [Parked · Post-Mechanics] 3D World Art & Blender Asset Polish Pass (models, animations, textures, & recorded voice clips) ([[Season 1 Mechanics Plan]], [[Island Blockout and Map Spec]], [[Sunny Island]], [[Lantern Harbor]])
- [ ] [Parked · Post-Mechanics] Pre-publish setup: save AutoRecovery over main .rbxl, enable Studio API Services for live DataStore, configure live Robux GamePass IDs, Paid Random Items compliance, and finalize game title ([[DataStore Persistence]], [[Cosmetic Shop]], [[Monetization]])


## Post-Launch (Update 1+)

- [ ] Update 1: Sculpted sub-zone islands (Willowbend, Coral Gardens, Kelpwood), 16-player home dock/land base plots, & dock decorating ([[Lore_and_Concept]], [[Story_Bible]], [[Upgrades]], [[Roadmap]])
- [ ] Update 1: Helper pet companions, Net Crafting, deterministic Comfort Passes & rotating cosmetic shop ([[Roadmap]], [[Monetization]])
- [ ] Update 2: Expanded co-op roles, message in a bottle, fish moods, & remaining Boats #4 / #7–#8 (`Canoe`, `Speedboat`, `Catamaran`) ([[Boats and Travel]], [[Roadmap]])
- [ ] Game Polish (Pre-Launch) ([[Story_Bible]], [[Boats and Travel]], [[Net Casting System]], [[Island Blockout and Map Spec]], [[Sunny Island]], [[Lantern Harbor]])
- [ ] Update 3+: Season Pass (6–8 week track), seasonal events & trading policy review ([[Concept_Summary]], [[Roadmap]], [[Monetization]])
- [ ] Update 3+: Season 2–6 realms & tiers #13–#37 (`UltraRare`–`Glitch`), Boats #9–#11 (`Storm Cutter`, `Ice Breaker`, `Deep Diver`), `GhostNet`, remaining mutations, & The Keeper co-op boss ([[Story_Bible]], [[Fish_Roster]], [[Rarity_Tiers]], [[Upgrades]])


## In Progress

- [ ] [Art · Blender Batch 3] Build & import 9 Unusual Driftshore fish & `Shadow_Flat` batch ([[Unusual Fish Production Spec]], [[Fish_Roster]], [[Common Fish Blender Batch Spec]])
- [ ] [Art · Blender Batch 1] Common Fish 10-Species Final Live Animation Publish (rebuilt & wired in Studio with `Atomic` streaming + Studio `RegisterKeyframeSequence` fallback; remaining: publish final `Swim_Loop` / `Flop_Loop` numeric `rbxassetid://` IDs into `FishConfig.Animations` for live servers & Play Solo verification) ([[Common Fish Blender Batch Spec]], [[Fish_Roster]], [[Fish Animation and Locomotion Reference]])
- [ ] [Mechanics · M4] Multi-Event Ocean Surges (`Glowtide Surge`, `Night Drift`, `Deep Frenzy`, `Storm Surge`) ([[Season 1 Mechanics Plan]], [[World Events]], [[Tides, Day-Night, and Weather]], [[RemoteEvent Contracts]])


## Done

- [x] [QA · P2] Phase 2 Play Solo core gameplay verification: fishing modes (`Easy`, `Auto-Cast`, `Challenge` Perfect/Good/Miss/Timeout, `Cancel`, `TETHER_BROKEN`, `NO_WATER_IN_RANGE`, `BOAT_MOVING_TOO_FAST`, `INVENTORY_FULL`, `SetForcePity`), all 15 nets & 6 boats (incl. max Engine Lv.8 `LanternGalleon` at `118.08 studs/s` with 0 false movement corrections), all 6 zones & active shadow pools (`56` shadows, `6/6` valid zone catches), in-repo reproducible RNG & bait economy model (`tools/phase2_rng_economy_sim.py`, `N=200k`, `18/18` Luau parity checks), and mobile responsive `UIScale` + touch `CancelButton` fixes (2-client multiplayer, live touch-device playtest, live server RNG telemetry, and ~45m progression playtest remain open/deferred) ([[Net Casting System]], [[Boats and Travel]], [[Economy and Showcase System]], [[Fish Spawner System]])

- [x] [Stability · QA] Verified server boat movement correction in Play Solo (`Rowboat`: zero false positives on normal `W` sailing, `+120` stud horizontal spike & client vertical fly-hack corrected with velocity zero + `0.5s` ownership reclaim) and added ocean world-bound checks (`X[-540..540], Z[-1440..240], Y[-20..30]`, verified in Play Solo) ([[Boats and Travel]])
- [x] [Stability · P1] Added server-side boat displacement/speed validation, safe-pivot correction, and per-player sample cleanup ([[Boats and Travel]])
- [x] [QA · P1] Added isolated inventory transaction and profile lease unit tests; Studio rerun passed `11/11` (`0` failed) after session-release fix ([[DataStore Persistence]])
- [x] [Art · Blender Batch 2] Built, imported & wired 10 Uncommon fish (`Fish_Mullet`…`Fish_LanternFish`) + `Shadow_Spear` (`Atomic` streaming, `FishConfig` visuals/archetypes, `Spear` `PreSimulation` turn curvature & rarity-matched shadow swimmer display) ([[Uncommon Fish Production Spec]], [[Fish_Roster]], [[Common Fish Blender Batch Spec]])
- [x] [Art · Blender & Client Anim] Rebuilt 10 Common Fish + 4 Shadow Proxies (`-Z` nose, 5-role `.color_srgb` palettes, 14 rings, segmented spine-synced fins), replaced in Studio (`Atomic` streaming + `ReplicatedStorage.Assets.Animations` Studio fallback), wired idle/hover cadence + `PreSimulation` turn curvature + flush `Y = 0` shadow alignment, and populated `06_References` + `FULL_GDD.md` ([[Common Fish Blender Batch Spec]], [[Fish Spawner System]], [[Fish Animation and Locomotion Reference]], [[Cute Stylized Fantasy Fish Design Reference]], [[Hybrid World Art and Asset Pipeline Reference]])

- [x] [Mechanics · Polish] Core Blockout & Mechanics Polish Passes (edge cases, balance, & blockout flow) ([[Season 1 Mechanics Plan]], [[Boats and Travel]], [[Net Casting System]], [[DataStore Persistence]])
- [x] [Mechanics · D5] Career Record Board, Photo Mode & Remaining Side Nets (`BubbleNet`, `ChainNet`) ([[Season 1 Mechanics Plan]], [[Net Progression and Shop]])
- [x] [Mechanics · D3] Co-op Crew Bonuses & Shared Net Casting ([[Season 1 Mechanics Plan]], [[Boats and Travel]], [[Net Casting System]], [[RemoteEvent Contracts]])
- [x] [Mechanics · M4-Lite] Server-Wide Ocean Event (Surge mechanics only: periodic/triggerable ocean surge, water/sky cues, Star/Rainbow mutation surge & bonus luck, zero story/dialogue) ([[Season 1 Mechanics Plan]], [[World Events]], [[Tides, Day-Night, and Weather]], [[RemoteEvent Contracts]])
- [x] [Mechanics · D2] Dynamic Fish Hotspots & Roaming Trophy Schools (`FishSpawnerService`, `FishShadowVisualController`, `NetCastingService`) ([[Season 1 Mechanics Plan]], [[Fish Spawner System]], [[RemoteEvent Contracts]])
- [x] [Week 2 · M1] Story Episode Engine & Replay Journal (S1 Eps 1–24, `StoryService`, `PlayerProfile_v1.story`) ([[Season 1 Mechanics Plan]], [[Story_Bible]], [[Story System]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] [Week 1 · M3] Squall / Storm weather + StormNet side net ([[Season 1 Mechanics Plan]], [[Tides, Day-Night, and Weather]], [[Net Progression and Shop]])
- [x] [Week 1 · M5] Fair-Odds Pity Timer in NetCastingService / PlayerInventoryService ([[Season 1 Mechanics Plan]], [[Net Casting System]], [[DataStore Persistence]])
- [x] [Week 1 · Option A] Island & Outer-Zone Net Unlocks (`ShopZoneId`, `NetShopAnchor` validation, & 4 Greybox Floating Supply Rafts) ([[Season 1 Mechanics Plan]], [[Net Progression and Shop]], [[RemoteEvent Contracts]])
- [x] Sync `Story_Bible.md`, Obsidian vault lore (`Nori's List` / `Drift Isles` / `Glowtide`), and canonical NPC names (`Barnaby`, `Mira`, `Pip`, `Fishmonger`) ([[Story_Bible]], [[Fish Book]], [[Island NPC Quests]], [[Sprint Board]])
- [x] Update: Boat Names, License Lv. 1–50 & Ranks, and Rebirth System ([[Fishing License]], [[Island NPC Quests]], [[Boats and Travel]], [[Upgrades]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core Blockout & Core Mechanics Polish (Pass 1) ([[Boats and Travel]], [[Net Casting System]], [[DataStore Persistence]], [[Island NPC Quests]])
- [x] Core System: Full 10-Mutation Pool & Special Side Nets ([[Fish_Roster]], [[Net Progression and Shop]], [[Upgrades]], [[DataStore Persistence]])
- [x] Core System: Complete 65-Species Launch Roster & Rarity/Zone Pools ([[Fish_Roster]], [[Fish Book]], [[Rarity_Tiers]])
- [x] Core System: Net Enchant Slots (1–3) & Auto-Sell Weave ([[Upgrades]], [[Net Progression and Shop]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core System: Coin-Purchased Bait & Chum + Weekly Tasks ([[Economy and Showcase System]], [[Daily Tasks]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core System: Challenge Resisting Fish, Dual-Mutation Rolls & Career Records ([[Net Casting System]], [[Fish_Roster]], [[Fishing License]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core System: Mid/Endgame Quests, Expanded Daily Tasks & Signature Boat Perks ([[Daily Tasks]], [[Island NPC Quests]], [[Boats and Travel]], [[Upgrades]])
- [x] Core System: Set-Course Auto-Sail & Fast-Travel Docks ([[Boats and Travel]], [[Upgrades]], [[RemoteEvent Contracts]])
- [x] Core Endgame Progression: Steel & Silver Nets, Endgame Boats, and Double Rare / Super Rare Species ([[Net Progression and Shop]], [[Boats and Travel]], [[Upgrades]], [[Fish_Roster]])
- [x] Core Mid-Game Progression: Bamboo & Iron Nets, Sailboat & Fishing Skiff, and Unusual/Fine/Rare Fish Zones ([[Net Progression and Shop]], [[Boats and Travel]], [[Upgrades]], [[Fish_Roster]])
- [x] Challenge mode (aim & timing bar) ([[Net Casting System]], [[RemoteEvent Contracts]], [[Concept_Summary]])
- [x] Core Loop & Edge-Case Stress Test (Net Casting, Boat Fishing & Persistence Integrity) ([[Net Casting System]], [[Boats and Travel]], [[DataStore Persistence]])
- [x] Decide & implement per-boat / per-net upgrade UI placement (kept shared Upgrades tabs) ([[Upgrades]])
- [x] Add Fish Book species flavor descriptions & License-rank NPC greetings ([[Lore_and_Concept]], [[Fish Book]], [[Fishing License]])
- [x] Add Fish Book milestone harbor light VFX & flavor text ([[Lore_and_Concept]], [[Fish Book]])
- [x] Add Lore & Concept doc and sync Concept Summary (retired Lantern Tides pitch superseded by Story_Bible.md) ([[Lore_and_Concept]], [[Concept_Summary]])
- [x] Refactor upgrades to per-net, per-boat & showcase pool tiers per Upgrades.md ([[Upgrades]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Add upgradeable Fishing Stats & Boat Upgrades ([[Upgrades]], [[Boats and Travel]], [[Net Progression and Shop]])
- [x] Rebalance economy (10x scale, slower early income & longer progression) + slower License XP curve ([[Rarity_Tiers]], [[Fishing License]], [[Economy and Showcase System]])
- [x] Build Cosmetic Shop & fair Robux store framework ([[Cosmetic Shop]], [[Monetization]], [[Roadmap]])
- [x] Build Island NPC quests (e.g. "bring me 3 Perch") ([[Island NPC Quests]], [[Roadmap]])
- [x] Build Tides, Day/Night cycle & simple weather ([[Tides, Day-Night, and Weather]], [[Roadmap]])
- [x] Build Daily Tasks system & rewards ([[Daily Tasks]], [[Roadmap]])
- [x] Build Fishing License XP & level progression ([[Fishing License]], [[Roadmap]])
- [x] Build Fish Book collection UI & basic rewards ([[Fish Book]], [[Fish_Roster]], [[Roadmap]])
- [x] Sync NetConfig, shop & DataStore migration from Bamboo to Reed Net #3 ([[Net Progression and Shop]])
- [x] Sync FishConfig & spawner to 20 starter species & 2.5x tier pricing ([[Fish_Roster]], [[Rarity_Tiers]])
- [x] Blockout Lantern Harbor hub & multi-dock boat spawning ([[Lantern Harbor]], [[Boats and Travel]])
- [x] Build Easy (AFK) net casting & auto-haul
- [x] Add 2 MVP boats (Rowboat, Dinghy)
- [x] Build fish shadow spawner (initial 9-species prototype)
- [x] Add 3 MVP mutations (Gold, Bubble, Moss)
- [x] Blockout Sunny Island dock & water
- [x] Build selling NPC & 3 showcase slots
- [x] Add 3 starter nets prototype (Twine, Rope, Bamboo)
- [x] Set up DataStore saving




%% kanban:settings
```
{"kanban-plugin":"board"}
```
%%
