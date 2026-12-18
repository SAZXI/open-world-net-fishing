"""Render an angled review of the themed collection without changing the source scene."""
from pathlib import Path

import bpy
from mathutils import Vector

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here / "net_designs.blend"))
scene = bpy.context.scene
for obj in scene.objects:
    if obj.type in {"MESH", "FONT"} and obj.name != "Backdrop":
        obj.location.y *= 1.3
camera = scene.camera
camera.location = (0, -75, 100)
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.ortho_scale = 110
scene.render.filepath = str(here / "previews" / "net_designs_angled.png")
bpy.ops.render.render(write_still=True)
