"""Sample the saved live IK solve between keys and during contact."""
import bpy
import json
from pathlib import Path

out=Path(__file__).resolve().parent
scene=bpy.context.scene
case=scene["study_case"]
rig=bpy.data.objects["ground"]
target=bpy.data.objects["Ground path | IK target"]
data=json.loads((out/"spacetime_leg_cache.json").read_text(encoding="utf-8"))["cases"][case]
max_error=length_error=plane_error=contact_error=0.0
min_height=float("inf")
min_knee_forward=float("inf")
for tick in range(60*8+1):
    frame=1+tick//8
    sub=(tick%8)/8
    scene.frame_set(frame,subframe=sub)
    deps=bpy.context.evaluated_depsgraph_get()
    r=rig.evaluated_get(deps)
    t=target.evaluated_get(deps)
    upper,lower=r.pose.bones["Upper"],r.pose.bones["Lower"]
    foot=r.matrix_world @ lower.tail
    hip=r.matrix_world @ upper.head
    knee=r.matrix_world @ upper.tail
    max_error=max(max_error,(foot-t.matrix_world.translation).length)
    min_height=min(min_height,foot.z)
    plane_error=max(plane_error,abs(knee.y-hip.y))
    min_knee_forward=min(min_knee_forward,knee.x-hip.x)
    for bone in (upper,lower):
        length_error=max(length_error,abs((bone.tail-bone.head).length-.5))
    if tick%8==0 and data["first"]<=frame-1<=data["last"]:
        contact_error=max(contact_error,abs(foot.z))
assert max_error<.0002,(case,max_error)
assert min_height>-.0002,(case,min_height)
assert length_error<1e-5 and plane_error<1e-4 and min_knee_forward>0
report={"case":case,"samples":481,"max_target_error":max_error,"min_endpoint_height":min_height,
        "max_bone_length_error":length_error,"max_knee_plane_error":plane_error,
        "min_knee_forward":min_knee_forward,"max_contact_height_error":contact_error}
(out/("spacetime_live_ik_"+case+"_report.json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Live IK verified",report)
