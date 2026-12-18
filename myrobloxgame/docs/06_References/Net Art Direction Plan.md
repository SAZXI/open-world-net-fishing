---
title: Net Art Direction Plan
status: implemented
area: references
updated: 2026-12-17
---

# Net Art Direction Plan

## Approved direction

Each net has a distinct structural weave and silhouette. Keep the approved
geometry and the refined, themed colors in
`assets/blender/net_designs_color/net_designs.blend`. See
[[Net Design Collection]] for the individual designs.

## Production

- `assets/blender/net_designs_color/net_palettes.json` records the approved colors.
- `export_runtime_paths.py` extracts normalized paths and material colors from
  the Blender scene into `NetVisualGeometry.luau`.
- `NetNetModel.luau` builds cached client-local assemblies for casting, soaking
  and hauling. Net skins can override the palette.
- Native cylinders approximate the Blender cords and rim. The runtime does not
  depend on uploaded mesh assets.

## Verification

The color edition was checked against the approved mesh geometry. All 15
runtime assemblies were built and scaled in Studio Play mode. A normal cast
and cancellation were verified. The server retains ownership of catches,
inventory and cast validation.
