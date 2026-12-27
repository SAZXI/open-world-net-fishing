---
title: Horizon Map Production Plan
status: studio-validation-reviewed
area: production
updated: 2026-12-27
---

# Horizon Map Production Plan

> **Current baseline:** Work against the authored Studio place identified in [[Current Build and Next Steps]]. Do not promote blockouts, reference layouts or art pilots as the shipped world without route, collision and runtime checks.

> Historical build record. For current work use [[Horizon Map Redesign Brief]] and [[Island Blockout and Map Spec]].

Redesign the complete fishing world as a connected archipelago. Review one stage at a time, with a clear deliverable and approval before moving on. The user selected a world layout redesign. The layout below is the proposal for review.

## World concept

Arrange islands in a staggered route with open sailing space between them. Give each region a distinct silhouette and a reason to visit. Players can explore freely and choose alternate water routes.

![Proposed world layout](../../../assets/map_design_study/redesign-concept.svg)

The drawing shows relationships and possible routes. Island outlines, distances and coordinates remain open. The gold route illustrates a natural progression and the teal links show optional sailing connections.

| Region | Proposed identity | Design purpose |
| --- | --- | --- |
| Sunny Island | Sheltered starting cove, broad beach, visible central dock and low ridge | Make the first cast, selling, showcases and boat launch easy to find. |
| Lantern Harbor | Offset harbor with a curved quay, lighthouse and sheltered entrance | Create a second hub with a strong silhouette and clear boat access. |
| Driftshore | Asymmetric island with exposed rock, sand pockets and an offshore shelf | Introduce more varied terrain and fishing approaches. |
| Bluewide | Broad eastern sailing water with sparse distant cues | Provide an open route between regions with room to steer and cast. |
| Deep Rift | Small broken ring island above a broader descending seabed channel | Offer a recognizable destination and optional underwater exploration. |
| Sunken Reach | One weathered spike pillar above a deeper basin | Create a distant destination with a distinct skyline and underwater relief. |

Keep the six region identities and five island anchors as the proposed starting scope. Each island has its own shop. Bluewide remains open water. Preserve existing gameplay identifiers while evaluating the new layout.

## Production stages

Each stage produces something to review. Later stages depend on the earlier decisions.

| Step | Work | Review deliverable |
| --- | --- | --- |
| 1. World concept | Agree on region identities, relative placement and routes. | Concept map and route review. |
| 2. Spatial blueprint | Set world bounds, island footprints, coordinates, dock approaches, shop locations and open water. | Scaled overhead plan with dimensions and route clearances. |
| 3. Sunny Island | Design the starting shore, spawn view, dock, shop, selling, showcases, record board and player plots. | Top, side and player views with interaction paths. |
| 4. Lantern Harbor | Shape the harbor entrance, quay, lighthouse, arch and shops. | Harbor blockout and boat approach views. |
| 5. Outer regions | Design Driftshore, Bluewide, Deep Rift and Sunken Reach, including shops on each island. | Regional silhouettes, routes, shops and fishing areas. |
| 6. Seabed | Shape shelves, channels, exposed rock, sediment pockets and reef foundations. | Depth sections and swimming height views. |
| 7. Environment kit | Design reusable docks, rocks, palms, paths, stalls and distinctive landmarks. | Asset sheet with scale, palette and pivots. |
| 8. Studio blockout | Assemble the approved footprints and routes with simple geometry. | Scale and access review for avatars and boats. |
| 9. Art assembly | Create and import the detailed terrain and reusable assets. Add materials, lighting and water effects. | Region views showing consistent style and clear silhouettes. |
| 10. Integration | Align zone boundaries, land exclusions, water queries, island shops and travel routes with the approved geometry. Remove the retired supply raft assets, interactions and routes. | Source and world alignment review. |
| 11. Final validation | Review navigation, casting, visibility, collision, streaming and device performance. | Recorded checks and remaining fixes. |

## Step 1 — World concept

The proposal places Sunny Island toward the south, Lantern Harbor to its northwest, Driftshore farther north and east, Deep Rift to the northwest, and Sunken Reach toward the north. Bluewide provides an open eastern sailing branch with connections back to the inner regions and toward Sunken Reach.

The proposed arrangement gives the player landmarks across the horizon and multiple routes through open water. The current world specification and configuration remain the baseline for identifying dependencies.

**Approved.** The user approved the world concept and stage sequence.

## Step 2 — Spatial blueprint

The [[Horizon Spatial Blueprint Proposal]] contains the proposed scaled map, island footprints, zone boundaries, island shops and sailing routes. The [blueprint diagram](../../../assets/map_design_study/redesign-blueprint.svg) shows the coordinates at equal scale.

The plan retains the outer world bounds and proposes new island positions and shared zone boundaries. The planning checks cover island containment and approximate route clearance. Detailed coastlines, docks and terrain heights remain for later stages.

**Approved.** The user approved the revised blueprint with a shop on each island and no supply rafts. Shop locations remain provisional until each island is designed.

## Step 3 — Sunny Island

The [[Sunny Island Spatial Design Proposal]] develops the starting island inside footprint A. The revised layout places the shop beside the fishing pier, enlarges each player plot to 80 × 80 studs and places showcases inside each plot. Review its proposed layout before moving to Lantern Harbor.

The revised proposal expands Sunny Island's reservation to 1,200 × 660 studs. The world blueprint has been updated to check the larger footprint.

The revised Sunny Island proposal contains 12 player plots, with six on each wing. Each plot remains 80 × 80 studs and contains its own showcase area.

**Approved.** The user accepted the expanded Sunny Island footprint and the 12-plot layout.

## Step 4 — Lantern Harbor

The [[Lantern Harbor Spatial Design Proposal]] develops the harbor entrance, quay, lighthouse, arch and island shop inside footprint B. Review the harbor layout and boat approach before moving to the outer regions.

**Working layout accepted.** The user asked to add further harbor details later. Carry the inlet, quay, shop, dock and landmarks forward, with the detail pass deferred to blockout and art assembly.

## Step 5 — Outer regions

The [[Outer Regions Spatial Design Proposal]] covers Driftshore, Bluewide, Deep Rift and Sunken Reach. Review the proposed silhouettes, shops and sailing connections before designing the seabed.

**Working shapes accepted.** Sunken Reach uses a weathered spike pillar with a sheltered landing. Detailed shaping remains open for the art pass.

## Step 6 — Seabed

The [[Horizon Seabed Spatial Proposal]] lays out shelves, channels, exposed rock and sediment pockets across the six regions. Review the depth pattern and sections before planning the environment kit.

**Approved.** The user approved the seabed direction and requested a smaller Deep Rift ring island. The footprint is now 160 × 140 studs, with a compact shop on the western rim and a broader underwater channel.

## Step 7 — Environment asset kit

The [[Horizon Environment Asset Kit Proposal]] defines reusable piers, rocks, paths, palms, shops, landmarks and underwater pieces. The user requested continuing to Step 8 with this concept direction.

## Step 8 — Studio blockout

The [[Horizon Studio Blockout Plan]] splits the full map blockout into seven reviewable parts, starting with the existing world inventory and isolated staging. The proposed sequence preserves the current place while checking the approved layout at game scale.

**8.1 complete.** The world inventory and bounds are recorded. An inert staging folder was created in ServerStorage to preserve the unsaved recovery place.

**8.2 complete.** World bounds, zone guides, island reservations, shop markers and sailing routes are staged and checked against the blueprint. Review the [Studio readback view](../../../assets/map_design_study/studio-world-frame-readback.svg) before starting 8.3.

The user requested a larger world. The staged frame now covers 4,000 × 4,800 studs with 200 studs of additional water on every edge. Island positions and routes remain unchanged.

**8.3–8.6 staged.** Sunny Island, Lantern Harbor, the outer islands and the seabed are isolated in Studio's ServerStorage.

**8.7 reviewed.** The [assembled review](Horizon Studio Blockout Plan.md#87-assembled-review) records the landing correction and remaining integration work. Art assembly awaits approval.

## Step 9 — Art assembly

The [Studio blockout plan](Horizon Studio Blockout Plan.md) records the Sunny Island, Lantern Harbor, outer-region and underwater art passes. The later island terrain pass adds landforms, groves, rock formations and coastal details around the approved routes and facilities. Bluewide remains open water.

Art is assembled in Studio. The wedge-heavy geometry still needs consolidation and device profiling before release.

## Step 10 — Integration

The world, expanded bounds, water queries, zone configuration, island shops, travel routes and twelve player plots are integrated. The [Studio plan](Horizon Studio Blockout Plan.md#1010-dock-and-showcase-checks) records the dock and showcase checks. Supply raft interactions were retired during the world cutover.

## Step 11 — Final validation

The [Studio validation](Horizon Studio Blockout Plan.md#11-final-validation) covers casting, dock access, market routes, showcases, streamed arrivals, a phone HUD simulation and scene measurements. The Studio pass is reviewed. Continuous sailing with streaming, multiplayer, physical-device testing and geometry consolidation remain open release checks.

The place remains unsaved in Studio Edit mode.

## References

- [[Horizon Map Reference Index]]
- [[Island Blockout and Map Spec]]
- [[Horizon Low Poly Map Design Workbook]]
- [[Natural Seabed Formation and Horizon]]
- [ZoneMapConfig](../../../src/ReplicatedStorage/Shared/ZoneMapConfig.luau)

This is a planning proposal. Production geometry, scripts and world specifications remain unchanged until the relevant changes are approved.
