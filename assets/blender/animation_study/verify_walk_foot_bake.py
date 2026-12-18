"""Check evaluated baked joints and toe positions against the IK targets."""
import bpy
import json
import math
from pathlib import Path
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parent
track = json.loads((out/"walk_root_track.json").read_text(encoding="utf-8"))
bake = json.loads((out/"walk_ik_bake.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
rig = bpy.data.objects["Blocked walk with foot correction"]
def planar(row):
    return Matrix.Translation((row["x"],row["y"],0)) @ Matrix.Rotation(row["yaw"],4,"Z")
origin = planar(track["samples"][0]).inverted()
with bpy.data.libraries.load(str(out/"cmu_walk_study.blend"),link=False) as (source,target):
    target.objects = ["Recorded walk"]
original = target.objects[0]
scene.collection.objects.link(original)
max_joint = max_toe = max_root = 0
flex_min,flex_max = 180,0
count = 0
for row in bake["frames"]:
    scene.frame_set(row["frame"])
    dg = bpy.context.evaluated_depsgraph_get()
    a,b = rig.evaluated_get(dg),original.evaluated_get(dg)
    correction = origin.inverted() @ planar(row["correction"]) @ origin
    expected = correction @ b.pose.bones["root"].matrix
    actual = a.pose.bones["root"].matrix
    max_root = max(max_root,max(abs(expected[i][j]-actual[i][j]) for i in range(4) for j in range(4)))
    for side in ("l","r"):
        leg = row["legs"][side]
        if not leg:
            continue
        hip,knee,ankle = (origin @ a.pose.bones[side+n].head for n in ("femur","tibia","foot"))
        for point,name in ((hip,"hip"),(knee,"knee"),(ankle,"ankle")):
            max_joint = max(max_joint,(point-Vector(leg[name])).length)
        toe = origin @ a.pose.bones[side+"toes"].tail
        max_toe = max(max_toe,(toe-Vector(leg["toe"])).length)
        u,v = (hip-knee).normalized(),(ankle-knee).normalized()
        flex = 180-math.degrees(u.angle(v))
        flex_min,flex_max = min(flex_min,flex),max(flex_max,flex)
        count += 1
assert max_root < 1e-4 and max_joint < 1e-4 and max_toe < 1e-4,(max_root,max_joint,max_toe)
assert flex_min >= 5-1e-3 and flex_max <= 150+1e-3,(flex_min,flex_max)
report = {"frames":len(bake["frames"]),"corrected_leg_samples":count,"max_root_matrix_error":max_root,
          "max_joint_error":max_joint,"max_toe_error":max_toe,"knee_flexion_degrees":[flex_min,flex_max],
          "scope":"Evaluated keyed frames against the sampled IK targets."}
(out/"walk_foot_bake_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
scene.frame_set(1)
print("WALK_FOOT_BAKE_VERIFIED",report)
