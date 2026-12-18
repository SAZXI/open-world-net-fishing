"""Render matched-framing perspective shots from different camera distances."""
import bpy
import sys
from pathlib import Path
from mathutils import Vector

folder = Path(sys.argv[sys.argv.index("--") + 1])
scene = bpy.context.scene
scene.frame_set(22)
target = Vector((-1.2, 0, 1.35))
direction = Vector((.7, -1, .55)).normalized()
data = bpy.data.cameras.new("Lens study")
camera = bpy.data.objects.new("Lens study", data)
scene.collection.objects.link(camera)
scene.camera = camera
data.type, data.sensor_width = "PERSP", 36
scene.render.resolution_x, scene.render.resolution_y = 640, 400
for focal, distance in ((30, 3.5), (70, 3.5 * 70 / 30)):
    camera.location = target + direction * distance
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    data.lens = focal
    scene.render.filepath = str(folder / f"lens_{focal}.png")
    bpy.ops.render.render(write_still=True)
