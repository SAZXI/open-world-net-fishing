# V13 geometry rain study

This bounded alternative uses pooled world-space streaks. It is a review candidate, not a production performance approval. V12 and V13 native sources remain intact. Place1 is left in Play on Storm with this candidate visible.

## Matched review

| Camera | V12 native | V13 native | V13 geometry |
|---|---|---|---|
| Default | [Still](../v12/FinalDefault.jpg) | [Still](evidence/native13Default.jpg) | [Still](evidence/geomFinalDefault.jpg) |
| Close | [Still](../v12/FinalCloseRain.jpg) | [Still](evidence/native13CloseRain.jpg) | [Still](evidence/geomFinalCloseRain.jpg) |
| Middle | [Still](../v12/FinalMidRain.jpg) | [Still](evidence/native13MidRain.jpg) | [Still](evidence/geomFinalMidRain.jpg) |
| Far | [Still](../v12/FinalFarRain.jpg) | [Still](evidence/native13FarRain.jpg) | [Still](evidence/geomFinalFarRain.jpg) |
| Under dock | [Still](../v12/FinalUnderDock.jpg) | [Still](evidence/native13UnderDock.jpg) | [Still](evidence/geomFinalUnderDock.jpg) |

Normal-speed camera studies use the same translated and rotated camera path. [V12](../v12/FinalCameraStudy.mp4), [V13 native](evidence/V13Native-CameraStudy.mp4), [V13 geometry](evidence/V13Geometry-CameraStudy.mp4). The [geometry weather transition](evidence/V13Geometry-Transition.mp4) shows Mist → Storm → Mist.

The native V13 upper streaks are clearer than V12, but the depth cue remains weak over the water. Geometry shows short streaks against the water and avoids the oversized near-camera rods in the captured views. Far rain is still subtle. The dock and buoy remain readable. Under the dock, the opaque underside blocks the view of the rain behind it. A separate trajectory raycast hit the dock at Y=2.9.

## Implementation

[Rain.luau](Rain.luau) uses 450 reusable parts, short 0.9–1.8 stud streaks, 0.022–0.038 stud width, and a 4–10 stud distance fade. Camera position affects visibility only. The streaks follow world-space trajectories with the existing +X drift and gravity of -30 studs/sec². Two ray segments check solid surfaces, with the lab water surface measured at Y=0. No splashes or material changes were added.

The source retains the approved weather fields, single five-second smoothstep and current-value retargeting. The geometry version uses the V13 nominal 95/245/260 rate distribution and its unsynchronized modulation. [Presets](Presets.luau) and [Controller](Controller.luau) match the native versions. [Rain.initial.luau](Rain.initial.luau) preserves the first unbatched implementation.

## Cost and limits

The initial unbatched update measured approximately 4.20 ms per frame. The final version batches transforms with BulkMoveTo and reclaims expired slots before spawning.

| Five-second Storm sample | Mean frame interval | P95 interval |
|---|---:|---:|
| V13 native dry | 16.66 ms | 17.95 ms |
| V13 native wet | 16.67 ms | 18.15 ms |
| Geometry dry | 16.67 ms | 17.73 ms |
| Geometry wet | 16.66 ms | 17.92 ms |

Frame pacing was near 60 FPS. Geometry wet used about 2.31 ms per script update, roughly 1,081 raycasts/sec, 541 spawned drops/sec and 60 skipped/sec at the 450-slot limit. The timing includes the script's work and transform submission, not isolated GPU cost. Native V13's 600/sec is property readback, not a measured rendered count. The geometry cost is significant enough to require review before any production use.

No other effects, production edits, saves or publishes were made. The console was clear.
