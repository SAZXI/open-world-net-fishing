"""Build two editable, sampled rope animations from the XPBD study cache."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector
from bpy_extras.anim_utils import action_get_channelbag_for_slot

here = Path(__file__).resolve().parent
out = here / "rope_study.blend"
if out.exists():
    raise FileExistsError(out)
data = json.loads((here / "rope_study_cache.json").read_text(encoding="utf-8"))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.fps = data["fps"]
scene.frame_start, scene.frame_end = 1, len(data["reference"])
SIDES, RADIUS = 10, .025


def mat(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    p.inputs["Base Color"].default_value = (*color, 1)
    p.inputs["Roughness"].default_value = .55
    return m


def coord(p, offset):
    return Vector((p[0] + offset, 0, p[1]))


def tube(points, offset):
    centers = [coord(p, offset) for p in points]
    vertices = []
    for i, center in enumerate(centers):
        tangent = (centers[min(i + 1, len(centers) - 1)] - centers[max(0, i - 1)]).normalized()
        depth = Vector((0, 1, 0))
        side = tangent.cross(depth).normalized()
        for j in range(SIDES):
            angle = math.tau * j / SIDES
            vertices.append(center + RADIUS * (math.cos(angle) * depth + math.sin(angle) * side))
    return vertices


def rope(name, frames, offset, color):
    verts = tube(frames[0]["points"], offset)
    faces = []
    for i in range(len(frames[0]["points"]) - 1):
        for j in range(SIDES):
            a, b = i * SIDES + j, i * SIDES + (j + 1) % SIDES
            faces.append((a, b, b + SIDES, a + SIDES))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    mesh.materials.append(mat(name, color))
    mesh.materials.append(mat(name + " strand", (.85, .85, .72)))
    for poly in mesh.polygons:
        i, j = divmod(poly.index, SIDES)
        poly.material_index = int((j + i // 2) % 5 == 0)
        poly.use_smooth = True
    obj.shape_key_add(name="Basis", from_mix=False)
    for i, sample in enumerate(frames[1:], 1):
        key = obj.shape_key_add(name=f"Sample {i:03}", from_mix=False)
        for v, p in zip(key.data, tube(sample["points"], offset)):
            v.co = p
        for frame, value in ((i, 0), (i + 1, 1), (i + 2, 0)):
            if frame <= scene.frame_end:
                key.value = value
                key.keyframe_insert(data_path="value", frame=frame, group=key.name)
    anim = mesh.shape_keys.animation_data
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"
    return obj


def ball(name, pos, radius, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=radius, location=pos)
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(material)
    for poly in obj.data.polygons:
        poly.use_smooth = True
    return obj


buoy = mat("Buoy", (.14, .23, .30))
pin = mat("Anchor", (.82, .65, .28))
for label, frames, offset, color in (
    ("Reference | 4 x 12", data["reference"], -4.1, (.04, .62, .51)),
    ("Low solve | 1 x 2", data["selected"], .4, (.95, .40, .09)),
):
    rope(label, frames, offset, color)
    o = data["obstacle"]
    ball(label + " buoy", (o["x"] + offset, 0, o["y"]), o["radius"], buoy)
    ball(label + " fixed", coord(frames[0]["points"][0], offset), .065, pin)
    moving = ball(label + " moving", coord(frames[0]["points"][-1], offset), .065, pin)
    for frame, sample in enumerate(frames, 1):
        moving.location = coord(sample["points"][-1], offset)
        moving.keyframe_insert(data_path="location", frame=frame)
    anim = moving.animation_data
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"
    bpy.ops.object.text_add(location=(offset, 0, 2.85), rotation=(math.pi / 2, 0, 0))
    text = bpy.context.object
    text.data.body, text.data.size = label, .23
    text.data.materials.append(pin)

bpy.ops.mesh.primitive_plane_add(size=14)
bpy.context.object.name = "Ground"
bpy.context.object.data.materials.append(mat("Ground", (.11, .15, .18)))
bpy.ops.object.camera_add(location=(0, -13, 6))
camera = bpy.context.object
camera.rotation_euler = (Vector((.1, 0, 1.3)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type, camera.data.ortho_scale = "ORTHO", 10
scene.camera = camera
for pos, power in (((0, -5, 7), 1100), ((-3, 3, 5), 700)):
    bpy.ops.object.light_add(type="AREA", location=pos)
    light = bpy.context.object
    light.data.energy, light.data.size = power, 5
    light.rotation_euler = (Vector((0, 0, 1)) - light.location).to_track_quat("-Z", "Y").to_euler()
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.render.resolution_x, scene.render.resolution_y = 1000, 440
scene.render.resolution_percentage = 100
scene.frame_set(45)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        area.spaces.active.region_3d.view_rotation = Vector((0, 1, -.2)).to_track_quat("-Z", "Y")
        area.spaces.active.region_3d.view_location = Vector((0, 0, 1.3))
        area.spaces.active.region_3d.view_distance = 10
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out))
print("ROPE STUDY SAVED", out)
