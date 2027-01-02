# Motion Lab 08 — extended shoreline approach

## Result

The isolated FISHNETT WATER PROTOTYPE is running Lab 08. The coast remains at local z = +80, the patch remains centered at world X = 200, and the material domain extends from z = −240 to +80. Lab 04 remains at its original location. Lab 06 and 07 source and recordings are unchanged.

The 160 × 320 surface uses 81 × 161 unique material labels at 2-stud spacing. Roblox documents a limit of 20,000 triangles per EditableMesh. Two native 160 × 160 tiles each contain 6,561 vertices and 12,800 triangles. Their 81 boundary vertices are duplicated, giving 13,122 allocated vertices and 13,041 unique labels. Both tiles use the same field and phase. The far tile's local positions are translated to its own center at (200, 8, −160).

The size selector reuses the near tile. In 160 × 160 mode the far tile is hidden and held. In 160 × 320 mode both tiles update. The original Lab 07 controller is disabled, so it does not update a competing shoreline mesh. The Lab 07 envelope, wave directions, frequencies, amplitudes, material, trace labels and time controls are retained.

## Evidence

![Wide side view](WideSide.jpg)

The [wide-side recording](WideSide-Play.mp4) shows the expanded approach at normal speed. The matching paused, time-zero overlap views are [Side 160](Side-160.jpg), [Side 320](Side-320.jpg), [Grazing 160](Grazing-160.jpg) and [Grazing 320](Grazing-320.jpg). The fixed overlap cameras are unchanged between sizes.

StudioValidation.json records 78,732 tile/time samples. The minimum sampled horizontal Jacobian was 0.64857. The shared boundary had zero measured position and normal difference, including zero native world-space position difference. The maximum offshore position difference from the original field was 0.000000060 studs. At 20 studs from shore the envelope remains 0.05078125, and at 80 studs and beyond it is 1. The maximum render/reference position difference was 0.00000853 studs.

These are sampled checks. They do not prove the absence of folds at every time or rule out all renderer-dependent shading artifacts.

## Desktop update timing

UpdateBenchmark.json records one sequential Studio client run, 100 updates per size after 10 warm-up updates. Timing includes field evaluation, local-coordinate conversion and native position/normal batch writes. It excludes tracing, GPU rendering and frame presentation.

| Size | Median CPU update | p95 | Peak |
| --- | --- | --- | --- |
| 160 × 160 | 6.88 ms | 8.42 ms | 9.36 ms |
| 160 × 320 | 13.02 ms | 15.68 ms | 16.74 ms |

The expanded median was about 1.89× the smaller update in this run. This is not a measured FPS ratio. No mobile test was run.

## Restoration

In the verified prototype, stop Play and disable FluidShorelineMotion08 in StarterPlayerScripts. Re-enable FluidShorelineMotion07 for the prior preview. FluidShorelineLab08 can remain unused. No place was saved or published.
