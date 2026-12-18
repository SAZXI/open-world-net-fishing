"""Compare two procedural resolutions of a stylized cast net."""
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


rope = swatch('Net | twine', (0.65, 0.43, 0.18))
weight = swatch('Net | weighted rim', (0.07, 0.15, 0.16))
floor = swatch('Study floor', (0.21, 0.29, 0.30))


def build_net(name, center, sectors, bands, sides):
    vertices, faces, colors = [], [], []
    center = Vector(center)

    def tube(points, radius, material=0, closed=False):
        pts = [Vector(p) + center for p in points]
        start = len(vertices)
        for i, p in enumerate(pts):
            prev = pts[(i-1) % len(pts)] if closed or i else pts[0]
            nxt = pts[(i+1) % len(pts)] if closed or i < len(pts)-1 else pts[-1]
            tangent = (nxt-prev).normalized()
            ref = Vector((0,0,1)) if abs(tangent.z) < 0.95 else Vector((0,1,0))
            u = tangent.cross(ref).normalized()
            v = tangent.cross(u).normalized()
            for j in range(sides):
                a = 2*math.pi*j/sides
                vertices.append(tuple(p + radius*(u*math.cos(a)+v*math.sin(a))))
        count = len(pts) if closed else len(pts)-1
        for i in range(count):
            nxt = (i+1) % len(pts)
            for j in range(sides):
                k = (j+1) % sides
                faces.append((start+i*sides+j, start+i*sides+k,
                              start+nxt*sides+k, start+nxt*sides+j))
                colors.append(material)
        if not closed:
            faces.extend([tuple(start+j for j in reversed(range(sides))),
                          tuple(start+(len(pts)-1)*sides+j for j in range(sides))])
            colors.extend([material, material])

    def point(r, angle):
        z = 0.09 + 1.05*(1-r/2)**1.35
        return Vector((r*math.cos(angle), r*math.sin(angle), z))

    rings = []
    for k in range(bands+1):
        r = 0.12 + 1.88*k/bands
        offset = (k % 2)*math.pi/sectors
        ring = [point(r, 2*math.pi*i/sectors + offset) for i in range(sectors)]
        rings.append(ring)
    for k in range(bands):
        for i in range(sectors):
            # Offset rows connect to two neighbors, forming diamond openings.
            neighbors = (i, (i-1) % sectors) if k % 2 == 0 else (i, (i+1) % sectors)
            for j in neighbors:
                a, b = rings[k][i], rings[k+1][j]
                tube([a, (a+b)/2, b], 0.018)
    tube(rings[0], 0.035, 0, True)
    tube(rings[-1], 0.045, 1, True)
    for p in rings[-1]:
        tube([p+Vector((0,0,-.06)), p+Vector((0,0,.045))], 0.065, 1)

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    mesh.materials.append(rope)
    mesh.materials.append(weight)
    for poly, index in zip(mesh.polygons, colors):
        poly.material_index = index
    mesh.calc_loop_triangles()
    print(name, 'triangles', len(mesh.loop_triangles), flush=True)
    return obj


build_net('A | simplified net', (-2.4,0,0), 8, 3, 5)
build_net('B | detailed net', (2.4,0,0), 16, 6, 6)
bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.name = 'Presentation floor'
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(0,-12,10))
camera = bpy.context.object
camera.rotation_euler = (Vector((0,0,0.45))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 10
scene = bpy.context.scene
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.studio_light = 'paint.sl'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = 'Standard'
scene.render.resolution_x = 1600
scene.render.resolution_y = 900
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.render.filepath = str(OUT / 'net_comparison.png')
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
    if area.type == 'VIEW_3D':
        area.spaces.active.shading.color_type = 'MATERIAL'
        view = area.spaces.active.region_3d
        view.view_rotation = camera.rotation_euler.to_quaternion()
        view.view_location = (0,0,0.45)
        view.view_distance = 11
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'net_lesson.blend'))
bpy.ops.render.render(write_still=True)
