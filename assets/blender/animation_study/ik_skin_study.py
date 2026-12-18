"""Add two skin-weight variants to the standalone IK pole study."""
import bpy
import math
from pathlib import Path

scene = bpy.context.scene
rig = bpy.data.objects['IK pole study']
out = Path(__file__).resolve().parent
rings, sides = 33, 16
verts, faces = [], []
for i in range(rings):
    z = 1.6*(1-i/(rings-1))
    x = .18*(1-abs(z-.8)/.8)
    for j in range(sides):
        angle = math.tau*j/sides
        verts.append((x+.12*math.cos(angle), .12*math.sin(angle), z))
for i in range(rings-1):
    for j in range(sides):
        a, b = i*sides+j, i*sides+(j+1)%sides
        faces.append((a,b,b+sides,a+sides))

def skin(name, smooth):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.parent = rig
    upper, lower = obj.vertex_groups.new(name='Upper'), obj.vertex_groups.new(name='Lower')
    for i in range(rings):
        z = 1.6*(1-i/(rings-1))
        t = max(0, min(1, (z-.5)/.6))
        w = t*t*(3-2*t) if smooth else float(z >= .8)
        ids = list(range(i*sides,(i+1)*sides))
        upper.add(ids, w, 'REPLACE')
        lower.add(ids, 1-w, 'REPLACE')
    modifier = obj.modifiers.new('Armature skin', 'ARMATURE')
    modifier.object = rig
    return obj

smooth = skin('Limb - smooth weights', True)
rigid = skin('Limb - rigid weights', False)

def strain(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    values = []
    for i in range(rings-1):
        for j in range(sides):
            a, b = i*sides+j, (i+1)*sides+j
            rest = math.dist(verts[a], verts[b])
            length = (mesh.vertices[a].co-mesh.vertices[b].co).length
            values.append(abs(length/rest-1))
    evaluated.to_mesh_clear()
    return max(values)

samples = []
for frame in range(1, 50):
    scene.frame_set(frame)
    samples.append((strain(smooth), strain(rigid)))
print('SKIN STRAIN', {'smooth_max': max(x[0] for x in samples),
    'rigid_max': max(x[1] for x in samples), 'frames': len(samples)})
assert max(x[0] for x in samples) < max(x[1] for x in samples)
scene.frame_set(1)
rigid.hide_set(True)
rigid.hide_render = True
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'ik_skin_study.blend'))
