# Build reference

## Design and ownership

The [Fishnett Map Design Brief](https://chatgpt.com/space/page_87afe33ce9248191a17a4431d90b69d2) provides style direction. Keep Bluewide open, Driftshore low and rocky, and Sunken Reach's spire and landing readable. Deep Rift's broken-ring imagery is a visual cue only. Preserve the current layout and channel. Use light and shape to guide attention toward the dock, shop or beacon. Reserve golden foliage for the Sunny landmark. Compare at avatar, boat, overhead and underwater heights in day and night.

Use the [terrain reference](terrain.md) for the wider shore-to-inland study. The old 15 × 40 strip was a seam experiment. Wider bounds remain subject to survey and approval.

Read the relevant project notes before planning. The [redesign brief](../../../..//myrobloxgame/docs/05_Production/Horizon%20Map%20Redesign%20Brief.md), [Studio blockout plan](../../../..//myrobloxgame/docs/05_Production/Horizon%20Studio%20Blockout%20Plan.md), [vegetation performance plan](../../../..//myrobloxgame/docs/05_Production/Vegetation%20Performance%20Plan.md), and [Blender practice](../../../..//myrobloxgame/docs/06_References/Blender%20Practice%20in%20Studio.md) contain historical evidence. Reconcile them with current state and the brief. Existing `blender-to-roblox`, `blender-roblox-qa`, `blender5-rna-check`, `roblox-perf-profiling` and `roblox-scene-analysis` skills cover their respective workflows.

## Geometry and gameplay

- Use Terrain for broad continuous sculpting, material transitions and water where it fits the existing system. Its voxel resolution limits fine paths and sharp edges. Prefer reusable mesh tiles for authored silhouettes, precise shoreline profiles or repeated rocks. Compare both in a small sample before choosing. Avoid replacing gameplay water as part of a visual pass.
- Shape broad slopes first. Add triangles near changes of grade and shore bends, reduce density on flats and distant seabed. Match tile boundary positions, heights, normals and materials. Inspect cracks, overlaps, coplanar faces and flipped normals under side light. Weld intended joins or use controlled edge overlap below the surface.
- Keep short grass as ground color with sparse shared tuft patches near paths, fences and rocks. Vary rotation and scale without obscuring paths. Avoid per-plant scripts and unnecessary shadows. Measure instance, draw and triangle costs. Streaming and distance visibility can help, with popping checked separately.
- Separate visual surfaces, simplified walk/boat collision and gameplay detection. Set decorative parts noncollidable and disable touch/query only after auditing consumers. Preserve water tags, query filters, zone IDs, castable surfaces, dock and shop prompts, boat spawn clearance, swim exits, plot anchors and paths. Test collision at seams and stairs. A visual seabed must not intercept fishing rays or obstruct the largest boat.

## Blender to Studio

1. Work on an approved copy. Record a known stud dimension and reference orientation. Set a deliberate origin at the tile center or placement anchor. Apply rotation and scale on export copies, inspect normals, degenerates and evaluated bounds. Keep editable source and reusable mesh variants.
2. Export selected meshes as FBX or supported glTF/GLB with consistent units and axis settings. Record settings. Export a calibration object first and measure in Studio. Blender is Z-up and Roblox is Y-up. Avoid applying an unverified scale conversion twice.
3. In an authorized Studio copy, use 3D Importer, inspect dimensions, forward direction, pivot and material appearance. Check anchored state and collision fidelity against a simple collision proxy. Inspect textures and seams from gameplay views. Uploading assets can create persistent cloud content and requires separate authorization.
4. Studio-only geometry, Terrain and tags may exist only in the place. A project mapping does not prove they sync or persist. Inspect project mappings and ownership before any sync. Local preview content can disappear on reopen. Record asset IDs and source paths when authorized. Saving a place, syncing and publishing are separate actions.
5. Preserve original surfaces and their properties in a reversible copy or backup. Keep candidate layers separately named. If a check fails, discard the candidate in the copy and restore the baseline without touching unrelated work.

## Primary references

- [Roblox Terrain](https://create.roblox.com/docs/parts/terrain) and [materials](https://create.roblox.com/docs/parts/materials)
- [Roblox 3D Importer](https://create.roblox.com/docs/art/modeling/3d-importer) and [collision](https://create.roblox.com/docs/workspace/collisions)
- [Roblox performance](https://create.roblox.com/docs/performance-optimization) and [instance streaming](https://create.roblox.com/docs/workspace/streaming)
- [Blender FBX manual](https://docs.blender.org/manual/en/latest/addons/import_export/scene_fbx.html), [object origins](https://docs.blender.org/manual/en/latest/scene_layout/object/origin.html), [shading](https://docs.blender.org/manual/en/latest/scene_layout/object/editing/shading.html)

Official links are reference entry points. Live web access was unavailable during skill creation. The installed Blender manual lookup confirmed the FBX transform and axis guidance. Verify current importer options and version-specific APIs before implementation.
