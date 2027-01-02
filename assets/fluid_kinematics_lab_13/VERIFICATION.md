# Motion Lab 13

## Result

Lab 13 is playing in the isolated FISHNETT WATER PROTOTYPE. Lab 12, 11, 10 and the Lab 04 five-wave comparison remain selectable. The new candidate uses a connected cross-shore pulse and swash sheet. The overhead waterline moves broadly without the Lab 11-style repeated scallops.

The side recording shows a low traveling ridge and a moving waterline. The transition from ridge to wash is still subtle from the fixed player-height view. Felix's visual review remains open.

## Motion

- The original optimized five-wave field is unchanged through z=32, including offshore z≤0. A C1 blend over z=32..44 connects it to the stylized strip.
- One compact, asymmetric 9-stud-wide pulse travels toward +Z. Its amplitude grows and decays over each cycle. A quintic falloff gives zero slope and curvature at its boundary.
- Crest arrival at z=64 starts the connected swash. The final 12-stud mesh strip meets the 1:8 beach at z=80 plus the run-up displacement. The edge advances over 35% of the cycle and retreats over 65%.
- Broad deterministic alongshore variation uses 89–147 stud scales. Slow time modulation gave sampled cycles of 3.88–5.20 seconds. There is no phase-warp solver, detached slab, added offshore wave, foam or texture.

## Checks

`StudioValidation.json` records native Studio Play results across 19,926 sampled points. Minimum horizontal Jacobian was 0.6772 and minimum triangle XZ determinant 2.7336. Offshore equality, interface position/normal and native tile seam errors were zero at the tested locations. Maximum waterline-to-ramp residual was 0.00000048 studs; sampled clearance was at least −0.00000048 studs, within floating-point precision. Render/analytic position error was below 0.000009 studs. Finite-difference derivative checks passed. Across cycle boundaries, a 0.002-second interval moved sampled parcels by at most 0.0127 studs.

The 25 paused tracer positions matched the analytic field within 0.00000048 studs. These are sampled checks, not a proof over every possible position and time.

`UpdateBenchmark.json` records 100 desktop client updates per profile after warmup. Lab 12 median 24.77 ms / p95 30.10 ms; Lab 13 median 17.98 ms / p95 20.26 ms. The same mesh resolution was used. This is sequential CPU field and mesh-write time, not GPU time or FPS. One short run does not establish a general performance gain.

## Recordings

Each pair uses the same camera and reset time, with tracers off. Each recording is approximately 20.7 seconds. The side candidate reached 19.8 seconds of simulation time in the inspected footage, covering more than three sampled cycles.

- [Side 12](BeachSide-Lab12.mp4) / [Side 13](BeachSide-Lab13.mp4)
- [Overhead 12](BeachTop-Lab12.mp4) / [Overhead 13](BeachTop-Lab13.mp4)
- [Player-height 12](PlayerView-Lab12.mp4) / [Player-height 13](PlayerView-Lab13.mp4)

The player-height view is a fixed camera in the lab, not a live character controller. The manifests report 189–297 capture drops across these recordings. Encoded frame counts correspond to roughly 18–22 frames per second. This is capture throughput, not measured game FPS. Frame timestamps are included.

## Scope and review

Use Lab 12 / Lab 13, Reset time, Pause/play, Trace on/off and the camera buttons to compare. Source and the controller generator are in this folder. The lab scripts are temporary Studio edits and were not saved to the place file. No publish, production sync, mobile test or save/reopen check was performed. The studio-playtest and roblox-perf-profiling guides informed the checks.
