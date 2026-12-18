"""Build a hollow rowboat hull from stations, with a transom and seats."""
import bpy
import bmesh
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)


def swatch(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    return mat


paint = swatch('Hull | teal paint', (0.08,0.32,0.33))
wood = swatch('Wood | interior', (0.48,0.26,0.12))
trim = swatch('Wood | rim and seats', (0.66,0.39,0.19))
floor = swatch('Study floor', (0.21,0.29,0.30))


def loft(name, rings, mats, section_colors):
    n = len(rings[0])
    vertices = [tuple(p) for ring in rings for p in ring]
    faces = [tuple(reversed(range(n)))]
    colors = [0]
    for r in range(len(rings)-1):
        for i in range(n):
            j = (i+1) % n
            faces.append((r*n+i, r*n+j, (r+1)*n+j, (r+1)*n+i))
            colors.append(section_colors[i])
    faces.append(tuple((len(rings)-1)*n+i for i in range(n)))
    colors.append(0)
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    for mat in mats:
        mesh.materials.append(mat)
    for face, color in zip(mesh.polygons, colors):
        face.material_index = color
    bm = bmesh.new()
    bm.from_mesh(mesh)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return obj


# Each station is x, half-width, keel height, and gunwale height.
stations = [(-1.65,.09,-.03,.49),(-1.32,.34,-.19,.46),(-.88,.55,-.28,.42),
            (-.35,.68,-.32,.40),(.25,.70,-.31,.40),(.83,.66,-.27,.42),
            (1.43,.57,-.20,.46)]
hull_rings = []
for x, w, keel, top in stations:
    t = min(.065, w*.55)
    hull_rings.append([(x,-w,top),(x,-w*.8,keel+.20),(x,0,keel),
        (x,w*.8,keel+.20),(x,w,top),(x,w-t,top-.012),
        (x,(w-t)*.8,keel+.27),(x,0,keel+.08),
        (x,-(w-t)*.8,keel+.27),(x,-w+t,top-.012)])
loft('Boat | thick hull', hull_rings, [paint,wood,trim], [0,0,0,0,2,1,1,1,1,2])

# The transom closes the stern while leaving the cockpit open.
x, w, keel, top = stations[-1]
outline = [(-w,top),(-w*.8,keel+.20),(0,keel),(w*.8,keel+.20),(w,top)]
loft('Boat | transom', [[(xx,y,z) for y,z in outline] for xx in (x-.08,x+.015)],
     [paint,wood], [1]*len(outline))

for side in (-1,1):
    rings = []
    for x,w,keel,top in stations:
        y = side*w
        rings.append([(x,y-.035,top-.025),(x,y+.035,top-.025),
                      (x,y+.035,top+.045),(x,y-.035,top+.045)])
    loft('Boat | gunwale rail', rings, [trim], [0,0,0,0])


def board(name, center, dims):
    bpy.ops.mesh.primitive_cube_add(location=center)
    obj = bpy.context.object
    obj.name = name
    obj.scale = Vector(dims)/2
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(trim)
    mod = obj.modifiers.new('Chamfer', 'BEVEL')
    mod.width = .025
    mod.segments = 1


board('Boat | forward seat', (-.79,0,.24), (.28,.88,.10))
board('Boat | aft seat', (.62,0,.24), (.30,1.16,.10))
for x, y in ((-.79,.38),(.62,.52)):
    for side in (-1,1):
        board('Boat | seat support', (x,side*y,.15), (.26,.09,.14))

bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.35))
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(4,-7,4.5))
camera = bpy.context.object
camera.rotation_euler = (Vector((0,0,.1))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 5.2
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1400
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'rowboat_lesson.png')
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0,0,.1)
        view.view_distance = 5.5
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'rowboat_lesson.blend'))
bpy.ops.render.render(write_still=True)
