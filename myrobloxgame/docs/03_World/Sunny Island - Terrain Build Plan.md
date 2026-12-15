---
title: Sunny Island Terrain Build Plan
status: draft
area: world
updated: 2026-12-16
---

# Sunny Island Terrain Build Plan

This plan resets the terrain approach for Sunny Island while preserving its approved gameplay layout. It follows the large-form-first workflow in [[Drift Isles Map Building Playbook]] and the cozy low-poly direction in [[Hybrid World Art and Asset Pipeline Reference]]. The written layout in [[Sunny Island]] and [[Island Blockout and Map Spec]] is the placement authority.

## Design intent

Make a small, welcoming starter island that reads clearly from the water: a sheltered turquoise cove, a broad pale beach, and a low green crown with one recognizable uneven ridge. The landform should frame the fishing hub and give the island a distinct silhouette without making the first visit feel like a climb or hiding the dock, market, or routes between them.

Use a lopsided crescent around the north-facing cove rather than a circular raised platform. Keep the shoreline open in front of the main pier. Build the crown as one broad, gently stepped landform with two unequal shoulders and a low saddle between them; avoid tall mountain peaks, repeated cliff rings, and scattered sharp spikes. Use warm sand, a small family of muted tan rock tones, and a restrained green for grass. Let broad faces and lighting show the facets.

## Visual turnaround

The image below is the current visual direction for the terrain blockout. Use the overhead view for the broad composition and the surrounding views to judge the silhouette. The written layout and anchor coordinates above remain authoritative; the concept image is not a measured blueprint.

![Sunny Island terrain turnaround](../../../assets/blender/sunny_island/base_terrain/Sunny_Island_Terrain_Turnaround_v1.png)

## Fixed layout and gameplay clearances

Keep the existing coordinate frame (`-Z` is the cove; `+Z` is island interior), waterline (`Y = 0`), and playable anchors from [[Sunny Island]]. Terrain must fit around these fixed features rather than moving them:

| Area | Preserve | Terrain treatment |
| --- | --- | --- |
| Starter cove and `MainDock` | Cove water, pier, T-tip, pilings, and approach ramp | Leave the water and casting approach visually open. Shape two low shoulders around the cove entrance; do not put cliffs or foliage in the pier sightline. |
| Spawn and center path | `SpawnLocation` `(0, 3.6, 18)`, facing `-Z` | Make the first view read as beach → pier → open water. Keep a clear, gently sloped route from spawn toward the pier and to the island paths. |
| East shore | `SellingNpcPad` `(18, 2.2, -12)` and `BoatDockPad` `(36, 1.8, -34)` | Retain usable flat ground around both pads and their access. Keep the boat berth, spawn marker, and approach unobstructed. |
| West promenade | `ShowcaseSlots` at `(-16, 3.2, -14)`, `(-26, 3.2, -14)`, and `(-36, 3.2, -14)` | Preserve the level promenade and sightlines to all three pools. Use low planting or rock clusters outside the walkable strip. |
| Interior | `RecordBoardPad` `(-11, 3.5, -4)` and Barnaby near `(-10.2, 5.0, -21.9)` | Keep the board readable from its approach and leave room around Barnaby for quest interaction. Let the ridge frame these features without blocking the center route. |

Keep walkable ground continuous with the current blockout tops: beach near `Y = 2`, crown near `Y = 3.5`, dock deck at `Y = 3`, and reserved pads at their documented heights. Ground the visible shore and cliff meshes past the local `Y = -12` seafloor shelf. Do not change water geometry, water-query behavior, fish-spawn areas, or pad coordinates as part of this terrain pass.

## Landform composition

1. **Outer silhouette:** Trace one irregular shoreline around the documented hub footprint. Give the west and east shoulders different lengths and angles. Keep the cove mouth broad enough to read as calm, accessible water from spawn and from an approaching boat.
2. **Beach transition:** Use a continuous sandy walking band with a few broad coves and shallow promontories. Transition into grass with sloping faces and occasional low rock shelves, not a vertical wall or a uniform ring.
3. **Crown:** Replace the flat circular crown read with a low, wide, asymmetrical crown. The ridge should crest behind the hub, with a lower saddle maintaining an easy cross-island route. Keep it low enough that players can see the cove and shoreline from the main paths.
4. **Landmark:** Form one modest rocky lookout on a shoulder of the ridge. It should identify Sunny Island from offshore and on approach, while remaining secondary to the pier and starter fishing loop. No arch, waterfall, ruin, or tall beacon is required for this pass.
5. **Open ground and props:** Reserve clearings around all pads and along the main route. Add a few grouped rocks and plants only after the bare terrain reads well; vary cluster size and leave open ground between groups.

## Build and review sequence

1. **Map the fixed anchors:** Make a top-down guide showing the island outline, cove opening, fixed pads, spawn, paths, and the two ridge shoulders. Compare it with the layout in [[Sunny Island]] before shaping terrain.
2. **Block the whole silhouette:** In a separate study, use simple geometry to establish the coast, beach width, crown, saddle, and lookout. Review overhead and from the spawn and boat approach. Adjust large forms before detailing.
3. **Prove one transition:** Build one beach-to-grass-to-rock section. Check slope readability, player-height appearance, and shoreline seam. Reuse that construction approach only after the transition reads as broad natural facets rather than stacked slabs.
4. **Complete the undecorated landform:** Extend the approved transition around the island with a small set of reusable shapes or meshes. Preserve pad heights, dock access, walkable routes, and open water. Do not add foliage or effects yet.
5. **Review and tune:** Capture overhead, spawn-height, pier, and offshore approach views. Fix silhouette, terrain holes, abrupt steps, and obstructed paths before a light prop pass. Keep terrain review separate from any Studio placement or gameplay-script changes.

## Acceptance checks

- From spawn, players can identify the main pier and open cove immediately.
- From offshore, the island has an asymmetrical low crown and a readable cove silhouette.
- The shoreline connects continuously to the beach; there are no exposed gaps, floating cliff edges, or visible seams at the waterline.
- Paths connect spawn, the pier, market, showcase pools, record board, and boat dock without forcing players through steep terrain or behind obstructing props.
- Every reserved pad and dock retains its documented position, usable footprint, height, and approach.
- The terrain uses a few broad material groups and large-to-small form changes; it does not read as a cylinder, repeated ring, slab stack, or noisy pile of triangles.
- Terrain remains grounded below the local seafloor and does not intrude into the castable cove or boat berth.

## Scope boundary

This is a terrain planning note. It does not authorize a Studio map edit, a gameplay or Luau change, moving approved anchors, or a decorative art pass. Once the silhouette and test transition are accepted, the terrain can be built and reviewed as a separate step.
