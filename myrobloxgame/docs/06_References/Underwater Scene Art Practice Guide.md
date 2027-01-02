---
title: Underwater Scene Art Practice Guide
status: active
area: world-art
updated: 2026-12-16
tags: [underwater, terrain, atmosphere, roblox-studio, blender]
related:
  - "[[Island Blockout and Map Spec]]"
  - "[[Horizon Map Building Playbook]]"
  - "[[Tides, Day-Night, and Weather]]"
  - "[[Lore_and_Concept]]"
  - "[[Hybrid World Art and Asset Pipeline Reference]]"
---

# Underwater Scene Art Practice Guide

A practical workflow for learning underwater terrain, scenery, and atmosphere in Horizon. This guide supports the approved map layouts; use the map blueprint and live Studio anchors as the source for production placement.

## 1. Plan the scene before building

Write down four things for the study section:

1. **Zone and mood:** coastal warmth, open-ocean clarity, deep-reef adventure, or trench bioluminescence.
2. **Player view:** swimming height, approach direction, and the clear route through the scene.
3. **Landform:** one shelf, ridge, channel, or trench edge with a readable outline.
4. **Focal point:** one landmark or reef formation the player can recognize from a distance.

Keep the same low-poly visual language across zones. Change the terrain profile, scenery density, palette, and visibility to create the sense of progression.

## 2. Build the large forms first

- Start a separate study with simple Parts or a coarse mesh. Block the top-down outline and side profile before adding coral.
- Connect shallow shelves to deeper channels with broad slopes. Use a few uneven ledges to break up long drops; avoid evenly spaced rings and repeated steps.
- Use **Studio Terrain** for softer dunes and organic slopes. Use wedges or Blender meshes when the shape needs crisp facets or a distinct silhouette.
- In Blender, spend geometry where it changes the outer profile. Keep wide clearings simple, use flat shading for deliberate facets, and close/check meshes before import.
- Review the shape from above, swimming height, and the intended approach angle. Reshape it while the scene is still undecorated.

### Terrain profile exercise

Compare profiles from the same side camera before decorating. The flat basin gives little depth or route information; repeated level terraces create a stair-step rhythm; a broad, uneven shelf that descends into a channel gives the player a clearer sense of movement through the space. Use the last as a starting study, then adjust the shape to the approved map layout rather than copying it directly. These renders use the same neutral material and lighting, with props hidden so the terrain profile is the main difference:

- [Flat basin](../../../assets/blender/underwater_study/renders/terrain_profile_flat_basin.png)
- [Repeated terraces](../../../assets/blender/underwater_study/renders/terrain_profile_repeated_terraces.png)
- [Asymmetric shelf to channel](../../../assets/blender/underwater_study/renders/terrain_profile_asymmetric_shelf_channel.png)
- [Terrain comparison render script](../../../assets/blender/underwater_study/render_terrain_profile_comparison.py)

Practice: block the three silhouettes with simple meshes, review the side profile, then pick one and test it from swimming height. Only add reef clusters after the terrain still reads clearly without color or props.

The [swimming-height comparison](../../../assets/blender/underwater_study/renders/terrain_swim_height_flat.png) versus the [shelf-to-channel view](../../../assets/blender/underwater_study/renders/terrain_swim_height_shelf_channel.png) makes the same lesson visible from a low approach angle: a flat basin becomes a long, even strip, while the uneven shelf breaks the skyline and gives the channel direction. Props and world-volume haze are off here so the shape remains easy to judge. Use the [swimming-height render script](../../../assets/blender/underwater_study/render_terrain_swim_height_comparison.py) to inspect the camera and profile settings; it opens v9 fresh and never saves it.

To tune the transition itself, compare the [8-stud](../../../assets/blender/underwater_study/renders/slope_width_08_studs.png), [18-stud](../../../assets/blender/underwater_study/renders/slope_width_18_studs.png), and [30-stud](../../../assets/blender/underwater_study/renders/slope_width_30_studs.png) studies. The shelf and deep-floor heights stay fixed; only the width of each drop changes. Eight units reads as a sharp faceted cliff, 18 keeps a clear shelf and channel with a smoother descent, and 30 stretches the change into a broad ramp. These are Blender study units, not production widths: choose the transition against the approved map scale and player route. See the [slope-width render script](../../../assets/blender/underwater_study/render_slope_width_comparison.py) for the values and profile function.

## 3. Dress reef pockets with a clear hierarchy

- Build each cluster around one large anchor form, then add a few medium and small accents.
- Vary the silhouette, angle, and height when reusing a cluster. Leave open sandy patches and swimming lanes between groups.
- Keep important fish silhouettes against quieter backgrounds. Use warm coral, pale sand, or a landmark edge as contrast against cool water and rock.
- Prefer reusable modular meshes to dense micro-part clusters. Keep decorative scenery below the water surface and preserve the casting-water visibility rules in the Map Spec.

Compare [sparse](../../../assets/blender/underwater_study/renders/reef_spacing_sparse.png), [balanced](../../../assets/blender/underwater_study/renders/reef_spacing_balanced.png), and [crowded](../../../assets/blender/underwater_study/renders/reef_spacing_crowded.png) layouts from the same swimming-height camera. Sparse keeps the arch clear but makes the reef feel isolated. Balanced frames the arch while leaving an open route through the middle. Crowded repeats clusters into that lane, so their shapes compete with the landmark. Use a few distinct pockets around the route instead of filling every gap. The [spacing comparison script](../../../assets/blender/underwater_study/render_reef_spacing_comparison.py) opens v9 fresh and renders without saving changes to it.

## 4. Layer atmosphere and effects by purpose

1. **Terrain and palette** establish the scene's shape and color family.
2. **Atmosphere** softens distant scenery and shifts with depth. Increase haze gradually; keep nearby fish and route markers readable.
3. **Sun shafts** show light direction in shallow daytime water. Use a few subtle beams that fade with depth.
4. **Caustics** add moving light patterns to nearby seabed. Keep them soft and reduce them as the scene deepens.
5. **Plankton and bubbles** add scale and motion. Use low density; cull or reduce effects at distance and on lower graphics settings.

Give each effect one job. If the terrain, fish, and landmark are hard to read, reduce effects before adding more lights or particles.

For a lighting study, start with broad ambient fill and one directional sun, then add one or two wide, soft shafts from above. The saved Blender comparison makes the fog tradeoff visible: v7's lower volume density left the shafts barely readable, while v8's stronger volume made them show up but softened terrain contrast. Use the stronger look for a deeper mood; keep shallow swimming lanes clearer. These are Blender study settings, not Roblox performance targets.

The density-only comparison holds camera, terrain, material, lights, volume color, and exposure fixed. In this EEVEE setup, density `0` keeps the bright open water backdrop; a tiny positive test value (`0.000015`) darkens that backdrop sharply while leaving the foreground shelf and arch comparatively legible. That is a renderer-specific response, not a Roblox setting or a general fog curve. Judge the horizon, landmark, and near-ground contrast in the target renderer instead of copying Blender volume numbers; tune water color and distance fade separately when a density change darkens the whole water column.

For composition, place taller kelp or rock silhouettes toward the outer edges and keep the center of the player's view open. Vary cluster height and spacing so the edges frame the route without becoming a fence. Check this from swimming height; an overhead view alone can make edge plants look like clutter or hide how little they intrude on the route.

The current camera effect has a per-zone blur baseline plus a depth increase: once the camera is underwater, `depthAlpha` ramps from 0 to 1 over 70 studs, and the target blur is `UnderwaterBlurSize + 6 × depthAlpha`. Just below the surface, Driftshore already starts at blur size 9; around 35 studs below, the target is about 12; at 70 studs, it reaches 15. This helps explain why the live shallow view looked soft before the deeper pass. The other zone profiles also start with a substantial blur baseline:

| Zone | Seafloor profile Y | Starting blur | Blur at 70 studs below the surface |
|---|---:|---:|---:|
| Sunny Island | -12 | 6 | 12 |
| Lantern Harbor | -20 | 8 | 14 |
| Driftshore | -30 | 9 | 15 |
| Bluewide | -45 | 11 | 17 |
| DeepReef | -65 | 13 | 19 |
| SunkenReach | -90 | 15 | 21 |

When the nearby reef or seabed loses definition, inspect the zone baseline first, then the depth increase. Review `Lighting.Atmosphere` separately: the world phase and weather controller change it globally, while the underwater camera stack applies its own color and blur effects. Hold phase and weather constant so one layer does not hide changes in another.

## 5. Apply the study to Horizon in Roblox

The Blender scenes are visual studies, not scale or lighting presets for Studio. Horizon already defines its own water, terrain, and underwater camera systems; use those as the implementation anchors:

| Art decision | Horizon starting point | What to review |
|---|---|---|
| Seabed depth | `ZoneMapConfig` profiles run from `-12` Sunny Island to `-90` Sunken Reach. The world map spec describes the low-poly seafloor and underwater scenery. | Shape a broad shelf and one clear drop-off, and keep imported landmarks aligned to the approved world anchors. |
| Castable water | Keep the physical surface at `Y = 0`; the surface supports fishing probes and boat buoyancy. | Verify visual props do not block queries or collide with players, boats, or casts. |
| Shallow-to-deep camera feel | `OceanWaveVisualController` applies underwater `ColorCorrectionEffect` and `BlurEffect`, using the zone tint and blur profile. Its depth blend ramps over 70 studs below the sampled surface. | Compare the same landmark near the surface and at depth. Keep nearby fish and navigation cues distinct as tint and blur strengthen. |
| Day, night, and weather | `WorldEnvironmentController` blends `Lighting` and `Atmosphere` from the world phase and weather configuration. | Test the underwater view under clear day, dusk, and mist/squall; preserve a readable route in each mood. |
| Scenery and effects | The map spec places anchored scenery under `Workspace.OuterWaters.UnderwaterScenery`, below the waterline, with `CanQuery = false` and `CastShadow = false`. | Check a fish silhouette, a reef clearing, and the approach to the landmark from player height; confirm collision is intentional and reduce detail or particles on lower graphics tiers. |

Before importing new props, inspect the existing zone folders under `Workspace.OuterWaters.UnderwaterScenery`. The current Driftshore set already has many biome clusters; a representative cluster combines poly rocks, a moss cap, kelp, table and antler coral, and wreck pieces. Use its scale and grouping as a comparison, and add new silhouettes only where the live route needs framing or a landmark.

The current place builds `Workspace.OuterWaters.SeaFloorLowPoly` from `WedgePart` mosaics: 2,376 wedges in `WholeOceanMesh`, plus 140 detail wedges each in the Sunny Cove and Lantern Harbor folders. The nine `SeaFloorTiles` are separate safety plates at `Y = -108`; the castable water is a separate layer at `Y = 0`. A 200-by-200-stud sample around Driftshore `(X=-1000, Z=-1060)` contains six large `WholeOceanMesh` wedges. In a fresh edit-mode camera pass from player height, one kelp cluster framed the near left, but most of the view was a broad textured floor with small scenery silhouettes along the horizon. Looking straight down at the same spot showed mostly uniform blue ground texture and no strong broad terrain contour. This is an angle-specific visual read, not proof the wedges are flat: verify the top and side profiles before changing geometry. For practice, block a clear asymmetric shelf-to-channel under this view, add one mid-distance landmark to break the horizon, and keep the center swim lane open. The [terrain-profile exercise](../../../assets/blender/underwater_study/render_terrain_profile_comparison.py) offers a controlled way to practice that silhouette without altering the live place.

Project references describe `OceanDepthHazeLayers` as above-camera depth strata that are hidden locally when the player dives. Treat them as a surface/depth backdrop aid, not as the underwater camera haze itself. The Blender world-volume values in v7/v8 are only for comparing moods; do not copy them into `Lighting.Atmosphere`.

The local `NET FISHING GAME DEV.rbxl` reports the `DriftIsland` model pivot at `(0, -0.75, -750)`, while the Map Spec places Drift Island at `(0, 0, -1120)`. Reconcile the approved layout and live anchor before placing new art there.

A later Play Solo review at a Driftshore scenery cluster showed that the in-game view is much softer and bluer than the edit-mode view. At camera Y `-11.2`, `OceanUnderwaterBlur.Size` was about `10`; at Y `-35.2`, it was about `11–12`. The world phase advanced from Day to Dusk between captures; the dusk sample had `Lighting.ClockTime` about `18.7` and `Atmosphere.Density` about `0.36`, and the distant seabed became difficult to read. Since depth and world phase changed together, this does not isolate a depth-only effect. When reviewing underwater lighting, hold the camera position, direction, world phase, and weather steady; check nearby terrain edges and fish silhouettes before increasing blur or haze. The temporary Play Solo review ended in Edit mode and the place was not saved.

A controlled follow-up at Driftshore `(X=-1000, Z=-1060)` kept the player at the same horizontal position and camera heading during Day/Clear/Mid Tide. Just below the surface, the underwater color and blur effects were disabled. At player-root `Y≈-20`, they enabled and `OceanUnderwaterBlur.Size` measured `10.31`; the tint was approximately `(0.316, 0.615, 0.760)` and brightness `-0.11`. The screenshot shows the avatar and nearby ground visibly softened, while the far reef remains only a faint horizon silhouette. This is a useful live warning that the current blur affects foreground readability as well as distance. A deeper sample at `Y=-27` crossed into Dusk during the run; `Atmosphere.Density` rose to about `0.36` and the scene became nearly black, so that frame cannot be used as evidence for a depth-only change. Repeat the comparison with phase held fixed before tuning the depth curve.

A same-camera A/B isolated blur at Driftshore player-root `Y≈-20` during Day/Clear/High Tide. With `OceanUnderwaterColorCorrection` left active, disabling `OceanUnderwaterBlur` made the seabed facets, player silhouette, and distant wreck/reef shapes much clearer; re-enabling blur at size `≈10.3` softened all of them, including the foreground. This suggests evaluating tint, distance fade, and blur as separate controls: preserve the underwater color mood, then use only enough blur to soften the far view without erasing nearby terrain and fish silhouettes. This was a temporary Play Solo comparison; the place was returned to Edit mode without saving.

Useful source references: [ZoneMapConfig](../../../src/ReplicatedStorage/Shared/ZoneMapConfig.luau), [OceanWaveVisualController](../../../src/StarterPlayer/StarterPlayerScripts/World/OceanWaveVisualController.luau), [WorldEnvironmentController](../../../src/StarterPlayer/StarterPlayerScripts/World/WorldEnvironmentController.luau), [Island Blockout and Map Spec](../03_World/Island%20Blockout%20and%20Map%20Spec.md), and [Tides, Day-Night, and Weather](../02_Systems/Tides,%20Day-Night,%20and%20Weather.md).

## 6. Give zones distinct identities

The current world direction progresses from warm coastal shallows through crisp open ocean and deep reefs to bioluminescent trench waters. Treat the following as art guidance derived from that direction, not new map canon:

| Zone | Study direction |
|---|---|
| `Driftshore` | Broad shallow shelves, spaced kelp and coral pockets, warm turquoise light. |
| `Bluewide` | More open seabed, sparse distant landmarks, cooler blue and longer sightlines. |
| `DeepReef` | Stronger vertical relief, layered reef masses, darker blue-green and softer distance. |
| `SunkenReach` | Trench edge, wreck silhouettes, deep navy, a few restrained bioluminescent focal points. |

## 7. Review with a repeatable pass

- **Silhouette pass:** neutral material, effects off. Does the terrain read as one landform?
- **Value pass:** check in grayscale. Is the route, fish space, and focal landmark still distinct?
- **Player pass:** inspect from swimming height and from above. Are fish and casting lanes unobstructed?
- **Depth pass:** compare shallow and deep camera positions. Do distant forms fade while nearby forms remain legible?
- **Effects pass:** add one effect at a time. Remove effects that do not improve depth, direction, scale, or focal hierarchy.
- **Device pass:** review at lower graphics quality and on a mobile-sized view. Reduce particle density and detail if the scene becomes noisy or slow.

## Practice assignment

Build one shelf-to-channel study with a single landmark, two reef clusters, and a clear central route. Work in four passes and save the same three views after each pass: overhead, swimming height, and the landmark approach.

1. **Shape:** hide props and effects; block one broad shelf, one uneven descent, and one deeper channel with neutral material. Compare the side profile and swimming-height view. Pass when the route and level changes read without color or decoration.
2. **Composition:** keep terrain and camera fixed; add one landmark in the mid-distance and two reef pockets toward the edges. Pass when the landmark is easy to find, the center stays open, and a fish silhouette can cross the route without blending into the reef.
3. **Palette:** keep geometry fixed; use a small family of cool water and rock colors plus one warm coral accent. Check the image in grayscale. Pass when terrain planes remain distinct by value and the accent does not become the whole scene's brightest mass.
4. **Atmosphere:** hold view, world phase, and weather fixed; change only one of tint, blur, world haze, shafts, caustics, or motes at a time. Compare a near and far landmark. Pass when distance reads more clearly while nearby ground, fish, and the route remain legible.

Use the Driftshore camera observation above as a prompt: break up the broad floor with one readable macro contour and a mid-distance silhouette, then protect the swimming lane from clutter. This is a separate study exercise; do not use it to move or resize approved map anchors.

## Editable study example

The separate Blender study demonstrates an asymmetric shelf-to-channel seabed, three reef pockets, one hero arch, sparse motes, edge-framing kelp, and a shallow-to-deep lighting shift. It is a learning scene, not a production-ready Roblox map asset:

- [Open the editable Blender study](../../../assets/blender/underwater_study/underwater_terrain_study_v9.blend). Compare v5's per-face color blocks with v6's smooth vertex tint, v7 with v8's stronger haze, and v8 with v9's edge-framing kelp.
- [View the swimming-height preview](../../../assets/blender/underwater_study/renders/underwater_terrain_study_v9_preview.png).
- [Compare the Driftshore mood](../../../assets/blender/underwater_study/renders/zone_mood_driftshore.png), [Bluewide mood](../../../assets/blender/underwater_study/renders/zone_mood_bluewide.png), [DeepReef mood](../../../assets/blender/underwater_study/renders/zone_mood_deepreef.png), and [SunkenReach mood](../../../assets/blender/underwater_study/renders/zone_mood_sunkenreach.png). These renders use identical geometry so the color, exposure, and haze progression is easy to compare. The darkest pass initially lost its terrain outline; lifting the deep fill and adding one colored focal glow kept the arch and seafloor readable.
- [Inspect the zone-mood render script](../../../assets/blender/underwater_study/render_zone_mood_comparison.py). Its Blender volume densities run from `0.0012` (Driftshore) to `0.0030` (SunkenReach); these are study-only values, not Roblox `Atmosphere` settings.
- [Compare caustics off](../../../assets/blender/underwater_study/renders/caustic_study_off.png), [subtle](../../../assets/blender/underwater_study/renders/caustic_study_subtle.png), and [too strong](../../../assets/blender/underwater_study/renders/caustic_study_too_strong.png). Intersecting, distorted wave bands break up the cracked-cell look; the low setting stays on upward-facing shallow sand, while the high setting becomes a distracting bright patch.
- [Inspect the caustic study script](../../../assets/blender/underwater_study/render_caustic_comparison.py). Keep highlights broad and subdued, reserve them for nearby shallow sand, and preserve contrast around routes and silhouettes.
- [Follow the animated caustic checkpoints](../../../assets/blender/underwater_study/renders/caustic_motion_frame_01.png), [mid-drift](../../../assets/blender/underwater_study/renders/caustic_motion_frame_24.png), and [end-drift](../../../assets/blender/underwater_study/renders/caustic_motion_frame_48.png). The close-up keeps camera, terrain, light, and strength fixed while the broader, differently angled wave pattern moves across sand over two seconds. This is a Blender motion study, not a finished Roblox effect or device-performance result.
- [Inspect the caustic motion script](../../../assets/blender/underwater_study/render_caustic_motion_study.py); it opens v9 fresh and writes three checkpoints without saving the blend.
- [Compare reef spacing](../../../assets/blender/underwater_study/renders/reef_spacing_sparse.png), [balanced](../../../assets/blender/underwater_study/renders/reef_spacing_balanced.png), and [crowded](../../../assets/blender/underwater_study/renders/reef_spacing_crowded.png) at swimming height. Balanced keeps the route open while framing the arch; the crowded version places repeated forms inside that route.
- [Inspect the reef spacing render script](../../../assets/blender/underwater_study/render_reef_spacing_comparison.py). The terrain, light, atmosphere, and camera stay fixed while the reef objects change.
- [Compare coral accent emission off](../../../assets/blender/underwater_study/renders/focal_glow_off.png), [restrained](../../../assets/blender/underwater_study/renders/focal_glow_restrained.png), and [strong](../../../assets/blender/underwater_study/renders/focal_glow_overpowering.png). In this scene the restrained setting (`0.25`) barely changes the coral; strong (`2.0`) makes it brighter but does not create a halo. Emission color alone is not a glow effect: use a restrained, localized accent and treat bloom as a separate effect to evaluate for readability and device cost.
- [Inspect the focal-glow render script](../../../assets/blender/underwater_study/render_focal_glow_comparison.py). It changes only coral emission on a fresh copy of the v9 scene and writes PNGs without saving the Blender file.
- [Compare water volume off](../../../assets/blender/underwater_study/renders/visibility_fog_clear.png) and [a tiny positive density](../../../assets/blender/underwater_study/renders/visibility_fog_haze.png). Only the world volume density changes; the open-water backdrop darkens abruptly in this EEVEE scene while the shelf and arch remain more readable. Treat this as a renderer-specific warning, not a preset.
- [Inspect the density-only render script](../../../assets/blender/underwater_study/render_visibility_fog_comparison.py); it opens v9 fresh, changes only volume density, and writes the two PNGs without saving the blend.
- [Compare terrain profiles](../../../assets/blender/underwater_study/renders/terrain_profile_flat_basin.png), [repeated terraces](../../../assets/blender/underwater_study/renders/terrain_profile_repeated_terraces.png), and an [asymmetric shelf to channel](../../../assets/blender/underwater_study/renders/terrain_profile_asymmetric_shelf_channel.png). The render script hides props and uses neutral color to isolate the large terrain silhouette.
- [Compare slope transitions at 8](../../../assets/blender/underwater_study/renders/slope_width_08_studs.png), [18](../../../assets/blender/underwater_study/renders/slope_width_18_studs.png), and [30 study units](../../../assets/blender/underwater_study/renders/slope_width_30_studs.png). The same shelf and deep-floor heights make the transition width the only intended variable.
- [Inspect the slope-width render script](../../../assets/blender/underwater_study/render_slope_width_comparison.py); it opens the v9 scene, varies the profile, and writes renders without saving the Blender file.
- [Review the top view](../../../assets/blender/underwater_study/renders/underwater_study_top_view.png) for reef spacing and clearings.
- [Review the side profile](../../../assets/blender/underwater_study/renders/underwater_study_side_profile.png) for shelf and channel shape.
- [Inspect the Blender build script](../../../assets/blender/underwater_study/build_underwater_study.py).
- [Inspect the review-camera script](../../../assets/blender/underwater_study/render_study_views.py).

## Project references

- [[Island Blockout and Map Spec]] — approved spatial ranges, seafloor intent, and water visibility guardrails.
- [[Horizon Map Building Playbook]] — large-to-small form order and shape review.
- [[Tides, Day-Night, and Weather]] — intended depth-aware atmosphere and underwater effect stack.
- [[Lore_and_Concept]] — the cozy-to-adventure visual arc and zone identities.
- [[Hybrid World Art and Asset Pipeline Reference]] — modular mesh, mobile, and readability guidance.
