# Creator Landscape Rollout Plan

> Keep the landscape rollout separate from the Plot 01 gameplay pilot and preserve agreed gameplay paths and collision. See [[Current Build and Next Steps]] for the saved-place baseline.

## Purpose

Use the six selected Creator Store models to give Horizon more natural vegetation and rock detail. Preserve the approved ground, readable fishing areas and existing gameplay layout. This rollout adds scenery to suitable regions and keeps the distinctive underwater and open-water areas intact.

## Scope and decisions

- Use all six selected assets where their forms fit. Keep their original source models in ServerStorage for inspection.
- Sunny Island and Lantern Harbor receive trees, grass beds and rocks. Driftshore receives smaller amounts of the same categories. Deep Reef receives rocks only.
- Keep Bluewide open. Keep Sunken Reach's pillar, landing and shop clear of land vegetation. Review any future underwater rock work against the existing formation and seabed before adding it.
- Keep existing paths, plots, shops, docks, NPCs, travel anchors and water routes. The placement pass does not replace terrain or change fishing rules.
- The Creator Store returned all six models as free. Free access does not establish that an asset is in the public domain. Record the creator and source, review Roblox's applicable terms before publication, and remove any asset whose rights cannot be established for the intended use.

## Asset register

| Model | Creator | Role | Source |
| --- | --- | --- | --- |
| Stylized Terrain Kit | sasuka0627 | Tree variant from the kit | [8436650210](https://create.roblox.com/store/asset/8436650210) |
| Low Poly Grass Mesh Prop | Manestronomer | Individual grass | [82531384183890](https://create.roblox.com/store/asset/82531384183890) |
| Low Poly Rocks | neervu | Small rock cluster | [14603612772](https://create.roblox.com/store/asset/14603612772) |
| Low-Poly Grass | NotMEGA | Second grass variant | [6447246239](https://create.roblox.com/store/asset/6447246239) |
| Poly Nature Pack | NubTheWalrus | Grass bed from the pack | [3194130810](https://create.roblox.com/store/asset/3194130810) |
| Low Poly Rocks (ungroup) | VictorNo1 | Larger rock cluster | [5608424817](https://create.roblox.com/store/asset/5608424817) |

## Art direction

Use the approved Sunny ground as the common reference. Keep warm muted greens, pale sand, restrained stone colors and visible broad facets. Trees should have a clear trunk and canopy silhouette. Place rocks in small groups and grass around sheltered areas, with open space between groups. Avoid perfectly even spacing and avoid treating every island as the same biome.

| Region | Composition | Protected views |
| --- | --- | --- |
| Sunny Island | Mixed grass and trees on inland green ground, with small stone groups | Spawn, pier, 12 plots, shops and walking paths |
| Lantern Harbor | Restrained planting behind the waterfront | Lighthouse, quay, shop entrance and travel dock |
| Driftshore | Smaller tree groups and grass on stable land, scattered rocks | Dock, shop pad and shore approach |
| Deep Reef | Exposed rock accents on stable land | Dock, shop pad and inlet |
| Sunken Reach | Preserve the rocky pillar and its existing relief | Shop entrance, landing and surrounding silhouette |
| Bluewide | Preserve open water and fish visibility | Sailing and casting routes |

## Placement procedure

1. Open the intended place in Studio Edit mode. Check the world roots and confirm the approved ground remains present.
2. Retrieve the six free models from their linked Creator Store pages or the Studio insertion tools. Inspect descendants for scripts and unexpected effects before placing copies. Keep the originals under `ServerStorage.ExactCreatorShortlist` using the names in the placement script.
3. Select the tree, grass, rock and grass bed components identified by `place_exact_shortlist.luau`. The terrain kit supplies a tree in this pass, and the nature pack supplies a grass bed.
4. Cast downward against the intended land. Reject water, low surfaces, steep slopes and non-green ground. Exclude protected gameplay footprints with a margin appropriate to the prop size.
5. Rotate and scale copies with a fixed random seed. Keep tree spacing from existing tagged trees. Seat roots and rock bases slightly into the ground. Group related detail near existing landscape features during visual review.
6. Put copies under each region's `ShortlistLandscape` folder. Record `CreatorAssetId` on each placed object. Keep decorative parts anchored and disable collision, touch and query.
7. Tag grass with `HorizonWindGrass` and trees with `HorizonWindTree`. Set `WindPivot` near the base. Tag individual grass bed parts so the existing visibility controller can hide them at distance.
8. Run the read-only audit. Inspect the region from walking height and the water, then review the resulting density and silhouettes before expanding further.

The placement script skips a region if its `ShortlistLandscape` already exists. It is intended for Studio Edit and does not change production Luau scripts. A fresh run may choose different locations if earlier regions are skipped because the seeded random sequence changes. Retain the Studio placement for exact positions.

## Performance and behavior

- `VegetationWind.client.luau` selects nearby tagged plants and moves them within a quality budget. The tree and grass tags reuse this existing controller.
- `VegetationVisibility.client.luau` hides tagged grass locally beyond 125 studs when Performance Mode is on and restores it within 105 studs. Collision and server state remain unchanged.
- `AmbientQuality.luau` controls the local quality level. Small grass has shadows disabled. The nature beds contain multiple mesh parts, so their instance count matters even when their footprint is small.
- The added objects use no scripts or remote events. Existing gameplay objects keep their behavior.
- The scene contains substantial preexisting geometry. Instance counts alone cannot establish frame rate, GPU cost or mobile performance.

## Implemented placement

| Region | Trees | Individual grass | Grass beds | Rock clusters | Placed BaseParts |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sunny Island | 6 | 70 | 5 | 12 | 250 |
| Lantern Harbor | 4 | 45 | 4 | 8 | 181 |
| Driftshore | 3 | 30 | 3 | 10 | 140 |
| Deep Reef | 0 | 0 | 0 | 8 | 16 |
| Total | 13 | 145 | 12 | 38 | 587 |

The 12 beds contain 288 grass parts. Together with the individual grass, 433 parts are tagged for local wind and distance visibility. The new tree roots were seated a further stud into the ground after viewport review.

## Verification

### Completed in Studio Edit

- Confirmed the six exact asset IDs appear in the Creator Store free search results and inserted their models.
- Confirmed all four region folders contain the expected asset IDs and counts.
- Ran `audit_exact_shortlist.luau` across all placed parts. It reported zero invalid IDs, physics errors, missing ground hits, elevated bounding boxes beyond the 1.2 stud check, or untagged grass bed parts.
- Reviewed Studio views of the four regions. The screenshots below show the scene with the new placements and existing scenery.
- The original models remain in ServerStorage. No place save or publish was performed.
- Captured all 208 placement transforms in a local manifest. A replay dry run processed every entry using the retained templates without changing the scene.

### Review images

![Sunny Island](../../../assets/map_design_study/placement_sunny.jpg)

![Lantern Harbor](../../../assets/map_design_study/placement_harbor.jpg)

![Driftshore](../../../assets/map_design_study/placement_driftshore.jpg)

![Deep Reef](../../../assets/map_design_study/placement_deepreef.jpg)

### Release checks

1. Walk each landing and shop approach. Check root contact, grass density, rock shapes and any overlap with paths or prompts. Inspect from boat height and at night.
2. Check wind with Performance Mode off and on. Confirm nearby grass moves subtly, distant grass returns when approached, and streaming does not leave parts displaced.
3. With explicit permission for a play session, compare the same camera views and graphics settings with the mode off, on and off again. Allow streaming to settle. Record frame intervals, the 95th percentile, draw calls, triangles, memory and wind profiler time.
4. Repeat the busiest routes on a representative mobile device. Investigate sustained frame times above 33.3 ms and visible popping. Use measured results to reduce distant detail or replace expensive beds with simpler shared meshes if needed.
5. Review asset rights and the applicable Roblox terms before publishing. Record any extra license conditions or attribution requirements.
6. Save or publish only when explicitly requested. Studio edits remain in the open place until saved.

## Recovery

Remove only the `ShortlistLandscape` folders to undo these placements. Keep the original source models until the review is complete. Removing the folders leaves the earlier terrain and gameplay objects intact. The client controllers also support other existing vegetation, so retain them when removing this pass.

Studio insertion worked through the connected tool. A separate `InsertService:LoadAsset` check returned a permission error for these IDs in this place, so the replay procedure uses the Studio insertion tools and retained originals. Do not depend on runtime asset loading.

### Exact replay

1. Open the intended place in Studio Edit mode and retain or restore the six templates under `ServerStorage.ExactCreatorShortlist`. The placement script shows their expected hierarchy.
2. Use `shortlist_placement_manifest.luau` with `replay_exact_shortlist.luau`. The first returns the recorded placements and the second returns a function accepting the manifest and an apply flag.
3. Call the function with the flag set to false to validate the templates and transforms without placing anything. The dry run processed 208 entries in the current Studio session.
4. For an authorized replay into a place without these folders, use true. The replay checks all four regions for existing placement folders before writing. It refuses to overwrite an existing pass.
5. Run the read-only audit again and compare counts and views. If a replay is interrupted, inspect the affected folders before retrying.

## Files and ownership

- [Placement script](../../../assets/map_design_study/place_exact_shortlist.luau)
- [Read-only audit](../../../assets/map_design_study/audit_exact_shortlist.luau)
- [Placement manifest](../../../assets/map_design_study/shortlist_placement_manifest.luau)
- [Replay helper](../../../assets/map_design_study/replay_exact_shortlist.luau)
- [Source and placement record](../../../assets/map_design_study/creator_shortlist_placement.md)
- [[Vegetation Performance Plan]]
- [[Horizon Map Redesign Brief]]

## Landmark trees

The six custom landmark trees supplement the smaller trees. Two stand on each of Sunny Island, Lantern Harbor and Driftshore. Deep Reef retains its existing vegetation and exposed rocks.

The three forms are Spreading Crown, Wind Bent Crown and Upright Crown. Their branching trunks and overlapping faceted crowns draw on the [Roblox low-poly forest showcase](https://devforum.roblox.com/t/1-hour-low-poly-forest-showcase/741399). The forms use different rotations and proportions to break up repetition. The landmark meshes are original procedural designs in this project.

The latest size pass enlarged each landmark by 40% around its root pivot. Heights now range from approximately 39 to 49 studs. Smaller trees, grass and rocks were left unchanged. Existing wind tags and root pivots remain in place.

### Reproducing the landmark pass

1. In Studio Edit, generate the three templates with [build_large_tree_variants](../../../assets/map_design_study/build_large_tree_variants.luau) if they are missing. Retain the templates in ServerStorage.
2. Use [the placement manifest](../../../assets/map_design_study/large_tree_placement_manifest.luau) and [replay helper](../../../assets/map_design_study/replay_large_tree_variants.luau) to restore the original six placements. Run the helper with its apply flag false for a dry run. Apply only when the landmark folders are absent.
3. Run [the size pass](../../../assets/map_design_study/enlarge_landmark_trees.luau) with the apply flag true. It records the scale on each tree to prevent repeated enlargement.
4. Inspect root contact, crown overlap, sightlines and wind in the intended place. Remove the three LargeTreeVariants folders to undo the landmark placements. The original scaled kit trees are retained in ServerStorage.LargeTreeVariantBackup.

The earlier review images below show the trees before the latest size increase. Studio was edited in place. The place has not been saved or published, and runtime and mobile performance remain unverified.

![Sunny landmark before enlargement](../../../assets/map_design_study/large_tree_sunny.jpg)

![Harbor landmark before enlargement](../../../assets/map_design_study/large_tree_harbor.jpg)

![Driftshore landmark before enlargement](../../../assets/map_design_study/large_tree_driftshore.jpg)

## Fine grass and exposed rock

The [forest reference](../06_References/Forest%20Grass%20and%20Rock%20Reference.md) informed a further ground-cover pass. The selected [Grass Patch](https://create.roblox.com/store/asset/6461638343) by Snuldi was listed free. Its single mesh provides fine blades with fewer instances than the trial foliage.

| Region | Fine grass patches | Main outcrops | Smaller stones |
| --- | ---: | ---: | ---: |
| Sunny Island | 140 | 4 | 8 |
| Lantern Harbor | 97 | 3 | 6 |
| Driftshore | 89 | 5 | 10 |
| Deep Reef | 0 | 5 | 10 |
| Total | 326 | 17 | 34 |

The pass keeps the existing ground and places grass on dry green surfaces. Rocks use the earlier shortlist with slate material. Deep Reef receives exposed stones without grass. The new grass is tagged for the existing distance and wind controllers, with a smaller wind amplitude for wide patches.

The Studio Edit procedure is recorded in [trial placement](../../../assets/map_design_study/place_reference_ground_cover.luau), [fine grass replacement](../../../assets/map_design_study/refine_reference_ground_cover.luau), [stone companions](../../../assets/map_design_study/add_outcrop_companions.luau) and [grass around rocks](../../../assets/map_design_study/grass_around_outcrops.luau). The selected grass source is retained as ServerStorage.Grass Patch Mesh. Run the steps in that order with the six original templates available.

The [Sunny Island review](../../../assets/map_design_study/grass_rock_review.jpg) shows the result in Studio Edit. The place remains unsaved. Runtime wind and mobile performance have not been measured. Remove only the ReferenceGroundCover folders to undo this pass.

## Organized Sunny Island meadow

The earlier scattered placement was replaced with tree and rock groups. The [composition pass](../../../assets/map_design_study/compose_ground_cover.luau) places the rocks on clear ground beside selected trees and arranges overlapping grass bands toward the trunks. Deep Reef keeps rock groups without grass. The prior pass is retained in `ServerStorage.GroundCoverCompositionBackup`.

On Sunny Island, [the client meadow controller](../../../src/StarterPlayer/StarterPlayerScripts/World/SunnyMeadow.client.luau) fills suitable green ground around the camera. [Terrain samples](../../../src/ReplicatedStorage/Shared/SunnyMeadowSamples.luau) record staggered rows and surface normals in advance. Grass excludes paths, plots, facilities and docks while allowing blades around tree trunks and rocks. Three patch sizes crossfade with distance. Low, Medium and High quality have outer ranges of 140, 180 and 220 studs, with caps of 220, 350 and 495 patches respectively. The controller preloads the mesh, pools parts and limits placement work per frame.

The [Studio Edit sampler](../../../assets/map_design_study/sample_sunny_meadow.luau) checks terrain slope and corners. Regenerate the samples after changing terrain or paths. The replicated grass template is used when available, with an asset-loading fallback.

The meadow is visible during gameplay after the disk scripts sync to Studio. Studio Edit shows the authored rock groups and their grass bands. The [cleanup pass](../../../assets/map_design_study/clean_sunny_ground_cover.luau) archives the earlier scattered Sunny props in `ServerStorage.SunnyMeadowPreviousPass`. Runtime frame time and mobile performance remain unverified. Check them on representative devices before release.

### Coastal tree replacement

The 44 placed CoastalCanopy unions under ApprovedLandscapeDetails were replaced with three shared mesh forms. The replacements retain the original bounds and wind pivots. The originals and references to their former parents and replacements are in `ServerStorage.CoastalCanopyReplacementBackup`. The templates are in `ServerStorage.NaturalCoastalTreeTemplates`.

The [tree generator](../../../assets/map_design_study/build_natural_coastal_trees.luau) and [placement pass](../../../assets/map_design_study/replace_coastal_canopies.luau) reproduce the change in Studio Edit. The placement pass supports a dry run and guards against repeat application. Studio appearance was checked in the viewport. Runtime wind and performance remain unverified.
