"""Build an editable fishing supply crate study in a fresh Blender process."""
import bpy
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


def swatch(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    return mat


wood = swatch('Wood | boards', (0.48, 0.25, 0.11))
frame = swatch('Wood | frame', (0.64, 0.37, 0.17))
floor = swatch('Study floor', (0.21, 0.29, 0.30))


def board(name, center, dimensions, mat, bevel=0.018):
    bpy.ops.mesh.primitive_cube_add(location=center)
    obj = bpy.context.object
    obj.name = name
    obj.scale = Vector(dimensions) / 2
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    mod = obj.modifiers.new('Single chamfer', 'BEVEL')
    mod.width = bevel
    mod.segments = 1
    return obj


for x in (-1.1, 1.1):
    for y in (-0.7, 0.7):
        board('Corner post', (x, y, 0.72), (0.18, 0.18, 1.44), frame)

for row in range(4):
    z = 0.24 + row * 0.31
    for y in (-0.72, 0.72):
        board('Long wall plank', (0, y, z), (2.06, 0.10, 0.26), wood)
    for x in (-1.12, 1.12):
        board('End wall plank', (x, 0, z), (0.10, 1.26, 0.26), wood)

for i in range(5):
    board('Base plank', ((i - 2) * 0.41, 0, 0.09), (0.40, 1.30, 0.12), wood)

for y in (-0.72, 0.72):
    board('Long rim', (0, y, 1.43), (2.48, 0.18, 0.15), frame)
for x in (-1.1, 1.1):
    board('End rim', (x, 0, 1.43), (0.18, 1.26, 0.15), frame)

start = Vector((-1.08, -0.84, 0.20))
end = Vector((1.08, -0.84, 1.28))
brace = board('Front diagonal brace', (start + end) / 2,
              ((end - start).length, 0.10, 0.14), frame)
brace.rotation_mode = 'QUATERNION'
brace.rotation_quaternion = (end - start).to_track_quat('X', 'Z')

bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(4.0, -6.5, 4.4))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, 0.7)) - camera.location).to_track_quat('-Z', 'Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 4.6
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1200
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'crate_lesson.png')
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0, 0, 0.7)
        view.view_distance = 5
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'crate_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Crate lesson saved and rendered', flush=True)
