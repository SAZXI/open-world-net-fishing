"""Build a standalone animation study. Run with Blender 5.3 in background."""
import bpy
import math
from pathlib import Path
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 48
scene.render.fps = 24

def material(name, color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1)
    return mat

coral = material("Coral", (0.9, 0.24, 0.12))
teal = material("Teal", (0.04, 0.65, 0.55))
gold = material("Gold", (0.95, 0.58, 0.12))
slate = material("Slate", (0.11, 0.19, 0.26))

def paint(obj, mat):
    obj.data.materials.append(mat)
    return obj

def sphere(name, location, radius, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=radius, location=location)
    obj = bpy.context.object
    obj.name = name
    return paint(obj, mat)

def linear_action(obj):
    bag = anim_utils.animdata_get_channelbag_for_assigned_slot(obj.animation_data)
    assert bag is not None
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"

# A ball has a parabolic flight and compresses at contact.
ball = sphere("01 | Ball", (-4, 0, 0.45), 0.45, coral)
for frame in range(1, 50):
    p = ((frame - 1) / 24) % 1
    flight = max(0, min(1, (p - 0.08) / 0.84))
    height = 4 * flight * (1 - flight) * 1.6
    contact = max(0, 1 - min(flight, 1 - flight) / 0.12)
    sz = 1 - 0.35 * contact
    ball.scale = (1 / math.sqrt(sz), 1 / math.sqrt(sz), sz)
    ball.location.z = 0.45 * sz + height
    ball.keyframe_insert(data_path="scale", frame=frame)
    ball.keyframe_insert(data_path="location", frame=frame)
linear_action(ball)

# Parent rotation moves a rigid pendulum along an arc.
pivot = bpy.data.objects.new("02 | Pendulum pivot", None)
scene.collection.objects.link(pivot)
pivot.location = (0, 0, 3.2)
ball2 = sphere("02 | Bob", (0, 0, 0), 0.3, gold)
ball2.parent = pivot
ball2.location = (0, 0, -2.1)
bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.045, depth=2.1)
rod = bpy.context.object
rod.name = "02 | Rod"
paint(rod, slate)
rod.parent = pivot
rod.location = (0, 0, -1.05)
for frame in range(1, 50):
    pivot.rotation_euler.y = math.radians(52) * math.sin(2 * math.pi * (frame - 1) / 48)
    pivot.keyframe_insert(data_path="rotation_euler", frame=frame)
linear_action(pivot)

# A skinned fish uses a chain of deform bones and delayed rotations.
arm = bpy.data.armatures.new("Fish spine")
rig = bpy.data.objects.new("03 | Fish rig", arm)
scene.collection.objects.link(rig)
rig.location = (3, 0, 1.8)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode="EDIT")
names = ["Head", "Mid", "Tail", "Fin"]
for i, name in enumerate(names):
    bone = arm.edit_bones.new(name)
    bone.head = (-1.2 + i * 0.6, 0, 0)
    bone.tail = (-0.6 + i * 0.6, 0, 0)
    if i:
        bone.parent = arm.edit_bones[names[i - 1]]
        bone.use_connect = True
bpy.ops.object.mode_set(mode="OBJECT")
verts, faces = [], []
for i in range(17):
    x = -1.2 + i * 2.4 / 16
    # Broad front, narrow peduncle, flared fin.
    u = i / 16
    radius = 0.05 + 0.40 * math.sin(math.pi * min(1, u / 0.85)) ** 0.8
    if u > 0.8:
        radius = 0.08 + (u - 0.8) * 1.0
    for j in range(8):
        a = 2 * math.pi * j / 8
        verts.append((x, radius * 0.65 * math.cos(a), radius * math.sin(a)))
for i in range(16):
    for j in range(8):
        a, b = i * 8 + j, i * 8 + (j + 1) % 8
        faces.append((a, b, b + 8, a + 8))
faces.extend([tuple(reversed(range(8))), tuple(range(128, 136))])
mesh = bpy.data.meshes.new("Fish study mesh")
mesh.from_pydata(verts, [], faces)
mesh.update()
fish = bpy.data.objects.new("03 | Skinned fish", mesh)
scene.collection.objects.link(fish)
fish.parent = rig
paint(fish, teal)
groups = [fish.vertex_groups.new(name=n) for n in names]
for v in mesh.vertices:
    # Interpolate adjacent bone centers and normalize.
    u = max(0, min(3, (v.co.x + 1.2) / 0.6 - 0.5))
    lo = int(math.floor(u))
    hi = min(3, lo + 1)
    frac = u - lo
    groups[lo].add([v.index], 1 - frac, "REPLACE")
    if hi != lo and frac > 0:
        groups[hi].add([v.index], frac, "REPLACE")
mod = fish.modifiers.new("Spine deformation", "ARMATURE")
mod.object = rig
for frame in range(1, 50):
    phase = 2 * math.pi * (frame - 1) / 48
    for i, name in enumerate(names):
        pose = rig.pose.bones[name]
        pose.rotation_mode = "XYZ"
        pose.rotation_euler.z = math.radians([3, 9, 15, 23][i]) * math.sin(phase - i * 0.9)
        pose.keyframe_insert(data_path="rotation_euler", frame=frame, group=name)
linear_action(rig)

bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
floor = bpy.context.object
floor.name = "Study floor"
paint(floor, slate)

def sample(frame):
    scene.frame_set(frame)
    deps = bpy.context.evaluated_depsgraph_get()
    evaluated = fish.evaluated_get(deps)
    data = evaluated.to_mesh()
    points = [evaluated.matrix_world @ v.co for v in data.vertices]
    evaluated.to_mesh_clear()
    return ball.matrix_world.copy(), pivot.matrix_world.copy(), points

first, middle, end = sample(1), sample(13), sample(49)
seam = max((a - b).length for a, b in zip(first[2], end[2]))
motion = max((a - b).length for a, b in zip(first[2], middle[2]))
assert seam < 1e-5 and motion > 0.02, (seam, motion)
assert (first[0].translation - end[0].translation).length < 1e-5
assert all(abs(sum(g.weight for g in v.groups) - 1) < 1e-5 for v in mesh.vertices)
scene.frame_set(1)
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
bpy.context.view_layer.objects.active = rig
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        from mathutils import Quaternion
        area.spaces.active.region_3d.view_rotation = Quaternion((0.8205, 0.4247, 0.1759, 0.3399))
        area.spaces.active.region_3d.view_location = (0, 0, 1.6)
        area.spaces.active.region_3d.view_distance = 12
        area.spaces.active.shading.color_type = "MATERIAL"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / "animation_study.blend"))
print(f"Fish seam error {seam:.8f}, sampled deformation {motion:.4f}", flush=True)
