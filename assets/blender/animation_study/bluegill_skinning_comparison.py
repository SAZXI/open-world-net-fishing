"""Compare linear and preserve-volume deformation on the source rig in memory."""
import bpy
import json
import math
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
fish = bpy.data.objects["Fish_Bluegill"]
rig = bpy.data.objects["FishRig_Bluegill"]
modifier = next(m for m in fish.modifiers if m.type == "ARMATURE")
tracks = rig.animation_data.nla_tracks

def positions(frame):
    scene.frame_set(frame)
    obj = fish.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = obj.to_mesh()
    points = [obj.matrix_world @ v.co for v in mesh.vertices]
    obj.to_mesh_clear()
    return points

def percentile(values, q):
    return sorted(values)[math.ceil((len(values)-1)*q)]

rig.data.pose_position = "REST"
rest = positions(1)
rig.data.pose_position = "POSE"
edges = [(e.vertices[0], e.vertices[1]) for e in fish.data.edges]
lengths = [(rest[a]-rest[b]).length for a,b in edges]
valid = [(a,b,l) for (a,b),l in zip(edges,lengths) if l > 1e-6]
report = {"mesh": fish.name, "units": "Blender units", "clips": {}}
for clip, count in [("Swim_Loop",30),("Flop_Loop",24)]:
    for track in tracks:
        track.mute = track.name != clip
    modes = {}
    linear = []
    for mode, preserve in [("linear",False),("preserve_volume",True)]:
        modifier.use_deform_preserve_volume = preserve
        frames = []
        for frame in range(1,count+1):
            points = positions(frame)
            if not preserve:
                linear.append(points)
            strains = [abs((points[a]-points[b]).length/l-1) for a,b,l in valid]
            difference = max((a-b).length for a,b in zip(points,linear[frame-1]))
            frames.append({"frame":frame,"max_strain":max(strains),
                           "p95_strain":percentile(strains,.95),
                           "max_difference_from_linear":difference})
        modes[mode] = {"worst_frame":max(frames,key=lambda f:f["max_strain"]),
                       "max_p95_strain":max(f["p95_strain"] for f in frames),
                       "frames":frames}
    report["clips"][clip] = modes
    print(clip, [(m,round(v["worst_frame"]["max_strain"],4),
                  round(v["max_p95_strain"],4)) for m,v in modes.items()], flush=True)
assert any(f["max_difference_from_linear"] > 1e-4
           for clip in report["clips"].values() for f in clip["preserve_volume"]["frames"])
(out / "bluegill_skinning_comparison.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
