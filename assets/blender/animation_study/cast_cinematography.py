"""Create a three-shot edit from the standalone cast study."""
import bpy
from pathlib import Path
from mathutils import Vector
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
scene = bpy.context.scene
names = ("Torso pivot", "Wrist", "Net | held then released", "Pelvis motion")
def pose(frame):
    scene.frame_set(frame)
    return {name: bpy.data.objects[name].matrix_world.copy() for name in names}
source = {frame: pose(frame) for frame in range(1, 50)}

# Stretch the original animation in time, preserving curve handles.
seen = set()
for obj in list(scene.objects):
    if not obj.animation_data or not obj.animation_data.action:
        continue
    bag = anim_utils.animdata_get_channelbag_for_assigned_slot(obj.animation_data)
    if bag is None or bag.as_pointer() in seen:
        continue
    seen.add(bag.as_pointer())
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            x, y = key.co
            lx, ly = key.handle_left
            rx, ry = key.handle_right
            key.co = (1 + 2 * (x - 1), y)
            key.handle_left = (1 + 2 * (lx - 1), ly)
            key.handle_right = (1 + 2 * (rx - 1), ry)
        curve.update()
for marker in scene.timeline_markers:
    marker.frame = 1 + 2 * (marker.frame - 1)
scene.frame_start, scene.frame_end = 1, 96

old_camera = scene.camera
if old_camera:
    bpy.data.objects.remove(old_camera, do_unlink=True)

def camera(name, location, target, scale):
    data = bpy.data.cameras.new(name)
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector(target) - obj.location).to_track_quat("-Z", "Y").to_euler()
    data.type, data.ortho_scale = "ORTHO", scale
    return obj

wide = camera("Shot 01 | Establish", (5, -6, 6), (0, 0, .85), 6.8)
medium = camera("Shot 02 | Release", (1.2, -5.5, 3.4), (-.85, 0, 1.15), 4.8)
landing = camera("Shot 03 | Landing", (5.1, -6, 5.2), (.1, 0, .85), 6.5)
for frame, scale in ((1, 6.8), (34, 6.4)):
    wide.data.ortho_scale = scale
    wide.data.keyframe_insert(data_path="ortho_scale", frame=frame)
base = landing.location.copy()
for frame, shift in ((55, 0), (96, .35)):
    landing.location = base + Vector((shift, 0, 0))
    landing.keyframe_insert(data_path="location", frame=frame)
for name, frame, cam in (("Cut 01", 1, wide), ("Cut 02", 35, medium), ("Cut 03", 55, landing)):
    marker = scene.timeline_markers.new(name, frame=frame)
    marker.camera = cam

worst = 0
for frame, objects in source.items():
    scene.frame_set(1 + 2 * (frame - 1))
    for name, matrix in objects.items():
        current = bpy.data.objects[name].matrix_world
        worst = max(worst, max(abs(current[i][j] - matrix[i][j]) for i in range(4) for j in range(4)))
assert worst < 2e-4, worst
scene.frame_set(1)
scene.camera = wide
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / "cast_cinematography.blend"))
print(f"Three-shot edit saved. Maximum sampled transform error {worst:.8f}")
