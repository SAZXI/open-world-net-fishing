---
name: blender-to-roblox
description: >-
  Use this skill when creating, inspecting, optimizing, or exporting 3D models
  from Blender (blender MCP) for import into Roblox Studio (Roblox_Studio MCP).
---

# Blender-to-Roblox Asset Pipeline

Ensure 3D meshes built or edited in Blender import cleanly into Roblox Studio with consistent scale, pivots, and performance budgets.

## Steps

1. **Inspect the Blender scene**
   - Call `blender:get_scene_info` with `fields: ["placement", "contents", "health", "settings"]` to check object dimensions, transforms, and mesh health.
   - Call `blender:look` to inspect silhouettes and surface shading visually.
2. **Enforce Roblox mesh hygiene**
   - Apply Scale and Rotation transforms (`scale == (1, 1, 1)`) before export.
   - Use consistent Roblox stud-scale proportions (1 stud ≈ 0.28 m if using metric, or keep relative stud units consistent across props, fish, and boats).
   - Set clean object origins/pivots: waterline or bottom-center for boats and docks; center or nose for fish; grip/attachment point for nets.
   - Fix non-manifold edges, loose vertices, zero-area faces, and inverted normals.
   - Stay well below Roblox's 10,000-triangle `MeshPart` limit (aim for < 1,500 tris for fish/small props and < 5,000 tris for boats/hero assets).
3. **Export cleanly**
   - Export as `.fbx` or `.glb` with embedded or companion textures at <= 1024x1024 resolution.
4. **Verify after Studio import**
   - Inspect imported instances in Roblox Studio using `inspect_instance` and `screen_capture` via `Roblox_Studio` MCP to confirm scale, front-axis orientation, `Anchored` state, and `CollisionFidelity`.
