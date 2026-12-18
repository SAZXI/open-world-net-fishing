"""Build a faceted fishing marker buoy with its origin at the waterline."""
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


orange = swatch('01 | Signal orange', (0.85, 0.22, 0.055))
cream = swatch('02 | Marker stripe', (0.86, 0.75, 0.49))
dark = swatch('03 | Rubber and metal', (0.055, 0.12, 0.14))
floor = swatch('Study floor', (0.21, 0.29, 0.30))


def revolved_form(name, profile, sides, materials, bands):
    # Profile entries are (height, radius), ordered from bottom to top.
    vertices = [(radius * math.cos(2 * math.pi * i / sides),
                 radius * math.sin(2 * math.pi * i / sides), height)
                for height, radius in profile for i in range(sides)]
    faces = [tuple(reversed(range(sides)))]
    indices = [bands[0]]
    for ring in range(len(profile) - 1):
        for i in range(sides):
            j = (i + 1) % sides
            faces.append((ring * sides + i, ring * sides + j,
                          (ring + 1) * sides + j, (ring + 1) * sides + i))
            indices.append(bands[ring])
    faces.append(tuple((len(profile) - 1) * sides + i for i in range(sides)))
    indices.append(bands[-1])
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for mat in materials:
        mesh.materials.append(mat)
    for face, index in zip(mesh.polygons, indices):
        face.material_index = index
        face.use_smooth = False
    return obj


palette = [orange, cream, dark]
body = revolved_form('Buoy | float',
    [(-0.55, 0.12), (-0.45, 0.40), (-0.18, 0.62), (0.12, 0.62),
     (0.27, 0.51), (0.42, 0.32), (0.50, 0.17)],
    12, palette, [2, 0, 0, 1, 0, 0])
revolved_form('Buoy | mast collar', [(0.48, 0.19), (0.56, 0.19), (0.62, 0.11)],
              12, palette, [2, 2])
revolved_form('Buoy | mast', [(0.58, 0.075), (1.40, 0.075)], 8, palette, [2])
revolved_form('Buoy | daymark', [(1.32, 0.12), (1.44, 0.24), (1.66, 0.24),
                               (1.91, 0.035)], 8, palette, [2, 1, 0])

bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.56))
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(4, -6, 3.8))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, 0.65)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 3.5
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1000
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'buoy_lesson.png')
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active = body
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0, 0, 0.65)
        view.view_distance = 4
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'buoy_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Buoy lesson saved and rendered', flush=True)
