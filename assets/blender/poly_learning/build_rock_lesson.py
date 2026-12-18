"""Build a separate, reproducible low-poly rock lesson in Blender 5.3."""
import bpy
import math
import random
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    return mat


stone = material('Stone | warm slate', (0.43, 0.48, 0.46))
light_stone = material('Stone | sunlit seam', (0.61, 0.54, 0.42))
ground = material('Study floor', (0.21, 0.29, 0.30))


def rock(name, location, size, seed, mat, tilt=0.0):
    rng = random.Random(seed)
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2)
    obj = bpy.context.object
    obj.name = name
    for vertex in obj.data.vertices:
        p = vertex.co.copy()
        irregularity = rng.uniform(0.87, 1.13)
        p.x *= irregularity * size[0]
        p.y *= irregularity * size[1]
        p.z = max(-0.62, p.z * irregularity) * size[2]
        p.z += tilt * p.x
        vertex.co = p
    obj.data.update()
    for face in obj.data.polygons:
        face.use_smooth = False
    obj.location = location
    obj.data.materials.append(mat)
    return obj


# The bottom of each main shape touches the study floor at z = 0.
rock('01 Tall | main form', (-4, 0, 0.62 * 2.25), (0.95, 0.85, 2.25), 7, stone)
rock('02 Wide | main form', (0, 0, 0.62 * 0.95), (1.8, 1.1, 0.95), 15, stone)
rock('03 Layered | lower slab', (4.2, 0, 0.62 * 0.8), (1.45, 1.05, 0.8), 23, stone)
rock('03 Layered | upper slab', (4.05, 0.05, 1.15), (1.18, 0.85, 0.58), 31, light_stone, 0.08)

bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(ground)

bpy.ops.object.camera_add(location=(0, -19, 10))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, 0.9)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 15
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1440
scene.render.resolution_y = 800
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'rock_lesson.png')
bpy.ops.object.select_all(action='DESELECT')
for obj in scene.objects:
    if obj.name.startswith('01 Tall'):
        obj.select_set(True)
        bpy.context.view_layer.objects.active = obj
bpy.context.preferences.filepaths.save_version = 0
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0, 0, 0.9)
        view.view_distance = 14
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'rock_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Rock lesson saved and rendered', flush=True)
