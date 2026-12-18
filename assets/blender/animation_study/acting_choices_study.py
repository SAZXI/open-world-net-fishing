"""Create two editable net-handoff performances from the authored study poses."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector
from bpy_extras.anim_utils import action_get_channelbag_for_slot

here = Path(__file__).resolve().parent
out = here / "acting_choices_study.blend"
if out.exists():
    raise FileExistsError(out)
data = json.loads((here / "acting_choices_cache.json").read_text(encoding="utf-8"))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.fps = data["fps"]
scene.frame_start, scene.frame_end = 1, len(data["eager"])


def material(name, rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    m.use_nodes = True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*rgb, 1)
    return m


eager = material("Eager | teal", (.035, .58, .46))
reluctant = material("Reluctant | amber", (.95, .43, .08))
skin = material("Skin", (.7, .42, .26))
receiver = material("Receiver", (.22, .30, .36))
gold = material("Net rim", (.86, .63, .19))
thread = material("Net thread", (.53, .43, .21))
dark = material("Eyes", (.025, .035, .04))
floor_mat = material("Floor", (.12, .16, .19))


def coord(p, offset, depth=0):
    return Vector((p[0] + offset, depth, p[1]))


def sphere(name, pos, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=pos)
    obj = bpy.context.object
    obj.name, obj.scale = name, scale
    obj.data.materials.append(mat)
    return obj


def segment(name, a, b, radius, mat):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=1, depth=1)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(mat)
    place(obj, a, b, radius)
    return obj


def place(obj, a, b, radius):
    a, b = Vector(a), Vector(b)
    d = b - a
    obj.location = (a + b) / 2
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = d.to_track_quat("Z", "Y")
    obj.scale = (radius, radius, d.length)


def key_object(obj, frame, paths):
    for path in paths:
        obj.keyframe_insert(data_path=path, frame=frame)


def linear(obj):
    if not obj.animation_data or not obj.animation_data.action:
        return
    anim = obj.animation_data
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"


def stage(variant, offset, cloth):
    samples = data[variant]
    p = samples[0]
    parts = {}
    specs = {
        "Torso": (p["hip"], p["shoulder"], .13, cloth, 0),
        "Neck": (p["shoulder"], p["head"], .055, skin, 0),
        "Upper arm": (p["arm"]["start"], p["arm"]["elbow"], .065, cloth, -.10),
        "Forearm": (p["arm"]["elbow"], p["arm"]["hand"], .052, skin, -.10),
        "Rear upper": (p["offArm"]["start"], p["offArm"]["elbow"], .06, cloth, .10),
        "Rear lower": (p["offArm"]["elbow"], p["offArm"]["hand"], .05, skin, .10),
    }
    for i, leg in enumerate(p["legs"]):
        depth = -.07 if i == 0 else .07
        specs[f"Thigh {i}"] = (leg["hip"], leg["knee"], .09, cloth, depth)
        specs[f"Shin {i}"] = (leg["knee"], leg["foot"], .065, cloth, depth)
    for name, (a, b, radius, mat, depth) in specs.items():
        parts[name] = (segment(variant + " | " + name, coord(a, offset, depth), coord(b, offset, depth), radius, mat),
                       radius, depth)
    head = sphere(variant + " | Head", coord(p["head"], offset), (.17, .15, .17), skin)
    eye = sphere(variant + " | Eye", coord(p["head"], offset), (.035, .025, .035), dark)
    hand = sphere(variant + " | Hand", coord(p["arm"]["hand"], offset, -.10), (.075, .055, .07), skin)
    off = sphere(variant + " | Rear hand", coord(p["offArm"]["hand"], offset, .10), (.07, .05, .065), skin)
    for i, leg in enumerate(p["legs"]):
        a = coord(leg["foot"], offset, -.07 if i == 0 else .07)
        segment(variant + " | Boot " + str(i), a, a + Vector((.13, 0, -.06)), .065, cloth)

    net = bpy.data.objects.new(variant + " | Net grip", None)
    scene.collection.objects.link(net)
    net.empty_display_size = .06
    def net_segment(name, a, b, radius, mat):
        obj = segment(name, a, b, radius, mat)
        obj.parent = net
    net_segment("Net handle", (0, 0, 0), (.39, 0, 0), .018, gold)
    def rim(t):
        return (.46 + .13 * math.cos(t), 0, .12 * math.sin(t))
    for i in range(16):
        net_segment("Rim", rim(math.tau * i / 16), rim(math.tau * (i + 1) / 16), .012, gold)
    for v in (-.06, 0, .06):
        net_segment("Mesh cross", (.36, 0, v), (.56, 0, v), .005, thread)
    for v in (.40, .46, .52):
        net_segment("Mesh length", (v, 0, -.09), (v, 0, .09), .005, thread)
    previous = {}
    for frame, p in enumerate(samples, 1):
        current = {
            "Torso": (p["hip"], p["shoulder"]), "Neck": (p["shoulder"], p["head"]),
            "Upper arm": (p["arm"]["start"], p["arm"]["elbow"]),
            "Forearm": (p["arm"]["elbow"], p["arm"]["hand"]),
            "Rear upper": (p["offArm"]["start"], p["offArm"]["elbow"]),
            "Rear lower": (p["offArm"]["elbow"], p["offArm"]["hand"]),
        }
        for i, leg in enumerate(p["legs"]):
            current[f"Thigh {i}"] = (leg["hip"], leg["knee"])
            current[f"Shin {i}"] = (leg["knee"], leg["foot"])
        for name, (a, b) in current.items():
            obj, radius, depth = parts[name]
            place(obj, coord(a, offset, depth), coord(b, offset, depth), radius)
            q = obj.rotation_quaternion.copy()
            if name in previous:
                q.make_compatible(previous[name])
            previous[name] = q.copy()
            obj.rotation_quaternion = q
            key_object(obj, frame, ("location", "rotation_quaternion", "scale"))
        head.location = coord(p["head"], offset)
        eye.location = coord([p["head"][0] + .065 + .025 * math.cos(p["gaze"]),
                              p["head"][1] + .035 + .025 * math.sin(p["gaze"])], offset, -.145)
        hand.location = coord(p["arm"]["hand"], offset, -.10)
        off.location = coord(p["offArm"]["hand"], offset, .10)
        for obj in (head, eye, hand, off):
            key_object(obj, frame, ("location",))
        net.location = coord(p["net"]["position"], offset, -.10)
        net.rotation_euler = (0, -p["net"]["angle"], 0)
        key_object(net, frame, ("location", "rotation_euler"))
    for obj in [v[0] for v in parts.values()] + [head, eye, hand, off, net]:
        linear(obj)

    def static(a, b, r):
        segment("Receiver limb", coord(a, offset, .12), coord(b, offset, .12), r, receiver)
    for a, b, r in [
        ((1.43, .87), (1.35, .49), .08), ((1.35, .49), (1.26, .10), .065),
        ((1.43, .87), (1.57, .48), .08), ((1.57, .48), (1.65, .10), .065),
        ((1.43, .87), (1.43, 1.35), .14), ((1.43, 1.35), (1.17, 1.13), .06),
        ((1.17, 1.13), (.82, 1.32), .05),
    ]:
        static(a, b, r)
    sphere("Receiver head", coord((1.41, 1.53), offset, .12), (.17, .15, .17), receiver)


stage("eager", -2.25, eager)
stage("reluctant", .45, reluctant)
bpy.ops.mesh.primitive_plane_add(size=12)
bpy.context.object.data.materials.append(floor_mat)
for label, x in (("Eager offer", -2.4), ("Reluctant offer", .3)):
    bpy.ops.object.text_add(location=(x, .1, 1.98), rotation=(math.pi / 2, 0, 0))
    obj = bpy.context.object
    obj.data.body, obj.data.size = label, .18
    obj.data.materials.append(gold)
bpy.ops.object.camera_add(location=(0, -10, 3.0))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, 1.0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type, camera.data.ortho_scale = "ORTHO", 6.2
scene.camera = camera
for pos, power in (((0, -4, 6), 1300), ((-3, 2, 4), 800)):
    bpy.ops.object.light_add(type="AREA", location=pos)
    light = bpy.context.object
    light.data.energy, light.data.size = power, 5
    light.rotation_euler = (Vector((0, 0, 1)) - light.location).to_track_quat("-Z", "Y").to_euler()
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.render.resolution_x, scene.render.resolution_y = 1200, 500
scene.render.resolution_percentage = 100
for frame, name in ((1, "Ready"), (14, "Notice"), (32, "Decision"), (49, "Transfer"), (64, "Recover"), (85, "End")):
    scene.timeline_markers.new(name, frame=frame)
scene.frame_set(14)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out))
print("ACTING STUDY SAVED", out)
