"""Reconstruct the recorded walk from the saved in-place pose and root track."""
import bpy
import json
import sys
import math
from pathlib import Path
from mathutils import Matrix

out = Path(__file__).resolve().parent
track = json.loads((out/"walk_root_track.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
demo = "--" in sys.argv and "demo" in sys.argv[sys.argv.index("--")+1:]
rig = bpy.data.objects["In-place walk"]
with bpy.data.libraries.load(str(out/"cmu_walk_study.blend"),link=False) as (source,target):
    target.objects = ["Recorded walk"]
original = target.objects[0]
scene.collection.objects.link(original)
original.hide_viewport = False
maximum = 0
world_maximum = 0
for sample in track["samples"]:
    scene.frame_set(sample["frame"])
    dg = bpy.context.evaluated_depsgraph_get()
    a,b = rig.evaluated_get(dg),original.evaluated_get(dg)
    planar = Matrix.Translation((sample["x"],sample["y"],0)) @ Matrix.Rotation(sample["yaw"],4,"Z")
    for bone in a.pose.bones:
        rebuilt = planar @ bone.matrix
        reference = b.pose.bones[bone.name].matrix
        maximum = max(maximum,max(abs(rebuilt[i][j]-reference[i][j]) for i in range(4) for j in range(4)))
    if demo:
        clone = bpy.data.objects["Reconstructed walk"].evaluated_get(dg)
        stage = bpy.data.objects["Reconstructed stage offset"].evaluated_get(dg).matrix_world
        for bone in clone.pose.bones:
            rebuilt = stage.inverted() @ clone.matrix_world @ bone.matrix
            reference = b.pose.bones[bone.name].matrix
            world_maximum = max(world_maximum,max(abs(rebuilt[i][j]-reference[i][j]) for i in range(4) for j in range(4)))
assert maximum < 1e-4, maximum
if demo:
    assert world_maximum < 1e-4, world_maximum
scene.frame_set(scene.frame_start)
report = {"frames":len(track["samples"]),"max_bone_matrix_element_error":maximum,
          "planar_path_length":sum(math.hypot(b["x"]-a["x"],b["y"]-a["y"])
             for a,b in zip(track["samples"],track["samples"][1:])),
          "net_planar_displacement":math.hypot(track["samples"][-1]["x"]-track["samples"][0]["x"],
             track["samples"][-1]["y"]-track["samples"][0]["y"]),
          "scope":"Armature-local matrices at the recorded sample frames."}
if demo:
    report["max_reconstructed_world_matrix_element_error"] = world_maximum
(out/("walk_root_demo_report.json" if demo else "walk_root_report.json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
print("ROOT_RECONSTRUCTION_VERIFIED",report)
