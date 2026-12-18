"""Inspect evaluated two-leg poses in the saved knee-limit study."""
import bpy
import json
import math
from pathlib import Path
from mathutils import Vector

out=Path(__file__).resolve().parent
data=json.loads((out/"knee_support_cache.json").read_text(encoding="utf-8"))
scene=bpy.context.scene
report={}
for mode in ("reach","limited"):
    rig=bpy.data.objects[mode]
    endpoint_error=length_error=limit_violation=subframe_endpoint_error=0.0
    max_flex=[0,0];min_flex=[180,180]
    subframe_violation=0.0
    for tick in range(60*8+1):
        frame=1+tick//8
        scene.frame_set(frame,subframe=(tick%8)/8)
        r=rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        for j,(a,b,lo,hi) in enumerate(data["legs"]):
            upper=r.pose.bones["Upper"+str(j)]
            lower=r.pose.bones["Lower"+str(j)]
            u=(upper.tail-upper.head).normalized()
            v=(lower.tail-lower.head).normalized()
            angle=math.degrees(u.angle(v))
            violation=max(0,lo-angle,angle-hi)
            subframe_violation=max(subframe_violation,violation)
            foot=data["feet"][j]
            target=Vector((foot[0]+rig.location.x,0,foot[1]))
            error=((r.matrix_world @ lower.tail)-target).length
            subframe_endpoint_error=max(subframe_endpoint_error,error)
            if tick%8==0:
                min_flex[j]=min(min_flex[j],angle);max_flex[j]=max(max_flex[j],angle)
                limit_violation=max(limit_violation,violation)
                endpoint_error=max(endpoint_error,error)
            length_error=max(length_error,abs((upper.tail-upper.head).length-a),
                             abs((lower.tail-lower.head).length-b))
    report[mode]={"keyed_endpoint_error":endpoint_error,"max_length_error":length_error,
                  "subframe_endpoint_error":subframe_endpoint_error,
                  "keyed_limit_violation_degrees":limit_violation,
                  "subframe_limit_violation_degrees":subframe_violation,
                  "keyed_min_flex_degrees":min_flex,"keyed_max_flex_degrees":max_flex}
live=Path(bpy.data.filepath).stem.endswith("_live")
assert report["limited"]["keyed_endpoint_error"]<(2e-4 if live else 1e-5),report
assert report["limited"]["subframe_endpoint_error"]<(2e-4 if live else .003),report
assert report["limited"]["subframe_limit_violation_degrees"]<(.1 if live else .001),report
assert report["limited"]["keyed_limit_violation_degrees"]<.001,report
assert report["reach"]["keyed_limit_violation_degrees"]>1,report
assert max(r["max_length_error"] for r in report.values())<1e-5,report
suffix="_live" if live else ""
(out/("knee_support"+suffix+"_report.json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Knee support verified",json.dumps(report))
