"""Compare saved Blender F-curves with the browser's sampled curves."""
import json
from pathlib import Path
import bpy
from bpy_extras.anim_utils import action_get_channelbag_for_slot

data = json.loads((Path(__file__).resolve().parent / "curve_reference.json").read_text(encoding="utf-8"))
peak = {}
for variant in data["variants"]:
    obj = bpy.data.objects[variant["name"]]
    anim = obj.animation_data
    curve = action_get_channelbag_for_slot(anim.action, anim.action_slot).fcurves[0]
    error = 0
    for sample in variant["checks"]:
        t = sample["t"]
        # A constant key is discontinuous. Float rounding can select either side.
        if variant["mode"] == "constant" and any(abs(t - k["t"]) < 1e-5 for k in variant["keys"]):
            continue
        value = curve.evaluate(1 + t * data["fps"])
        error = max(error, abs(value - sample["value"]))
    peak[variant["name"]] = error
assert max(peak.values()) < 0.0002, peak
print("SAVED CURVES VERIFIED", peak)
