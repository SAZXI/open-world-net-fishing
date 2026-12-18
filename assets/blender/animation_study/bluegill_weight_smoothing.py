"""Compare temporary weight smoothing candidates against the original poses."""
import bpy
import json
import math
from collections import defaultdict
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
fish = bpy.data.objects["Fish_Bluegill"]
rig = bpy.data.objects["FishRig_Bluegill"]
tracks = rig.animation_data.nla_tracks
groups = list(fish.vertex_groups)
group_index = {g.index:i for i,g in enumerate(groups)}
head = next(i for i,g in enumerate(groups) if g.name=="Spine_Head")

def positions(frame):
    scene.frame_set(frame)
    obj = fish.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = obj.to_mesh()
    points = [obj.matrix_world @ v.co for v in mesh.vertices]
    obj.to_mesh_clear()
    return points

original = []
for v in fish.data.vertices:
    w = [0.0]*len(groups)
    for g in v.groups:
        if g.group in group_index:
            w[group_index[g.group]] = g.weight
    original.append(w)

rig.data.pose_position = "REST"
rest = positions(1)
rig.data.pose_position = "POSE"
edges = [(e.vertices[0],e.vertices[1]) for e in fish.data.edges]
valid = [(a,b,(rest[a]-rest[b]).length) for a,b in edges if (rest[a]-rest[b]).length>1e-6]

# Weld coincident positions for neighborhood lookup across UV and normal seams.
keys = [tuple(round(c,5) for c in v.co) for v in fish.data.vertices]
members = defaultdict(list)
neighbors = defaultdict(set)
for i,k in enumerate(keys):
    members[k].append(i)
for a,b in edges:
    if keys[a]!=keys[b]:
        neighbors[keys[a]].add(keys[b])
        neighbors[keys[b]].add(keys[a])
average = {k:[sum(original[i][j] for i in ids)/len(ids) for j in range(len(groups))]
           for k,ids in members.items()}
smoothed = {}
for iteration in range(1,4):
    nxt = {}
    for k,w in average.items():
        ns = neighbors[k]
        nxt[k] = ([.5*w[j]+.5*sum(average[n][j] for n in ns)/len(ns)
                   for j in range(len(groups))] if ns else w[:])
    average = nxt
    smoothed[iteration] = average

clips = [("Swim_Loop",30),("Flop_Loop",24)]
def select_clip(name):
    for track in tracks:
        track.mute = track.name != name

baseline = {}
for clip,count in clips:
    select_clip(clip)
    baseline[clip] = [positions(f) for f in range(1,count+1)]

def apply(weights):
    indices = list(range(len(fish.data.vertices)))
    for group in groups:
        group.remove(indices)
    for i,w in enumerate(weights):
        for j,value in enumerate(w):
            if value>1e-8:
                groups[j].add([i],value,"REPLACE")
    fish.data.update()
    bpy.context.view_layer.update()

def measure(poses, reference):
    max_strain = max_p95 = max_delta = max_seam = 0.0
    seams = [ids for ids in members.values() if len(ids)>1]
    for points,base in zip(poses,reference):
        strain = sorted(abs((points[a]-points[b]).length/l-1) for a,b,l in valid)
        max_strain = max(max_strain,strain[-1])
        max_p95 = max(max_p95,strain[math.ceil(.95*(len(strain)-1))])
        max_delta = max(max_delta,max((a-b).length for a,b in zip(points,base)))
        max_seam = max(max_seam,max(((points[i]-points[ids[0]]).length
                                    for ids in seams for i in ids[1:]),default=0.0))
    return {"max_strain":max_strain,"max_p95_strain":max_p95,
            "max_pose_difference":max_delta,"max_coincident_vertex_gap":max_seam}

results = {"original":{clip:measure(baseline[clip],baseline[clip]) for clip,_ in clips}}
for iterations in [1,3]:
    for strength in [.25,.5,1.0]:
        weights = []
        for i,w in enumerate(original):
            # Keep strongly head-bound vertices unchanged.
            blend = 0.0 if w[head]>=.9 else strength
            target = smoothed[iterations][keys[i]]
            mixed = [(1-blend)*a+blend*b for a,b in zip(w,target)]
            total = sum(mixed)
            weights.append([v/total for v in mixed] if total>0 else w)
        apply(weights)
        result = {}
        for clip,count in clips:
            select_clip(clip)
            poses = [positions(f) for f in range(1,count+1)]
            result[clip] = measure(poses,baseline[clip])
        results[f"{iterations} iterations, {strength:.0%} blend"] = result
        print(iterations,strength,[(c,round(v["max_strain"],4),round(v["max_pose_difference"],4))
                                    for c,v in result.items()],flush=True)
apply(original)
(out / "bluegill_weight_smoothing.json").write_text(json.dumps(results,indent=2),encoding="utf-8")
