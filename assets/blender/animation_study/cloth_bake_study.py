"""Convert the deterministic cloth cache to editable Blender shape-key playback."""
import bpy
import json
from pathlib import Path
from mathutils import Vector
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
cache = json.loads((out / "cloth_cache.json").read_text(encoding="utf-8"))
nx, ny, frames = cache["nx"], cache["ny"], cache["frames"]
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.fps = cache["fps"]
scene.frame_start, scene.frame_end = 1, len(frames)

def coord(p):
    return (p[0], p[2], p[1])

def material(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    return m

teal = material("Woven teal", (.035, .52, .43))
gold = material("Woven gold", (.88, .53, .12))
steel = material("Pole", (.27, .34, .40))
verts = [coord(p) for p in frames[0]]
faces = []
for y in range(ny - 1):
    for x in range(nx - 1):
        a = y * nx + x
        faces.append((a, a + 1, a + nx + 1, a + nx))
mesh = bpy.data.meshes.new("Flag mesh")
mesh.from_pydata(verts, [], faces)
mesh.update()
flag = bpy.data.objects.new("Baked flag", mesh)
scene.collection.objects.link(flag)
mesh.materials.append(teal)
mesh.materials.append(gold)
for poly in mesh.polygons:
    poly.material_index = 1 if poly.index % (nx - 1) in (0, 1) else 0
flag.shape_key_add(name="Basis", from_mix=False)
for i, frame in enumerate(frames[1:], start=1):
    key = flag.shape_key_add(name=f"Sample {i:03}", from_mix=False)
    for vertex, p in zip(key.data, frame):
        vertex.co = coord(p)
    for at, value in ((i, 0), (i + 1, 1), (i + 2, 0)):
        key.value = value
        key.keyframe_insert(data_path="value", frame=at)
bag = anim_utils.animdata_get_channelbag_for_assigned_slot(mesh.shape_keys.animation_data)
for curve in bag.fcurves:
    for key in curve.keyframe_points:
        key.interpolation = "LINEAR"

bpy.ops.mesh.primitive_cylinder_add(vertices=16, radius=.035, depth=2.5, location=(0, 0, -1.05))
bpy.context.object.name = "Flag pole"
bpy.context.object.data.materials.append(steel)
bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12,
    radius=cache["sphere"]["radius"], location=coord(cache["sphere"]["center"]))
bpy.context.object.name = "Collision sphere"
bpy.context.object.data.materials.append(steel)
camera_data = bpy.data.cameras.new("Study camera")
camera = bpy.data.objects.new("Study camera", camera_data)
scene.collection.objects.link(camera)
camera.location = (4, -8, 4)
camera.rotation_euler = (Vector((1.1, 0, -.75)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera_data.type, camera_data.ortho_scale = "ORTHO", 4.8
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 800, 500
scene.render.resolution_percentage = 100
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
flag.select_set(True)
bpy.context.view_layer.objects.active = flag
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / "cloth_bake_study.blend"))
print(f"Saved {len(frames)} cloth samples at {cache['fps']} fps.")
