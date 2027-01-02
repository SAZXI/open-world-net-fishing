# Motion Lab 03 — five-component spectrum

## Scope and result

The local prototype is running the five-wave candidate, with Three and Five available for comparison. Lab 02 remains unchanged on disk and its temporary Studio renderer is disabled. The candidate uses the same 160 × 160 stud material domain, 2-stud grid, material, level, parcel labels and camera controls.

The original three components retain their directions, phases and wavelengths. Both their vertical and horizontal amplitudes are multiplied by

    sqrt((1.35^2 + 0.68^2 + 0.30^2 - 0.82^2 - 0.14^2) /
         (1.35^2 + 0.68^2 + 0.30^2)) = 0.84179529

The added components are 64 studs with a=0.82, b=0.60, direction (1,0.10), phase 2.2, and 12 studs with a=0.14, b=0.09, direction (0.55,1), phase 4.3. Directions are normalized. Dispersion, effective gravity 32 studs/s² and depth 80 studs remain unchanged. The same material-label map supplies position, velocity, acceleration and spatial derivatives.

## Runtime numerical evidence

The Studio client passed the validation. Sampling used material labels from −80 to 80 on both axes at 8-stud spacing, and 240 times at 0.25-second intervals from 0 through 59.75 seconds. RMS is measured about zero vertical displacement. Each spectrum has 105,840 samples.

| Metric | Three | Five |
| --- | ---: | ---: |
| Vertical RMS, studs | 1.089770 | 1.089793 |
| Highest crest, studs | 2.328523 | 2.890240 |
| Lowest trough, studs | −2.328842 | −2.881763 |
| Sampled crest-to-trough range, studs | 4.657364 | 5.772003 |
| Mean local 5-second RMS coefficient of variation | 0.1962 | 0.3036 |
| Minimum sampled horizontal Jacobian | 0.68470 | 0.64196 |
| Sum of absolute b·k | 0.34414 | 0.39572 |
| Max velocity finite-difference error | 0.00281 | 0.00329 |
| Max acceleration finite-difference error | 0.00791 | 0.00975 |
| Temporal step bound excess | 0 | 0 |

RMS difference was **0.00220%**, below the 10% acceptance limit. Equal RMS does not imply equal peak height. The five-wave sample had a larger peak-to-trough range and greater variation of local 5-second RMS. The latter is a group-variation indicator, not a judgment of naturalness.

Geometry checks used the same spatial grid at 31 times, 0 through 60 seconds in 2-second steps, for 13,671 samples per spectrum. Both fields also passed the original 2,890 derivative checks. The finite differences use a 0.02-second step. Both horizontal steepness bounds remain below 1. The temporal checks validate the analytic model, not display frame pacing.

## Matched review

![Three waves at t=0](Three-T0.jpg)
![Five waves at t=0](Five-T0.jpg)

[Three-wave recording](Three-Grazing-14s.mp4) · [Five-wave recording](Five-Grazing-14s.mp4) · [Five-wave repeat](Five-Grazing-14s-repeat.mp4)

The fixed grazing camera and reset phase match. Each primary recording includes trace on and off. The capture manifests report 14.251 s and 14.310 s. The three-wave capture reported 15 dropped capture frames and the five-wave capture 351. A repeat was 14.280 s with 350 drops. This limits motion smoothness assessment from the recordings. Felix's visual review remains open. Side, overhead, single-wave, reset, pause/play and trace controls were exercised in Play.

## Same-quality update cost

The same 160-stud domain, viewport and graphics settings were used for both 120-update samples, with traces on.

| Spectrum | Script update p50 / p95 / peak | Frame interval p50 / p95 / peak |
| --- | --- | --- |
| Three | 7.93 / 9.04 / 11.97 ms | 16.53 / 18.17 / 19.54 ms |
| Five | 11.68 / 13.28 / 17.04 ms | 18.89 / 21.27 / 23.73 ms |

The five-wave median script update was about 47% higher in this short sample. Frame intervals include scheduling and rendering. No isolated GPU or phone measurement was made.

## Files and restoration

- `ParcelFieldFive.luau` defines the candidate field.
- `Validation.luau` checks RMS, range, local variation, Jacobians and derivatives.
- `MotionLab.client.luau` presents the A/B comparison.
- Temporary Studio instances are `ReplicatedStorage.FluidKinematicsLab03` and `StarterPlayer.StarterPlayerScripts.FluidKinematicsMotion03`. The three-wave control requires the unchanged Lab 01 parcel field.

Stop Play, remove only the Lab 03 temporary instances and re-enable `FluidKinematicsMotion02` to restore Lab 02. No save, publish, upload, Argon or production change was issued. The original visual reference was not re-viewed in this pass. These parameters are a research-derived candidate and remain subject to visual review.
