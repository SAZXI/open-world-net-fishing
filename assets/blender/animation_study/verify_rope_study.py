"""Check the saved rope meshes against all sampled solver points."""
import json
from pathlib import Path
import bpy
from mathutils import Vector

data = json.loads((Path(__file__).resolve().parent / "rope_study_cache.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1, 181, 30)
peak = 0
for name, sequence, offset in (("Reference | 4 x 12", data["reference"], -4.1),
                               ("Low solve | 1 x 2", data["selected"], .4)):
    obj = bpy.data.objects[name]
    for frame, sample in enumerate(sequence, 1):
        scene.frame_set(frame)
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = evaluated.to_mesh()
        assert len(mesh.vertices) == len(sample["points"]) * 10
        for i, (x, y) in enumerate(sample["points"]):
            center = sum((mesh.vertices[i * 10 + j].co for j in range(10)), Vector()) / 10
            peak = max(peak, (center - Vector((x + offset, 0, y))).length)
        evaluated.to_mesh_clear()
assert peak < 1e-5, peak
print("SAVED ROPE STUDY VERIFIED", {"frames_per_rope": 181, "max_center_error": peak})
