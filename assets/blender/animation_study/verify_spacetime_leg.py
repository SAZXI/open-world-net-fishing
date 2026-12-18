"""Check evaluated leg poses against the sampled spacetime paths."""
import bpy
import json
from pathlib import Path
from mathutils import Vector

out=Path(__file__).resolve().parent
scene=bpy.context.scene
case=scene["study_case"]
data=json.loads((out/"spacetime_leg_cache.json").read_text(encoding="utf-8"))["cases"][case]
report={"case":case,"rigs":{}}
for name in ["original","smooth","ground"]:
    rig=bpy.data.objects[name]
    max_error=contact_error=length_error=0.0
    min_height=float("inf")
    for i,foot in enumerate(data[name]):
        scene.frame_set(i+1)
        evaluated=rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        upper,lower=evaluated.pose.bones["Upper"],evaluated.pose.bones["Lower"]
        actual=evaluated.matrix_world @ lower.tail
        expected=Vector((rig.location.x+foot[0],0,foot[1]))
        max_error=max(max_error,(actual-expected).length)
        min_height=min(min_height,actual.z)
        for bone in (upper,lower):
            length_error=max(length_error,abs((bone.tail-bone.head).length-.5))
        if data["first"]<=i<=data["last"]:
            target=Vector((rig.location.x+data["targets"][i],0,0))
            contact_error=max(contact_error,(actual-target).length)
    assert max_error<1e-5 and length_error<1e-5,(name,max_error,length_error)
    if name in ("smooth","ground"):assert contact_error<1e-5,(name,contact_error)
    if name=="ground":assert min_height>-1e-5,min_height
    subframe_min=float("inf")
    for frame in range(1,61):
        scene.frame_set(frame,subframe=.5)
        evaluated=rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        subframe_min=min(subframe_min,(evaluated.matrix_world @ evaluated.pose.bones["Lower"].tail).z)
    report["rigs"][name]={"max_sample_error":max_error,"max_contact_error":contact_error,
                         "max_bone_length_error":length_error,"min_sample_height":min_height,
                         "min_half_frame_height":subframe_min}
(out/("spacetime_leg_"+case+"_report.json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Spacetime leg verified",report)
