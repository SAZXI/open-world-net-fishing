"""Audit evaluated edge strain and sampled loop steps on the source Bluegill."""
import bpy
import json
import math
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
fish = bpy.data.objects["Fish_Bluegill"]
rig = bpy.data.objects["FishRig_Bluegill"]
tracks = rig.animation_data.nla_tracks

def positions(frame):
    scene.frame_set(frame)
    obj = fish.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = obj.to_mesh()
    points = [obj.matrix_world @ v.co for v in mesh.vertices]
    obj.to_mesh_clear()
    return points

def quantile(values, fraction):
    ordered = sorted(values)
    return ordered[math.ceil((len(ordered)-1)*fraction)]

rig.data.pose_position = "REST"
rest = positions(1)
edges = [(e.vertices[0], e.vertices[1]) for e in fish.data.edges]
lengths = [(rest[a]-rest[b]).length for a,b in edges]
valid = [i for i, length in enumerate(lengths) if length > 1e-6]
assert valid
rig.data.pose_position = "POSE"
report = {"mesh": fish.name, "fps": scene.render.fps, "vertices": len(rest),
          "edges": len(edges), "excluded_degenerate_edges": len(edges)-len(valid), "clips": {}}
for clip, count in [("Swim_Loop", 30), ("Flop_Loop", 24)]:
    for track in tracks:
        track.mute = track.name != clip
    poses = [positions(f) for f in range(1, count+1)]
    assert all(len(p) == len(rest) for p in poses)
    metrics = []
    for frame, points in enumerate(poses, 1):
        strain = []
        for i in valid:
            a,b = edges[i]
            ratio = (points[a]-points[b]).length / lengths[i]
            strain.append((abs(ratio-1), ratio, i))
        assert all(math.isfinite(v[0]) for v in strain)
        worst = max(strain)
        metrics.append({"frame": frame, "p95_absolute_strain": quantile([v[0] for v in strain], .95),
                        "max_absolute_strain": worst[0], "worst_edge_ratio": worst[1],
                        "worst_edge_index": worst[2]})
    steps = [max((a-b).length for a,b in zip(poses[i], poses[(i+1)%count]))
             for i in range(count)]
    accelerations = [max((a - 2*b + c).length for a,b,c in
                         zip(poses[(i-1)%count], poses[i], poses[(i+1)%count]))
                     for i in range(count)]
    worst = max(metrics, key=lambda m:m["max_absolute_strain"])
    edge_index = worst["worst_edge_index"]
    edge_vertices = edges[edge_index]
    group_names = {g.index:g.name for g in fish.vertex_groups}
    edge_detail = {"rest_length": lengths[edge_index], "vertices": list(edge_vertices),
                   "vertex_weights": [{group_names[g.group]:g.weight for g in fish.data.vertices[v].groups}
                                      for v in edge_vertices]}
    report["clips"][clip] = {
        "frames": count, "worst": worst, "max_p95_absolute_strain": max(m["p95_absolute_strain"] for m in metrics),
        "worst_edge_detail": edge_detail,
        "loop_step_max_vertex_distance": steps[-1],
        "interior_step_median_max_vertex_distance": quantile(steps[:-1], .5),
        "interior_step_peak_max_vertex_distance": max(steps[:-1]),
        "loop_centered_second_difference": accelerations[0],
        "interior_median_centered_second_difference": quantile(accelerations[1:], .5),
        "interior_peak_centered_second_difference": max(accelerations[1:]),
        "frame_metrics": metrics, "step_max_vertex_distances": steps}
    assert max(steps) > 1e-4
    print(clip, "worst strain", worst, "loop step", steps[-1], flush=True)
(out / "bluegill_deformation_audit.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
