"""Verify saved world-space continuity and following in the switch study."""
import bpy
import json
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
prop = bpy.data.objects["Net grip | space switched"]
a = bpy.data.objects["Hand A target"]
b = bpy.data.objects["Hand B target"]

def world(obj,frame,subframe=0):
    scene.frame_set(frame,subframe=subframe)
    return obj.matrix_world.copy()

def difference(x,y):
    return {"position":(x.translation-y.translation).length,
            "angle":x.to_quaternion().rotation_difference(y.to_quaternion()).angle}

def matrix_error(x,y):
    return max(abs(x[i][j]-y[i][j]) for i in range(4) for j in range(4))

switches = {}
for frame in [13,25,37]:
    before = world(prop,frame-1,.999)
    after = world(prop,frame)
    switches[str(frame)] = difference(before,after)
    assert switches[str(frame)]["position"] < .001
    assert switches[str(frame)]["angle"] < .001

following = {}
for target,start,end in [(a,13,24),(b,25,36)]:
    relative = world(target,start).inverted() @ world(prop,start)
    errors = []
    for frame in range(start,end+1):
        target_world = world(target,frame)
        prop_world = world(prop,frame)
        errors.append(matrix_error(target_world.inverted() @ prop_world,relative))
    following[target.name] = max(errors)
    assert max(errors) < 1e-4
released = world(prop,37)
release_error = max(matrix_error(world(prop,f),released) for f in range(37,50))
assert release_error < 1e-4
base = world(prop,1)
naive = {}
for frame,target in [(13,a),(25,b)]:
    target_world = world(target,frame)
    desired = world(prop,frame)
    naive[str(frame)] = difference(target_world @ base,desired)
report = {"switch_near_boundary":switches,"relative_follow_matrix_error":following,
          "released_world_matrix_error":release_error,"identity_inverse_comparison":naive}
(out / "space_switch_verification.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print(report)
