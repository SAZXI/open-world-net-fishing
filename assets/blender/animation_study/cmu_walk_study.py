"""Build a Blender study from the CMU walk and its centered-filter version."""
import json
from pathlib import Path
import bpy
from mathutils import Matrix, Vector, Quaternion
from bpy_extras.anim_utils import action_get_channelbag_for_slot

HERE = Path(__file__).resolve().parent
data = json.loads((HERE / "cmu_walk_reference.json").read_text(encoding="utf-8"))
scale = .05  # Display scale only. The source units are not calibrated here.
conversion = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
identity = Quaternion((1, 0, 0, 0))

# This script runs in a new, factory-startup background process.
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, len(data["raw"])
scene.render.fps = data["fps"]


def point(p):
    return (conversion @ Vector(p)) * scale


def rotation(values):
    rows = [values[i:i + 3] for i in (0, 3, 6)]
    return (conversion @ Matrix(rows) @ conversion.transposed()).to_quaternion()


def make_rig(name, offset, sequence):
    armature = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name, armature)
    scene.collection.objects.link(obj)
    obj.location.x = offset
    obj.show_in_front = True
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    for spec in data["bones"]:
        bone = armature.edit_bones.new(spec["name"])
        bone.head = point(spec["start"])
        bone.tail = point(spec["end"]) if spec["name"] != "root" else Vector((0, .08, 0))
        if spec["parent"]:
            bone.parent = armature.edit_bones[spec["parent"]]
            bone.use_connect = spec["parent"] != "root"
    bpy.ops.object.mode_set(mode="OBJECT")
    rest = {b.name: b.matrix_local.to_quaternion() for b in armature.bones}
    previous = {}
    for frame, sample in enumerate(sequence, 1):
        global_rot = [rotation(r) for r in sample["rotations"]]
        by_name = {b["name"]: global_rot[i] for i, b in enumerate(data["bones"])}
        for spec in data["bones"]:
            name = spec["name"]
            pb = obj.pose.bones[name]
            pb.rotation_mode = "QUATERNION"
            parent_rot = by_name.get(spec["parent"], identity)
            q = rest[name].inverted() @ parent_rot.inverted() @ by_name[name] @ rest[name]
            if name in previous:
                q.make_compatible(previous[name])
            previous[name] = q.copy()
            pb.rotation_quaternion = q
            pb.keyframe_insert(data_path="rotation_quaternion", frame=frame, group=name)
            if name == "root":
                pb.location = rest[name].inverted() @ point(sample["root"])
                pb.keyframe_insert(data_path="location", frame=frame, group=name)
    anim = obj.animation_data
    anim.action.name = name = obj.name + " | 120 Hz"
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"
    return obj


raw = make_rig("Recorded walk", -1.1, data["raw"])
filtered = make_rig("Filtered walk | radius 4", 1.1, data["filtered"])
max_error = 0.0
for obj, sequence in ((raw, data["raw"]), (filtered, data["filtered"])):
    for frame, sample in enumerate(sequence, 1):
        if "check" not in sample:
            continue
        scene.frame_set(frame)
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        for spec, (head, tail) in zip(data["bones"], sample["check"]):
            pb = evaluated.pose.bones[spec["name"]]
            max_error = max(max_error, (pb.head - point(head)).length)
            if spec["name"] != "root":
                max_error = max(max_error, (pb.tail - point(tail)).length)
assert max_error < 5e-5, max_error
scene.frame_set(101)
bpy.ops.object.select_all(action="DESELECT")
raw.select_set(True)
bpy.context.view_layer.objects.active = raw
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        space = area.spaces.active
        space.region_3d.view_rotation = Vector((1, 0, -.15)).to_track_quat("-Z", "Y")
        space.region_3d.view_location = Vector((0, 0, .8))
        space.region_3d.view_distance = 5
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "cmu_walk_study.blend"))
print("CMU WALK VERIFIED", {"max_sample_error_blender_units": max_error,
                              "frames": scene.frame_end, "fps": scene.render.fps})
