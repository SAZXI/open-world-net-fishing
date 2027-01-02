# Motion Lab 09 — shallow-water refraction experiment

## Scope

Lab 09 is running in the isolated FISHNETT WATER PROTOTYPE. Lab 08 is selectable on the same 160 × 320 surface. Lab 04 remains beside it, and the Lab 06–08 source and captures remain unchanged. Only one shoreline profile is evaluated at a time. No place was saved or published.

This is a bounded phase-field approximation, not a CFD or breaking-wave solver. The coast, 80-stud amplitude envelope, five offshore components, material and two-stud grid are unchanged.

## Phase model

For distance d = 80 − z, r is smoothstep of clamp((120 − d) / 100, 0, 1). Each component keeps its original angular frequency and tangential kx. K = k0(1 + c r) and kz = sqrt(K² − kx²). Spatial phase integrates kz from z = −40, where it meets the original phase. Offshore of that point the original phase is used exactly.

The compression c is 0.6 except for the 12-stud component, where it is 0.5. A 1.6 multiplier would give 7.5 studs, or 3.75 grid intervals. The cap gives 8 studs and four intervals. The horizontal orbital direction follows the local phase gradient. Its spatial derivative is included in the tangents, and velocity and acceleration use the same time phase.

The phase integral uses a precomputed prefix and bounded Simpson quadrature for fractional intervals. The renderer caches spatial phases and coefficients. [PhaseProfiles.csv](PhaseProfiles.csv) lists direction, wavelength and normal phase speed for every component at seven distances. Phase speed is omega / K in studs per second.

| Wave | Offshore wavelength | Compressed wavelength | Offshore speed | Compressed speed |
| --- | --- | --- | --- | --- |
| 1 | 42 | 26.25 | 14.63 | 9.14 |
| 2 | 26 | 16.25 | 11.51 | 7.19 |
| 3 | 16 | 10 | 9.03 | 5.64 |
| 4 | 64 | 40 | 18.05 | 11.28 |
| 5 | 12 | 8 | 7.82 | 5.21 |

## Runtime checks

StudioValidation.json passed 78,732 tile/time samples. The minimum sampled horizontal Jacobian was 0.59439. Shared-edge position and normal differences, including native world-space position difference, were zero in the sampled checks. Offshore position, velocity, acceleration and normal differences were zero. The final 20-stud envelope remains 0.05078125.

The first phase-derivative test failed because its denominator assumed exact 0.04-stud spacing after Vector2 rounding. Repeating with the actual coordinate separation reduced the maximum checked phase derivative error to 0.000000019 radians per stud. The field was unchanged. Spatial and time finite differences also passed. Fifty paused tracers matched the material query within 0.00000048 studs.

These sampled results do not prove the absence of folds at every time. No obvious shared-edge crack appeared in the wide-side preview. Visual approval remains with Felix.

## Matched previews

![Lab 09 overhead, tracers on](Overhead-09.jpg)

- [Side Lab 08](Side-Lab08.mp4) and [Side Lab 09](Side-Lab09.mp4)
- [Overhead Lab 08](Overhead-Lab08.mp4) and [Overhead Lab 09](Overhead-Lab09.mp4)
- [Overhead 08 at reset](Overhead-08.jpg) and [Overhead 09 at reset](Overhead-09.jpg)
- [Grazing 09](Grazing-09.jpg) and [Wide side 09](WideSide-09.jpg)

The clips use the same cameras and reset time. Overhead clips have tracers on. Capture manifests report 89–128 dropped captures across the clips, so they cannot establish smooth frame pacing. The preview itself remains running with Lab 09 selected and tracers off.

## Desktop update cost

UpdateBenchmark.json records one sequential Studio client run with 100 samples per profile after 10 warm-up updates. It measures field evaluation, tile coordinate conversion and native position/normal writes, with tracers excluded.

| Profile | Median | p95 | Peak |
| --- | --- | --- | --- |
| Lab 08 | 11.88 ms | 14.15 ms | 16.18 ms |
| Lab 09 | 17.01 ms | 20.26 ms | 27.15 ms |

This is CPU update time, not GPU time or an FPS measurement. The candidate cost about 1.43× the control median in this run. No optimization, mobile test, save/reopen or production test was performed.

## Restoration

In the verified prototype, stop Play, disable FluidShorelineMotion09 and re-enable FluidShorelineMotion08 in StarterPlayerScripts. The Lab 09 folder may remain unused. Do not save over the original prototype.
