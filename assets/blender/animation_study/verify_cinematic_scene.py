"""Check camera cuts in the saved editable edit."""
import bpy
from mathutils import Vector
from bpy_extras.object_utils import world_to_camera_view

scene = bpy.context.scene
for frame, prefix in ((1, "Shot 01"), (34, "Shot 01"), (35, "Shot 02"),
                      (54, "Shot 02"), (55, "Shot 03"), (96, "Shot 03")):
    scene.frame_set(frame)
    assert scene.camera.name.startswith(prefix), (frame, scene.camera.name)
assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1, 96, 24)
outside = []
for frame in range(1, 97):
    scene.frame_set(frame)
    for name in ("Head", "Hand", "Hand.001", "Boot", "Boot.001"):
        obj = bpy.data.objects[name]
        for corner in obj.bound_box:
            uv = world_to_camera_view(scene, scene.camera, obj.matrix_world @ Vector(corner))
            if not (0 <= uv.x <= 1 and 0 <= uv.y <= 1 and uv.z > 0):
                outside.append((frame, name, round(uv.x, 3), round(uv.y, 3)))
assert not outside, outside[:12]
print("Saved cinematic camera cuts and duration verified.")
