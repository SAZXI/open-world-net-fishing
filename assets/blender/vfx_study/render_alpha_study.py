"""Compare translucent sprite overlap using a controlled Blender scene."""
from pathlib import Path
import math
import random
import bpy

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 16
scene.cycles.transparent_max_bounces = 64
scene.render.resolution_x = 640
scene.render.resolution_y = 400
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"

def sprite_material(name, opacity):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    uv = tree.nodes.new("ShaderNodeTexCoord")
    distance = tree.nodes.new("ShaderNodeVectorMath")
    distance.operation = "DISTANCE"
    distance.inputs[1].default_value = (0.5, 0.5, 0)
    tree.links.new(uv.outputs["UV"], distance.inputs[0])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.05
    ramp.color_ramp.elements[0].color = (opacity, opacity, opacity, 1)
    ramp.color_ramp.elements[1].position = 0.5
    ramp.color_ramp.elements[1].color = (0, 0, 0, 1)
    tree.links.new(distance.outputs["Value"], ramp.inputs[0])
    transparent = tree.nodes.new("ShaderNodeBsdfTransparent")
    emission = tree.nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = (0.34, 0.78, 0.95, 1)
    emission.inputs["Strength"].default_value = 1
    mix = tree.nodes.new("ShaderNodeMixShader")
    tree.links.new(ramp.outputs["Color"], mix.inputs[0])
    tree.links.new(transparent.outputs[0], mix.inputs[1])
    tree.links.new(emission.outputs[0], mix.inputs[2])
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(mix.outputs[0], output.inputs["Surface"])
    return mat

bpy.ops.mesh.primitive_plane_add(size=16, location=(0, 0, -1))
back = bpy.context.object
mat = bpy.data.materials.new("Checker background")
mat.use_nodes = True
tree = mat.node_tree
checker = tree.nodes.new("ShaderNodeTexChecker")
checker.inputs["Scale"].default_value = 15
checker.inputs["Color1"].default_value = (0.025, 0.07, 0.10, 1)
checker.inputs["Color2"].default_value = (0.16, 0.30, 0.36, 1)
emission = tree.nodes.new("ShaderNodeEmission")
tree.links.new(checker.outputs["Color"], emission.inputs["Color"])
tree.links.new(emission.outputs[0], tree.nodes.get("Material Output").inputs["Surface"])
back.data.materials.append(mat)
bpy.ops.object.camera_add(location=(0, 0, 12))
camera = bpy.context.object
camera.rotation_euler = (0, 0, 0)
camera.data.type = "ORTHO"
camera.data.ortho_scale = 10
scene.camera = camera

def sprite_mesh():
    mesh = bpy.data.meshes.new("Sprite quad")
    mesh.from_pydata([(-1,-1,0), (1,-1,0), (1,1,0), (-1,1,0)], [], [(0,1,2,3)])
    uv = mesh.uv_layers.new()
    for loop, co in zip(uv.data, [(0,0), (1,0), (1,1), (0,1)]):
        loop.uv = co
    return mesh

mesh = sprite_mesh()
mesh.materials.append(bpy.data.materials.new("Sprite slot"))
for name, opacity, size, bounces in [
    ("05_soft", 0.28, 0.65, 64),
    ("06_opaque", 0.9, 0.65, 64),
    ("07_large", 0.28, 1.2, 64),
    ("08_large_limited_bounces", 0.28, 1.2, 8),
]:
    scene.cycles.transparent_max_bounces = bounces
    mat = sprite_material(name, opacity)
    objects = []
    rng = random.Random(74)
    for i in range(35):
        obj = bpy.data.objects.new("Sprite", mesh)
        scene.collection.objects.link(obj)
        obj.location = (rng.uniform(-3.1, 3.1), rng.uniform(-1.7, 1.7), i * 0.01)
        obj.scale = (size, size, size)
        objects.append(obj)
    # Shared mesh needs a material slot before object-level overrides can be assigned.
    for obj in objects:
        obj.material_slots[0].link = "OBJECT"
        obj.material_slots[0].material = mat
    scene.render.filepath = str(OUT / (name + ".png"))
    bpy.ops.render.render(write_still=True)
    for obj in objects:
        bpy.data.objects.remove(obj, do_unlink=True)
    print("Rendered", name, flush=True)
