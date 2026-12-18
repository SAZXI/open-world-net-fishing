"""Measure the saved comparison at every keyed frame."""
import bpy
import json
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
names = ("Rigid", "Scale only", "Volume preserved")

def local_volume(mesh):
    mesh.calc_loop_triangles()
    return abs(sum(mesh.vertices[t.vertices[0]].co.dot(
        mesh.vertices[t.vertices[1]].co.cross(mesh.vertices[t.vertices[2]].co))
        for t in mesh.loop_triangles)/6)

base = {name: local_volume(bpy.data.objects[name].data) for name in names}
assert all(v > 0 for v in base.values())
stats = {name: {"min_volume_ratio": float("inf"), "max_volume_ratio": 0,
                "min_ground_z": float("inf"), "max_ground_z": 0,
                "min_vertical_scale": float("inf"), "max_vertical_scale": 0}
         for name in names}
for frame in range(scene.frame_start, scene.frame_end+1):
    scene.frame_set(frame)
    depsgraph = bpy.context.evaluated_depsgraph_get()
    for name in names:
        obj = bpy.data.objects[name].evaluated_get(depsgraph)
        matrix = obj.matrix_world
        volume = local_volume(obj.data)*abs(matrix.to_3x3().determinant())/base[name]
        bottom = min((matrix @ v.co).z for v in obj.data.vertices)
        vertical = matrix.to_scale().z
        s = stats[name]
        s["min_volume_ratio"] = min(s["min_volume_ratio"], volume)
        s["max_volume_ratio"] = max(s["max_volume_ratio"], volume)
        s["min_ground_z"] = min(s["min_ground_z"], bottom)
        s["max_ground_z"] = max(s["max_ground_z"], bottom)
        s["min_vertical_scale"] = min(s["min_vertical_scale"], vertical)
        s["max_vertical_scale"] = max(s["max_vertical_scale"], vertical)

assert abs(stats["Volume preserved"]["min_volume_ratio"]-1) < 1e-5
assert abs(stats["Volume preserved"]["max_volume_ratio"]-1) < 1e-5
assert stats["Scale only"]["min_volume_ratio"] < .59
assert stats["Scale only"]["max_volume_ratio"] > 1.27
assert all(abs(s["min_ground_z"]) < 1e-5 for s in stats.values())
assert all(s["max_ground_z"] > 1.89 for s in stats.values())
report = {"blender": bpy.app.version_string, "frames": scene.frame_end-scene.frame_start+1,
          "fps": scene.render.fps, "variants": stats,
          "scope": "Keyed frames only. The study uses stylized motion with ground contact."}
(out/"squash_stretch_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
print("SQUASH_STRETCH_VERIFIED", json.dumps(report))
