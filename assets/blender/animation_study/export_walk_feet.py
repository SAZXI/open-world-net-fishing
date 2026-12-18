"""Export sampled ankle and toe positions in the root runtime's space."""
import bpy
import json
from pathlib import Path
from mathutils import Matrix

out = Path(__file__).resolve().parent
track = json.loads((out/"walk_root_track.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
rig = bpy.data.objects["In-place walk"]
def planar(row):
    return Matrix.Translation((row["x"],row["y"],0)) @ Matrix.Rotation(row["yaw"],4,"Z")
origin = planar(track["samples"][0]).inverted()
frames = []
for row in track["samples"]:
    scene.frame_set(row["frame"])
    evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
    transform = origin @ planar(row)
    feet = {}
    for side in ("l","r"):
        foot = evaluated.pose.bones[side+"foot"]
        toes = evaluated.pose.bones[side+"toes"]
        thigh = evaluated.pose.bones[side+"femur"]
        shin = evaluated.pose.bones[side+"tibia"]
        feet[side] = {"hip":list(transform @ thigh.head),"knee":list(transform @ shin.head),
                      "ankle":list(transform @ foot.head),
                      "toe":list(transform @ toes.tail)}
    frames.append(feet)
(out/"walk_feet_samples.json").write_text(json.dumps({"fps":track["fps"],"frames":frames}),encoding="utf-8")
for side in ("l","r"):
    for point in ("ankle","toe"):
        heights = [f[side][point][2] for f in frames]
        print("FOOT_HEIGHT",side,point,min(heights),max(heights))
