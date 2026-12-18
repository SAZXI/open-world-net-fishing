"""Build a grid-aligned dock kit and assemble an L-shaped pier from linked meshes."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
scene = bpy.context.scene
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


def swatch(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    return mat


palette = [swatch('Dock | planks', (.47,.27,.13)),
           swatch('Dock | light planks', (.57,.34,.17)),
           swatch('Dock | beams', (.24,.13,.07))]
water = swatch('Study water', (.10,.37,.42))


def tile(name, length, corner=False, end=False):
    vertices, faces, colors = [], [], []

    def box(center, dims, color):
        x,y,z = center
        a,b,c = (v/2 for v in dims)
        start = len(vertices)
        vertices.extend([(x-a,y-b,z-c),(x+a,y-b,z-c),(x+a,y+b,z-c),(x-a,y+b,z-c),
                         (x-a,y-b,z+c),(x+a,y-b,z+c),(x+a,y+b,z+c),(x-a,y+b,z+c)])
        sides = [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        faces.extend(tuple(start+i for i in face) for face in sides)
        colors.extend([color]*6)

    count = round(length/(1.6/6))
    pitch = length/count
    for i in range(count):
        box((-length/2 + (i+.5)*pitch, 0, -.045), (pitch-.018,1.6,.09),
            1 if i % 4 == 1 else 0)
    for y in (-.55,.55):
        box((0,y,-.17), (length,.14,.16), 2)
    if corner:
        for x in (-.55,.55):
            box((x,0,-.19), (.14,1.6,.16), 2)
    if end:
        for y in (-.58,.58):
            box((.60,y,-.52), (.18,.18,1.44), 2)

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    for mat in palette:
        mesh.materials.append(mat)
    for face, index in zip(mesh.polygons, colors):
        face.material_index = index
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    mod = obj.modifiers.new('Plank chamfers', 'BEVEL')
    mod.width = .012
    mod.segments = 1
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    baked = bpy.data.meshes.new_from_object(obj.evaluated_get(deps), depsgraph=deps)
    obj.modifiers.clear()
    obj.data = baked
    return obj


straight = tile('Dock | straight source', 3.2)
corner = tile('Dock | corner source', 1.6, corner=True)
end = tile('Dock | end source', 1.6, end=True)

# Keep editable source meshes in a separate scene, with origins at tile centers.
kit = bpy.data.scenes.new('Dock kit pieces')
for obj, x in zip((straight, corner, end), (-4,0,4)):
    scene.collection.objects.unlink(obj)
    kit.collection.objects.link(obj)
    obj.location.x = x


def place(source, name, xy, angle=0):
    obj = bpy.data.objects.new(name, source.data)
    scene.collection.objects.link(obj)
    obj.location = (*xy, 0)
    obj.rotation_euler.z = angle


place(corner, 'Dock | corner', (0,0))
place(straight, 'Dock | west span', (-2.4,0))
place(straight, 'Dock | north span', (0,2.4), math.pi/2)
place(end, 'Dock | west end', (-4.8,0), math.pi)
place(end, 'Dock | north end', (0,4.8), math.pi/2)

bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.65))
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(water)
bpy.ops.object.camera_add(location=(9,-12,11))
camera = bpy.context.object
camera.rotation_euler = (Vector((-1.8,1.8,-.1))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 13
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x, scene.render.resolution_y = 1400, 1000
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'dock_kit.png')
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (-1.8,1.8,-.1)
        view.view_distance = 14
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'dock_kit_lesson.blend'))
bpy.ops.render.render(write_still=True)
