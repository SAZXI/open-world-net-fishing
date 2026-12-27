# Vegetation Performance Plan

> Keep part counts distinct from measured device performance. Preserve the approved art style and avoid broad polygon reduction without an explicit decision. See [[Current Build and Next Steps]] for release verification gates.

## Goal

Add natural trees, grass and rocks across Horizon while protecting fishing visibility, routes and frame time. Use the approved Sunny ground palette and existing assets. Keep open water open in Bluewide and the Sunken Reach pillar and shop readable.

## Current evidence

Studio Edit inventory found 4,648 tagged grass objects, 267 tagged trees and 23 empty tagged palm folders. Grass includes 575 MeshParts and 4,073 unions. The world contains other untagged scenery. Streaming is enabled. These counts describe the Edit scene, and do not establish runtime rendering cost.

## Placement and art

- Sunny Island gets sheltered coastal tree groups, low grass around their bases and small rock clusters. Keep all 12 plots, paths, shop entrances, docks and spawn clear.
- Lantern Harbor keeps the lighthouse silhouette and quay visible. Place vegetation behind the waterfront.
- Driftshore uses smaller groups in sheltered pockets and exposed stone along the coast.
- Deep Rift keeps its inlets open and uses vegetation sparingly on stable land.
- Sunken Reach keeps the pillar, landing and shop visible. Avoid vegetation on steep rock and underwater surfaces.
- Use raycasts to the actual ground, reject steep slopes and water, bury roots slightly, vary rotation and scale, and leave irregular gaps between clusters. Review from walking and boat heights.

## Performance implementation

1. Reuse existing mesh assets and a small shared palette. Prefer shared grass patches over many individual pieces. Keep original placements until replacements have been visually reviewed.
2. Disable shadows on tagged small grass. Preserve original settings in the OriginalGrassCastShadow attribute so they can be restored.
3. Keep decorative parts noncollidable and disable touch and query where gameplay does not need them. Audit any exceptions before changing them.
4. Use local wind with a spatial index and distance selection. Update at 15 Hz and limit movement by quality. Weight unions more heavily when selecting plants. Restore rest transforms when plants leave the selection or stream out.
5. Keep static scenery eligible for streaming. Consider simpler shared meshes for expensive unions after comparing silhouettes. Do not animate static distant scenery.
6. Keep gameplay state and fishing logic unchanged. Do not introduce per-plant scripts or remote traffic.

## Measurement and rollout

1. Record matching camera positions at the Sunny pier, Harbor approach, Driftshore coast and Deep Rift inlet. Capture low and high graphics views in daylight and night.
2. With explicit permission to run a play session, measure client frame time, 95th percentile, memory, visible triangles and draw calls before and after. Use MicroProfiler to inspect Fishnett/VegetationWind and rendering costs. Record device, graphics level, camera and sample duration.
3. Repeat on a representative low-end mobile device. Use 30 FPS as an initial target and 60 FPS as a desktop target. Treat sustained frame time and visible stutter as the deciding evidence.
4. If cost increases materially, first reduce distant detail and moving unions. Then replace repeated expensive grass with reviewed shared meshes. Recheck visual density and routes after each change.
5. Verify streamed plants return to rest correctly, wind remains subtle, and fish shadows, docks, paths and interaction prompts remain readable. Inspect Studio output for errors.

## Implementation and status

The Studio Edit pass disabled shadows on 1,900 tagged grass objects. Original settings are recorded on those objects. The client wind source now weights unions and meshes when applying its movement budget. The synced Studio source contained the weighting change during the check.

### Studio performance check

An authorized Play Solo session sampled 180 Heartbeat intervals per run near Sunny Island at approximately (421, 11, -463). The client had 407 affected grass objects streamed in. The same session compared shadows disabled, temporarily enabled, and disabled again.

| State | FPS | Mean frame interval | 95th percentile |
| --- | ---: | ---: | ---: |
| Shadows disabled | 60.03 | 16.66 ms | 18.04 ms |
| Shadows enabled | 59.98 | 16.67 ms | 18.13 ms |
| Shadows restored | 59.99 | 16.67 ms | 18.12 ms |

Total reported client memory was about 6,420 MB in the initial sample. This includes the whole client. The frame cap and short samples prevent attributing a meaningful speedup to the shadow change. The client capture showed a dark viewport with HUD visible, so the run did not establish rendered scene quality. Studio returned to Edit mode afterward.

The Edit viewport showed the Sunny coast and vegetation. Mobile performance, GPU time, wind cost and other regions remain unverified. No place save or publish was performed. Future mesh replacement requires a visual comparison and measured benefit.

### Scene analysis and additional detail

An Edit viewport analysis reported 3,568,216 triangles and 163 draw calls. Temporarily hiding tagged grass reduced the view to 1,857,510 triangles and 159 draws. Hiding tagged trees separately gave 2,364,978 triangles and 152 draws. All original visibility values were restored and the reported totals returned to baseline. These numbers describe one camera view.

Sunny Island now has 36 shoreline detail groups and 28 meadow patches. The meadow patches reuse grass meshes and add small flowers. Placement checks ground slope and avoids protected gameplay footprints.

Game Settings includes a separate Performance Mode toggle for the current session. It requests the low ambient quality level and locally hides tagged grass beyond 125 studs, restoring it within 105 studs. It leaves collision and gameplay unchanged. The client source also contains local coastal wildlife effects. Settings and wildlife require runtime visual and performance verification.

The Studio client check confirmed the mode changed quality from High to Low and hid 1,181 of 1,279 streamed grass parts. Turning it off restored all hidden parts. The wildlife folder initialized and the console showed no new errors. A subsequent click through Explore and Game Settings verified the button changes from Off to On. The settings panel was visually inspected in the client.

### Fixed-view performance comparison

At Sunny Island, the client camera was held at (421, 15, -463), looking toward (460, 5, -520). Each run waited 2.5 seconds after changing the setting and sampled 120 Heartbeat intervals. SceneAnalysisService reported the view's render composition.

| Mode | Triangles | Draw calls | FPS | 95th percentile |
| --- | ---: | ---: | ---: | ---: |
| Off | 3,104,378 | 576 | 59.52 | 18.86 ms |
| On | 2,583,950 | 577 | 59.90 | 18.29 ms |
| Off again | 3,132,202 | 583 | 60.02 | 18.18 ms |

The enabled sample reported about 17% fewer triangles than the first off sample. Draw calls stayed similar. Streaming changed slightly between samples and the frame rate was near the cap. This check does not establish a sustained FPS improvement or GPU time.

### Meadow refinement

The 52 existing flowers now use a shared folded petal mesh, with separate centers and leaves. This replaces five individual petal parts per flower with one mesh part. The close Edit view was inspected. The original ground and gameplay footprints remain in place.

## Implementation checklist

| Stage | Deliverable | Verification |
| --- | --- | --- |
| Inventory | Identify tagged plants, shared assets and gameplay footprints | Edit inventory and scene analysis recorded |
| Sunny detail | Shoreline groups, meadow patches and refined flower meshes | 36 shoreline groups, 28 meadow patches and 52 refined flowers inspected in Edit |
| Local motion | Nearby wind, butterflies and shore crabs | Client scripts initialize; wind and wildlife appearance require further visual review |
| Settings | Separate Performance Mode in Game Settings | Clicked On and Off in Studio; local quality and grass visibility verified |
| Render check | Compare a fixed camera with the setting off and on | Sample results recorded above |
| Release validation | Test representative devices and routes | Physical mobile measurements and longer GPU captures remain open |

## Review and release procedure

1. In Studio, open Explore, then Settings. Toggle Performance Mode twice. Confirm the label and nearby grass return to their initial states.
2. Walk through Sunny's meadow and along the pier. Check flowers at eye height, grass wind, wildlife placement, and the visibility of the shop and interaction prompts.
3. Visit Lantern Harbor, Driftshore and Deep Rift. Check that vegetation stays on land and does not obstruct docks or paths. At Sunken Reach, check the shop and landing sightline.
4. For each view, record camera position, graphics quality, device, weather and sample duration. Compare Off, On and Off again after streaming settles. Capture frame intervals, render composition and MicroProfiler scopes.
5. On a physical mobile device, repeat the busiest route with both modes. Investigate sustained frame times above 33.3 ms, visible popping or memory pressure. Use the actual device results to adjust the distance thresholds and wind budgets.
6. Keep the current session-only setting until a separate persistence decision is made. Players can change the setting at any time. Roblox's own graphics setting remains independent.

## Ownership and limits

World detail lives in SunnyIsland/ShoreDetails and SunnyIsland/MeadowPatches. The petal template is in ServerStorage. Reproduction scripts live in assets/map_design_study. Client behavior lives under StarterPlayerScripts/World, with the settings control in NauticalNavigation.

The toggle changes local visibility and ambient quality. It does not change server collision, fishing state, terrain or other players' views. The detailed map and settings are staged in Studio. Place saving and publishing require a separate request.

## Rollback

For each tagged grass part with OriginalGrassCastShadow set to true, restore CastShadow to true and remove that attribute. Restore the previous wind source through version control or the existing workspace backup if the change causes a regression. Preserve unrelated working changes.
