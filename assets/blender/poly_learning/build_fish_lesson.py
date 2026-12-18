"""Build a generic rigged reef fish for study, independent of production fish rigs."""
import bpy
import bmesh
import math
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
parts = []


def swatch(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    return mat


back = swatch('Fish | deep teal', (0.06, 0.27, 0.28))
flank = swatch('Fish | golden flank', (0.76, 0.43, 0.12))
belly = swatch('Fish | cream belly', (0.83, 0.74, 0.49))
fin = swatch('Fish | coral fins', (0.68, 0.20, 0.07))
ink = swatch('Fish | dark eye', (0.025, 0.045, 0.045))
light = swatch('Fish | catchlight', (0.9, 0.88, 0.72))


def mesh_part(name, vertices, faces, mats, rigid=False):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    if bm.calc_volume(signed=True) < 0:
        bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
        bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    for mat in mats:
        mesh.materials.append(mat)
    parts.append((obj, rigid))
    return obj


def build_torso():
    # The first three sections turn inward to form the mouth recess and lip.
    profile = [(-1.04,.045,.05), (-1.15,.10,.12), (-1.10,.16,.19),
        (-.98,.22,.31), (-.83,.27,.41), (-.66,.31,.49), (-.49,.33,.53),
        (-.32,.34,.54), (-.15,.33,.51), (.02,.30,.45), (.19,.26,.37),
        (.36,.21,.28), (.53,.15,.19), (.70,.10,.12), (.84,.075,.09), (.94,.07,.085)]
    n = 14
    verts = []
    for x, width, height in profile:
        for i in range(n):
            a = 2*math.pi*i/n
            z = height*math.sin(a)
            verts.append((x, width*math.cos(a), z))
    faces = [tuple(reversed(range(n)))]
    colors = [3]
    for r in range(len(profile)-1):
        for i in range(n):
            j = (i+1) % n
            faces.append((r*n+i, r*n+j, (r+1)*n+j, (r+1)*n+i))
            z = math.sin(2*math.pi*(i+.5)/n)
            colors.append(3 if r == 0 else 0 if z > .55 else 2 if z < -.55 else 1)
    faces.append(tuple((len(profile)-1)*n+i for i in range(n)))
    colors.append(0)
    obj = mesh_part('Fish | torso and mouth', verts, faces, [back, flank, belly, ink])
    for poly, col in zip(obj.data.polygons, colors):
        poly.material_index = col


def ellipsoid(name, center, scale, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, location=center)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    parts.append((obj, True))


def build_head_and_mouth():
    # The mouth recess is integrated into the torso profile above.
    for side in (-1, 1):
        ellipsoid('Fish | eye socket', (-.81, side*.253, .13), (.15,.065,.15), back)
        ellipsoid('Fish | iris rim', (-.82, side*.298, .13), (.115,.052,.115), flank)
        ellipsoid('Fish | pupil', (-.84, side*.334, .13), (.080,.044,.080), ink)
        ellipsoid('Fish | catchlight', (-.865, side*.366, .16), (.025,.020,.025), light)


def blade(name, outline, thickness, mat):
    points = [Vector(p) for p in outline]
    normal = (points[1]-points[0]).cross(points[2]-points[0]).normalized()
    verts = [tuple(p + normal*sign*thickness/2) for sign in (-1, 1) for p in points]
    n = len(points)
    faces = [tuple(reversed(range(n))), tuple(range(n, 2*n))]
    faces += [(i, (i+1)%n, (i+1)%n+n, i+n) for i in range(n)]
    return mesh_part(name, verts, faces, [mat])


def build_operculum():
    for side in (-1, 1):
        outline = [(-.57,-.29),(-.50,-.15),(-.48,.10),(-.55,.31),
                   (-.52,.32),(-.44,.10),(-.46,-.16),(-.54,-.30)]
        obj = blade('Fish | gill collar', [surface_point(x, z, side) for x,z in outline], .018, back)
        parts[-1] = (obj, True)


def surface_point(x, z, side):
    # Approximate the flank surface between the adjacent torso sections.
    sections = [(-.66,.31,.49),(-.49,.33,.53),(-.32,.34,.54),
                (-.15,.33,.51),(.02,.30,.45),(.19,.26,.37),(.36,.21,.28)]
    for (a,wa,ha),(b,wb,hb) in zip(sections, sections[1:]):
        if a <= x <= b:
            t = (x-a)/(b-a)
            w, h = wa+(wb-wa)*t, ha+(hb-ha)*t
            return (x, side*(w*math.sqrt(max(0, 1-(z/h)**2))+.004), z)
    raise ValueError(x)


def build_fins():
    blade('Fish | tail fin', [(.84,0,-.08),(1.48,0,-.46),(1.35,0,0),
                              (1.48,0,.46),(.84,0,.08)], .075, fin)
    blade('Fish | dorsal fin', [(-.42,0,.47),(-.13,0,.82),(.36,0,.57),
                                 (.49,0,.20)], .055, fin)
    blade('Fish | anal fin', [(-.06,0,-.45),(.27,0,-.68),(.50,0,-.19)], .05, fin)
    for s in (-1, 1):
        blade('Fish | pectoral fin', [(-.42,s*.29,-.06),(-.17,s*.62,-.25),
              (.12,s*.45,-.29),(-.25,s*.28,-.23)], .045, fin)


def build_species_landmarks():
    # A narrow stripe on the flank serves as a simple identifying mark.
    for s in (-1, 1):
        obj = blade('Fish | flank mark', [surface_point(x,z,s) for x,z in
                    [(-.28,.02),(-.12,.10),(.23,.05),(-.08,-.03)]], .014, back)
        parts[-1] = (obj, False)


build_torso()
build_head_and_mouth()
build_operculum()
build_fins()
build_species_landmarks()

armature = bpy.data.armatures.new('Study spine')
rig = bpy.data.objects.new('Fish | study rig', armature)
bpy.context.collection.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for name, head, tail, parent in [('Spine_Head',-1.05,-.42,None),
        ('Spine_Mid',-.42,.30,'Spine_Head'), ('Spine_Tail',.30,1.45,'Spine_Mid')]:
    bone = armature.edit_bones.new(name)
    bone.head = (head,0,0)
    bone.tail = (tail,0,0)
    if parent:
        bone.parent = armature.edit_bones[parent]
        bone.use_connect = True
bpy.ops.object.mode_set(mode='OBJECT')
bpy.context.view_layer.update()
for obj, rigid in parts:
    groups = [obj.vertex_groups.new(name=n) for n in ('Spine_Head','Spine_Mid','Spine_Tail')]
    for v in obj.data.vertices:
        x = (obj.matrix_world @ v.co).x
        if rigid:
            weights = (1, 0, 0)
        elif x < -.42:
            t = max(0, min(1, (x+.65)/.23))
            weights = (1-t,t,0)
        elif x < .30:
            t = max(0, min(1, (x-.05)/.25))
            weights = (0,1-t,t)
        else:
            weights = (0,0,1)
        for group, weight in zip(groups, weights):
            if weight:
                group.add([v.index], weight, 'REPLACE')
    mod = obj.modifiers.new('Study spine deformation', 'ARMATURE')
    mod.object = rig

floor = swatch('Study floor', (0.21,0.29,0.30))
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.85))
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(-3,-7,3.5))
camera = bpy.context.object
camera.rotation_euler = (Vector((.1,0,0))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 4.3
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1400
scene.render.resolution_y = 800
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'fish_lesson.png')
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0,0,0)
        view.view_distance = 4.5
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'fish_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Fish lesson saved and rendered', flush=True)
