# Motion Lab 07 — calmer shoreward motion

## Result

Lab 07 runs in the isolated FISHNETT WATER PROTOTYPE Play session. The Lab 04 Five-Wave baseline remains beside it at the original origin. The shoreline surface is at X = 200. Lab 06 is selectable on the same shoreline mesh, so the two profiles never update as separate meshes. Its source and previous evidence are unchanged. The temporary Lab 06 LocalScript is disabled while 07 runs.

The shore is still at local z = +80. Lab 07 uses d = 80 − z, u = clamp(d / 80, 0, 1), and E = u³(4 − 3u). Its z derivative is −12u²(1 − u) / 80. Horizontal and vertical displacement use the same envelope. Analytic tangents include the displacement times the envelope gradient. The original wave field and offshore motion remain unchanged.

## Review

![Side view of Lab 07](Side-Lab07.jpg)

Matched normal-speed clips start from a paused, reset time of zero before playback. Camera, tracing, geometry and the underlying wave field are the same within each pair.

- [Side Lab 06](Side-Lab06.mp4) and [Side Lab 07](Side-Lab07.mp4)
- [Grazing Lab 06](Grazing-Lab06.mp4) and [Grazing Lab 07](Grazing-Lab07.mp4)

The side clip shows a broader calm region near the coast. The effect is intentionally subtle at the grazing angle. Capture manifests report 1 and 0 dropped frames for the side pair, and 6 and 0 for the grazing pair. Clips include audio from the capture tool. Felix's visual approval remains pending.

![Sampled height profile](HeightProfile.svg)

The profile plots RMS vertical height in studs, sampled at five X labels and 120 times over 20 seconds. It is calculated from the common field and each profile's envelope. The underlying values are in StudioValidation.json.

| Distance offshore | Lab 06 displacement | Lab 07 displacement |
| --- | --- | --- |
| 0 studs | 0% | 0% |
| 20 studs | 37.62% | 5.08% |
| 40 studs | 92.59% | 31.25% |
| 60 studs | 100% | 73.83% |
| 80 studs | 100% | 100% |

## Runtime checks

StudioValidation.json passed across 39,366 grid/time samples. The minimum sampled horizontal Jacobian was 0.64857. The maximum offshore position difference was 0.000000060 studs, with zero measured normal, velocity and acceleration differences. The maximum render/reference position difference was 0.00000853 studs. All five phase directions retain positive shoreward projection, with the smallest at 0.09950. Individual parcels still orbit locally.

The envelope is continuous with zero gradient at both ends. The mesh has shared vertices and no internal tile seam. Positive sampled Jacobians do not prove the absence of folds at every time. No physical breaking or surf solver is included.

UpdateBenchmark.json measures 100 updates per profile after 10 warm-up updates, on the same Studio client with tracing excluded. The measured CPU time includes field evaluation and both mesh batch writes. Lab 06 median was 6.29 ms and p95 9.46 ms. Lab 07 median was 6.18 ms and p95 8.41 ms. This single sequential run does not establish a performance improvement or GPU/frame cost.

The Lab 06/07 selector, trace and time controls, and side/grazing camera switches were exercised. The preview was left on Lab 07 Side. No mobile, save/reopen or production test was run. No place was saved or published.

## Restoration

In the verified prototype, stop Play and disable FluidShorelineMotion07 in StarterPlayerScripts. Re-enable FluidShorelineMotion06 to return to the prior preview. The new FluidShorelineLab07 folder can remain unused. Do not save over the original prototype.
