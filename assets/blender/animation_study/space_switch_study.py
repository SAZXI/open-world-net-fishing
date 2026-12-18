"""Build an isolated prop handoff study with world-preserving Child Of switches."""
import bpy
import json
import math
from pathlib import Path
from mathutils import Matrix, Vector
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 49
scene.render.fps = 24

def material(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color,1)
    m.use_nodes = True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color,1)
    return m

teal = material("Hand A",(.03,.48,.45))
orange = material("Hand B",(.9,.31,.08))
gold = material("Net hoop",(.9,.65,.16))
white = material("Labels",(.75,.83,.85))

def empty(name):
    o = bpy.data.objects.new(name,None)
    scene.collection.objects.link(o)
    o.empty_display_type = "PLAIN_AXES"
    return o

def sphere(name, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.19)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    return o

def key_pose(obj, frame, pos, angle):
    obj.location = pos
    obj.rotation_mode = "QUATERNION"
    obj.rotation_quaternion = Matrix.Rotation(angle,4,"Z").to_quaternion()
    obj.keyframe_insert(data_path="location",frame=frame)
    obj.keyframe_insert(data_path="rotation_quaternion",frame=frame)

hand_a = sphere("Hand A target",teal)
for f,p,r in [(1,(-2.4,1,0),-.15),(13,(-1.4,0,0),0),
              (25,(.4,.6,0),.55),(37,(1.2,1.3,0),.8),(49,(.4,1.5,0),.4)]:
    key_pose(hand_a,f,p,r)
hand_b = sphere("Hand B target",orange)
for f,p,r in [(1,(2,-1.2,0),0),(13,(1.2,-.8,0),-.4),
              (37,(2.1,-.5,0),-.6),(49,(2.6,.3,0),-.2)]:
    key_pose(hand_b,f,p,r)

prop = empty("Net grip | space switched")
prop.rotation_mode = "QUATERNION"
prop.location = (-2.4,1,0)
base = Matrix.Translation(prop.location)
bpy.ops.mesh.primitive_torus_add(major_radius=.31,minor_radius=.045,
    major_segments=32,minor_segments=8)
hoop = bpy.context.object
hoop.name = "Net hoop"
hoop.data.materials.append(gold)
hoop.parent = prop
hoop.matrix_parent_inverse = Matrix.Identity(4)
hoop.location = (.35,0,0)
bpy.ops.mesh.primitive_cylinder_add(vertices=12,radius=.045,depth=.55)
handle = bpy.context.object
handle.name = "Net handle"
handle.data.materials.append(gold)
handle.parent = prop
handle.matrix_parent_inverse = Matrix.Identity(4)
handle.location = (.02,0,0)
handle.rotation_euler = (0,math.pi/2,0)

ca = prop.constraints.new("CHILD_OF")
ca.name = "Follow A"
ca.target = hand_a
ca.influence = 0
cb = prop.constraints.new("CHILD_OF")
cb.name = "Follow B"
cb.target = hand_b
cb.influence = 0

def world(obj):
    bpy.context.view_layer.update()
    return obj.matrix_world.copy()

def error(a,b):
    return max(abs(a[i][j]-b[i][j]) for i in range(4) for j in range(4))

scene.frame_set(13)
desired_a = world(prop)
ca.inverse_matrix = world(hand_a).inverted() @ desired_a @ base.inverted()
ca.influence = 1
err_a = error(world(prop),desired_a)
scene.frame_set(25)
desired_b = world(prop)
# Place the receiving hand at the grip at transfer time.
hand_b.matrix_world = desired_b
hand_b.keyframe_insert(data_path="location",frame=25)
hand_b.keyframe_insert(data_path="rotation_quaternion",frame=25)
scene.frame_set(25)
ca.influence = 0
cb.inverse_matrix = world(hand_b).inverted() @ desired_b @ base.inverted()
cb.influence = 1
err_b = error(world(prop),desired_b)
scene.frame_set(37)
released = world(prop)
cb.influence = 0
prop.matrix_world = released
err_release = error(world(prop),released)

# The unparented base pose changes only when the prop is released.
prop.keyframe_insert(data_path="location",frame=37)
prop.keyframe_insert(data_path="rotation_quaternion",frame=37)
prop.matrix_world = base
prop.keyframe_insert(data_path="location",frame=1)
prop.keyframe_insert(data_path="rotation_quaternion",frame=1)
for frame, a, b in [(1,0,0),(13,1,0),(25,0,1),(37,0,0)]:
    ca.influence = a
    cb.influence = b
    ca.keyframe_insert(data_path="influence",frame=frame)
    cb.keyframe_insert(data_path="influence",frame=frame)
ad = prop.animation_data
bag = anim_utils.action_get_channelbag_for_slot(ad.action,ad.action_slot)
for curve in bag.fcurves:
    for key in curve.keyframe_points:
        key.interpolation = "CONSTANT"

checks = {}
for frame,expected in [(13,desired_a),(25,desired_b),(37,released)]:
    scene.frame_set(frame)
    checks[str(frame)] = error(world(prop),expected)
assert max(err_a,err_b,err_release,*checks.values()) < 1e-4, (err_a,err_b,err_release,checks)

# A camera and light make the saved study immediately inspectable.
cam_data = bpy.data.cameras.new("Top camera")
cam_data.type = "ORTHO"
cam_data.ortho_scale = 7.5
cam = bpy.data.objects.new("Top camera",cam_data)
scene.collection.objects.link(cam)
cam.location = (0,0,8)
scene.camera = cam
light_data = bpy.data.lights.new("Softbox","AREA")
light_data.energy, light_data.size = 850, 6
light = bpy.data.objects.new("Softbox",light_data)
scene.collection.objects.link(light)
light.location = (0,0,6)
world_data = bpy.data.worlds.new("World")
world_data.color = (.15,.15,.15)
scene.world = world_data
scene.render.engine = "BLENDER_EEVEE"
scene.render.resolution_x, scene.render.resolution_y = 1000,650
scene.render.resolution_percentage = 100
scene.timeline_markers.new("Pick up A",frame=13)
scene.timeline_markers.new("Transfer B",frame=25)
scene.timeline_markers.new("Release",frame=37)
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / "space_switch_study.blend"))
(out / "space_switch_report.json").write_text(json.dumps(
    {"switch_matrix_errors":checks,"setup_errors":[err_a,err_b,err_release]},indent=2),encoding="utf-8")
