# Blender Asset Work

These instructions apply only to work inside `assets/blender/`.

## Blender Version and Invocation

- Target Blender 5.3.
- Run scripts headlessly with `blender --background --python <script.py>`.

## Blender 5.3 API Rules

- Do not use removed or legacy APIs. In particular:
  - Do not use `Action.fcurves`; use Slotted Action channelbag helpers from `bpy_extras.anim_utils`.
  - Do not use `Mesh.calc_normals()`.
  - Do not use `use_auto_smooth`.
  - Do not use `bgl`.
  - Do not use `Image.bindcode`.
  - Do not use `scene.node_tree`.
  - Do not use `bpy.ops.export_scene.obj`.
  - Do not use the material socket name `'Specular'`; use `'Specular IOR Level'`.
  - Do not use render engine identifier `'BLENDER_EEVEE_NEXT'`; use `'BLENDER_EEVEE'`.
  - Do not use Boolean solver `'FAST'`; use `'FLOAT'`.

## Roblox Fish FBX Batches

Before exporting any `.fbx` batch, check `src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau` and the relevant files in `myrobloxgame/docs/04_Tech/` for the active bone names and `MODEL_FORWARD_OFFSET`. Follow those current project values in the export.

## Asset Location

Keep every `.blend`, `.fbx`, `.png`, and `.json` file strictly under `assets/blender/`. Do not place binary assets inside `myrobloxgame/`.
