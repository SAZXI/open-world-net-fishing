---
title: Horizon Studio Blockout Plan
status: draft
area: production
updated: 2026-12-27
---

# Horizon Studio Blockout Plan

> **Verification boundary:** This plan records blockout work and earlier snapshots. The current saved-place evidence and rollout gates are in [[Current Build and Next Steps]].

> Historical build record. For current work use [[Horizon Map Redesign Brief]] and [[Island Blockout and Map Spec]].

Step 8 of [[Horizon Map Production Plan]]. Build and review a simple, full-scale version of the approved map in Roblox Studio. Use the [[Horizon Spatial Blueprint Proposal]], [[Sunny Island Spatial Design Proposal]], [[Lantern Harbor Spatial Design Proposal]], [[Outer Regions Spatial Design Proposal]] and [[Horizon Seabed Spatial Proposal]] as the layout references.

![World blueprint](../../../assets/map_design_study/redesign-blueprint.svg)

## Current Studio evidence

The connected Studio instance was in Edit mode and identified as `NET FISHING GAME DEV_AutoRecovery_0.rbxl`. The tree contains existing Sunny Island and Lantern Harbor geometry, outer islands, water and floor tiles, four supply raft models and a separate `PolyDesign_StudioStudy` folder.

The existing Sunny Island tree has ten plot models and a public `ReservedPads/ShowcaseSlots` folder. The approved proposal calls for twelve 80 × 80 plot pads and showcases inside each plot. The current economy and showcase visual code looks under the public folder, so moving showcases requires a later integration change and ownership checks.

## 8.1 baseline and staging

The baseline inventory is complete for the three world groups. It records 161 named anchors, their positions and attributes, plus bounds for 27 groups and orientations for 37 tagged objects.

- [World inventory](../../../assets/map_design_study/studio_baseline_2026-12-18.json)
- [Group bounds and tagged objects](../../../assets/map_design_study/studio_baseline_bounds_2026-12-18.json)

| Finding | Implication |
| --- | --- |
| Ten existing 52 × 52 plot pads | Replace with twelve 80 × 80 pads in the proposed layout. |
| Four supply raft models with shop tags | Exclude from the blockout and remove their runtime registration during integration. |
| Existing public showcase slots | The economy service and showcase visual controller currently resolve these slots under `SunnyIsland/ReservedPads/ShowcaseSlots`. Per-plot ownership and routing need integration work. |
| Studio reports a 60-player limit | Twelve plots do not cover every possible player in a full server. Review plot allocation and capacity before integration. |
| Existing islands use different positions | Use the approved blueprint coordinates for the new layout. |

The baseline also identifies existing boat dock, shop and water tags. Relevant source dependencies include [EconomyService](../../../src/ServerScriptService/Economy/EconomyService.luau), [ShowcaseVisualController](../../../src/StarterPlayer/StarterPlayerScripts/Economy/ShowcaseVisualController.luau), [BoatService](../../../src/ServerScriptService/Boats/BoatService.luau) and [BoatConfig](../../../src/ReplicatedStorage/Shared/BoatConfig.luau).

## Proposed staging

The connected recovery place has unsaved state and the Studio connection supports one open place at a time. The initial `ServerStorage.HorizonBlockout_Staging` folder held region folders and proposed coordinates. Subsequent steps add geometry outside the live world. The folder's presence was verified in Edit mode.

The staging folder is temporary until the place is saved. A separate Studio copy or another reviewed preview approach will be needed to view staged geometry at the approved coordinates without overlapping the existing world. The existing world and studies remain intact.

Place simple anchored geometry in clearly named region groups. Use visible guide colors for land, water, paths, docks and interaction pads. Keep the water surface at Y 0 and retain the six gameplay zone identities.

## Review sequence

Review each part before moving to the next.

| Part | Work | Review evidence |
| --- | --- | --- |
| 8.1 | Inventory existing geometry and anchors. Record paths, positions, tags and dependencies. Establish isolated staging. | Baseline inventory and staging location. |
| 8.2 | Lay out the world frame, zone guides and sailing waypoints. | Overhead view with bounds, footprints and routes. |
| 8.3 | Block out Sunny Island, the cove, pier, nearby shop, boat dock and twelve plots. Place showcase guides inside each plot. | Overhead and avatar-height views, plot dimensions and access review. |
| 8.4 | Block out Lantern Harbor, its quay, shop, lighthouse, arch and boat approach. | Harbor entrance and walking routes. |
| 8.5 | Block out Driftshore, the small Deep Rift ring and the Sunken Reach spike pillar. Keep Bluewide open. | Regional silhouettes, shop pads and boat approaches. |
| 8.6 | Add coarse seabed shelves, channels and foundations across the world. | Depth sections and checks against dock and route clearances. |
| 8.7 | Review the assembled blockout and record corrections. | Views of all regions, access checks and an issue list. |

## Blockout checks

- Match the approved island reservations and shop locations. Keep the small ring island at 160 × 140 studs, with the broader channel below it.
- Keep Sunny Island's shop beside the fishing pier. Check the twelve plot pads, paths and room for three starting and three future showcase pools per plot.
- Check dock approaches with the largest active boat dimensions and draft. Record actual clearances and any unresolved turns.
- Review shoreline access, casting sightlines, water queries and floor heights. Treat gameplay zone seams as invisible boundaries.
- Keep supply rafts out of the proposed blockout. Record existing raft dependencies for Step 10 removal.
- Record screenshots in Edit mode. Play Solo and automated game tests require an explicit request under the workspace rules.

## Scope and handoff

Final meshes, lighting and decoration belong to Step 9. Script changes, zone configuration, shop registration, plot ownership, showcase migration and removal of retired raft logic belong to Step 10. Update remote contracts if payloads change.

Do not save or publish the place without an explicit request. Any unsaved Studio staging must be identified as temporary in the review.

## 8.2 world frame and routes

The staged `ServerStorage.HorizonBlockout_Staging.WorldFrame.FrameGuides` model contains the world bounds, water guides at Y 0, shared zone boundaries, five island reservations, seven waypoints, both sailing routes and five shop markers. The six zone labels carry their gameplay IDs.

![Top-down view of staged Studio geometry](../../../assets/map_design_study/studio-world-frame-readback.svg)

The [manifest](../../../assets/map_design_study/studio_world_frame_manifest.json) comes from the [world-frame generator](../../../assets/map_design_study/build_studio_world_frame.cjs). The [Studio readback](../../../assets/map_design_study/studio_world_frame_readback.json) was checked against it using the [audit](../../../assets/map_design_study/audit_studio_world_frame.cjs).

The audit found 16 water tiles, 381 guide segments and 23 labels. The largest measured endpoint error was under 0.2 studs. All guides are anchored and have collision, touch and query disabled. The longest lines were split to stay within Studio's part size limit.

The user expanded the frame to 4,000 × 4,800 studs. The extra water extends 200 studs beyond each former edge. Island positions, plot sizes and sailing route lengths stay the same.

Studio's viewport captures returned blank, so the temporary preview was removed and the top-down image was drawn from the actual part readback. The staged model remains in ServerStorage. The existing playable world was preserved, and the place remains unsaved.

**8.2 complete.** Review the frame before starting 8.3, the Sunny Island blockout.

## 8.3 Sunny Island

The isolated `ServerStorage.HorizonBlockout_Staging.SunnyIsland.Blockout_8_3` folder contains the full-scale Sunny Island blockout. The existing world remains untouched. The beach slopes into a grass plateau, with a faceted ridge behind the arrival area. The shop sits beside the fishing pier, and a separate dock serves boats.

The twelve 80 × 80 plot pads each contain three starting showcase guides, three future showcase reserves, a cabin reserve and an entrance. Promenades connect the two plot groups to the arrival area. Supply rafts are absent from the blockout.

![Top view from staged Studio geometry](../../../assets/map_design_study/studio-sunny-top-readback.svg)

![Illustrative projection from the spawn area](../../../assets/map_design_study/studio-sunny-spawn-projection.svg)

These views are generated from the actual staged part vertices. The spawn view is an approximate projection. Studio viewport capture was blank during earlier review.

The [generator](../../../assets/map_design_study/build_sunny_blockout.cjs), [manifest](../../../assets/map_design_study/studio_sunny_blockout_manifest.json), [Studio readback](../../../assets/map_design_study/studio_sunny_blockout_readback.json) and [audit](../../../assets/map_design_study/studio_sunny_blockout_audit.json) record the layout. The audit found 398 parts, twelve pads, 36 starting showcases and 36 future reserves. Box vertices matched the manifest within 0.007 studs. Temporary Edit-mode raycasts checked all 103 terrain triangles and twelve pad tops. The largest terrain height difference was 0.46 studs on the steep ridge faces.

The largest configured boat, the 26.5 × 10.6 stud galleon, has an example alongside position at X 510, Z −539. Its hull clears the dock head in plan view. Seabed depth, turning behavior and live docking remain unverified until later steps. No playtest was run.

The staging remains temporary in the unsaved Studio place. No production scripts or gameplay registrations changed.

**8.3 complete.**

## 8.4 Lantern Harbor

The isolated `ServerStorage.HorizonBlockout_Staging.LanternHarbor.Blockout_8_4` folder contains the harbor terrain, curved quay, dock, shop, lighthouse, walking arch and connecting trails. The northern headland was widened locally beneath the arch supports. The inlet remains open toward W2.

![Top view from staged Studio geometry](../../../assets/map_design_study/studio-lantern-top-readback.svg)

![Illustrative W2 approach](../../../assets/map_design_study/studio-lantern-approach-projection.svg)

The images use actual staged part vertices. The approach view is an approximate projection. Studio's Edit viewport capture returned a blank image, and the temporary preview was removed.

The [generator](../../../assets/map_design_study/build_lantern_blockout.cjs), [manifest](../../../assets/map_design_study/studio_lantern_blockout_manifest.json), [Studio readback](../../../assets/map_design_study/studio_lantern_blockout_readback.json) and [audit](../../../assets/map_design_study/studio_lantern_blockout_audit.json) record the blockout. The audit found 1,037 parts and no missing geometry. Box vertices matched within 0.006 studs. Edit-mode raycasts checked all 483 triangle surfaces within 0.301 studs.

Five dock connections overlap in plan view. The steepest trail grade is approximately 26 percent. The lighthouse base corners sit on the summit, and sampled sightlines from W2 to the lighthouse and arch clear the terrain. A galleon berth centered at X −350, Z −900 leaves 6.75 studs between the hull and dock head in plan view. Depth and live turning remain open for later review.

The place remains unsaved and the existing world and production scripts are unchanged. No playtest was run.

**8.4 complete.** Review Lantern Harbor before starting 8.5, the outer regions.

## 8.5 Outer regions

The [outer blockout generator](../../../assets/map_design_study/build_outer_blockout.cjs) produces a [geometry manifest](../../../assets/map_design_study/studio_outer_blockout_manifest.json) with 1,066 triangles and 33 boxes. It includes Driftshore, the small broken Deep Rift ring, the Sunken Reach spike pillar and its landing, and island shop pads. Bluewide remains open.

![Proposed outer blockout](../../../assets/map_design_study/outer-blockout-plan.svg)

The regions are now staged under `ServerStorage.HorizonBlockout_Staging` in each region's `Blockout_8_5` folder. Deep Rift uses the internal `DeepReef` folder. The [audit](../../../assets/map_design_study/studio_outer_blockout_audit.json) confirmed 2,132 unique parts and raycast all 1,066 triangle surfaces within 0.301 studs. Temporary QA geometry was removed.

The place remains unsaved. Dock depth, live boat turns and final walking access remain for later review. Bluewide has no island geometry. Step 8.6 covers the seabed.

## 8.6 Seabed

The staged `ServerStorage.HorizonBlockout_Staging.Seabed.Blockout_8_6` contains a continuous, faceted floor across the world frame. The height field blends zone depths, adds coastal shelves and channels, and supports the Sunken Reach pillar. Cells near islands are refined to 100 studs.

![Generated seabed plan and sections](../../../assets/map_design_study/studio-seabed-plan.svg)

The [generator](../../../assets/map_design_study/build_seabed_blockout.cjs) produced 1,536 triangles, represented by 3,072 staged wedges. [Studio surface checks](../../../assets/map_design_study/studio_seabed_surface_audit.json) sampled every triangle. The [depth audit](../../../assets/map_design_study/studio_seabed_depth_audit.json) sampled the sailing routes and five dock positions. Dock floor heights range from −12.6 to −81.53 studs.

The floor remains in ServerStorage. Live boat turns, fish spawning and final underwater art still need integration and review. The place remains unsaved.

**8.6 complete.** Next is 8.7, the assembled blockout review.

## 8.7 Assembled review

![Assembled world plan](../../../assets/map_design_study/assembled-blockout-plan.svg)

The plan combines the staged geometry manifests at world scale. Water is omitted so the floor is visible. The geometry remains isolated in ServerStorage.

Studio Edit-mode inventory confirmed all seven staging groups and 7,071 anchored parts before the landing revision. The review found the Sunken Reach apron protruding through the shop pad. The apron was lowered and the landing top flattened. The revised surfaces passed 136 Edit-mode ray checks. The [assembled shop audit](../../../assets/map_design_study/assembled_blockout_audit.json) sampled all five pads and found no remaining ground protrusions.

## Remaining integration and validation

| Item | Status |
| --- | --- |
| World layout | Five island locations and six region identities staged. Bluewide stays open. |
| Sailing | Seven route segments sampled against the floor. Live turning and docking remain untested. |
| Sunny plots | Twelve pads with individual showcase guides. Ownership and capacity for the 60-player limit need integration. |
| Zone configuration | `ZoneMapConfig` still uses the old world bounds and seams. Update bounds, polygons and land exclusions in Step 10. |
| Shops and travel | Staged pads have no gameplay registration. Align shop targets, dock arrivals and waypoints during integration. |
| Supply rafts | Excluded from the new blockout. Existing assets and runtime references remain until Step 10 removal. |
| Fish and water | Check spawning, casting and water queries against the new floor and coastlines in Step 11. |
| Performance | The blockout uses thousands of wedge parts. Replace with optimized art geometry during Step 9 and profile in Step 11. |
| Visual review | The plan is a geometry projection. Studio viewport capture returned blank in earlier reviews. Avatar-height and boat views need visual review in a playable copy. |

No playtest was run. The existing world and production scripts remain unchanged, and the place is unsaved.

**8.7 review prepared for approval.** The next production stage is Step 9, art assembly.

## 9.1 Sunny Island art pass

The isolated `ServerStorage.HorizonBlockout_Staging.SunnyIsland.Art_9_1` copy adds a timber market with a pitched roof and sign, dock boards and mooring posts, showcase rims, 23 palms, 13 shore-rock clusters, and grass tufts. The twelve plot pads and approved routes remain in place.

![Sunny Market in the temporary Studio preview](../../../assets/map_design_study/sunny-market-preview.jpg)

The [art pass](../../../assets/map_design_study/sunny-art-pass.luau) and [palm finishing pass](../../../assets/map_design_study/sunny-art-finish.luau) reproduce the staged work. The terrain seam alignment was corrected after inspecting the market view. Studio showed 3,810 anchored parts and no scripts in the art copy. Temporary preview geometry was removed.

This is a detailed art study. The many wedge parts need consolidation and performance review before production. The place remains unsaved and the original blockout remains intact. Live gameplay was not tested.

Review Sunny Island before continuing the art pass to Lantern Harbor.

## 9.2 Lantern Harbor art pass

The isolated `ServerStorage.HorizonBlockout_Staging.LanternHarbor.Art_9_2` copy adds timber quay boards, mooring posts, a roofed market, lighthouse bands and gallery fittings, a warm beacon and outcrops around the arch feet. The walking opening and boat entrance remain clear.

![Lantern Harbor art projections](../../../assets/map_design_study/lantern-art-projection.svg)

The [art pass](../../../assets/map_design_study/lantern-art-pass.luau) produced 1,413 anchored parts with no scripts. The [Studio part readback](../../../assets/map_design_study/studio_lantern_art_readback.json) feeds the [projection renderer](../../../assets/map_design_study/render_lantern_art.cjs). Studio viewport captures returned blank during this pass, so the projection approximates material appearance and transparency.

The temporary preview was removed. The original blockout and live world remain intact. The place remains unsaved. Live navigation and performance remain untested.

Review Lantern Harbor before continuing to the outer regions.

### 9.2 style revision — awaiting review

The user accepted the concept and requested a different art style. A separate `Art_9_2_Revision` copy uses flat colors, a cooler stone palette, an asymmetric faceted arch, and layered teal market roofing. The layout remains in place.

![Revised harbor style projection](../../../assets/map_design_study/lantern-style-revision.svg)

The [revision command](../../../assets/map_design_study/lantern-style-revision.luau) preserves the earlier art copy. The [projection](../../../assets/map_design_study/studio_lantern_revision_readback.json) uses 1,473 visible Studio parts. The revision contains 1,577 anchored parts including hidden arch collision. The original arch collision remains as an approximation and needs a walking check during integration.

Studio is in Play mode. The revision was created in Edit and has not appeared in the running session. The place remains unsaved.

## 9.3 Outer-region art pass

Separate `Art_9_3` copies under Driftshore, DeepReef and SunkenReach preserve the blockouts. They use the revised harbor's flat-color stone and timber palette, add faceted outcrops, roofed markets, dock boards and mooring posts. Bluewide remains open.

![Outer-region art projections](../../../assets/map_design_study/outer-art-projection.svg)

The [art command](../../../assets/map_design_study/outer-art-pass.luau) staged 528 parts at Driftshore, 526 at Deep Rift and 2,317 at Sunken Reach. All were anchored. The [Studio readback](../../../assets/map_design_study/studio_outer_art_readback.json) feeds the [projection renderer](../../../assets/map_design_study/render_outer_art.cjs).

The projections approximate lighting and material appearance. The place remains unsaved. These art studies still need mesh consolidation, visual approval and gameplay integration.

### Sunken Reach market inside the pillar

The user requested the shop inside the spike pillar. A separate `SunkenReach.Art_ShopInPillar` revision carves an entrance facing the landing, with an interior counter, walkway, sign and lanterns. The previous exterior market is absent from this revision.

![Pillar market section](../../../assets/map_design_study/pillar-market-section.svg)

The [carve generator](../../../assets/map_design_study/build_pillar_cave.cjs) and [market fittings](../../../assets/map_design_study/pillar-market-finish.luau) record the design. Nine Edit-mode clearance rays passed through the entrance. Interior rays hit the roof, floor, both walls and back wall. Live walking and shop registration remain for integration. The place remains unsaved.

## 9.4 Underwater art pass

The isolated `ServerStorage.HorizonBlockout_Staging.Seabed.UnderwaterArt_9_4` folder contains 13 patches across Sunny, Harbor, Driftshore, Bluewide, Deep Rift and Sunken Reach. Sand ripples follow the sampled floor, with sparse faceted rock ridges and coral fans in separate patches. Site selection keeps patches away from coastlines, docks and planned sailing lines.

![Underwater art projections](../../../assets/map_design_study/underwater-art-projection.png)

The [site generator](../../../assets/map_design_study/build_underwater_sites.cjs) and [art command](../../../assets/map_design_study/underwater-art-pass.luau) reproduce the study. The [Studio readback](../../../assets/map_design_study/studio_underwater_art_readback.json) feeds the [projection renderer](../../../assets/map_design_study/render_underwater_art.cjs). The projection approximates the floor and lighting and does not show water rendering.

Studio reported 2,259 anchored parts with collision and queries disabled. The temporary preview was removed. The art remains staged in Edit, the place remains unsaved, and the running play session does not include these changes. In-water appearance, performance and gameplay remain untested. Consolidate the geometry before production integration.

## 10.1 Zone configuration candidate

The [proposed configuration](../../../assets/map_design_study/ZoneMapConfig.proposed.luau) aligns the six existing zone IDs with the 4,000 × 4,800 stud blueprint. It includes five coastline polygons for land exclusions and updated zone anchors and cove sampling areas. The [generator](../../../assets/map_design_study/build_zone_integration.cjs) derives the candidate from the current configuration and approved layout.

The candidate compiled and ran in Studio Edit. A sampled grid showed zero gaps or overlaps, all six anchors resolved to their intended zones, and 600 water samples succeeded. The [check](../../../assets/map_design_study/check_zone_integration.luau) records the sampling procedure.

The live `src/ReplicatedStorage/Shared/ZoneMapConfig.luau` remains unchanged. Activate the candidate together with the new world geometry and water coverage. Shop registration, travel routes, plot ownership, showcase migration and retired raft removal remain for Step 10. Underwater art remains provisional after the user's design feedback.

## 10.2 Island shops and travel preparation

The [proposed travel layout](../../../assets/map_design_study/IslandTravelLayout.proposed.luau) records interaction and arrival positions for five island markets, dock deck and boat spawn markers, dock exits, and seven sailing waypoints. Sunken Reach's interaction point sits inside the pillar market. Bluewide remains open water. The proposal places its net access at the Driftshore market.

The [generator](../../../assets/map_design_study/build_travel_shop_layout.cjs) and [staging command](../../../assets/map_design_study/stage_travel_shop_markers.luau) produce the isolated `ServerStorage.HorizonBlockout_Staging.Integration_10_2` markers. Fast travel remains limited to Sunny Island and Lantern Harbor in the proposal.

The [Studio checks](../../../assets/map_design_study/check_travel_shop_layout.luau) passed for 49 waypoint pairs, 35 dock-to-waypoint routes, seven direct links and five shop zones. Sampled shop arrivals had clear body space over a floor. Sampled dock departure corridors cleared the staged collision boxes after the Sunny spawn adjustment. These checks approximate geometry and do not establish live steering or boat clearance.

The live boat and economy scripts still use their existing routes and shop registration. The route planner needs connection to the boat controller, and the economy service needs support for the proposed multi-zone Driftshore shop. Register the staged anchors with the appropriate tags during world integration. Remove retired raft registration and visuals during that pass. The place remains unsaved.

## 10.3 Island shop cutover preparation

The [shop cutover source](../../../assets/map_design_study/shop_cutover/manifest.json) contains eleven proposed Luau files. The [generator](../../../assets/map_design_study/build_shop_cutover.cjs) removes raft shop registration, prompts, labels and distant cues from those copies. It adds shared island shop availability and a single market prompt per island.

The proposed server validation checks the player's distance to a registered shop and the net's assigned zone. Driftshore stocks both Driftshore and Bluewide nets. The five markets support selling and gear access. Shop teleport destinations use the new island anchors.

Studio compiled all eleven files. A configuration check found one island market for each of the fifteen nets and valid teleport entries for all five markets. Live purchase and prompt behavior remain untested.

The [world cutover command](../../../assets/map_design_study/finalize_shop_world_edit.luau) registers the installed shop anchors and removes the four named retired raft models. It has not been run. Run it only after installing the matching geometry and shop source changes. The current world still contains the old raft models and uses its existing scripts. The place remains unsaved.

## 10.4 Player plots and showcases

The staged Sunny Island art now organizes each of its twelve plots into three active showcase slots. All 36 future pool reserves remain untouched. The [staging command](../../../assets/map_design_study/stage_plot_showcases.luau) records the structure.

The [proposed plot source](../../../assets/map_design_study/plot_cutover/manifest.json) assigns one plot per player and releases it on departure. Players beyond the twelve available plots enter a first-in, first-out waitlist. Saved showcase fish and stored coins remain in the player's profile. Players waiting for a plot cannot interact with showcases until assigned one.

The proposed server checks ownership and distance for placement and collection. The client displays the owner's personal showcase fish and creates prompts for that plot. The existing three-slot save format remains unchanged. Other players' fish are not displayed by the current personal-view system.

The [allocator check](../../../assets/map_design_study/check_plot_allocation.luau) passed with 60 simulated arrivals, queue departures and promotions. Studio verified 36 staged active slots and 36 future reserves. All five proposed files compiled. Multiplayer interaction and streaming remain untested.

Build the shop cutover first, then the [plot cutover](../../../assets/map_design_study/build_plot_cutover.cjs). The plot versions of the overlapping economy files include the shop changes. Install both with the matching world during cutover. Production scripts and the live world remain unchanged, and the place is unsaved.

## 10.5 Water queries and sailing

The [sailing cutover candidate](../../../assets/map_design_study/sailing_cutover/manifest.json) adds a shared sea-level query using the proposed world bounds, coastline exclusions and solid obstruction rays. Fishing validation, fish spawning and the aiming preview use the same surface. The proposed boat controller routes through the authored sailing layout, including padded dock obstacles and checked exits from nearby docks.

The candidate registers the new dock markers and updates the six destinations. Sunny Island and Lantern Harbor remain the fast-travel docks. Rift Gate stays in the configuration for compatibility and is absent from the destination menu until its location is rebuilt.

The [generator](../../../assets/map_design_study/build_sailing_integration.cjs) creates the candidate from the current source and the shop cutover. All ten files compiled in Studio Edit. The [geometry check](../../../assets/map_design_study/check_sailing_integration.luau) passed 42 courses, 30 dock departures and seven links using a water test double based on the coastline polygons. The check does not establish live collision clearance, steering or swimming behavior.

Install the sailing candidate alongside the zone, shop and plot changes during the coordinated world cutover. Install the staged BoatDocks and IslandShops markers with the matching geometry, retire the old world objects and raft registrations, and apply the shop registration command. The live water rendering and swimming controllers still need alignment with the new world in Step 10.6. Production source and the live world remain unchanged. No playtest or place save was performed.

## 10.6 World and water integration

The [combined source manifest](../../../assets/map_design_study/world_water_cutover/manifest.json) records the 27 Luau files installed under `src/`. The [source backup](../../../assets/map_design_study/world_water_source_backup_10_6/manifest.json) records the original and installed hashes and retains the original files.

The low-quality water fallback covers the 4,000 × 4,800 stud frame using 16 tiles. Wave shelters, swimming boundaries, environmental warmth and dock prompts follow the redesigned world.

The [staging command](../../../assets/map_design_study/stage_world_water_cutover.luau) assembled the selected island revisions, seabed, shop and dock markers. The installed world includes 12 plots and 36 active showcase slots. Existing quest NPCs and record boards were repositioned. The Driftshore dive feature was retained at a smaller scale. The provisional underwater art pass remains excluded.

The [cutover command](../../../assets/map_design_study/world_water_cutover_edit.luau) archived the previous roots in `ServerStorage.HorizonWorldBackup_10_6` and installed six replacement roots in Studio Edit. Restore mode reverses the world swap. The source backup provides a separate hash-guarded restore.

All 27 Studio sources matched the installed disk sources after synchronization. The [disk audit](../../../assets/map_design_study/world_water_audit.json) checked the inventory, 62 shared references and planar water coverage. Edit inspection confirmed the six roots, five shops, five docks, 12 plots, 36 slots, spawn and retained rift feature.

The Edit viewport showed the new layout with visible haze and broad seabed facets. Runtime water rendering, lighting, collision, prompts, sailing, swimming and multiplayer behavior remain unverified. The place is unsaved.

## 10.7 World spacing expansion

The approved expansion increases the horizontal world frame from 4,000 × 4,800 to 6,000 × 7,200 studs. Island centers move 50% farther from the world origin while island geometry, buildings, shops and plots retain their dimensions.

The [same-scale comparison](../../../assets/map_design_study/world_expansion_10_7/spacing-comparison.png) shows the authored shorelines. The [spatial audit](../../../assets/map_design_study/world_expansion_10_7/spatial_audit.json) measured the closest shore gap at 966 studs, up from 474.

The [expansion manifest](../../../assets/map_design_study/world_expansion_10_7/manifest.json) records six updated source files and their original hashes. The [generator](../../../assets/map_design_study/build_world_expansion_10_7.cjs) preserves the original source under the expansion folder. All six Studio sources matched disk after Argon synchronization.

The [staging command](../../../assets/map_design_study/stage_world_expansion_10_7.luau) moved the islands and their markers and rebuilt the expanded seabed with the original depths. The [cutover command](../../../assets/map_design_study/cutover_world_expansion_10_7.luau) installed the six world roots in Studio Edit and retained the previous world in `ServerStorage.HorizonExpansionBackup_10_7`. Restore mode reverses the world swap.

All five shop and dock markers aligned with the new coordinates. Thirty-five planned dock-to-waypoint routes passed the layout checks, and 6,240 sampled collision rays found no obstruction. The temporary Argon session was disconnected after verification. The place remains unsaved.

## 10.8 Gameplay and visual validation

Play Solo confirmed the Sunny Island spawn, assignment of plot 1, initialization of 12 plots and all five market and dock prompts. The Sunny market opened and its Nets tab responded. Fast travel from Sunny Island to Lantern Harbor arrived at the correct zone and the Harbor market opened. Swimming near the Harbor dock entered the custom swimming state. The Sunken Reach market opened inside its pillar.

The market title clipped at Sunny, Harbor and Sunken Reach. The Sunken Reach entrance view was heavily obstructed by nearby structure and oversized signage. Review the entrance composition and market title layout in a follow-up pass. Nighttime underwater visibility appeared dark during the swimming check.

The console showed only the expected memory-only persistence message. Play Solo was stopped and Studio returned to Edit. Sailing with an owned boat, measured travel times, showcase placement, multiplayer and full performance validation remain unverified. The place remains unsaved.

## 10.9 Market refinements and sailing validation

Market names now use readable island names. The market title and tabs occupy separate rows, giving the title room at the standard viewport size. The Sunken Reach sign and posts moved behind the counter, and the sign was reduced and turned toward the entrance. The shop remains inside the pillar. The [fittings command](../../../assets/map_design_study/refine_sunken_market_10_9.luau) retains the original transforms and supports restoration.

All three changed scripts matched disk after Argon synchronization. The temporary session was disconnected and the original project server remained running. Play Solo showed the full Sunken Reach market title and a clearer entrance view.

Using the existing Studio economy debug hook, the memory-only test profile received 20,000 test coins. The Rowboat was purchased and spawned through the dock UI. Set Course reached the Lantern Harbor waypoint and returned to Sunny Island. Manual forward and left input moved and turned the boat. A longer course to Sunken Reach reached within 14 studs of the waypoint after approximately four minutes of observation. The waypoint stops offshore and does not deliver the boat to the shop.

The console showed only the expected memory-only persistence message. Play Solo was stopped and Studio returned to Edit. Physical docking at Sunken Reach, showcase placement, multiplayer, mobile layout and performance remain unverified. The place remains unsaved.

## 10.10 Dock and showcase checks

Play Solo verified Rowboat spawning at all five docks and character routes from each dock to its market. Manual boat approaches were tested. Character jumps reached the Sunny Island, Lantern Harbor and Sunken Reach docks. Follow-up tests verified a swim-to-jump exit onto Driftshore and Deep Rift docks.

The owner placed a test fish in showcase slot 2, saw it displayed, collected its coins and removed it. A distant interaction was rejected. Twelve plots were assigned and the owner had three showcase prompts. Testing used the existing memory-only Studio debug hook. **10.10 checks complete.**

## 10.11 Island terrain and details

The Studio Edit pass adds rolling landforms and groves to Sunny Island, slate bluffs to Lantern Harbor, dunes and driftwood to Driftshore, small rock formations to Deep Rift, and slanted rock spurs to Sunken Reach. Coastal grass and flowers add detail near the landforms. Existing shops, docks, paths and showcase plots were retained.

The [landform command](../../../assets/map_design_study/build_island_landforms_10_11.luau), [feature command](../../../assets/map_design_study/build_island_features_10_11.luau) and [shore detail command](../../../assets/map_design_study/build_shore_details_10_11.luau) reproduce the layers. Run them in that order in Studio Edit, moving each generated folder from ServerStorage to Workspace before the next command. The layers are `DriftIslesLandforms_10_11`, `DriftIslesFeatures_10_11` and `DriftIslesShoreDetails_10_11`.

Center-point ray checks found no new obstruction above the sampled Sunny Island paths, plots, docks and facilities or the sampled Lantern Harbor trails, docks and facilities. Play Solo showed the Sunny Island details. A short Studio client sample averaged 60 FPS. Full traversal, physical-device performance and multiplayer remain unverified. The place remains unsaved.

## 11 Final validation

Play Solo verified a desktop cast into the soaking state at Sunny Island. Follow-up swimming jumps reached the Driftshore and Deep Rift docks. Earlier checks covered the other three docks, market access, boat spawning and showcase interactions.

With streaming enabled, the client requested each of the five shop areas and received nearby geometry. The zone configuration resolved each arrival to the expected region. These checks used temporary character teleports and do not establish streaming behavior during a continuous sailing trip.

The Studio iPhone 17 Pro simulation displayed the landscape HUD and cast controls. A mouse click armed touch aiming. Touch release and physical-device performance remain unverified. The device simulator was restored to its original default setting.

Scene analysis reported 12,741 instances in the sampled client session. The Sunny view reported 417 draw calls and 442,152 triangles including shadows. A 90-frame Sunken Reach sample averaged 60 FPS with a 95th-percentile frame time of approximately 18 ms. These are Studio measurements from individual views. Device and multiplayer budgets remain unverified.

The console showed only the expected memory-only persistence message. Play Solo was stopped and Studio returned to Edit. The place remains unsaved.

The Studio validation pass is recorded. Remaining release checks include continuous streaming during sailing, multiplayer behavior, physical touch and device profiling, and consolidation of the wedge-heavy art geometry. The map is ready for review with these limits recorded.

