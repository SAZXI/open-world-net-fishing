"""Render controlled splash studies in a fresh background Blender scene."""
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
scene.cycles.use_denoising = True
scene.render.resolution_x = 640
scene.render.resolution_y = 400
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.world.color = (0.19, 0.24, 0.30)

def material(name, color, roughness, emission=0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Emission Color"].default_value = (*color, 1)
    shader.inputs["Emission Strength"].default_value = emission
    return mat

water = material("Water", (0.025, 0.19, 0.25), 0.22)
foam = material("Foam", (0.42, 0.82, 0.84), 0.28)
bright = material("Bright foam", (0.72, 0.92, 0.94), 0.35, 3.0)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
bpy.context.object.data.materials.append(water)

def mesh_object(name, vertices, faces, mat, group):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    group.objects.link(obj)
    obj.data.materials.append(mat)
    return obj

def ring(radius, width, height, group):
    vertices, faces = [], []
    for i in range(96):
        a = i * math.tau / 96
        r = radius * (1 + 0.025 * math.sin(5 * a))
        for d in (-width / 2, width / 2):
            vertices.append(((r + d) * math.cos(a), (r + d) * math.sin(a), height))
    for i in range(96):
        j = (i + 1) % 96
        faces.append((2*i, 2*i+1, 2*j+1, 2*j))
    return mesh_object("Surface ring", vertices, faces, foam, group)

def crown(group):
    vertices, faces = [], []
    for i in range(64):
        a = i * math.tau / 64
        h = 0.42 + 0.20 * math.sin(9*a) + 0.11 * math.sin(15*a)
        vertices.extend([(0.52*math.cos(a), 0.52*math.sin(a), 0.025),
                         (0.78*math.cos(a), 0.78*math.sin(a), h)])
    for i in range(64):
        j = (i+1) % 64
        faces.append((2*i, 2*j, 2*j+1, 2*i+1))
    return mesh_object("Splash crown", vertices, faces, foam, group)

bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=1)
source = bpy.context.object
drop_mesh = source.data
drop_mesh.materials.append(foam)
bpy.data.objects.remove(source, do_unlink=True)

def droplets(count, group, mat):
    rng = random.Random(42)
    for i in range(count):
        a = rng.random() * math.tau
        r = rng.uniform(0.45, 1.7)
        z = rng.uniform(0.23, 1.45) * (1.8-r/2)
        size = rng.uniform(0.025, 0.065)
        obj = bpy.data.objects.new("Droplet", drop_mesh)
        group.objects.link(obj)
        obj.location = (r*math.cos(a), r*math.sin(a), z)
        obj.scale = (size, size, size*1.7)
        obj.material_slots[0].link = "OBJECT"
        obj.material_slots[0].material = mat

def aim(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat("-Z", "Y").to_euler()

bpy.ops.object.camera_add(location=(5, -7, 5))
camera = bpy.context.object
aim(camera, (0, 0, 0.5))
camera.data.type = "ORTHO"
camera.data.ortho_scale = 7.2
scene.camera = camera
bpy.ops.object.light_add(type="AREA", location=(-3, -4, 7))
light = bpy.context.object
light.data.energy = 750
light.data.shape = "DISK"
light.data.size = 5
aim(light, (0, 0, 0))

for name, rings, has_crown, count, strong in [
    ("01_rings_only", 3, False, 0, False),
    ("02_layered", 3, True, 24, False),
    ("03_dense", 3, True, 180, False),
    ("04_bright_accents", 3, True, 24, True),
]:
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    for i in range(rings):
        ring(0.85 + i*0.55, 0.045-i*0.009, 0.012+i*0.002, group)
    if has_crown:
        crown(group)
    droplets(count, group, bright if strong else foam)
    scene.render.filepath = str(OUT / (name + ".png"))
    bpy.ops.render.render(write_still=True)
    for obj in list(group.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(group)
    print("Rendered", name, flush=True)

# Sample the same event at increasing times. This is a stylized ballistic
# approximation, with fixed random seeds so comparisons remain reproducible.
for frame, t in enumerate([0.03, 0.12, 0.30, 0.60, 0.95, 1.30]):
    group = bpy.data.collections.new("Timing study")
    scene.collection.children.link(group)
    for delay in (0, 0.16, 0.32):
        u = max(0, min(1, (t-delay)/1.15))
        if 0 < u < 1:
            radius = 0.28 + 1.95 * (1-(1-u)**3)
            ring(radius, 0.055*(1-u), 0.015 + delay*0.006, group)
    u = min(1, t/0.38)
    if 0 < u < 1:
        obj = crown(group)
        obj.scale.z = math.sin(u * math.pi)
        obj.scale.x = obj.scale.y = 0.65 + u*0.65
    rng = random.Random(42)
    for i in range(30):
        angle = rng.random() * math.tau
        speed = rng.uniform(0.7, 2.0)
        lift = rng.uniform(2.1, 4.5)
        delay = rng.uniform(0, 0.08)
        size = rng.uniform(0.022, 0.048)
        age = t-delay
        z = 0.08 + lift*age - 4.9*age*age
        if age < 0 or z <= 0:
            continue
        obj = bpy.data.objects.new("Timed droplet", drop_mesh)
        group.objects.link(obj)
        obj.location = ((0.35+speed*age)*math.cos(angle),
                        (0.35+speed*age)*math.sin(angle), z)
        obj.scale = (size, size, size*1.7)
    scene.render.filepath = str(OUT / ("timing_%02d.png" % frame))
    bpy.ops.render.render(write_still=True)
    for obj in list(group.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(group)
    print("Rendered timing", t, flush=True)
