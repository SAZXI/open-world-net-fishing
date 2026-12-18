"""Measure evaluated mesh pose and velocity at the swim loop seam."""
import bpy
import json
import math
import sys
import importlib.util
from pathlib import Path

out = Path(__file__).resolve().parent
mode = sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "linear"
assert mode in ("linear","cubic")
scene = bpy.context.scene
spec = importlib.util.spec_from_file_location("swim_source",out/"swim_wave_study.py")
study = importlib.util.module_from_spec(spec)
spec.loader.exec_module(study)
profiles = {row[0]:row for row in study.MODES}
def vertices(obj, frame):
    whole = math.floor(frame)
    scene.frame_set(whole, subframe=frame-whole)
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return [v.co.copy() for v in evaluated.data.vertices]
def rms(vectors):
    return math.sqrt(sum(v.length_squared for v in vectors)/len(vectors))

results = {}
for name in ("Eel-like","Carangiform","Thunniform"):
    obj = bpy.data.objects[name]
    first,last = vertices(obj,1),vertices(obj,25)
    after,before = vertices(obj,1.02),vertices(obj,24.98)
    velocity_in = [(a-b)/.02 for a,b in zip(last,before)]
    velocity_out = [(a-b)/.02 for a,b in zip(after,first)]
    seam = rms([a-b for a,b in zip(velocity_in,velocity_out)])
    pose_error = max((a-b).length for a,b in zip(first,last))
    key_error = 0
    keys = obj.data.shape_keys.key_blocks
    for i in range(12):
        actual = vertices(obj,1+2*i)
        expected = keys["Basis" if i == 0 else "Phase %02d" % i].data
        key_error = max(key_error,max((v-p.co).length for v,p in zip(actual,expected)))
    assert pose_error < 1e-5 and key_error < 1e-5, (name,pose_error,key_error)
    max_analytic_error = 0
    for sample in range(97):
        frame = 1+sample/4
        actual = vertices(obj,frame)
        expected = study.pose_vertices(profiles[name],(frame-1)/24)
        max_analytic_error = max(max_analytic_error,
            max(math.dist(v,p) for v,p in zip(actual,expected)))
    results[name] = {"max_pose_gap": pose_error, "max_key_pose_error": key_error,
                     "rms_velocity_jump_per_frame": seam,
                     "max_analytic_vertex_error": max_analytic_error}
    if mode == "cubic":
        assert seam < .002, (name,seam)
report = {"mode": mode, "step_frames": .02, "results": results,
          "units": "scene units and scene units per frame",
          "scope": "Local evaluated vertices at the seam, authored poses and quarter-frame samples against the analytic swim."}
(out/("swim_seam_"+mode+".json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
print("SWIM_SEAM",json.dumps(report))
