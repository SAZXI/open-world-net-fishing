# Motion Lab 11 verification

## Result

Numerical and native runtime checks passed. Visual approval is pending. The overhead candidate shows regularly repeating scallops traveling along the waterline. The dominant oblique phase drives the edge, so this can read as a traveling pattern rather than irregular swash. Lab 10 is selected and playing in the isolated prototype; Lab 11 remains available through the Lab 11 button. No further variant was attempted.

## Evidence

- Studio Play on `FISHNETT WATER PROTOTYPE.rbxl`, ID `780c3c6b-e9e5-4151-8ee1-be1d768d35bf`. Lab 04 remains separately selectable. Lab 10 source and captures were preserved.
- `StudioValidation.json` records 19,926 sampled strip points, minimum horizontal Jacobian 0.64235 and minimum sampled triangle XZ determinant 2.56988. Interface position and normal differences and offshore position difference were zero at the tested interface. Native tile seam error was zero. The waterline beach-height residual was below 0.000001 studs.
- The sampled conservative height/depth bound reached 0.65. Render versus analytic position differed by at most 0.0000086 studs. Finite-difference derivative checks passed. The 25 visible tracer positions matched the analytic swash field at the paused test time with zero measured error.
- Lab 11 uses the Lab 08 five-wave field and Lab 10 edge geometry. It adds a C1 gain profile, a bounded crest harmonic and edge timing tied to the incoming dominant phase. The virtual depth is a test profile, and no phase compression is applied. See `MECHANICS.md` for physical distinctions and the reference retrieval limitation.
- `UpdateBenchmark.json` records 100 updates per profile after 10 warmups. Lab 10 median 15.74 ms, p95 23.82 ms; Lab 11 median 17.64 ms, p95 20.13 ms. This is sequential desktop client CPU field and batch-write time, not GPU time or FPS. It is a short, single run with tracers off.
- Matched reset-camera captures are [Beach 10](SurfZone-Beach-Lab10.mp4) / [11](SurfZone-Beach-Lab11.mp4), [side 10](SurfZone-BeachSide-Lab10.mp4) / [11](SurfZone-BeachSide-Lab11.mp4), and [overhead 10](SurfZone-BeachTop-Lab10.mp4) / [11](SurfZone-BeachTop-Lab11.mp4). Captures have observed drops (103–187 per clip), so they cannot establish frame-perfect smoothness. Earlier close views remain as separate `Beach*` clips.

## Limits and review

The side view shows the shoreline and attenuated surface, but the crest-build and spill cue is subtle. The overhead pattern is the main visual concern. Review normal-speed playback in Studio before accepting Lab 11. This is stylized surface motion, with no breaking-fluid solver, currents, foam or buoyancy. No real-device or mobile checks, save/reopen, publish or production sync were performed.

Use the existing shoreline controls to select Lab 10 or Lab 11, reset time, pause/play, toggle tracers and choose Beach side or Beach top. The source modules and generated controller are in this folder. The prototype changes are temporary Studio state; no place was saved. Only the isolated prototype was targeted.
