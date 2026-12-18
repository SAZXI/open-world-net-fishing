"""Cross-check the JavaScript rotation study using Blender mathutils."""
import json
from pathlib import Path
from mathutils import Quaternion, Vector

data = json.loads(Path(__file__).with_name("rotation_inertia_reference.json").read_text(encoding="utf-8"))
def quat(x):
    return Quaternion((x[3],x[0],x[1],x[2])).normalized()

axis_error = omega_error = 0.0
for case in data["cases"]:
    q = quat(case["q"])
    axis_error = max(axis_error,((q @ Vector((1,0,0)))-Vector(case["axis"])).length)
    delta = quat(case["after"]) @ quat(case["before"]).inverted()
    if delta.w < 0:
        delta.negate()
    axis, angle = delta.to_axis_angle()
    estimate = axis * (angle/(2*data["h"]))
    omega_error = max(omega_error,(estimate-Vector(case["omega"])).length)
assert axis_error < 1e-5, axis_error
assert omega_error < .002, omega_error
print("Rotation cross-check",len(data["cases"]),"axis error",axis_error,"omega error",omega_error)
