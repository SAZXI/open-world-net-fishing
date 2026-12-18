"""Build a three-way squash and stretch comparison in Blender 5.3."""
import bpy
import math
from pathlib import Path
from mathutils import Vector
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 121
scene.render.fps = 60
radius = 0.38

def smoothstep(a, b, x):
    t = min(1.0, max(0.0, (x-a)/(b-a)))
    return t*t*(3-2*t)

def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    return mat

def mesh_object(name, vertices, faces, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

def sphere_geometry():
    n, rings = 32, 16
    vertices = [(0, 0, -radius)]
    for j in range(1, rings):
        phi = -math.pi/2 + math.pi*j/rings
        for i in range(n):
            theta = 2*math.pi*i/n
            vertices.append((radius*math.cos(phi)*math.cos(theta),
                             radius*math.cos(phi)*math.sin(theta),
                             radius*math.sin(phi)))
    top = len(vertices)
    vertices.append((0, 0, radius))
    faces = [(0, 1+(i+1)%n, 1+i) for i in range(n)]
    for j in range(rings-2):
        a, b = 1+j*n, 1+(j+1)*n
        faces.extend((a+i, a+(i+1)%n, b+(i+1)%n, b+i) for i in range(n))
    a = 1+(rings-2)*n
    faces.extend((a+i, a+(i+1)%n, top) for i in range(n))
    return vertices, faces

verts, faces = sphere_geometry()
variants = [
    ("Rigid", -1.7, (0.24, 0.54, 0.82)),
    ("Scale only", 0.0, (0.95, 0.39, 0.14)),
    ("Volume preserved", 1.7, (0.16, 0.72, 0.46)),
]
for name, x, color in variants:
    ball = mesh_object(name, verts, faces, material(name, color))
    for poly in ball.data.polygons:
        poly.use_smooth = True
    for frame in range(1, 122):
        phase = ((frame-1) % 60)/60
        d = min(phase, 1-phase)
        u = min(1.0, max(0.0, (phase-0.08)/0.84))
        height = 4*1.9*u*(1-u)
        compression = 1-smoothstep(0, 0.12, d)
        stretch = smoothstep(0.07, 0.17, d)*(1-smoothstep(0.26, 0.48, d))
        vertical = 1 if name == "Rigid" else 1-0.42*compression+0.28*stretch
        lateral = 1/math.sqrt(vertical) if name == "Volume preserved" else 1
        ball.scale = (lateral, lateral, vertical)
        ball.location = (x, 0, height+radius*vertical)
        ball.keyframe_insert(data_path="scale", frame=frame)
        ball.keyframe_insert(data_path="location", frame=frame)
    ad = ball.animation_data
    bag = anim_utils.action_get_channelbag_for_slot(ad.action, ad.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"

floor_mat = material("Ground", (0.14, 0.18, 0.23))
mesh_object("Ground", [(-30,-30,0),(30,-30,0),(30,30,0),(-30,30,0)], [(0,1,2,3)], floor_mat)
label_mat = material("Labels", (0.85, 0.9, 0.95))
for name, x, _ in variants:
    curve = bpy.data.curves.new(name+" label", "FONT")
    curve.body = name
    curve.align_x = "CENTER"
    curve.size = 0.21
    obj = bpy.data.objects.new(name+" label", curve)
    scene.collection.objects.link(obj)
    obj.location = (x, -0.85, 0.035)
    obj.data.materials.append(label_mat)

camera_data = bpy.data.cameras.new("Study camera")
camera = bpy.data.objects.new("Study camera", camera_data)
scene.collection.objects.link(camera)
camera.location = (0, -10, 7)
camera.rotation_euler = (Vector((0, 0, 1.1))-camera.location).to_track_quat("-Z", "Y").to_euler()
camera_data.type = "ORTHO"
camera_data.ortho_scale = 6.5
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.light = "STUDIO"
scene.display.shading.show_shadows = True
scene.render.resolution_x, scene.render.resolution_y = 1000, 650
scene.render.resolution_percentage = 100
scene.frame_set(1)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces.active.shading.color_type = "MATERIAL"
        area.spaces.active.region_3d.view_perspective = "CAMERA"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"squash_stretch_study.blend"))
