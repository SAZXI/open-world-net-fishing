# Motion Lab 12 — shoreward turning and crest cue

## Result

The isolated Studio prototype is playing Lab 12. Lab 10 and 11 remain selectable, and the Lab 04 five-wave surface remains available. No place was saved or published.

The candidate substantially reduces the repeated waterline scallops in the sampled test. The side view shows a sharper crest and attenuation toward the beach, but the spill-like collapse remains subtle. Visual approval is pending. The model does not simulate breaking fluid.

## Changes

- `IncidentPhase` turns the dominant phase over local z=0..52. The alongshore gradient falls to 20% of offshore, with a continuous derivative. A shoreward phase correction anchored at x=+80 keeps the phase gradient positive across the patch. The other four waves retain their original phase.
- The existing bounded second harmonic increases from 10% to 18% of dominant amplitude inside its smooth surf-zone window. The conservative height/depth cap remains 0.65.
- Swash arrival uses that same turned incident phase, with small deterministic 89/117-stud phase variations and 113/147-stud amplitude variation. The existing 1:8 ramp, continuous 12-stud edge strip and faster advance/slower retreat remain.
- Offshore z≤0, Lab 04, Lab 10 and Lab 11 remain unchanged. No additional wave components, textures, foam or production systems were added.

## Studio evidence

`StudioValidation.json` records the native Play validation in FISHNETT WATER PROTOTYPE (ID `780c3c6b-e9e5-4151-8ee1-be1d768d35bf`). Across 19,926 sampled strip points, minimum horizontal Jacobian was 0.56792 and minimum triangle XZ determinant was 2.33224. Tested offshore, interface and tile-seam position errors were zero. Maximum beach-height residual was 0.00000048 studs. Render/analytic position error was below 0.000008 studs. Derivative checks passed. All sampled dominant phase gradients pointed shoreward in z. The 25 paused tracer positions matched the analytic field within 0.00000048 studs.

The RMS second spatial difference of waterline displacement, sampled every 2 studs across x=-78..78 at six times, fell from 0.241995 in Lab 11 to 0.010435 in Lab 12. This measures regular lateral curvature, not physical wave energy or proof of visual realism.

`UpdateBenchmark.json` records a sequential desktop client CPU comparison, 100 samples per profile after 10 warmups. Lab 11 median 17.10 ms / p95 19.18 ms. Lab 12 median 19.47 ms / p95 24.13 ms. These are field and mesh-write update times, not GPU cost or FPS. This was one short run.

## Matched recordings

- [Side Lab 11](BeachSide-Lab11.mp4) / [Side Lab 12](BeachSide-Lab12.mp4)
- [Top Lab 11](BeachTop-Lab11.mp4) / [Top Lab 12](BeachTop-Lab12.mp4)
- Additional `TracesOn-*` recordings show the material parcels. Matching manifests and frame timestamps are included.

Each clean recording spans approximately 11.7 seconds, using the same camera and reset time. Capture reported 97–134 dropped frames across these clips, so they do not prove frame-perfect motion. The overhead view shows a broader waterline than Lab 11. The side view shows moving crest shape, although a distinct spilling collapse is difficult to establish without foam or a fluid solver.

## Review and limits

Use Lab 11 / Lab 12, Beach side / Beach top, Reset time, Pause/play and Trace on/off in the prototype. The source is isolated in this folder. The turned field is a stylized phase warp, not a depth-resolving hydrodynamic solver. No mobile, save/reopen, production sync or publish checks were run. Studio changes are temporary and remain unsaved. The studio-playtest and roblox-perf-profiling project guides informed the checks.
