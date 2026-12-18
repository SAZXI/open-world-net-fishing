"""Render a three-quarter comparison from the saved source without altering it."""
from pathlib import Path
import bpy
from mathutils import Vector

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here / "net_designs.blend"))
scene = bpy.context.scene
for obj in scene.objects:
    obj.hide_render = True
for name, x in (("Twine", -13), ("LanternNet", 0), ("GoldenNet", 13)):
    obj = bpy.data.objects[name]
    obj.hide_render = False
    obj.location = (x, 0, 0)

bpy.ops.object.camera_add(location=(0, -29, 14))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, .5)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 43
scene.camera = camera
scene.render.resolution_x = 2400
scene.render.resolution_y = 960
scene.render.resolution_percentage = 100
(here / "previews").mkdir(exist_ok=True)
scene.render.filepath = str(here / "previews" / "net_designs_angle.png")
bpy.ops.render.render(write_still=True)
