"""Compare linear and preserve-volume skinning on a twisted cylinder."""
import bpy
import math
from pathlib import Path

bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 25
scene.render.fps = 24

def build(name, x, preserve):
    arm = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, arm)
    scene.collection.objects.link(rig)
    rig.location.x = x
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for n in ("Base", "Twist"):
        bone = arm.edit_bones.new(n)
        bone.head, bone.tail = (0, -1, 0), (0, 1, 0)
    bpy.ops.object.mode_set(mode="OBJECT")
    verts, faces = [], []
    rings, sides = 17, 16
    for i in range(rings):
        for j in range(sides):
            angle = 2 * math.pi * j / sides
            verts.append((0.5 * math.cos(angle), -1 + 2 * i / (rings - 1), 0.5 * math.sin(angle)))
    for i in range(rings - 1):
        for j in range(sides):
            a, b = i * sides + j, i * sides + (j + 1) % sides
            faces.append((a, a + sides, b + sides, b))
    data = bpy.data.meshes.new(name + " mesh")
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name + " cylinder", data)
    scene.collection.objects.link(obj)
    obj.parent = rig
    base, twist = obj.vertex_groups.new(name="Base"), obj.vertex_groups.new(name="Twist")
    for i in range(rings):
        u = i / (rings - 1)
        indices = list(range(i * sides, (i + 1) * sides))
        base.add(indices, 1 - u, "REPLACE")
        twist.add(indices, u, "REPLACE")
    mod = obj.modifiers.new("Skin", "ARMATURE")
    mod.object = rig
    mod.use_deform_preserve_volume = preserve
    pose = rig.pose.bones["Twist"]
    pose.rotation_mode = "XYZ"
    pose.rotation_euler.y = 0
    pose.keyframe_insert(data_path="rotation_euler", frame=1)
    pose.rotation_euler.y = math.radians(170)
    pose.keyframe_insert(data_path="rotation_euler", frame=25)
    return obj

linear = build("Linear blend", -1, False)
volume = build("Preserve volume", 1, True)
scene.frame_set(25)

def radius(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    result = sum(math.hypot(v.co.x, v.co.z) for v in mesh.vertices[8*16:9*16]) / 16
    evaluated.to_mesh_clear()
    return result

lr, vr = radius(linear), radius(volume)
assert abs(lr - 0.5 * math.cos(math.radians(85))) < 1e-4, lr
assert abs(vr - 0.5) < 1e-4, vr
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent / "skinning_twist_study.blend"))
print(f"Midsection radius at 170 degrees. Linear {lr:.6f}, preserve volume {vr:.6f}")
