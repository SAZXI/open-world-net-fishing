"""Compare a constrained pose with its visual bake on a differently sized rig."""
import bpy
import math
from pathlib import Path

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 25
scene.render.fps = 24

def rig(name, x, lengths):
    data = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location.x = x
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    previous, y = None, 0
    for name, length in zip(("Upper", "Lower"), lengths):
        bone = data.edit_bones.new(name)
        bone.head, bone.tail = (0, y, 0), (0, y + length, 0)
        if previous:
            bone.parent = previous
            bone.use_connect = True
        previous, y = bone, y + length
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj

source = rig("Source | short chain", -2, (1, 0.8))
target = rig("Target | long chain", 2, (1.4, 1.1))
for frame in range(1, 26):
    phase = 2 * math.pi * (frame - 1) / 24
    for name, angle in (("Upper", 0.7 * math.sin(phase)), ("Lower", 0.5 * math.sin(phase - 0.8))):
        bone = source.pose.bones[name]
        bone.rotation_mode = "XYZ"
        bone.rotation_euler.z = angle
        bone.keyframe_insert(data_path="rotation_euler", frame=frame, group=name)
for name in ("Upper", "Lower"):
    con = target.pose.bones[name].constraints.new("COPY_ROTATION")
    con.target = source
    con.subtarget = name
    con.target_space = "LOCAL"
    con.owner_space = "LOCAL"
    con.mix_mode = "REPLACE"

def poses():
    values = {}
    for frame in range(1, 26):
        scene.frame_set(frame)
        evaluated = target.evaluated_get(bpy.context.evaluated_depsgraph_get())
        values[frame] = [evaluated.pose.bones[n].matrix.copy() for n in ("Upper", "Lower")]
    return values

before = poses()
bpy.ops.object.select_all(action="DESELECT")
target.select_set(True)
bpy.context.view_layer.objects.active = target
bpy.ops.object.mode_set(mode="POSE")
bpy.ops.pose.select_all(action="SELECT")
bpy.ops.nla.bake(frame_start=1, frame_end=25, step=1, visual_keying=True,
                 clear_constraints=True, use_current_action=False, bake_types={"POSE"})
bpy.ops.object.mode_set(mode="OBJECT")
after = poses()
position_error = max((a.translation - b.translation).length
    for frame in before for a, b in zip(before[frame], after[frame]))
rotation_error = max(a.to_quaternion().rotation_difference(b.to_quaternion()).angle
    for frame in before for a, b in zip(before[frame], after[frame]))
assert position_error < 1e-4 and rotation_error < 1e-3, (position_error, rotation_error)
assert all(not target.pose.bones[n].constraints for n in ("Upper", "Lower"))
scene.frame_set(7)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent / "retarget_bake_study.blend"))
print(f"Visual bake verified. Position error {position_error:.8f}, rotation error {rotation_error:.8f} rad")
