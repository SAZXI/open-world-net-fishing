"""Replace the ground leg's baked rotations with a live two-bone IK solve."""
import bpy
import json
from pathlib import Path
from mathutils import Quaternion
from bpy_extras import anim_utils

out=Path(__file__).resolve().parent
scene=bpy.context.scene
case=scene["study_case"]
data=json.loads((out/"spacetime_leg_cache.json").read_text(encoding="utf-8"))["cases"][case]
rig=bpy.data.objects["ground"]
ad=rig.animation_data
bag=anim_utils.action_get_channelbag_for_slot(ad.action,ad.action_slot)
for curve in list(bag.fcurves):
    if "rotation_quaternion" in curve.data_path:
        bag.fcurves.remove(curve)
upper,lower=rig.pose.bones["Upper"],rig.pose.bones["Lower"]
q=upper.bone.matrix_local.to_quaternion()
# Seed the bend toward positive world X before solving the planar chain.
upper.rotation_quaternion=q.inverted() @ Quaternion((0,1,0),-.4) @ q
q=lower.bone.matrix_local.to_quaternion()
lower.rotation_quaternion=q.inverted() @ Quaternion((0,1,0),.8) @ q

target=bpy.data.objects.new("Ground path | IK target",None)
scene.collection.objects.link(target)
target.empty_display_type="SPHERE";target.empty_display_size=.07
for i,(x,z) in enumerate(data["ground"]):
    target.location=(rig.location.x+x,0,max(0,z))
    target.keyframe_insert(data_path="location",frame=i+1)
ad_target=target.animation_data
target_bag=anim_utils.action_get_channelbag_for_slot(ad_target.action,ad_target.action_slot)
for curve in target_bag.fcurves:
    for key in curve.keyframe_points:key.interpolation="LINEAR"
ik=rig.pose.bones["Lower"].constraints.new("IK")
ik.name="Follow continuous ground target"
ik.target=target;ik.chain_count=2;ik.use_stretch=False
ik.iterations=100
scene.frame_set(49)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/("spacetime_live_ik_"+case+".blend")))
