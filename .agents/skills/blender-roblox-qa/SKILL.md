---
name: blender-roblox-qa
description: Validate Roblox asset geometry, animated FBX round-trips, and compact neutral-light renders and turntables in Steam Blender 5.3.1.
---

# Blender QA for Roblox

- Invoke Steam Blender 5.3.1 directly with `--background --factory-startup --python-exit-code 1`. Bypass the Windows `py` launcher. Use `flush=True` for progress and QA output. Verify each expected artifact for this task exists and has size greater than zero.
- Call `bpy.context.view_layer.update()` before measuring. Compute stud dimensions from `evaluated_get(depsgraph).to_mesh()` vertices transformed by the evaluated object's world matrix. Clear the temporary mesh with `to_mesh_clear()`. Use evaluated vertices for bounds checks in place of cached `obj.bound_box`.
- Assert zero non-manifold edges, loose vertices, and degenerate faces. Require positive signed volume per closed shell. For skinned meshes, clean at `0.001`, limit to four influences, and verify normalized weights on every vertex.
- Re-import each FBX into a clean scene. In the Roblox axis basis, verify the nose is at `min_z < 0` and lies forward of the tail so a reversed mesh cannot pass by crossing the origin. Confirm the established Fishnett four-bone chain and rest orientation. Sample a known bent pose to catch detachments; if clips are part of the output, inspect their deformation and verify bone translation at keyframes. An unanimated mesh export does not establish swim animation compatibility.
- Render under flat neutral daylight to mirror white Roblox `SmoothPlastic` with `Color = (1, 1, 1)`. Keep emission off and specular subdued. Use 1536×768 sheets for close-ups or three-asset checks and 2048×1024 for ten-asset batches. Include a quad-accurate wireframe panel on a QA duplicate of the pre-triangulation mesh using the `Wireframe` modifier with `use_replace = False` and `use_even_offset = True`. Skip the Cycles triangulated wireframe shader.
- Inspect front three-quarter and side at asset and gameplay-preview sizes. Use dorsal and underside views for bills, rays or head shapes that need them. Check the mouth is closed without a flat cap or black slit that reads as a hole. Check clipping, lip proportions and fin-root attachment.
- On FBX readback, check topology, baked corner colors, normalized weights and four bones; for a smoother finish, check the blended normals actually arrived. For a focused revision compare against the prior export: same topology/weights for shading-only, same body away from the muzzle for mouth-only. Do not infer Studio color, scale, motion or phone performance from Blender alone.
- For optional 3–4 second 720p turntables, set `image_settings.media_type = 'VIDEO'`, `ffmpeg.format = 'MPEG4'`, and `ffmpeg.codec = 'H264'`.

Use [blender5-rna-check](../blender5-rna-check/SKILL.md) for API and enum verification.
