"""Compare saved Blender deformation with every cached sample."""
import bpy
import json
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
cache = json.loads((out / "cloth_cache.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
flag = bpy.data.objects["Baked flag"]
assert scene.render.fps == cache["fps"]
worst = 0
for frame, points in enumerate(cache["frames"], start=1):
    scene.frame_set(frame)
    evaluated = flag.evaluated_get(bpy.context.evaluated_depsgraph_get())
    for vertex, p in zip(evaluated.data.vertices, points):
        worst = max(worst, (vertex.co - Vector((p[0], p[2], p[1]))).length)
assert worst < 2e-6, worst
scene.frame_set(1)
print(f"Saved cloth bake verified, maximum sample error {worst:.8f}")
