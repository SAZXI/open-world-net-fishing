"""Render stylized effect families with identical cameras and seeded samples."""
from pathlib import Path
import math
import random
import bpy
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.engine = "CYCLES"
scene.cycles.samples = 16
scene.cycles.transparent_max_bounces = 64
scene.cycles.use_denoising = True
scene.render.resolution_x = 640
scene.render.resolution_y = 400
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"

def solid(name, color, strength=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = 0.7
    shader.inputs["Emission Color"].default_value = (*color, 1)
    shader.inputs["Emission Strength"].default_value = strength
    return mat

def soft(name, color, opacity, strength=1):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    tree = mat.node_tree
    tree.nodes.clear()
    uv = tree.nodes.new("ShaderNodeTexCoord")
    dist = tree.nodes.new("ShaderNodeVectorMath")
    dist.operation = "DISTANCE"
    dist.inputs[1].default_value = (0.5, 0.5, 0)
    tree.links.new(uv.outputs["UV"], dist.inputs[0])
    ramp = tree.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.05
    ramp.color_ramp.elements[0].color = (opacity, opacity, opacity, 1)
    ramp.color_ramp.elements[1].position = 0.5
    ramp.color_ramp.elements[1].color = (0, 0, 0, 1)
    tree.links.new(dist.outputs["Value"], ramp.inputs[0])
    transparent = tree.nodes.new("ShaderNodeBsdfTransparent")
    emission = tree.nodes.new("ShaderNodeEmission")
    emission.inputs["Color"].default_value = (*color, 1)
    emission.inputs["Strength"].default_value = strength
    mix = tree.nodes.new("ShaderNodeMixShader")
    tree.links.new(ramp.outputs["Color"], mix.inputs[0])
    tree.links.new(transparent.outputs[0], mix.inputs[1])
    tree.links.new(emission.outputs[0], mix.inputs[2])
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    tree.links.new(mix.outputs[0], output.inputs["Surface"])
    return mat

floor = solid("Ground", (0.035, 0.085, 0.11))
base = solid("Base", (0.09, 0.16, 0.19))
bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.data.materials.append(floor)
bpy.ops.mesh.primitive_cylinder_add(vertices=32, radius=1.1, depth=0.12, location=(0,0,0.06))
bpy.context.object.data.materials.append(base)
bpy.ops.object.camera_add(location=(6,-9,6.5))
camera = bpy.context.object
camera.rotation_euler = (Vector((0,0,1.4))-camera.location).to_track_quat("-Z","Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 7.4
scene.camera = camera
bpy.ops.object.light_add(type="AREA", location=(-3,-4,7))
bpy.context.object.data.energy = 900
bpy.context.object.data.size = 5
bpy.context.object.rotation_euler = (Vector((0,0,0))-bpy.context.object.location).to_track_quat("-Z","Y").to_euler()

quad = bpy.data.meshes.new("Billboard quad")
quad.from_pydata([(-1,-1,0),(1,-1,0),(1,1,0),(-1,1,0)], [], [(0,1,2,3)])
uv = quad.uv_layers.new()
for loop, co in zip(uv.data, [(0,0),(1,0),(1,1),(0,1)]):
    loop.uv = co
quad.materials.append(floor)

def sprite(pos, size, mat, group):
    obj = bpy.data.objects.new("Sprite", quad)
    group.objects.link(obj)
    obj.location = pos
    obj.rotation_euler = camera.rotation_euler
    obj.scale = (size[0], size[1], 1)
    obj.material_slots[0].link = "OBJECT"
    obj.material_slots[0].material = mat

def line(points, radius, mat, group):
    curve = bpy.data.curves.new("Stroke", "CURVE")
    curve.dimensions = "3D"
    curve.bevel_depth = radius
    curve.resolution_u = 2
    spline = curve.splines.new("POLY")
    spline.points.add(len(points)-1)
    for p, co in zip(spline.points, points):
        p.co = (*co, 1)
    obj = bpy.data.objects.new("Stroke", curve)
    group.objects.link(obj)
    curve.materials.append(mat)

smoke = soft("Smoke", (0.34,0.43,0.48), 0.35)
orange = soft("Fire orange", (1,0.17,0.015), 0.82, 2)
yellow = soft("Fire core", (1,0.62,0.08), 0.9, 3)
magic = soft("Magic motes", (0.12,0.7,1), 0.9, 3)
stroke = solid("Rain", (0.37,0.68,0.82), 0.45)
arc = solid("Magic arc", (0.07,0.58,1), 2)

for family in ["15_smoke", "16_fire", "17_rain", "18_magic"]:
    group = bpy.data.collections.new(family)
    scene.collection.children.link(group)
    rng = random.Random(25)
    if family == "15_smoke":
        for i in range(55):
            u = rng.random()
            sprite((0.9*u*u+rng.uniform(-0.32,0.32),rng.uniform(-0.4,0.4),0.18+3.1*u),
                   (0.16+0.65*u,0.18+0.66*u), smoke, group)
    elif family == "16_fire":
        for i in range(70):
            u = rng.random()
            radius = (1-u)*0.52
            sprite((rng.uniform(-radius,radius)+0.16*math.sin(u*8),rng.uniform(-radius,radius),0.15+2.6*u),
                   (0.13+0.22*(1-u),0.27+0.36*(1-u)), yellow if u < 0.35 else orange, group)
    elif family == "17_rain":
        for i in range(110):
            x,y,z = rng.uniform(-2.4,2.4),rng.uniform(-2,2),rng.uniform(0.3,3.7)
            line([(x,y,z),(x+0.055,y,z-0.24)],0.009,stroke,group)
    else:
        for phase in (0,math.pi):
            points = [(1.0*math.cos(t*math.tau*1.2+phase),
                       1.0*math.sin(t*math.tau*1.2+phase),0.3+2.7*t)
                      for t in [i/80 for i in range(81)]]
            line(points,0.018,arc,group)
        for i in range(42):
            a = rng.random()*math.tau
            r = rng.uniform(0.8,1.3)
            sprite((r*math.cos(a),r*math.sin(a),rng.uniform(0.2,3.1)),(0.07,0.07),magic,group)
    scene.render.filepath = str(OUT / (family+".png"))
    bpy.ops.render.render(write_still=True)
    for obj in list(group.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(group)
    print("Rendered",family,flush=True)
