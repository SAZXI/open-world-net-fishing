"""Separate planar root travel from the recorded walk in a new scene."""
import bpy
import json
import math
from pathlib import Path
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parent
scene = bpy.context.scene
rig = bpy.data.objects["Recorded walk"]
root = rig.pose.bones["root"]
samples = []
previous_yaw = None
for frame in range(scene.frame_start,scene.frame_end+1):
    scene.frame_set(frame)
    matrix = root.matrix.copy()
    delta = matrix.to_quaternion() @ root.bone.matrix_local.to_quaternion().inverted()
    forward = delta @ Vector((0,-1,0))
    yaw = math.atan2(forward.x,-forward.y)
    if previous_yaw is not None:
        yaw = previous_yaw + math.atan2(math.sin(yaw-previous_yaw),math.cos(yaw-previous_yaw))
    previous_yaw = yaw
    x,y = matrix.translation.x,matrix.translation.y
    planar = Matrix.Translation((x,y,0)) @ Matrix.Rotation(yaw,4,"Z")
    samples.append((frame,x,y,yaw,planar.inverted() @ matrix))

# The original root keys are replaced at the same sample times.
root.rotation_mode = "QUATERNION"
previous_q = None
for frame,x,y,yaw,matrix in samples:
    root.matrix = matrix
    q = root.rotation_quaternion.copy()
    if previous_q is not None:
        q.make_compatible(previous_q)
    previous_q = q.copy()
    root.rotation_quaternion = q
    root.keyframe_insert(data_path="location",frame=frame,group="root")
    root.keyframe_insert(data_path="rotation_quaternion",frame=frame,group="root")
rig.name = "In-place walk"
rig.location = (0,0,0)
other = bpy.data.objects.get("Filtered walk | radius 4")
if other:
    other.hide_viewport = True
    other.hide_render = True
scene.frame_set(scene.frame_start)
track = {"fps":scene.render.fps,"space":"armature local, Blender Z up",
         "forward":[0,-1,0],"samples":[{"frame":f,"x":x,"y":y,"yaw":yaw}
            for f,x,y,yaw,_ in samples]}
(out/"walk_root_track.json").write_text(json.dumps(track,indent=2),encoding="utf-8")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"walk_in_place.blend"))
print("ROOT_TRACK_EXTRACTED",len(samples))
