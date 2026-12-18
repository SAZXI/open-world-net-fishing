"""Verify the saved study after reopening it in Blender."""
import bpy
from mathutils import Vector

scene = bpy.context.scene
assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1, 48, 24)
fish = bpy.data.objects["03 | Skinned fish"]
rig = bpy.data.objects["03 | Fish rig"]
assert fish.modifiers["Spine deformation"].object == rig
assert len(rig.pose.bones) == 4
assert all(abs(sum(g.weight for g in v.groups) - 1) < 1e-5 for v in fish.data.vertices)

def vertices(frame):
    scene.frame_set(frame)
    evaluated = fish.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    points = [evaluated.matrix_world @ v.co for v in mesh.vertices]
    evaluated.to_mesh_clear()
    return points

start, moving, end = vertices(1), vertices(13), vertices(49)
seam = max((a-b).length for a,b in zip(start,end))
deformation = max((a-b).length for a,b in zip(start,moving))
assert seam < 1e-5 and deformation > 0.02, (seam, deformation)
ball = bpy.data.objects["01 | Ball"]
scene.frame_set(1)
low = ball.location.z
scene.frame_set(13)
high = ball.location.z
assert high > low + 1
scene.frame_set(1)
print(f"Saved study verified. Seam {seam:.8f}, deformation {deformation:.4f}, ball rise {high-low:.4f}")
