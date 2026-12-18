# Blender Practice in Studio

The local preview gallery is at `Workspace > PolyDesign_StudioStudy > 07_Blender_Practice`. Select a named MeshPart in Explorer and press **F** over the viewport to frame it. The gallery sits around Y = 1350, away from the main map.

## What to inspect

- `Cove_Clear` and `Cove_Crowded` compare the shoreline layouts.
- `Rock_Forms`, `Crate`, `Buoy`, `Palm`, `Dock_Kit`, `Fish`, `Net_Comparison` and `Rowboat` show the evaluated Blender shapes.
- `Palette_Buoy` shows the sampled palette colors.
- The lighting station compares balanced, low-contrast, grayscale and warm-side treatments. The warm-side version uses a local light.
- `Plank_Bake_Comparison` contains a plain plank and a plank with the baked normal map.
- `Fish_Swim_Poses` shows four sampled animation poses. The preview has no live rig or animation playback.

The palm in the original temporary cove now uses the Blender shape. The gallery uses static local mesh content with per-face colors and flat normals. The lighting and material response can differ from Blender. The palette colors are sampled into faces, and the plank normal map is a local preview.

## Rebuild

The previews use DataModel-scoped content and may disappear when Studio closes or the place reopens. No Roblox assets were uploaded. No place was saved or published.

If the study is missing, first recreate the original study with [BuildStudy.commandbar.txt](../../../assets/roblox/poly_studio_study/BuildStudy.commandbar.txt). Then review and run [BuildBlenderPractice.commandbar.txt](../../../assets/roblox/poly_studio_study/BuildBlenderPractice.commandbar.txt) in the Studio Command Bar in Edit mode. The second command requires the original study folder and stops if its gallery already exists. It replaces the original study's temporary palm.

The [preview tools](../../../assets/roblox/poly_studio_study/) contain the Blender extraction scripts and generated data. Source .blend files remain in [poly_learning](../../../assets/blender/poly_learning/).

For a production asset, use the normal Blender-to-Studio import workflow and verify the mesh, textures, collision and animation. Permanent uploads require separate authorization.
