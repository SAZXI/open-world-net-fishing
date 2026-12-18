"""Bake a small Mantaflow liquid dam-break study in a factory-startup process."""
import argparse
import sys
from pathlib import Path
import bpy
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).resolve().parent))
from finish_liquid_dam_study import finish

parser = argparse.ArgumentParser()
parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parent / "liquid_dam_study")
parser.add_argument("--resolution", type=int, default=40)
args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
if args.resolution < 6:
    parser.error("Resolution must be at least 6.")
out = args.output.resolve()
out.mkdir(parents=True, exist_ok=True)
blend = out / "liquid_dam_study.blend"
if blend.exists() or (out / "cache").exists():
    raise FileExistsError("Choose an empty output directory with -- --output <path>.")

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 36
scene.render.fps = 24


def cube(name, location, dimensions):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return obj


def material(name, color, roughness):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    return mat


domain = cube("Liquid domain | baked surface", (0, 0, 1.5), (4, 2, 3))
domain.data.materials.append(material("Water | study surface", (.035, .38, .58), .2))
mod = domain.modifiers.new("Mantaflow liquid", "FLUID")
mod.fluid_type = "DOMAIN"
settings = mod.domain_settings
settings.domain_type = "LIQUID"
settings.resolution_max = args.resolution
settings.cache_type = "MODULAR"
settings.cache_directory = "//cache"
settings.cache_frame_start, settings.cache_frame_end = 1, 36
settings.cache_data_format = "UNI"
settings.use_mesh = True
settings.cache_mesh_format = "BOBJECT"

source = cube("Initial water volume | geometry flow", (-1.15, 0, 1.28), (1.35, 1.55, 2.35))
flow = source.modifiers.new("Initial liquid", "FLUID")
flow.fluid_type = "FLOW"
flow.flow_settings.flow_type = "LIQUID"
flow.flow_settings.flow_behavior = "GEOMETRY"
source.display_type = "WIRE"
source.hide_render = True

bpy.ops.mesh.primitive_plane_add(size=7, location=(0, 0, -.025))
floor = bpy.context.object
floor.name = "Display floor"
floor.data.materials.append(material("Floor", (.12, .16, .19), .7))

bpy.ops.object.camera_add(location=(4.5, -7, 4.3))
camera = bpy.context.object
camera.rotation_euler = (Vector((0, 0, .95)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 5.7
scene.camera = camera
for location, power, size in (((1, -3, 6), 650, 5), ((-3, 2, 4), 400, 4)):
    bpy.ops.object.light_add(type="AREA", location=location)
    light = bpy.context.object
    light.data.energy, light.data.shape, light.data.size = power, "DISK", size
    light.rotation_euler = (Vector((0, 0, 0)) - light.location).to_track_quat("-Z", "Y").to_euler()
scene.render.engine = "CYCLES"
scene.cycles.samples = 16
scene.render.resolution_x, scene.render.resolution_y = 800, 600
scene.render.resolution_percentage = 100

bpy.ops.object.select_all(action="DESELECT")
domain.select_set(True)
bpy.context.view_layer.objects.active = domain
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(blend))
assert bpy.ops.fluid.bake_data.poll(), "Liquid data bake unavailable"
result = bpy.ops.fluid.bake_data()
assert "FINISHED" in result, result
assert bpy.ops.fluid.bake_mesh.poll(), "Liquid mesh bake unavailable"
result = bpy.ops.fluid.bake_mesh()
assert "FINISHED" in result, result
finish(domain, source)
scene.frame_set(22)
bpy.ops.wm.save_as_mainfile(filepath=str(blend))
print("LIQUID BAKE FINISHED", blend)
