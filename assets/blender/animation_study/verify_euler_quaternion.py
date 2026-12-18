"""Compare the study's Euler order convention against Blender mathutils."""
import json
import math
from pathlib import Path
from mathutils import Euler, Quaternion

cases = json.loads((Path(__file__).resolve().parent / "euler_reference.json").read_text(encoding="utf-8"))
peak = 0
for case in cases:
    actual = Euler(case["angles"], case["order"]).to_quaternion()
    x, y, z, w = case["q"]
    delta = actual.inverted() @ Quaternion((w, x, y, z))
    error = 2 * math.atan2(math.hypot(delta.x, delta.y, delta.z), abs(delta.w))
    peak = max(peak, error)
assert peak < 2e-6, peak
print("EULER CONVENTION VERIFIED", {"cases": len(cases), "max_radians": peak})
