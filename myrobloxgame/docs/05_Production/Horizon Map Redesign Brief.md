---
title: Horizon Map Redesign Brief
status: active
area: production
updated: 2026-12-27
---

# Horizon map redesign brief

> Treat this brief as design direction, not proof of live rollout. See [[Current Build and Next Steps]] for the authored baseline and open verification items.

**One visual style, different regional themes.** The NorrowStudios coastal screenshot shared in chat is the world-wide style reference. The approved Sunny Island concept applies that look to the starter coast. These are art references, not coordinates or a directive to rebuild every island at once.

## Shared visual language

- **Land and paths:** Broad, clean terrain shapes with warm, readable paths. Keep vegetation shorter across open ground and concentrate taller clumps, flowers and small stones at edges rather than across player routes.
- **Color and light:** Painterly game materials, layered foliage silhouettes, soft dappled shadows, readable clouds and atmospheric distance. Use one dominant accent per view; change the hue and mood by region.
- **Built details:** Chunky, readable timber, stone and cloth shapes. Railings, awnings and lanterns frame routes; entrances and docks stay visible from walking and sailing height.
- **Detail by distance:** Save the small details for places players walk. From the ocean, prioritize a distinctive silhouette and an obvious landing. Do not copy the reference's props, focal tree, or layout onto every island.
- **Below the surface:** Use broad shelves and clear swim lanes, with rock and sediment shapes that fit each region. Keep art separate from gameplay water and physical seabed.

## Final world design

**The Horizon archipelago should feel like one coast with six distinct places.** The approved six-region art board sets the visual target. Sunny Island starts sheltered and familiar; farther out, the coast opens up, rock shapes get bolder, and warm pools of light become rarer. The mood changes, not the rules of exploration. Lantern Harbor is a natural first voyage, not a locked progression step.

### Sunny Island — the home cove

Build the identity around the current **Market, fishing pier, and separate boat dock**, not around the footprint of the Blender render. Set the golden canopy off the path at the inland edge of the cove as a landmark, with clear sightlines to the pier and Market. Give the existing Market approach a readable meeting spot: tan walking surface, a timber awning or sign on the existing frontage, and a low fence only where it frames a view. Let the path edge transition from short green cover to tuft clusters, then pale dry sand and darker wet sand. The beach is a place to cast and exit the water; don't fence it in.

- **From the boat:** A warm gold canopy on the skyline, the fishing pier, and a clearly separate boat landing. The boat dock stays at X 605, Z -634.5; the Market interaction at X 482, Z -564.5.
- **On foot:** Keep the existing promenade and all 12 plots. The intended walk reads as spawn to Market or pier, with the boat dock another clear destination. Give the path branch a visual cue rather than a new barrier or forced route.
- **Below water:** A broad light sandy shelf with sparse cool rocks at the flanks. Keep the casting and swim-exit strip free of dressing. V2 is a palette and framing reference; soften its abrupt dock-to-path seam and don't use its illustrative tree or hill placement as final geometry.

### Lantern Harbor — the working port

Use the lighthouse as the distance marker; let it hand off to three close-range cues: the end of the dock, the shallow shore route, then the Market frontage. Build the local identity with warm lanterns, striped cloth, slate quay faces, and weathered timber rather than Sunny's lawn and gold canopy. A broken rhythm of lights along the **safe approach** is more useful than bright lights right on the shallow obstruction.

- **Arrival:** W2 remains offshore; Set Course doesn't dock the boat. Retain the desktop-tested swim route around the dock end to the shallows, then onto the dock without a jump. The deck anchor is X -680, Z -1365; the Market interaction is X -765, Z -1355. Check that the ramp/shallows, not the water-facing dock wall, read as the way in. Phone input is unverified.
- **Below water:** Quiet sand inside the harbor and darker rock edges, with the approach and tested swim exit left visually clear. Do not narrow the turning envelope.

### Driftshore — the wind coast

The first silhouette is an uneven, sloping rock shelf, not a second harbor skyline. Run muted sage grass in sheltered pockets and bend its visual direction downwind; use tan cove sand, dark rock, and small driftwood groups. Keep the shore open instead of surrounding the Market with stalls or tall trees. Reuse dock timber and fence components only where they make sense for the coast.

- **Arrival:** Keep the existing east dock at X 875, Z -2390 and shop at X 732, Z -2390. Use a light sand strip or a single marker to reveal the existing dock-to-shop connection. Verify the walk, swim access and retained dive feature in the current place before placing anything.
- **Below water:** Angled rock ledges above a sandy channel with patches of reeds or stones at the edges, not a wall of detail through the dive lane.

### Bluewide — the open crossing

Bluewide is the quiet beat between visually busy islands. Keep the foreground genuinely open so net targets, turns and far silhouettes are readable. Use a blue-to-teal palette with slight surface variation, not a carpet of waves or floating props. W7 is an offshore route reference, not a landing. **No island, dock, or Market added in Bluewide.**

- **Below water:** The simplest palette and silhouette in the world: a broad darker taper with very sparse features. Avoid dense geometry or visual noise that makes fish shadows hard to see.

### Deep Rift — the broken coast

Use dark jagged forms and one legible mossy ruin as the signature. The feeling of broken rock comes from silhouettes and separated visual accents; **do not build a new ring or constrict the actual water channel** to match the board. Put the ruin away from the strongest landing cue. Near the dock, use a warm pale-stone accent by the shopward route rather than a thick fog curtain.

- **Arrival:** The runtime ID stays **DeepReef**. W4 is offshore. The west dock is X -905, Z -4050; the shop is X -869.5, Z -4050. Preserve the current coastline and navigation clearances. Check turn, approach, swim exit and sightline before placement.
- **Below water:** Broad slate shelves with a readable deeper channel. Use restrained blue haze; it must not erase the water edge or nearby fish shadows.

### Sunken Reach — the last light

One strong, weathered spire dominates the silhouette. A small warm light should pick out a sheltered landing or pillar shop entry, not light the whole island. Keep the foot of the spire low enough in the approach view to read where to land; let the upper stone fade into a cool violet-blue distance. The existing shop inside the pillar is the destination, not a new settlement.

- **Arrival:** Keep the dock at X 1310, Z -5555 and the shop at X 1215.112, Z -5603.843. Carry the small warm accent toward the existing entry. Survey the footroute and sightline from the actual dock; don't recreate the concept pier literally.
- **Below water:** Darker basin, sparse rock-fall shapes away from the boarding route, and an open approach with clear waterline contrast.

## How this moves into production

1. **Preserve the working world.** Use a verified private local copy for any Studio work. Current world extent, waypoint network, dock and shop anchors, 12 Sunny plots, spawn, fishing zones, swim exits, and gameplay water at Y = 0 are unchanged. X/Z above are existing configuration references, not approval to relocate or build. The art board is not a coordinate map.
2. **First build: Sunny's real Market-to-pier sequence.** Mark the actual corridor and no-build areas in Edit mode. Keep the 15 x 40 stud surveyed strip east of the pier as the initial terrain test; it does not authorize dressing the whole island. Pick candidate land-side tree/fence locations against the actual place before staging. A larger piece needs its own scope review.
3. **Keep the comparisons readable.** Separate land visuals, shallow shelf visuals, and dressing. Run original, land-only, shelf-only, then both on matched camera and lighting before adding the foliage comparison. Do not stack overlapping visuals on top of the existing surface. If hiding an exact area would affect collision, queries, or geometry outside the strip, stop and plan a clean isolation method instead. Do not touch the deeper seabed during this pilot.
4. **Pass the gameplay and visual checks before copying the method.** Match the approach from boat height, first walk, and underwater sightline. Confirm unobstructed cast/haul, sell, dock access, swim exit, plot access, and that the pier is still readable from land. Compare frame times and hitches separately from Studio responsiveness; record device/settings and use physical-phone evidence before calling it mobile-ready.
5. **Build out by region, not by cloning Sunny.** Validate Lantern Harbor next for the working-waterfront and no-jump approach; then Driftshore for the natural shore, Deep Rift and Sunken Reach for the outer regions. Keep Bluewide open throughout, then check the whole voyage under bright and low-light conditions. No new gates, new docks, or unrelated HUD and Story work.

The world direction and visual targets are chosen. Exact prop placement, runtime visibility, and performance are acceptance checks, not claims that anything is already built. No map-wide replacement or Studio import, save, Play Solo, or publish is authorized by this brief.

## Sunny Island: first dressing test

**Goal:** a player looking down the existing Market-to-pier walk sees a welcoming green coast and can still pick out the pier and market at a glance. Use the approved Fishnett world art board for the look, not for object placement.

| Build order | Piece | Reuse or make | Placement rule |
| --- | --- | --- | --- |
| 1 | Short grass, tall verge tufts, dry sand | Start with the existing local vegetation kit and the validated land and shelf prototype. Select one short and one tall grass variant; use existing sand as the comparison baseline. | Short grass across the inland ground; taller clumps only at path or fence edges. Keep the current walking surface and beach access clear. |
| 2 | Low timber fence | Make one simple split-rail section and repeat it with gaps. | Frame one side of the existing path. Leave openings to the pier and shore; do not extend across the path or near the waterline. |
| 3 | Golden landmark tree | Adapt the local Sunny broadleaf study into one golden variant; retain a usable green version. | One land-side focal point that frames rather than hides the pier. If the trunk or crown needs space beyond the approved patch, treat it as presentation-only until a real placement is reviewed. |
| 4 | Market and pier background | Reuse the existing market building and pier in the context view; do not rebuild or move either. Defer new shopfront dressing. | The entrance, sign and pier remain readable with the tree and fence in frame. |

**Two different scopes.** The surveyed 15 x 40 stud strip east of the fishing pier remains the only terrain trial (X 445 to 460, Z -650 to -610). A future standalone art mockup may include neighboring path and landmarks for context, but that does not expand the approved footprint or authorize Studio placement. No third-party marketplace assets are needed for this first pass.

**Review before any in-place work:** from player height the path reads first and grass stays at the edges; from the boat the golden canopy does not hide the pier or confuse it with the boat dock; overhead the path, prompts, all plots, casting water and swim exits remain untouched. Review the shore/shelf geometry separately from the dressing so any performance measurement has a clear comparison. Keep the same camera and lighting when judging baseline versus candidate.

**Next build for approval:** one editable, standalone dressing study, with the validated land/shelf meshes unchanged and the new fence, grass and tree in separate groups. Compare it with the approved board from walking and boat height. Leave studio import, collision, global lighting and any map integration for a separate decision.

## First pilot and order of work

1. **Survey complete.** Edit-mode checks confirmed 12 distinct plot pads. The proposed patch is east of the fishing pier at X 445 to 460, Z -650 to -610. Studio captures came back blank; gameplay was not tested.
2. **Shape prototype complete outside Studio.** The 15 x 40 stud visual land and shallow shelf are separate editable meshes at the existing Y = 0 waterline. They have not been imported or applied to the original map.
3. **Plan the art pass by region.** Use Sunny Island to validate the shared visual language, not as a template for every other region. A walking view is one check, alongside overhead and boat approaches.
4. **Compare in an approved isolated copy before expanding.** Preserve paths, prompts, spawns, all plots, docks, casting, and boat and swim routes. Compare baseline, land only, shelf only, and both with matched settings. Editor responsiveness and in-game frame time are separate checks; the cause of the sailing hitch is still unproven.

Use the [project pilot checklist](../../../.agents/skills/fishnett-map-building/references/pilot-checklist.md). Studio changes, imports, Play Solo, saves and publishing require separate approval. The original map remains intact.
