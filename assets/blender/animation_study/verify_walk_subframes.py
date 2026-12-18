"""Inspect knee flexion between the baked sample keys."""
import bpy
import json
import math
from pathlib import Path

out = Path(__file__).resolve().parent
bake = json.loads((out/"walk_ik_bake.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
rig = bpy.data.objects["Blocked walk with foot correction"]
low,high,count,violations = 180,0,0,0
worst = 0
examples = []
for i in range(len(bake["frames"])-1):
    for fraction in (.25,.5,.75):
        scene.frame_set(i+1,subframe=fraction)
        evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        for side in ("l","r"):
            if not (bake["frames"][i]["legs"][side] or bake["frames"][i+1]["legs"][side]):
                continue
            hip,knee,ankle = (evaluated.pose.bones[side+n].head for n in ("femur","tibia","foot"))
            flex = 180-math.degrees((hip-knee).angle(ankle-knee))
            low,high = min(low,flex),max(high,flex)
            error = max(0,5-flex,flex-150)
            if error > .001:
                violations += 1
                examples.append({"frame":i+1+fraction,"side":side,"flex":flex})
            worst = max(worst,error)
            count += 1
report = {"samples":count,"knee_flexion_degrees":[low,high],
          "samples_outside_by_more_than_0_001_deg":violations,"max_limit_violation_degrees":worst,
          "worst_violations":sorted(examples,key=lambda e:max(0,5-e["flex"],e["flex"]-150),reverse=True)[:12],
          "scope":"Quarter-frame samples adjacent to corrected keys. Continuous time is not proven."}
(out/"walk_foot_subframe_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
scene.frame_set(1)
assert violations == 0,(violations,worst)
print("WALK_SUBFRAME_REVIEW",report)
