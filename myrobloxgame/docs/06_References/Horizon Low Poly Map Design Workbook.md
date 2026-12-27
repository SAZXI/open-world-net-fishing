---
title: Horizon Low Poly Map Design Workbook
status: active
area: references
updated: 2026-12-18
---

# Horizon Low Poly Map Design Workbook

This study covers the complete environment pipeline for our fishing world. Use [[Island Blockout and Map Spec]] for the current layout and [[Horizon Map Redesign Brief]] for art direction, and inspect the current Studio place before changing anything. This workbook proposes methods and exercises. It does not approve a new layout or replace the world specification.

## 1. Think in playable space

Design at three scales.

| Scale | Design question | Evidence |
| --- | --- | --- |
| World | Where do players travel, and what guides them? | Overhead map, route lengths, island silhouettes |
| District | What can players do here? | Spawn views, shore access, dock approaches, fishing lanes |
| Detail | Does the place feel constructed and grounded? | Contact, material transitions, repeated modules, close views |

Start from the fishing loop. A new player should see accessible water and the first dock from spawn, cast quickly, sell or showcase a catch, and find the boat launch. More distant areas should offer recognizable destinations and room to steer, fish and return. Keep optional exploration available without forcing a long walk before the first cast.

![Zone plan study](../../../assets/map_design_study/zone-plan.svg)

The diagram follows the current `ZoneMapConfig` polygon seams. Gold shapes indicate approximate land anchors, including schematic footprints. They do not show all actual terrain, docks or plots. North is negative Z and east is positive X. The 3,600 × 4,400 stud sea is bounded by X −1100 to 2500 and Z −4320 to 80. Water surface is Y = 0. A zone boundary is a gameplay boundary, not a visible wall.

## 2. Read the world before building

The current specification describes six water zones, five island anchors and four supply rafts. The open Studio tree contained SunnyIsland, LanternHarbor and OuterWaters when inspected. The place also contained a separate PolyDesign_StudioStudy folder. A tree inspection does not establish that every listed object matches the specification.

| Area | Spatial anchor | Design work |
| --- | --- | --- |
| Sunny Island | Central island near (0, −25) in X/Z; ten side plots | Preserve the spawn-to-pier view, selling stall, three showcase pools, record board and boat dock. Separate private plots from the public path. |
| Lantern Harbor | Quay and hill around (0, −560) | Frame the cove with breakwater and headland. Let the lighthouse and arch lead the eye. Keep the harbor dock and gear/selling pads accessible. |
| Driftshore | Drift Island at (0, −1120) | Shape an asymmetric island silhouette and shelf. Leave the supply raft at (98, −1110) approachable from open water. |
| Bluewide | Broad eastern water and northern arm | Maintain long sailing and casting lanes. Place sparse scenic cues around the raft at (1560, −1100); avoid filling the open sea with obstacles. |
| Deep Rift | Rift Ring Island at (−520, −2700), internal zone `DeepReef` | Contrast a strong ring silhouette with an open approach. Keep the raft at (−390, −2700) and its water access clear. |
| Sunken Reach | Sunken Island at (1450, −3550) | Give the island a distinct broken skyline and readable approach. Preserve the raft at (1320, −3550) and leave the northern expansion edge clear. |

These coordinates come from the map specification. Distinguish the displayed name Deep Rift from its existing internal ID. Preserve land cutouts, waypoint contracts and gameplay anchors when studying alternatives. Use the current source and actual geometry for precise placement.

## 3. Plan routes and views

1. Draw a top-down plan with north, scale, water bounds, island footprints, docks, pads, routes and quiet water.
2. Draw the spawn view at player height. Mark the first water target, a clear walking route and one recognizable destination.
3. Draw each boat approach at waterline height. Mark turning room, hull clearance, obstacles and dock entrances.
4. Check the reverse trip. A landmark visible from the dock may disappear behind a ridge on the return.
5. Measure walking time and sailing time against actual movement speeds. For a first estimate, divide route length by speed and then account for turns and interaction stops.
6. Mark where a player can get stuck, fall off a route, or mistake scenery for an entrance. Resolve those in the blockout.

For scale calibration, place a reference avatar or a reference-sized block beside each doorway, stair, rail and dock. Walkable width and boat clearance must be tested against the actual character and largest supported boat. Do not infer clearance from an overhead drawing alone.

## 4. Build the terrain

![Terrain form comparison](../../../assets/map_design_study/terrain-forms.svg)

The comparison uses the same grid and camera. A flat shelf is useful for a hub pad. A repeated mound has a predictable outline. An asymmetric ridge and cove offer varied silhouettes and sheltered routes. These are schematic studies, and the appropriate form depends on the route.

### Terrain workflow in Studio

![Cove construction section](../../../assets/map_design_study/cove-section.svg)

1. Work in a separate practice place or a clearly isolated study area. Keep the live world unchanged until a revision is requested.
2. In Studio, open the Terrain Editor. Use region tools to establish a broad mass, then sculpt and smooth the shoreline. Terrain uses 4-stud voxels, so use parts or meshes for thin architectural edges.
3. Establish the waterline at Y = 0. Shape a submerged shelf, beach, land rise and walkable plateau. Keep building pads level and leave space for approach paths.
4. Break the outline with a headland and a cove. Place the steepest faces where they frame views and provide a different route around them.
5. Paint sand, grass and rock in broad connected regions. Use material transitions along the slope and waterline. Check at player height and from above.
6. Add a seabed profile from shallow to deep, with uneven shelves and channels. Verify terrain and decorative bases meet below the local seabed.
7. On this project, preserve the existing flat castable surface and water tiles. Roblox Terrain water, a water-tagged part and client-rendered waves behave differently. Changing the water implementation requires a separate gameplay review.

The zone depth profiles currently specify −12, −20, −30, −45, −65 and −90 studs in progression order. These are reference depths, and local seabed geometry varies. Preserve the existing cast surface at Y = 0 and the game's water-query behavior.

### Terrain workflow in Blender

1. Set a consistent scale for the project and record the conversion to studs. Keep a known-size reference object and mark the waterline.
2. Start with a coarse mesh or height field. Move broad vertex groups to establish the ridge and shelf. Add edge loops only where the silhouette changes.
3. Triangulate deliberately, inspect flat-shaded faces and remove long thin triangles. Use larger facets on broad slopes and smaller ones around turns.
4. Assign a small set of sand, grass and rock materials. Check face normals, ground contact and the underside where it can be seen.
5. Apply transforms, place the origin at a documented anchor, and export a small test section. Verify orientation, size, materials and collision in Studio before repeating the workflow.

## 5. Create a reusable environment kit

Build a small family of related pieces after the terrain is readable.

| Piece | Construction | Check |
| --- | --- | --- |
| Cliff | Broad wedge, stepped ledge, angled face | Silhouette joins without cracks |
| Shore | Sand shelf, darker wet strip, irregular edge | No floating edges or abrupt seams |
| Dock | Deck module, beams, pilings, end cap | Piles reach ground; modules align |
| Path | Connected broad surface, sparse edging | No abrupt steps or hidden entrances |
| Palm | Tapered trunk, spread fronds, varied lean | Crown reads at distance |
| Harbor building | Main volume, roof, supports, door | Door and path fit the avatar |
| Landmark | One strong mass, secondary break, focal accent | Identifiable in silhouette |
| Reef pocket | One anchor, a few secondary forms, sparse accents | Clear swimming and fishing lanes |

For each piece, choose an origin at ground contact or waterline. Keep consistent scale and material roles across variants. Duplicate and rotate reusable meshes, but vary the arrangement and silhouette. Use a simple collider for walkable forms and disable unnecessary collision, touch and query on decorative pieces only when they do not serve gameplay.

## 6. Compose the scene

Place large forms first, then medium forms, then small accents. Frame the route with vegetation and rock clusters while leaving open water and clear paths. Vary cluster spacing and height. Avoid equal spacing across the whole map.

Use a shared palette of sand, grass, rock, wood and metal. Separate adjacent forms by lightness as well as hue. Reserve warm lights or flags for useful destinations. Check in grayscale and under neutral daylight before tuning evening lighting. Review at the normal third-person camera distance and at a close approach.

At Sunny Island, a clear dock silhouette and visible water are the first priorities. At Lantern Harbor, use the lighthouse and arch as distinct landmarks. In Bluewide, open space conveys scale; a distant cue and supply raft can provide orientation without blocking routes. For deeper waters, distinguish the zones through seabed relief, restrained color changes and visibility while keeping the fish and path readable.

## 7. Make underwater space playable

Shape the seabed first, then place reef pockets along the edges of routes. Use a few taller forms for depth and leave quieter sandy stretches. Keep decoration below the casting surface and check the boat's submerged hull clearance. Use the existing [[Underwater Scene Art Practice Guide]] for depth comparisons.

Atmosphere, caustics, bubbles and sun shafts each have a role. Review shallow and deep views independently. Reduce effects if they obscure fish shadows, landmarks or terrain. Validate the actual Studio rendering and graphics settings before accepting a Blender study as representative.

## 8. Integrate with gameplay

- Keep `ZoneMapConfig` polygons, land cutouts, zone IDs and depth profiles aligned with the geometry. A visual island alone does not exclude fish spawns.
- Preserve the `Water` tag and the existing query surface where casting expects it. Check for overlapping surfaces, gaps and decorative parts intercepting raycasts.
- Preserve named pads and anchors used by selling, showcases, quests, records, boat docks and supply rafts. Inspect their actual names and consumers before moving them.
- Check manual sailing, set-course routes and fast-travel arrival locations against island and raft clearance. Keep the path around the largest boat's turning radius open.
- Test land cutouts and seam boundaries with representative points on both sides. Inspect fish shadows and casting at shore edges.
- Keep world instances organized by area and function. Synced scripts belong under `src/`; Studio geometry is handled separately. Update the map spec and related notes when an approved layout changes.

## 9. Lighting and presentation

Start with a neutral daylight pass and a consistent sun direction. Inspect shadows under roofs, rocks and docks. Use local lights sparingly at harbor destinations. Review day, dusk, night and squall conditions because the project already changes the environment over time. Avoid global lighting changes during isolated asset review.

Roblox materials and imported mesh colors can differ from Blender. Check the target view for color transfer, texture seams, normals, transparency and collision. Review the scene with the existing HUD visible to ensure important landmarks are still visible.

## 10. Performance and streaming

1. Group related static pieces into models and reuse mesh assets where practical. Split large regions into manageable chunks.
2. Count instances and triangles separately. Measure the most crowded dock, the widest view and the densest underwater pocket.
3. Use simple collision for repeated scenery. Avoid expensive collision geometry on decorative clutter and remove unnecessary touch/query participation.
4. Check streaming settings and behavior. A distant landmark may disappear if its model streams out. Choose appropriate model streaming behavior and supported level-of-detail options after checking current Roblox guidance.
5. Profile a representative client and target mobile device. Compare frame time, memory and loading before and after a change. Record device, graphics quality, route and measurement conditions.

No fixed triangle or part budget guarantees performance. Establish budgets from measured device results and prioritize the areas with the highest cost.

## 11. Practice sequence

### Worked example for a Sunny Island study

The [cove patch preview](../../../assets/map_design_study/cove-patch-preview.svg) shows a generated practice surface. The [OBJ mesh](../../../assets/map_design_study/cove-patch.obj) and [material file](../../../assets/map_design_study/cove-patch.mtl) are editable together. It has 600 triangles, four material roles and a submerged edge. It is a local study, and its footprint does not match the approved Sunny Island geometry.

1. Import the OBJ into a separate Blender scene. Check the import axis settings against the file's Y-up coordinates and confirm the waterline at Y = 0 in the intended world convention.
2. Inspect the mesh in wireframe and flat shading. Adjust the broad ridge or cove shape, then compare the same camera view.
3. Add a temporary water plane at the reference height and a scale figure. Check the beach width and route from water to the level pad.
4. The mesh is an open surface. Add an underside or separate collision geometry as needed for a production asset. Check material transfer and orientation in a separate Studio import before considering integration.

Use a duplicate practice area to rehearse the process. The approved world and its named pads remain in place.

1. **Survey.** Record the existing island bounds, spawn transform, dock edge, pads and waterline. Capture the spawn and dock views. Mark the public route and the ten private plots separately.
2. **Block.** Draw the island footprint and a side section. Place simple masses for the beach, grass crown and dock. Use avatar-sized reference blocks at the stall and stairs. Keep the first cast area visible from spawn.
3. **Check access.** Trace spawn → dock → seller → showcase → boat launch. Measure each route in studs. At a hypothetical 16 studs/second, a 64-stud straight route takes about four seconds before turns and stops. Use the actual movement speed when evaluating the game.
4. **Shape.** Offset the ridge from the center, carve a sheltered cove and connect the sand to the grass slope. Keep the landing level. Inspect the side profile for floating terrain and abrupt steps.
5. **Build the dock.** Make a short deck module with underside beams and pilings. Duplicate along a snapped axis, add an end cap and check support depth against the local seabed. Leave room for the largest boat to approach and turn.
6. **Compose.** Place one main landmark in the spawn view. Add a few palms and rocks at the edges of the route. Compare a sparse arrangement with a crowded one using the same camera.
7. **Finish.** Add sand-to-grass transitions, restrained wood and metal accents, and destination lights. Inspect neutral daylight and the existing evening conditions. Check the water target remains readable.
8. **Integrate.** Compare the study against actual pad names, land exclusions and boat routes. Record any proposed coordinate changes for review before modifying the production world.

Repeat this sequence for the harbor and outer islands. Carry over the material family and construction language while changing the primary silhouette and route composition. For Bluewide, begin with sailing clearance and the raft approach.

### Study record

For each pass, record the area, camera position, changed variable, before/after images, observed result and outstanding checks. Keep the same camera, lighting and graphics settings for comparisons. Review overhead, at avatar height, from a boat and underwater.

| Exercise | Deliverable | Pass condition |
| --- | --- | --- |
| A. Read the plan | Annotated overhead map | Identify all zones, five island anchors, four rafts and north |
| B. Shape a cove | Three terrain profiles | Clear beach, shelf and ridge from side and player views |
| C. Build a dock | One repeatable section and end cap | No gaps, floating supports or blocked water |
| D. Frame spawn | Graybox view and walking route | First cast target visible immediately; interaction pads reachable |
| E. Create a landmark | Two silhouettes under the same light | Distinct shape recognizable at approach distance |
| F. Dress a reef | Sparse, balanced and crowded variants | Balanced version preserves a clear swim lane and fish contrast |
| G. Connect regions | Route and clearance checklist | Boat and return routes avoid land and rafts |
| H. Review the whole world | Day/night, overhead and player views | Consistent palette, legible destinations and recorded performance |

For each exercise, keep the camera fixed between alternatives and change one variable at a time. Record what changed, what improved, what regressed and what remains unverified.

## 12. Acceptance review

- [ ] Overhead plan matches approved coordinates and zone ownership.
- [ ] Spawn, sell, showcase, quest and boat interactions are reachable.
- [ ] Island bases and pilings meet the seabed without visible gaps.
- [ ] Shoreline and landmark silhouettes read from land, boat and swimming height.
- [ ] Castable water remains clear; query and collision settings match intended use.
- [ ] Every route has a safe return and sufficient boat clearance.
- [ ] Lighting remains readable across the existing time and weather cycle.
- [ ] Streaming and target-device performance have been measured.
- [ ] Approved changes have editable sources and updated documentation.

Play Solo and automated game tests require an explicit request under the project rules. Studio place saving requires an explicit request. Edit-mode inspection alone cannot establish gameplay or device performance.

## Sources and related study

- [[Roblox Low Poly Production Pipeline Reference]]

- [[Low Poly Design Learning Workbook]]
- [[Low Poly Studio Practice Guide]]
- [[Underwater Scene Art Practice Guide]]
- [[Island Blockout and Map Spec]]
- [[MAP LAYOUT DRAWING]]
- [[Sunny Island]]
- [[Lantern Harbor]]
- [Roblox environmental terrain](https://create.roblox.com/docs/parts/terrain)
- [Roblox custom 3D assets](https://create.roblox.com/docs/art/modeling)
- [Roblox lighting and effects](https://create.roblox.com/docs/environment)
- [Roblox instance streaming](https://create.roblox.com/docs/workspace/streaming)
- [Roblox performance optimization](https://create.roblox.com/docs/performance-optimization)

The [diagram generator](../../../assets/map_design_study/generate_studies.cjs) reads the current zone seams and regenerates the schematic SVGs with Node.js. It does not modify the game or Studio.

The [cove patch generator](../../../assets/map_design_study/build_cove_patch.cjs) produces the OBJ, material file and preview. Run it with Node.js to reproduce the study. Edit a copy before experimenting because regeneration overwrites those study outputs.
