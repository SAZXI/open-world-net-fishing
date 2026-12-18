"""Build an illustrative, length-preserving fish swimming study in Blender 5.3."""
import bpy
import math
from pathlib import Path
from mathutils import Vector
from bpy_extras.anim_utils import action_get_channelbag_for_slot

OUT = Path(__file__).resolve().parent
TAU = 2 * math.pi
LENGTH = 3.6
STEPS = 160
MODES = [
    ("Eel-like", -2.0, .58, .25, 1.0, (.18, .72, .70, 1)),
    ("Carangiform", 0, .92, 0, 2.2, (.95, .57, .20, 1)),
    ("Thunniform", 2.0, 1.12, 0, 5.0, (.36, .58, .95, 1)),
]


def centerline(phase, strength, base, power):
    """Integrate unit tangents along the body so sampled segment lengths stay fixed."""
    points = [(1.7, 0.0)]
    for i in range(STEPS):
        s = (i + .5) / STEPS
        amplitude = strength * (base + (1 - base) * s ** power)
        angle = amplitude * math.sin(TAU * (.72 * s - phase))
        x, y = points[-1]
        points.append((x - LENGTH / STEPS * math.cos(angle),
                       y + LENGTH / STEPS * math.sin(angle)))
    return points


def surface_point(line, s, lateral, vertical):
    u = max(0, min(STEPS - 1e-8, s * STEPS))
    i, f = int(u), u % 1
    a, b = line[i], line[i + 1]
    x, y = a[0] * (1-f) + b[0] * f, a[1] * (1-f) + b[1] * f
    dx, dy = b[0]-a[0], b[1]-a[1]
    length = math.hypot(dx, dy)
    return (x + dy / length * lateral, y - dx / length * lateral, vertical)


def topology():
    # Each entry stores longitudinal position, lateral offset and vertical offset.
    verts, faces = [], []
    rings, sides = 37, 12
    for i in range(rings):
        u = i / (rings - 1)
        radius = max(.012, math.sin(math.pi * u) ** .72)
        for j in range(sides):
            a = TAU * j / sides
            verts.append((.84*u, .29*radius*math.cos(a), .39*radius*math.sin(a)))
    for i in range(rings-1):
        for j in range(sides):
            a, b = i*sides+j, i*sides+(j+1)%sides
            faces.append((a, b, b+sides, a+sides))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple((rings-1)*sides+j for j in range(sides)))
    def fin(coords, polygons):
        offset = len(verts)
        verts.extend(coords)
        faces.extend(tuple(offset+j for j in face) for face in polygons)
    # Caudal fin in the vertical plane, dorsal fin and paired pectoral fins.
    fin([(.81,0,0),(1,0,.52),(.95,0,0),(1,0,-.52)],
        [(0,1,2),(0,2,3)])
    fin([(.30,0,.29),(.48,0,.68),(.65,0,.23)],[(0,1,2)])
    for sign in (-1,1):
        fin([(.25,sign*.18,-.05),(.48,sign*.65,-.23),
             (.47,sign*.18,-.13)],[(0,1,2)])
    return verts, faces


def pose_vertices(spec, phase):
    _, _, strength, base, power, _ = spec
    line = centerline(phase, strength, base, power)
    coords, _ = topology()
    return [surface_point(line, *v) for v in coords]


def material(name, rgba):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = rgba
    return mat


def build_fish(spec):
    name, row, _, _, _, color = spec
    coords, faces = topology()
    poses = [pose_vertices(spec, n/12) for n in range(12)]
    mesh = bpy.data.meshes.new(name + " mesh")
    mesh.from_pydata(poses[0], [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.location = (.4,row,0)
    obj.data.materials.append(material(name + " color", color))
    for poly in mesh.polygons:
        poly.use_smooth = True
    obj.shape_key_add(name="Basis")
    for n in range(1,12):
        key = obj.shape_key_add(name="Phase %02d" % n)
        for point, co in zip(key.data, poses[n]):
            point.co = co
        for frame_index in range(13):
            key.value = 1.0 if frame_index == n else 0.0
            key.keyframe_insert(data_path="value", frame=1+2*frame_index)
    anim = mesh.shape_keys.animation_data
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    for curve in bag.fcurves:
        for point in curve.keyframe_points:
            point.interpolation = 'LINEAR'
    return obj


def label(text, x, y, size, mat):
    curve = bpy.data.curves.new("Label " + text, 'FONT')
    curve.body = text
    curve.size = size
    obj = bpy.data.objects.new("Label " + text, curve)
    bpy.context.collection.objects.link(obj)
    obj.location = (x,y,1)
    obj.data.materials.append(mat)


def main():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    for spec in MODES:
        build_fish(spec)
    white = material("Text", (.80,.88,.95,1))
    for name,row,*_ in MODES:
        label(name,-4.6,row,.30,white)
    label("SWIMMING WAVES",-4.6,3.25,.34,white)
    cam_data = bpy.data.cameras.new("Study camera")
    cam = bpy.data.objects.new("Study camera",cam_data)
    bpy.context.collection.objects.link(cam)
    cam.location = (0,-9,18)
    cam.rotation_euler = (Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam_data.type = 'ORTHO'
    cam_data.ortho_scale = 10
    scene.camera = cam
    scene.frame_start, scene.frame_end = 1, 24
    scene.render.engine = 'BLENDER_WORKBENCH'
    scene.display.shading.light = 'STUDIO'
    scene.display.shading.color_type = 'MATERIAL'
    scene.display.shading.background_type = 'WORLD'
    scene.world.color = (.025,.045,.075)
    scene.render.resolution_x, scene.render.resolution_y = 1200, 900
    scene.render.resolution_percentage = 100
    scene.frame_set(1)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "swim_wave_study.blend"))


if __name__ == '__main__':
    main()
