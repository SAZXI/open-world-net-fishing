# V8 highlight lab

This separate offline candidate has not been run in Studio. It preserves the V7 continuous geometry and adds an irregular, scrolling normal map with a slowly warped UV field. The V7 comparison uses the same cameras, light, wave clock and geometry. Native Terrain remains the fallback. No foam, boat or atmosphere system is included.

## Open and review

1. Open `Fishnett-Water-Highlights-V8.rbxlx` in a separate Studio session. Keep `FISHNETT WATER PROTOTYPE.rbxl` and the V7 file intact.
2. Start Play. Use **V7 baseline** and **V8 highlights** at **Pier**, **Overhead** and **Grazing**. Let each run at normal speed. Compare broken glints, rolling highlights, repeated texture, horizon and the former seam.
3. Use **Freeze** for matched stills and **Play** to resume. Use **Native** for Terrain, **Fallback** for an injected failure, then **V8 highlights** to retry.
4. The client GUI attributes `UpdateSamples`, `MeanUpdateMs`, `PeakUpdateMs` and `UpdateMs` report script update timings since the last mode switch. These exclude GPU and full-frame cost. Use a separate MicroProfiler capture and physical-device tests for performance acceptance.
5. Save As a new local `.rbxl` name. Close and reopen only that candidate, start Play again, and repeat the comparison and fallback test. Never overwrite the original prototype or V7.

## Build

From the workspace root, run `node assets/ocean_mesh_gate_v8/build.cjs`. It writes only the V8 XML candidate in this folder. The builder reads the original lab scene and wave field without modifying them. The scene is generated at server startup. The local XML parse does not prove Studio compatibility.
