"""Replace the limited rig's baked rotations with live two-link IK."""
import bpy
import json
from pathlib import Path
from mathutils import Vector
from bpy_extras import anim_utils

out=Path(__file__).resolve().parent
scene=bpy.context.scene
rig=bpy.data.objects["limited"]
scene.frame_set(1)
seed={name:bone.rotation_quaternion.copy() for name,bone in rig.pose.bones.items()}
ad=rig.animation_data
bag=anim_utils.action_get_channelbag_for_slot(ad.action,ad.action_slot)
for curve in list(bag.fcurves):
    if "rotation_quaternion" in curve.data_path or "location" in curve.data_path:
        bag.fcurves.remove(curve)
for name,q in seed.items():
    rig.pose.bones[name].rotation_quaternion=q
data=json.loads((out/"knee_support_cache.json").read_text(encoding="utf-8"))
for i,root in enumerate(data["dense"]):
    for j,off in enumerate(data["offsets"]):
        upper=rig.pose.bones["Upper"+str(j)]
        head=Vector((root[0]+off[0],0,root[1]+off[1]))
        upper.location=upper.bone.matrix_local.inverted() @ head
        upper.keyframe_insert(data_path="location",frame=1+i/4)
bag=anim_utils.action_get_channelbag_for_slot(ad.action,ad.action_slot)
for curve in bag.fcurves:
    for key in curve.keyframe_points:key.interpolation="LINEAR"
for j,foot in enumerate(data["feet"]):
    target=bpy.data.objects.new("Planted ankle "+str(j),None)
    scene.collection.objects.link(target)
    target.empty_display_type="SPHERE";target.empty_display_size=.045
    target.location=(foot[0]+rig.location.x,0,foot[1])
    ik=rig.pose.bones["Lower"+str(j)].constraints.new("IK")
    ik.name="Keep ankle planted"
    ik.target=target;ik.chain_count=2;ik.use_stretch=False;ik.iterations=100
scene.frame_set(31)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"knee_support_live.blend"))
