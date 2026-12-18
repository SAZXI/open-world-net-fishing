"""Verify the saved swim study's evaluated animation and loop."""
import bpy
import importlib.util
import math
from pathlib import Path

spec = importlib.util.spec_from_file_location("swim_study", Path(__file__).with_name("swim_wave_study.py"))
study = importlib.util.module_from_spec(spec)
spec.loader.exec_module(study)
scene = bpy.context.scene
assert (scene.frame_start, scene.frame_end) == (1, 24)
for mode in study.MODES:
    name, row, strength, base, power, _ = mode
    obj = bpy.data.objects[name]
    assert abs(obj.location.y-row)<1e-5
    max_error = 0
    first = None
    for frame in range(1,26):
        phase = (frame-1)/24
        line = study.centerline(phase,strength,base,power)
        length = sum(math.dist(a,b) for a,b in zip(line,line[1:]))
        assert abs(length-study.LENGTH)<1e-8
        scene.frame_set(frame)
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        actual = [tuple(v.co) for v in evaluated.data.vertices]
        expected = study.pose_vertices(mode,phase)
        error = max(math.dist(a,b) for a,b in zip(actual,expected))
        max_error = max(max_error,error)
        if frame == 1:
            first = actual
        if frame == 25:
            assert max(math.dist(a,b) for a,b in zip(first,actual))<1e-5
    # Intermediate frames interpolate between the twelve authored poses.
    assert max_error < .05, (name,max_error)
    print("SWIM", name, "maximum sampled vertex error", round(max_error,6))
scene.frame_set(1)
print("SWIM verification passed")
