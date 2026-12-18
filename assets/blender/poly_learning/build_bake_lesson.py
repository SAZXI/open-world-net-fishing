"""Bake a detailed plank's normals onto a low-poly plank and compare shading."""
import bpy
import math
import numpy as np
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 1

# Build a closed high-resolution plank with shallow curved grain grooves.
nx, ny = 97, 65
verts, faces = [], []
for j in range(ny):
    y = -.4 + .8*j/(ny-1)
    for i in range(nx):
        x = -1.1 + 2.2*i/(nx-1)
        wave = math.sin(2*math.pi*(y*7 + .20*math.sin(x*3)))
        groove = max(0, wave)**5
        verts.append((x,y,.12-.015*groove))
for j in range(ny-1):
    for i in range(nx-1):
        a = j*nx+i
        faces.append((a,a+1,a+1+nx,a+nx))
edge = (list(range(nx)) + [j*nx+nx-1 for j in range(1,ny)] +
        [(ny-1)*nx+i for i in range(nx-2,-1,-1)] + [j*nx for j in range(ny-2,0,-1)])
bottom = []
for index in edge:
    x,y,_ = verts[index]
    bottom.append(len(verts))
    verts.append((x,y,-.12))
for i,a in enumerate(edge):
    j = (i+1) % len(edge)
    faces.append((edge[j],a,bottom[i],bottom[j]))
faces.append(tuple(reversed(bottom)))
mesh = bpy.data.meshes.new('High plank surface')
mesh.from_pydata(verts, [], faces)
mesh.update()
high = bpy.data.objects.new('Source | carved plank', mesh)
scene.collection.objects.link(high)

bpy.ops.mesh.primitive_cube_add()
low = bpy.context.object
low.name = 'Low | baked plank'
low.scale = (1.1,.4,.12)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(island_margin=.025)
bpy.ops.object.mode_set(mode='OBJECT')

mat = bpy.data.materials.new('Wood | baked normal')
mat.use_nodes = True
shader = mat.node_tree.nodes.get('Principled BSDF')
shader.inputs['Base Color'].default_value = (.48,.25,.11,1)
shader.inputs['Roughness'].default_value = .78
low.data.materials.append(mat)
normal = bpy.data.images.new('Plank | tangent normal', width=512, height=512, alpha=False)
normal.colorspace_settings.name = 'Non-Color'
tex = mat.node_tree.nodes.new('ShaderNodeTexImage')
tex.image = normal
for node in mat.node_tree.nodes:
    node.select = False
tex.select = True
mat.node_tree.nodes.active = tex

bpy.ops.object.select_all(action='DESELECT')
high.select_set(True)
low.select_set(True)
bpy.context.view_layer.objects.active = low
bpy.ops.object.bake(type='NORMAL', use_selected_to_active=True,
                    cage_extrusion=.04, max_ray_distance=.10, margin=16)
pixels = np.empty(512*512*4, dtype=np.float32)
normal.pixels.foreach_get(pixels)
assert np.isfinite(pixels).all() and pixels[0::4].std() > .01, 'Normal map lacks detail'
normal.filepath_raw = str(OUT / 'plank_normal.png')
normal.file_format = 'PNG'
normal.save()
normal.pack()

normal_node = mat.node_tree.nodes.new('ShaderNodeNormalMap')
mat.node_tree.links.new(tex.outputs['Color'], normal_node.inputs['Color'])
mat.node_tree.links.new(normal_node.outputs['Normal'], shader.inputs['Normal'])

# Move the high mesh to a separate scene and compare identical low meshes.
source_scene = bpy.data.scenes.new('High detail source')
scene.collection.objects.unlink(high)
source_scene.collection.objects.link(high)
plain = low.copy()
plain.data = low.data.copy()
scene.collection.objects.link(plain)
plain.name = 'Low | plain plank'
plain_mat = bpy.data.materials.new('Wood | plain')
plain_mat.use_nodes = True
plain_shader = plain_mat.node_tree.nodes.get('Principled BSDF')
plain_shader.inputs['Base Color'].default_value = (.48,.25,.11,1)
plain_shader.inputs['Roughness'].default_value = .78
plain.data.materials.clear()
plain.data.materials.append(plain_mat)
plain.location.y = -.62
low.location.y = .62

bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.13))
bpy.context.object.name = 'Presentation floor'
floor = bpy.data.materials.new('Study floor')
floor.use_nodes = True
floor.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value = (.21,.29,.30,1)
bpy.context.object.data.materials.append(floor)
bpy.ops.object.light_add(type='SUN')
sun = bpy.context.object
sun.rotation_euler = tuple(math.radians(a) for a in (65,-20,-30))
sun.data.energy = 3
sun.data.angle = math.radians(5)
bpy.ops.object.camera_add(location=(3,-5,4))
camera = bpy.context.object
camera.rotation_euler = (Vector((0,0,0))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 4.7
scene.camera = camera
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 1200, 850
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'plank_bake_comparison.png')
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'plank_bake_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Normal bake saved and compared', flush=True)
