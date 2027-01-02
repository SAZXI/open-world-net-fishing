# Source First Verification Checklist

Audit of the working checkout on 2026-12-27. Scope is source and existing offline checks. No Studio interaction, sync, save, publish, live data access, or gameplay changes were performed for this audit.

## Reusable checklist

- [ ] Record Git status and distinguish tracked differences from untracked work. Preserve both.
- [ ] Identify the server rule owner and configuration. Trace the request, validation, mutation, response and client presentation.
- [ ] Compare the working tree with HEAD for odds, rewards, timing, geometry queries, physics, ownership and persistence. Record changes outside the intended visual scope.
- [ ] Inspect failure tests for rejected requests, full containers, departure, reconnect and event cleanup. Record missing integration tests.
- [ ] Run available deterministic checks. Record the exact command, result and what it covers.
- [ ] Report source review, build, sync, runtime, save/reopen and device performance independently.
- [ ] For an authorized runtime session, collect matched views, client/server logs and profiler captures before proposing optimization.

## Findings by impact

1. **High — weather changes affect fishing.** The current diff adds Rain, changes weather weights and makes mist an independent modifier in `src/ReplicatedStorage/Shared/WorldEnvironmentConfig.luau` (`WEATHER_LIST`, `CombineFishingModifiers`). `src/ServerScriptService/World/WorldEnvironmentService.luau` rolls mist and returns modifiers through `GetFishingContext`. `src/ServerScriptService/NetCasting/NetCastingService.luau` consumes the result at cast and final resolution. Rain also adds special-net and mutation handling in that service and `src/ServerScriptService/NetCasting/FishSpawnerService.luau`. These are gameplay changes already in the checkout. Confirm intentional balance before release.
2. **High — plot display eligibility still checks Plot 01.** `src/ServerScriptService/Economy/PlotService.luau` now resolves owned crates and slots for any assigned plot, but `src/ServerScriptService/Economy/PlayerInventoryService.luau` sets `pilotDisplay` for plot ID 1 in the economy emission and `setupPlayer` paths. A fresh player assigned plot 2 can therefore lack a published visitor display unless the saved flag was already true. This is a source-derived risk. Verify with two fresh profiles and plot reassignment before rollout.
3. **Medium — shared water queries and wave math changed.** `src/ReplicatedStorage/Shared/OceanWaterQuery.luau` extends the obstruction ray from 12 to 120 studs. Server cast and fish spawn validation call `GetSurface`, so overhangs can change valid locations. `src/ReplicatedStorage/Shared/OceanWaveMath.luau` changes spatial exposure and wave amplitude. Client `src/StarterPlayer/StarterPlayerScripts/World/OceanWaveVisualController.luau` samples it. The server water datum remains `ZoneMapConfig.WATER_SURFACE_Y = 0`; `src/ServerScriptService/Boats/BoatService.luau` uses `BoatConfig.WATER_SURFACE_Y` for flotation. Do not infer physical wave motion from the rendered mesh.
4. **Medium — event cleanup and late join need integration evidence.** `src/ServerScriptService/World/WorldEventService.luau` resets state in `enterIdle` and broadcasts it. Surge-spawned hotspots have their own expiry in `FishSpawnerService`. Check that visual/audio overrides clear while legitimate hotspots expire normally and base rain returns. A late join should receive the current snapshot without replaying an opening.

The event schedule and event modifier configuration show no tracked diff in `src/ReplicatedStorage/Shared/WorldEventConfig.luau` or `src/ServerScriptService/World/WorldEventService.luau`. The tracked boat-service diff is a bounds comment only. The checkout also changes fish refill distribution, swim casting rejection and boat waypoint configuration. Git compares the entire working tree with HEAD. It cannot establish which edits belong to a particular visual pass without a separate baseline. No changes were made to these files in this audit.

## Ownership and reuse

### World events and weather

- `src/ServerScriptService/World/WorldEnvironmentService.luau` owns weather rolls, mist and `GetFishingContext`. Reuse its snapshot and `WorldStateChanged` / `RequestWorldState` remotes.
- `src/ServerScriptService/World/WorldEventService.luau` owns `enterWarning`, `enterActive`, `enterIdle`, `GetFishingModifiers` and `GetHotspotSurgeModifiers`. Reuse `WorldEventStateChanged` / `RequestWorldEventSync` and `src/ReplicatedStorage/Shared/WorldEventConfig.luau`. The server bootstrap in `src/ServerScriptService/NetCasting/NetCastingServer.server.luau` connects the surge hotspot check.
- `src/StarterPlayer/StarterPlayerScripts/World/WorldClient.client.luau` routes snapshots to `WorldEnvironmentController.ApplyWorldState` and `ApplyWorldEventState`. Reuse `GetOceanSnapshot` for `OceanSurfaceVfx`, `ShorelineVfx` and `OceanWaveVisualController`. HUD presentation lives in `WorldStatusUiController`. See `docs/02_Systems/World Events.md`, `Tides, Day-Night, and Weather.md` and `docs/04_Tech/RemoteEvent Contracts.md` under `myrobloxgame`.

### Plots, aquarium and crate

- `src/ServerScriptService/Economy/PlotAllocator.luau` owns assignment and queue promotion. `PlotService.GetOwnedSlot` and `GetOwnedPilotCrate` resolve the caller's plot. `src/ServerScriptService/Economy/EconomyService.luau` checks ownership, proximity, payload and debounce in `onSetShowcaseSlot` and `onClaimShowcaseCoins`.
- `src/ServerScriptService/Economy/PlayerInventoryService.luau` owns `TransferPilotCrate`, `SetShowcaseSlot`, `ClaimShowcaseCoins`, `buildSaveSnapshot` and `hydrateProfile`. Reuse `InventoryTransactionRules.TransferFish` for atomic crate moves. The separate `CrateTransfers.Move` helper has its own tests, while the live transfer path calls the former.
- `src/ServerScriptService/Economy/DataStorePersistenceService.luau` routes load/save through `ProfileSessionStore` and session finalization. The physical station is under `Workspace.SunnyIsland.Plots.Plot_XX`, including `OpenNetShed_Pilot.CatchCrate` and `HarborAquarium.AquariumInteraction` when authored. Their presence was not checked in Studio.
- `src/StarterPlayer/StarterPlayerScripts/Economy/EconomyClient.client.luau` routes prompts to `EconomyUiController.OpenCatchCrate` and `OpenShowcaseSlot`. `EconomyUiController` sends `SetShowcaseSlot` and `ClaimShowcaseCoins`. `ShowcaseVisualController` renders local and published visitor fish using existing fish rigs. Reuse `EconomyStateStore` and the existing remotes. See `myrobloxgame/docs/02_Systems/Economy and Showcase System.md`.

## Failure coverage

Tests live under `src/ServerStorage/UnitTest/Cases/`. These Luau cases were inspected and were not executed.

| Scenario | Existing coverage | Missing verification |
| --- | --- | --- |
| Distinct plots | `NetShedPlotAssignment_Test` and `InventoryTransactionRules_Test` cover allocator uniqueness and promotion | Two actual players, fresh plot 2 display and visitor visibility |
| Visitor edits | Server checks owned station and distance in `EconomyService` | No direct remote-level visitor rejection case found in these tests |
| Full destination | `CrateTransfers_Test` and `InventoryTransactionRules_Test` check rejection and unchanged lists | Exercise the actual crate and aquarium paths with full bag and full crate |
| Save, rejoin, reassignment | `ProfileSessionStore_Test` and `ProfileFinalization_Test` cover leases and final-save failures | Real save/rejoin with fish UID preserved and a different plot; failed save and retry |
| Event end and late join | `WeatherAndRegionAtmosphere_Test` checks visual preset isolation and modifier composition | No event lifecycle integration case found for non-default weather or second-client late join |

Concrete regression to add after authorization — assign two fresh profiles to plots 1 and 2, publish a fish from player 2, and assert that a third client sees the fish on plot 2. Release plot 2, promote a queued player, and assert the old display is cleared. The current `pilotDisplay` plot-1 gate is the suspected failure.

## Verification status

| Stage | Status and evidence |
| --- | --- |
| Source review | Complete for traced paths above. Git diff and source inspection only. |
| Offline checks | `node assets/vfx_study/test_fishnett_design.cjs` passed 621188 canvas calls. This checks the browser sketch, not Roblox VFX. `node assets/sfx_study/check.mjs` passed 16 WAV format and clipping checks. These are study renders. Scoped `git diff --check` passed. |
| Build | Passed. `argon build robloxgame.project.json --output .fishnett-source-audit-20261227.rbxlx --xml` produced a 3,021,407-byte XML file with 127 ModuleScripts and 18 Script/LocalScript items. XML parsed successfully. The temporary output was removed. No server or watch mode was started. This packages source and does not execute Luau or verify visuals. |
| Sync | Not run. Existing Argon connection and host/port untouched. |
| Studio runtime | Not run. User session was explicitly out of scope. Luau unit cases remain unexecuted. |
| Save/reopen | Not run. No place save or live persistence access authorized. Memory-only Studio results would not prove durable storage. |
| Device performance | Not run. No physical-device or profiler capture collected. |

## Next authorized Studio session

1. Use a safe local test copy. Record checkout revision, device, resolution, graphics level, time phase, camera CFrame and settings. Verify synced script versions separately before testing.
2. At the Sunny Island fishing pier, lock the same camera view toward open water. Use Studio chat `/time Day`, `/weather Clear`, `/mist off`. Capture a baseline clip, then `/event warn StormSurge 60` for warning and active. Repeat with `/weather Rain` and `/mist on`. Capture warning, active, and `/event clear` from the same view. Check rain and base weather restoration, reticle and catch sound. Repeat for GlowtideSurge, NightDrift and DeepFrenzy using their IDs. Repeat at night and capture matched clips with timestamps.
3. Enable Low Effects and inspect shoreline spill from the same beach position. Repeat with Reduced Motion enabled and disabled. Verify cast readability and that effects do not stack after repeated starts and clears. Check the actual aquarium prompt and open the aquarium HUD while recording the shoreline view.
3. In a separately authorized two-client session, join during an active event, verify the steady state and end under Rain plus Mist. Assign distinct plots, attempt a visitor edit and a distant crate request, fill destination containers, and compare fish UIDs and balances before and after rejection. For durable rejoin use an explicitly authorized isolated persistence environment and verify reassignment.
4. Capture matched MicroProfiler traces on the same device and camera for baseline, active event, shoreline spill and aquarium HUD open. Record CPU and GPU frame times, p95 frame time, memory, draw calls, visible instances and client/server scopes. Compare script, rendering, mesh update and UI costs before attributing a slowdown to polygon count. Report simulator and physical-device results separately.

Skills consulted were fishnett-environment-atmosphere, roblox-unit-testing, studio-playtest and roblox-perf-profiling. No skill authorizes a live session by itself.
