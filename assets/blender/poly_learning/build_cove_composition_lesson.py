"""Compare two arrangements of the same assets on one shoreline study."""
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


sand = swatch('Shore | sand', (0.65, 0.51, 0.29))
soil = swatch('Shore | submerged rock', (0.27, 0.31, 0.26))
water = swatch('Water | study plane', (0.10, 0.42, 0.48))
backdrop = swatch('Backdrop', (0.21, 0.29, 0.30))


def load_asset(filename, prefix, name, normalize_rock=False):
    with bpy.data.libraries.load(str(OUT / filename)) as (source, target):
        target.objects = [n for n in source.objects if n.startswith(prefix)]
    collection = bpy.data.collections.new(name)
    for obj in target.objects:
        if normalize_rock:
            obj.location.x = 0
            obj.location.y = 0
        collection.objects.link(obj)
    assert len(collection.objects) > 0, name
    return collection


palm = load_asset('palm_lesson.blend', 'Palm |', 'Source | palm')
crate = load_asset('crate_lesson.blend', ('Corner post', 'Long wall plank', 'End wall plank',
    'Base plank', 'Long rim', 'End rim', 'Front diagonal brace'), 'Source | crate')
buoy = load_asset('buoy_lesson.blend', 'Buoy |', 'Source | buoy')
rock = load_asset('rock_lesson.blend', '02 Wide', 'Source | wide rock', True)


def shore_height(x, y):
    t = max(0.0, min(1.0, (y + 1.5 + 0.45*math.sin(x*0.8)) / 3.2))
    return -0.75 + 1.47 * t*t*(3-2*t)


# Closed terrain block with a sloped shore. Grid faces are intentionally broad.
nx, ny = 21, 17
vertices = []
for j in range(ny):
    y = -4 + 8*j/(ny-1)
    for i in range(nx):
        x = -5 + 10*i/(nx-1)
        vertices.append((x, y, shore_height(x, y)))
faces = []
for j in range(ny-1):
    for i in range(nx-1):
        a = j*nx+i
        faces.append((a, a+1, a+1+nx, a+nx))
top_count = len(faces)
boundary = (list(range(nx)) + [j*nx+nx-1 for j in range(1, ny)] +
            [((ny-1)*nx+i) for i in range(nx-2, -1, -1)] +
            [j*nx for j in range(ny-2, 0, -1)])
bottom = []
for index in boundary:
    x, y, _ = vertices[index]
    bottom.append(len(vertices))
    vertices.append((x, y, -1.05))
for i, a in enumerate(boundary):
    j = (i+1) % len(boundary)
    faces.append((boundary[j], a, bottom[i], bottom[j]))
faces.append(tuple(reversed(bottom)))
mesh = bpy.data.meshes.new('Shore terrain')
mesh.from_pydata(vertices, [], faces)
mesh.update()
terrain = bpy.data.objects.new('Shore terrain', mesh)
bpy.context.collection.objects.link(terrain)
mesh.materials.append(sand)
mesh.materials.append(soil)
for poly in mesh.polygons:
    poly.material_index = 0 if poly.index < top_count else 1

bpy.ops.mesh.primitive_cube_add(location=(0, 0, -0.015))
surface = bpy.context.object
surface.name = 'Water surface study'
surface.scale = (5, 4, 0.015)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
surface.data.materials.append(water)


def place(collection, asset, name, xyz, scale=1.0, angle=0.0):
    obj = bpy.data.objects.new(name, None)
    obj.instance_type = 'COLLECTION'
    obj.instance_collection = asset
    obj.empty_display_size = 0.18
    collection.objects.link(obj)
    obj.location = xyz
    obj.scale = (scale,)*3
    obj.rotation_euler.z = angle


clear = bpy.data.collections.new('A | clear route')
crowded = bpy.data.collections.new('B | crowded route')
bpy.context.scene.collection.children.link(clear)
bpy.context.scene.collection.children.link(crowded)

for layout in (clear, crowded):
    place(layout, palm, 'Palm anchor', (-2.7, 2.6, 0.72))
    place(layout, crate, 'Supply crate', (-0.7, 2.3, 0.72), 0.65, 0.15)
    place(layout, buoy, 'Water marker', (2.9, -2.8, 0), 0.8)

for layout, positions in ((clear, [(-4.1, 0.8), (-3.8, 1.6), (4.1, 0.7)]),
                          (crowded, [(-0.8, -0.7), (0.4, 0.0), (1.2, 0.7)])):
    for i, (x, y) in enumerate(positions):
        place(layout, rock, f'Rock {i+1}', (x, y, shore_height(x, y)),
              [0.55, 0.38, 0.48][i], [0.4, 1.8, 2.6][i])

bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -1.06))
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(backdrop)
bpy.ops.object.camera_add(location=(8, -12, 9))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, 1.1)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 19
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1500
scene.render.resolution_y = 1000
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
crowded.hide_render = True
crowded.hide_viewport = True
scene.render.filepath = str(OUT / 'cove_clear.png')
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0, 0, 1.1)
        view.view_distance = 19
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'cove_composition.blend'))
bpy.ops.render.render(write_still=True)
clear.hide_render = True
crowded.hide_render = False
crowded.hide_viewport = False
scene.render.filepath = str(OUT / 'cove_crowded.png')
bpy.ops.render.render(write_still=True)
print('Both composition comparisons rendered', flush=True)
