# Fishnett Ocean Continuous Surface Review

## Result

The V7 continuous surface ran in the isolated saved lab. The nearby rectangular join was absent in the three captured candidate views. **Visual approval is pending.** The water still looks smooth and satin-like, particularly at grazing angles. The overhead sun highlight is broad and bright. V8's irregular moving normal texture exists on disk only and was not tested in Studio.

## Diagnosis

The original scene cut a 96 × 96 stud hole in native Terrain and placed a custom patch there. Its height and normal fade brought geometry back to the water datum, but could not match Terrain's material, moving reflections or transparency. The rectangular join remained visible even with no native water under the patch. The depth and appearance mismatch at that join is a stronger explanation than a displaced tile edge. No controlled depth-only test was performed.

V7 uses one continuous mesh in a separate lab area. Its grid becomes coarser with distance and fades at the far edge, 1,024 studs from the origin. Native Terrain is retained for fallback and comparison at the original lab location. The candidate has 9,025 vertices and 17,672 triangles. It has no nearby native/custom join. A finite far edge still exists, and high-altitude views beyond the tested cameras may reveal it. The separate comparison area uses a persistent model for the pier so streaming does not remove it.

V7's animated analytic normals include noise-warped fine waves. Its PBR normal image is deliberately weak and periodic. The highlight still lacks the native water's fine broken glints. V8 replaces the periodic normal image with a generated tileable noise field and scrolls its UVs. This is an unverified experiment.

## Evidence

| Check | Result |
|---|---|
| Target | Dedicated Studio reported `FISHNETT WATER PROTOTYPE.rbxl` in Edit, PlaceId and GameId 0, with the expected lab marker and V5 script. The saved file was never saved over. |
| Runtime | V7 ran in Play with 9,025 vertices, a SurfaceAppearance and 42 replicated candidate scene parts. Candidate screenshots were captured at normal speed from pier, overhead and grazing views. |
| Original and native | The V7 original recreation was captured at the pier and native at overhead. Earlier [saved-lab native](../../../assets/ocean_mesh_gate/reopened-native.jpg) and [original custom](../../../assets/ocean_mesh_gate/reopened-custom.jpg) captures show the matched pier view. The V7 recreation is not the exact saved V5 renderer. A complete three-way, three-angle matched set was not obtained. |
| Motion | The V7 update indicator changed during Play and captures show different wave shapes. No video or repeated vertex measurement was collected in this pass. |
| Performance | The on-screen CPU update timer showed roughly 8–16 ms per sampled update at a requested 10 Hz. This includes field evaluation and mesh writes, not GPU time or total frame time. No sustained profile or physical-device test was run. |
| Fallback | Native mode was observed. The V7 injected-failure path was not verified in this pass. |
| Studio connection | The dedicated transport closed while stopping our lab Play session. The stop could not be confirmed, and subsequent reconnect attempts failed. No desktop controls were used. Current Studio mode is unknown. |
| Persistence | No Studio save or reopen was performed for V7. The original saved `FISHNETT WATER PROTOTYPE.rbxl` remains untouched. V7's edits were made in the open lab's memory only. |

## Candidate captures

![Continuous V7 pier](../../../assets/ocean_mesh_gate_v2/continuous-v7-pier.jpg)

![Continuous V7 overhead](../../../assets/ocean_mesh_gate_v2/continuous-v7-overhead.jpg)

![Continuous V7 grazing](../../../assets/ocean_mesh_gate_v2/continuous-v7-grazing.jpg)

![Native overhead](../../../assets/ocean_mesh_gate_v2/native-overhead.jpg)

## Files and safe local save

The [V7 candidate file](../../../assets/ocean_mesh_gate_v2/Fishnett-Water-Continuous-V7.rbxlx) is a separately generated, unpublished local file. Its XML parsed successfully and contains the V7 source. Studio has not opened or saved this file. Unlike the in-memory lab, it constructs the scene at server startup. The [candidate sources](../../../assets/ocean_mesh_gate_v2/) include the V7 renderer, field, scene and builder. The builder uses the unchanged original lab scene and wave field sources.

If the in-memory lab is still open, first verify its exact name and marker. Stop Play only if it is that lab. Use Studio's Save As to a new local filename such as `FISHNETT WATER CONTINUOUS V7.rbxl`. Never save over the original. Alternatively, open the separate V7 XML file in a separate Studio session. Save that candidate under a new local name, close and reopen only that candidate, then verify the generator and three camera views. Check native fallback and retry, and capture matched views at normal speed. Do not treat the XML parse as a Studio reopen test.

The V8 experimental renderer is `ContinuousRenderer.client.luau`. It has not been installed or run. No changes were made to the original lab source, production gameplay, Argon, publishing or uploads. The original V5 renderer was disabled only in the open lab's unsaved in-memory candidate.

## V8 offline package

The dedicated Studio connection still returned `Transport closed` for `list_roblox_studios`. No current Studio identity or mode could be confirmed, so no Studio writes or play commands were issued in this pass.

[V8 local candidate](../../../assets/ocean_mesh_gate_v8/Fishnett-Water-Highlights-V8.rbxlx) and [review instructions](../../../assets/ocean_mesh_gate_v8/README.md) are separate from V7 and the saved original. The V8 package adds a noise-generated normal texture, moving and gently warped UVs, a V7/V8 toggle, and update-time counters. The broad wave field, continuous geometry, camera locations and native fallback are retained.

The XML parsed successfully and the embedded renderer matched the source exactly. Studio runtime, V7/V8 visual comparison, motion, actual update cost, fallback, save/reopen and device performance remain unverified for V8. The timing counters are instrumentation only until a runtime test is completed. Follow the package instructions to review all three cameras at normal speed and then save and reopen only a separately named candidate.

After Felix reported manually reopening the lab, one dedicated `list_roblox_studios` retry again returned `Transport closed`. The open filename and mode could not be confirmed. No further retries or Studio actions were made. For a manual check, open the V8 XML candidate in a separate Studio session and follow its [review instructions](../../../assets/ocean_mesh_gate_v8/README.md).

The later live [direction alignment review](Fishnett%20Ocean%20Direction%20Alignment%20Review.md) supersedes the V8 visual status. Felix rejected V8, and the directional experiments did not establish an improvement over V7.
