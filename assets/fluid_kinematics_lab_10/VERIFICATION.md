# Motion Lab 10 — stylized swash

Lab 10 retains the Lab 08 offshore field and replaces the final 12 studs with a connected deforming strip. The fixed interface is at local z = 68. Its moving edge meets the 1:8 test ramp at z = 80 + δ and y = δ/8 relative to mean water level. The old coast block is hidden only in Lab 10. The ramp uses a plain sand-colored material without a texture asset.

The edge uses a 3.6-second cycle with a 35% advance and 65% retreat, smoothstep timing, a continuous alongshore offset up to ±0.35 seconds, and restrained slow amplitude modulation. The spatial blend has zero derivative at its endpoints. This is a stylized surface, not a breaking-fluid simulation.

## Matched recordings

- [Beach oblique 10](Beach-Lab10.mp4) and [Beach oblique 09](Beach-Lab09.mp4)
- [Beach side 10](BeachSide-Lab10.mp4)
- [Beach overhead 10](BeachTop-Lab10.mp4) and [Beach overhead 09](BeachTop-Lab09.mp4)

Clips start from a paused reset and run for roughly 12.5 seconds. Capture health and frame counts are in the adjacent manifests. The manifests report 196–240 dropped captures, so the clips cannot establish perfect frame pacing. The side recording shows the waterline moving along the ramp. Visual approval remains with Felix.

## Checks

StudioValidation.json passed 9,072 sampled strip points. The minimum sampled horizontal Jacobian was 0.72882, and the minimum sampled triangle area determinant was 2.8906. The interface position and normal matched the original field. The maximum native waterline/ramp residual was 0.00000048 studs. Sampled δ ranged from −2.00 to +4.88 studs, within the requested −2 to +5 bounds. Advance and retreat signs passed away from the turning points.

UpdateBenchmark.json records 100 CPU update samples per profile after 10 warm-up updates. Median Lab 08 was 11.80 ms and Lab 10 was 14.47 ms. These include mesh writes and exclude GPU frame presentation.

The tests sample the surface and times. They do not prove validity for all possible times or establish physical surf realism. No mobile, save/reopen or production test was run. No place was saved or published.

Lab 08 and Lab 09 remain selectable in the prototype. To restore the prior Lab 09 controller, stop Play, disable FluidShorelineMotion10 and re-enable FluidShorelineMotion09 in the verified prototype.
