"""Test NLA influence on a separate in-memory copy of the source scene."""
import bpy
import json
import math
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
fish = bpy.data.objects["Fish_Bluegill"]
rig = bpy.data.objects["FishRig_Bluegill"]
tracks = rig.animation_data.nla_tracks
for track in tracks:
    track.mute = track.name != "Flop_Loop"
strip = tracks["Flop_Loop"].strips[0]

def positions(frame):
    scene.frame_set(frame)
    obj = fish.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = obj.to_mesh()
    points = [obj.matrix_world @ v.co for v in mesh.vertices]
    obj.to_mesh_clear()
    return points

rig.data.pose_position = "REST"
rest = positions(1)
rig.data.pose_position = "POSE"
edges = [(e.vertices[0],e.vertices[1]) for e in fish.data.edges]
lengths = [(rest[a]-rest[b]).length for a,b in edges]
valid = [(a,b,l) for (a,b),l in zip(edges,lengths) if l>1e-6]
full = [positions(f) for f in range(1,25)]
strip.use_animated_influence = True
results = {}
for influence in [1.0,.85,.7,.5]:
    strip.influence = influence
    strip.keyframe_insert(data_path="influence", frame=1)
    poses = [positions(f) for f in range(1,25)]
    frames = []
    for i,points in enumerate(poses):
        strains = sorted(abs((points[a]-points[b]).length/l-1) for a,b,l in valid)
        frames.append({"frame":i+1,"max_strain":strains[-1],
                       "p95_strain":strains[math.ceil(.95*(len(strains)-1))],
                       "max_displacement_from_rest":max((a-b).length for a,b in zip(points,rest)),
                       "max_difference_from_full":max((a-b).length for a,b in zip(points,full[i]))})
    results[str(influence)] = {
        "max_strain":max(f["max_strain"] for f in frames),
        "max_p95_strain":max(f["p95_strain"] for f in frames),
        "peak_displacement_from_rest":max(f["max_displacement_from_rest"] for f in frames),
        "max_difference_from_full":max(f["max_difference_from_full"] for f in frames),
        "frames":frames}
    print(influence, {k:round(v,4) for k,v in results[str(influence)].items() if k!="frames"}, flush=True)
assert results["1.0"]["max_difference_from_full"] < 1e-4
assert results["0.5"]["max_difference_from_full"] > .01
(out / "bluegill_flop_intensity.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
