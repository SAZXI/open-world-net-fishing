"""Build editable Blender F-curves for the four interpolation examples."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector
from bpy_extras.anim_utils import action_get_channelbag_for_slot

here = Path(__file__).resolve().parent
out = here / "curve_editor_study.blend"
if out.exists():
    raise FileExistsError(out)
data = json.loads((here / "curve_reference.json").read_text(encoding="utf-8"))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.fps = data["fps"]
scene.frame_start, scene.frame_end = 1, 1 + math.ceil(1.8 * data["fps"])


def material(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color, 1)
    return m


colors = [(.95, .45, .10), (.035, .58, .45), (.12, .42, .85), (.60, .32, .72)]
for i, variant in enumerate(data["variants"]):
    x = (i - 1.5) * 1.15
    mat = material(variant["name"], colors[i])
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=12, radius=.12, location=(x, 0, .25))
    obj = bpy.context.object
    obj.name = variant["name"]
    obj.data.materials.append(mat)
    for k in variant["keys"]:
        obj.location.z = k["v"]
        obj.keyframe_insert(data_path="location", index=2, frame=1 + k["t"] * data["fps"])
    anim = obj.animation_data
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    curve = bag.fcurves[0]
    for point, k in zip(curve.keyframe_points, variant["keys"]):
        point.interpolation = {"bezier": "BEZIER", "linear": "LINEAR", "constant": "CONSTANT"}[variant["mode"]]
        point.handle_left_type = point.handle_right_type = "FREE"
        point.handle_left = (1 + k["left"][0] * data["fps"], k["left"][1])
        point.handle_right = (1 + k["right"][0] * data["fps"], k["right"][1])
    curve.update()
    bpy.ops.object.text_add(location=(x - .48, .05, 1.92), rotation=(math.pi / 2, 0, 0))
    label = bpy.context.object
    label.data.body, label.data.size = variant["name"], .15
    label.data.materials.append(mat)

bpy.ops.mesh.primitive_plane_add(size=10)
floor = bpy.context.object
floor.data.materials.append(material("Floor", (.12, .16, .19)))
bpy.ops.object.camera_add(location=(0, -9, 4.4))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, .9)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type, camera.data.ortho_scale = "ORTHO", 6
scene.camera = camera
for pos, power in (((0, -4, 6), 1200), ((-3, 2, 4), 700)):
    bpy.ops.object.light_add(type="AREA", location=pos)
    light = bpy.context.object
    light.data.energy, light.data.size = power, 5
    light.rotation_euler = (Vector((0, 0, .8)) - light.location).to_track_quat("-Z", "Y").to_euler()
scene.render.engine = "CYCLES"
scene.cycles.samples = 12
scene.render.resolution_x, scene.render.resolution_y = 1000, 460
scene.render.resolution_percentage = 100
scene.frame_set(21)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out))
print("CURVE STUDY SAVED", out)
