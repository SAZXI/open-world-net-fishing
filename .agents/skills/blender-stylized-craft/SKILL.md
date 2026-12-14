---
name: blender-stylized-craft
description: Model and revise stylized Roblox fish and modular props in Blender 5.3.1 using editable part functions, intentional silhouettes, and production-safe colors.
---

# Stylized Blender Craft

- Structure each `bpy`/`bmesh` generator around named part functions. For fish, use `build_torso()`, `build_head_and_mouth()`, `build_operculum()`, `build_eyes()`, `build_fins()`, and `build_species_landmarks()`. Expose dimensions and angles as named parameters so feedback can change one part in isolation.
- Target 650–860 triangles for hero fish with a hard cap below 900. Loft at least 14 cross-section rings along the torso. Shape sections to the species archetype, with a crisp dorsal ridge and a pinched caudal peduncle that flares into the tail base. Place at least three evenly spaced transverse loops straddling each spine joint seam.
- Use moderated 2.5–3-head proportions with restrained torso volume and eye size. Sculpt a recessed mouth with a lip bevel and a subtle curved operculum collar. Build eyes from a socket rim, dark dome, iris rim, and off-white catchlight. Lock every eye vertex to `Spine_Head` at 1.0.
- Build closed, solid-thickness fins with tapered beveled edges and camber. Give paired pectorals natural outward splay and sweep in three dimensions. Require zero single-sided fin planes.
- Use roughly 8 radial segments for small distant props, 12–16 for Showcase fish cross-sections and dock posts, and 24 for hero landmarks and arches. Budget the full mesh against its triangle cap. Layer chamfered sub-parts with explicit local bevel widths using `bevel_weight_edge` and mark hard edges with `sharp_edge`. Use Voronoi rock stacks with planar decimation. In Geometry Nodes groups, expose `Miter Scale` and `Preserve Normals` where those controls are needed. Set exposed modifier inputs by socket identifier via `getattr(mod.properties.inputs, identifier).value`.
- For Roblox `SmoothPlastic`, write `Col` as `BYTE_COLOR` on the `CORNER` domain through `.color_srgb`. Snap flat-swatch UVs to each tile’s center pixel in the 512×256 atlas and leave generous padding against mip bleeding. Make forms and colors readable without Blender gloss or emission.

Use [blender5-rna-check](../blender5-rna-check/SKILL.md) for API and enum verification. Use [blender-roblox-qa](../blender-roblox-qa/SKILL.md) to validate the result.
