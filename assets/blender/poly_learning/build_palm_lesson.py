"""Build a faceted palm from a bent trunk and closed, ridged leaf sections."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


def swatch(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    return mat


bark = swatch('Bark | warm', (0.40, 0.23, 0.11))
scar = swatch('Bark | leaf scars', (0.27, 0.15, 0.07))
leaf = swatch('Leaf | upper', (0.20, 0.48, 0.16))
ridge = swatch('Leaf | ridge', (0.32, 0.58, 0.20))
under = swatch('Leaf | underside', (0.10, 0.30, 0.12))
floor = swatch('Study floor', (0.21, 0.29, 0.30))


def closed_rings(name, rings, materials, side_colors):
    n = len(rings[0])
    vertices = [tuple(p) for ring in rings for p in ring]
    faces = [tuple(reversed(range(n)))]
    colors = [0]
    for r in range(len(rings) - 1):
        for i in range(n):
            j = (i + 1) % n
            faces.append((r*n+i, r*n+j, (r+1)*n+j, (r+1)*n+i))
            colors.append(side_colors(r, i))
    faces.append(tuple((len(rings)-1)*n+i for i in range(n)))
    colors.append(0)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for mat in materials:
        mesh.materials.append(mat)
    for poly, color in zip(mesh.polygons, colors):
        poly.material_index = color
        poly.use_smooth = False
    return obj


trunk_rings = []
for level in range(13):
    t = level / 12
    center = Vector((0.55*t*t, 0.12*math.sin(t*math.pi), 3.25*t))
    radius = 0.27*(1-t) + 0.13*t
    # Alternate slight ridges to suggest the scars left by old fronds.
    radius *= 1.06 if level % 2 == 0 else 0.96
    trunk_rings.append([center + Vector((radius*math.cos(2*math.pi*i/10),
                                          radius*math.sin(2*math.pi*i/10), 0))
                        for i in range(10)])
closed_rings('Palm | curved trunk', trunk_rings, [bark, scar],
             lambda r, i: 1 if r % 3 == 0 else 0)

crown = Vector((0.55, 0, 3.22))
for k in range(7):
    angle = 2*math.pi*k/7 + 0.18
    forward = Vector((math.cos(angle), math.sin(angle), 0))
    right = Vector((math.sin(angle), -math.cos(angle), 0))
    length = [1.65, 1.85, 1.55, 1.75, 1.62, 1.9, 1.58][k]
    rings = []
    for step in range(9):
        t = step / 8
        center = crown + forward*(length*t)
        center.z += 0.70*math.sin(math.pi*t) - 0.52*t
        width = max(0.012, 0.34*math.sin(math.pi*t)**0.75)
        if step in (3, 5, 7):
            width *= 0.78
        height = max(0.008, width*0.24)
        # Cross-section order follows the frond's forward direction.
        rings.append([center + Vector((0, 0, height)), center + right*width,
                      center - Vector((0, 0, height*0.35)), center - right*width])
    closed_rings(f'Palm | frond {k+1:02}', rings, [leaf, ridge, under],
                 lambda r, i: (1, 2, 2, 0)[i])

bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(6, -9, 6))
camera = bpy.context.object
camera.rotation_euler = (Vector((0.4, 0, 1.8)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 7.2
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1000
scene.render.resolution_y = 1000
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'palm_lesson.png')
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0.4, 0, 1.8)
        view.view_distance = 8
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'palm_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Palm lesson saved and rendered', flush=True)
