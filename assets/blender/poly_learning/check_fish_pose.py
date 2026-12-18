"""Check skin weights and render a bent pose without changing the saved study."""
import bpy
import math
from pathlib import Path

scene = bpy.context.scene
rig = bpy.data.objects['Fish | study rig']
parts = [o for o in scene.objects if o.type == 'MESH' and o.name.startswith('Fish |')]
for obj in parts:
    assert any(m.type == 'ARMATURE' and m.object == rig for m in obj.modifiers), obj.name
    for vertex in obj.data.vertices:
        assert abs(sum(g.weight for g in vertex.groups) - 1.0) < 1e-5, (obj.name, vertex.index)
    if 'eye socket' in obj.name or 'iris rim' in obj.name or 'pupil' in obj.name or 'catchlight' in obj.name:
        assert all(abs(rig_weight.weight - 1) < 1e-5 and
                   obj.vertex_groups[rig_weight.group].name == 'Spine_Head'
                   for vertex in obj.data.vertices for rig_weight in vertex.groups), obj.name


def evaluated_positions(obj):
    bpy.context.view_layer.update()
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    try:
        return [evaluated.matrix_world @ v.co for v in mesh.vertices]
    finally:
        evaluated.to_mesh_clear()


body = bpy.data.objects['Fish | torso and mouth']
rest = evaluated_positions(body)
for name, degrees in [('Spine_Mid', 12), ('Spine_Tail', 28)]:
    bone = rig.pose.bones[name]
    bone.rotation_mode = 'XYZ'
    bone.rotation_euler.z = math.radians(degrees)
posed = evaluated_positions(body)
movement = max((a-b).length for a,b in zip(rest, posed))
assert movement > 0.1, movement
print(f'Weights verified for {len(parts)} parts; maximum body displacement {movement:.3f}', flush=True)
scene.render.filepath = str(Path(__file__).resolve().parent / 'fish_bend.png')
bpy.ops.render.render(write_still=True)
