# Fishnett Ocean Mesh Gate Verification

## Result

**Runtime regeneration passed in the reopened local lab.** Felix's save/reopen and Mir's log identify the local file. The dedicated Studio connection independently confirmed its filename and runtime marker. The custom patch still has a visible material boundary and less convincing fine highlights than native water. Production rollout and device acceptance remain unapproved.

## Scope and evidence

The dedicated Studio connection reported one `Place1` in Edit, not persisted to cloud, with PlaceId and GameId both 0. Its initial Workspace contained only Camera, Baseplate, Terrain and SpawnLocation, with no terrain cells or starter scripts. The lab was built there. The default baseplate and spawn were removed from this empty lab. No production scripts, Argon settings, game data, uploads or publishing were touched. Play was started and stopped only in this lab. It is left in Edit.

The isolated source is in [assets/ocean_mesh_gate](../../../assets/ocean_mesh_gate/). The Studio lab holds the corresponding source in `ReplicatedStorage.OceanWaveField`, `ServerStorage.OceanGateScene`, `ServerScriptService.OceanGateBootstrap` and `StarterPlayer.StarterPlayerScripts.OceanGateRendererV5`. The authored scene is in `Workspace.OceanMeshGate`. The renderer generates the editable mesh and original color, normal and roughness images on the client at runtime. No temporary mesh or image is relied on as a serialized asset.

The patch is 96 × 96 studs with 2-stud spacing, 2,401 vertices and 4,608 triangles. The four-wave height-only field uses wavelengths 120, 72, 38 and 20, with a smooth edge fade and analytic normals. It is not a Gerstner horizontal-displacement or buoyancy implementation. Native Terrain remains outside the patch. The native comparison uses an identical translated pier and camera, 160 studs east, under the same lighting. Native water cannot be sampled as the exact analytic surface. The camera and wave phase can be frozen with the lab controls.

## Studio checks

| Check | Evidence |
|---|---|
| Runtime creation | Passed in Play. The client reported custom mesh plus source PBR, a SurfaceAppearance, 2,401 vertices and a runtime EditableImage-backed texture. |
| Motion | Passed. The same vertex moved from Y −0.065 to Y 1.411 in successive client reads. Freeze reported true. |
| Fallback and retry | Passed for an injected failure. The runtime surface count was zero in native mode, then one after retry. This does not prove a real device allocation failure. |
| Visual A/B | Captured from matched relative pier cameras. The custom patch has a visible boundary and smoother highlights than native water. Further shading work is needed before visual approval. |
| Console | Final run had no unexpected renderer errors. The console included the intentional injected fallback warning and an earlier diagnostic call to a nonexistent mesh method. Earlier source revisions had syntax errors that were corrected before the final successful run. |
| Local file | The offline XML file was parsed and all four embedded scripts matched their disk sources exactly. This is a file-content check only. |
| Studio save/reopen | Felix manually saved `C:/Users/Felix/Documents/FISHNETT WATER PROTOTYPE.rbxl` at 19:21:44 PHT, then reopened it. Mir reported the exact path in the 19:22–19:23 log. The dedicated connection showed `FISHNETT WATER PROTOTYPE.rbxl` in Play, with `OceanMeshGate` and `OceanGateReady` present, PlaceId and GameId 0, and no cloud persistence. The full path is from Mir's log evidence, not exposed by the connection. |
| Reopened runtime | Passed. Client reported one surface, 2,401 vertices, EditableMesh content and EditableImage-backed color, normal and roughness maps on a SurfaceAppearance. Vertex 4294968496 moved from Y 0.539 to −0.479. Retry produced one surface and injected failure restored zero. The original frozen native/fallback state was restored without stopping Play. |
| Device performance | Not run. No physical-device measurements or GPU profile were collected. |

## Matched preview

The reopened lab captures below use the same relative pier camera. Native and custom water phases differ.

![Reopened native Terrain](../../../assets/ocean_mesh_gate/reopened-native.jpg)

![Reopened custom PBR mesh](../../../assets/ocean_mesh_gate/reopened-custom.jpg)

The earlier pre-save comparison follows.

![Native Terrain water from the pier](../../../assets/ocean_mesh_gate/native.jpg)

![Custom runtime mesh from the matched pier view](../../../assets/ocean_mesh_gate/custom.jpg)

The images are actual Studio Client captures. The translated views match the pier geometry and camera offset, not the native water phase. The custom patch boundary is visible.

## Local persistence check

[Place1-OceanMeshGate.rbxlx](../../../assets/ocean_mesh_gate/Place1-OceanMeshGate.rbxlx) is a separately generated, unpublished local candidate. It contains the generator sources and builds the scene on server startup. It is separate from Felix's saved `FISHNETT WATER PROTOTYPE.rbxl`. Its XML and embedded source were checked locally, but Studio has not opened the generated XML file.

For an independent repeat of the local persistence check

1. Open the saved lab in a separate Studio session. Do not close or save the main Fishnett place.
2. Confirm the local file path and Edit mode. Save only that local lab file, close it, then reopen the same file. Check the four source instances and their contents.
3. Start Play. Confirm the scene appears, the controls report custom mesh plus source PBR, and the runtime surface has 2,401 vertices. Toggle native/custom and freeze at the same view.
4. Capture both views after reopening, compare the edge and highlights, then test fallback and retry. Record any permission or allocation error. Stop only this lab's Play session.

The file can be rebuilt with `node assets/ocean_mesh_gate/build.cjs` from the workspace root. That command overwrites only the generated lab file. It does not invoke Studio or sync.

## Limits

No full foam, atmosphere, boat physics, production integration, mobile validation or performance acceptance was attempted. The prototype uses individual mesh setters at 15 Hz and a static generated fine-detail map. The installed Studio supported editable image and PBR creation in this run. Other devices or experiences may reject allocation or permissions. The separate native comparison is a visual fallback, not an identical wave model.

Skills used were `fishnett-environment-atmosphere`, `studio-playtest`, and the Studio documentation lookup and debugging guides. The next gate is visual review of the seam and highlights, followed by measured device testing if approved.

The subsequent [continuous surface review](Fishnett%20Ocean%20Continuous%20Surface%20Review.md) records the isolated V7 candidate, captures and verification limits.
