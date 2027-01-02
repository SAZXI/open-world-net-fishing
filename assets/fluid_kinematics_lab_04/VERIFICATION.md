# Motion Lab 04 — render-only optimization

## Result

The optimized five-wave renderer is running in the verified local water prototype. Original and Optimized controls switch paths without resetting time. The five-wave parameters, 160 × 160 domain, 2-stud grid, material, normals and trace controls are unchanged. No new spectrum was added.

The optimized median update was **5.52–5.61 ms** in the two measured rounds, below the 8 ms target. This is a local Studio measurement. Felix's visual approval remains open.

## Implementation

`RenderField.luau` precomputes spatial sine/cosine bases and displacement and derivative coefficients for each grid label. Each frame computes time sine/cosine once per wave and combines the bases. The render loop writes positions and normals into the existing arrays. It omits velocity, acceleration and sample tables for mesh vertices.

The authoritative Lab 01 and Lab 03 `Field.sample` functions remain unchanged. Tracers still use that original query path. The mesh, batch writes, frame update rate and reference grid remain the same.

## Equivalence

The Studio client compared all 6,561 grid labels at eight times for Three, Five, SingleThree and SingleFive. The times were 0, 0.02, 0.7, 3.1, 8.4, 21.9, 127.3 and 1000 seconds.

| Check | Measured | Limit |
| --- | ---: | ---: |
| Samples | 209,952 | All grid labels in four modes |
| Maximum position difference | 0 studs at Vector3 precision | 0.0001 studs |
| Maximum normal angular difference | 0.0000052° | 0.1° |
| Maximum tracer position difference | 0 studs | 0.0001 studs |
| Maximum reset difference | 0 studs | 0 studs |

The original and optimized matched-phase stills looked alike. Single, Three, Five, trace, pause, reset and play controls were exercised. This checks the sampled field and visual output. It does not prove every future engine or device behavior.

![Original at t=0](Original-T0.jpg)
![Optimized at t=0](Optimized-T0.jpg)

[Original motion](Original-Grazing.mp4) · [Optimized motion](Optimized-Grazing.mp4)

Both clips used the grazing view and reset phase. The original capture reported 126 dropped frames over 6.18 seconds. The optimized capture reported zero over 6.17 seconds. Capture drops limit visual motion comparison and are separate from the benchmark.

## Timing

Two rounds of 30 seconds per renderer after three seconds of warm-up. Order was Original then Optimized in round 1 and Optimized then Original in round 2. Five waves, tracing on, same grazing camera, unchanged viewport and graphics settings. Recording was off during timing.

The first original-only 8-second profile measured 398 frames. Median field evaluation was 11.50 ms of a 12.10 ms total, which identified the main cost before optimization.

All durations below are milliseconds. Each cell shows p50 / p95.

| Round | Renderer | Field | Position write | Normal write | Trace | Total update | Frame interval |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Original | 11.15 / 13.32 | 0.18 / 0.28 | 0.17 / 0.27 | 0.19 / 0.28 | 11.71 / 14.01 | 18.97 / 21.97 |
| 1 | Optimized | 4.89 / 6.16 | 0.19 / 0.31 | 0.18 / 0.29 | 0.21 / 0.31 | 5.52 / 6.88 | 16.68 / 18.00 |
| 2 | Original | 12.28 / 15.45 | 0.19 / 0.31 | 0.18 / 0.30 | 0.21 / 0.31 | 12.90 / 16.19 | 21.03 / 25.38 |
| 2 | Optimized | 4.98 / 6.31 | 0.19 / 0.30 | 0.18 / 0.29 | 0.21 / 0.32 | 5.61 / 7.03 | 16.69 / 18.12 |

The raw results, sample counts, peaks and heap readings are in [StudioMeasurements.json](StudioMeasurements.json). Original update peaks were 19.03 and 21.99 ms. Optimized peaks were 10.07 and 9.42 ms. The target applies to the median.

These are script elapsed durations and frame intervals, not GPU timings. Global Lua heap readings include other activity and retained caches. They cannot isolate garbage collection or engine mesh memory. No physical phone or GPU profile was run.

## Files and restoration

- `RenderField.luau` contains the render-only cache and evaluator.
- `Equivalence.luau` checks the actual Luau render path against the original field.
- `MotionLab.client.luau` contains the A/B controls and profiler.
- The temporary Studio instances are `ReplicatedStorage.FluidKinematicsLab04` and `StarterPlayer.StarterPlayerScripts.FluidKinematicsMotion04`.

Stop Play and remove only the Lab 04 instances, then re-enable `FluidKinematicsMotion03` to return to Lab 03. The prior lab source and recordings remain intact. No save, publish, upload, Argon or production change was issued.
