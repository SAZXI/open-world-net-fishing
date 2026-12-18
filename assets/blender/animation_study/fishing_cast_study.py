"""Author a standalone FK acting study with a released fishing net."""
import bpy
import math
from pathlib import Path
from mathutils import Vector, Quaternion
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 1, 49, 24
for name, frame in (("Ready", 1), ("Anticipation", 9), ("Windup", 16),
                    ("Release", 22), ("Follow through", 27), ("Recover", 42), ("Settle", 49)):
    scene.timeline_markers.new(name, frame=frame)

def mat(name, rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    return m

skin = mat("Warm clay", (.78, .44, .25))
shirt = mat("Ocean blue", (.035, .38, .53))
cloth = mat("Deep navy", (.06, .11, .19))
rope = mat("Net rope", (.93, .66, .22))
floor_mat = mat("Deck", (.17, .26, .31))
eye = mat("Eyes", (.025, .04, .06))

def joint(name, parent=None, loc=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    scene.collection.objects.link(obj)
    obj.parent = parent
    obj.location = loc
    obj.empty_display_size = .08
    return obj

def ball(name, parent, loc, scale, material):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8)
    obj = bpy.context.object
    obj.name, obj.parent, obj.location, obj.scale = name, parent, loc, scale
    obj.data.materials.append(material)
    return obj

def limb(name, parent, length, radius, material):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=length)
    obj = bpy.context.object
    obj.name, obj.parent = name, parent
    obj.location = (length / 2, 0, 0)
    obj.rotation_euler = (0, math.pi / 2, 0)
    obj.data.materials.append(material)

root = joint("Root", loc=(-1.5, 0, 0))
pelvis = joint("Pelvis motion", root, (0, 0, 1.05))
ball("Pelvis", pelvis, (0, 0, 0), (.21, .26, .16), cloth)
for side in (-1, 1):
    ball("Boot", root, (.11, side * .14, .12), (.26, .14, .12), cloth)
torso = joint("Torso pivot", pelvis, (0, 0, .08))
ball("Torso", torso, (0, 0, .32), (.22, .32, .4), shirt)
head = joint("Head pivot", torso, (0, 0, .73))
ball("Head", head, (.02, 0, .15), (.22, .22, .25), skin)
for side in (-1, 1):
    ball("Eye", head, (.205, side * .09, .19), (.035, .035, .045), eye)

arms = []
for side in (-1, 1):
    upper = joint("Right shoulder" if side < 0 else "Left shoulder", torso, (0, side * .28, .54))
    limb("Sleeve", upper, .42, .115, shirt)
    elbow = joint("Elbow", upper, (.42, 0, 0))
    ball("Elbow joint", elbow, (0, 0, 0), (.09, .09, .09), skin)
    limb("Forearm", elbow, .36, .085, skin)
    wrist = joint("Wrist", elbow, (.36, 0, 0))
    ball("Hand", wrist, (.08, 0, 0), (.14, .085, .09), skin)
    arms.append((upper, elbow, wrist))

# Each pose specifies torso yaw/pitch, head yaw, and shoulder/elbow angles.
# Arm angles are local Euler pitch and yaw, in degrees.
poses = [
    (1,   0,  0,  0,  (38,-22), (12,-8),  (38,22), (12,8)),
    (9, -24, -5,-12,  (28,-85), (-12,-20), (30,38), (10,12)),
    (16,-42,-12,-18,  (-22,-130), (-18,-18), (24,55), (8,15)),
    (19,-30, -5,-10,  (-18,-115), (-12,-12), (28,42), (10,12)),
    (22,  8, 12, 10,  (4,-90), (3,0), (50,15), (12,4)),
    (27, 40, 19, 22,  (30,14), (12,4), (55,4), (15,0)),
    (35, 18,  8,  8,  (52,-8), (15,-2), (44,18), (13,4)),
    (42, -5, -2, -3,  (43,-18), (13,-5), (40,20), (12,6)),
    (49,  0,  0,  0,  (38,-22), (12,-8), (38,22), (12,8)),
]
for frame, yaw, pitch, look, rp, re, lp, le in poses:
    shift = {1:0, 9:-.04, 16:-.10, 19:-.06, 22:.12, 27:.14, 35:.05, 42:0, 49:0}[frame]
    dip = {1:0, 9:-.02, 16:-.035, 19:-.03, 22:-.015, 27:-.025, 35:-.01, 42:0, 49:0}[frame]
    pelvis.location = (shift, 0, 1.05 + dip)
    pelvis.keyframe_insert(data_path="location", frame=frame)
    torso.rotation_euler = (0, math.radians(pitch), math.radians(yaw))
    torso.location.x = shift * .15
    head.rotation_euler = (0, 0, math.radians(look))
    for obj in (torso, head):
        obj.keyframe_insert(data_path="rotation_euler", frame=frame)
    torso.keyframe_insert(data_path="location", frame=frame)
    for obj, (p, y) in zip((arms[0][0], arms[0][1], arms[1][0], arms[1][1]), (rp, re, lp, le)):
        obj.rotation_euler = (0, math.radians(p), math.radians(y))
        obj.keyframe_insert(data_path="rotation_euler", frame=frame)

def smooth(obj):
    bag = anim_utils.animdata_get_channelbag_for_assigned_slot(obj.animation_data)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "BEZIER"
            key.handle_left_type = key.handle_right_type = "AUTO_CLAMPED"
for obj in (pelvis, torso, head, arms[0][0], arms[0][1], arms[1][0], arms[1][1]):
    smooth(obj)

# Solve each leg toward a fixed ankle while the pelvis shifts.
legs = []
for side in (-1, 1):
    upper = ball("Thigh", root, (0, 0, 0), (.13, .12, .275), cloth)
    lower = ball("Shin", root, (0, 0, 0), (.115, .11, .275), cloth)
    knee = ball("Knee", root, (0, 0, 0), (.11, .11, .11), cloth)
    upper.rotation_mode = lower.rotation_mode = "QUATERNION"
    legs.append((side, upper, lower, knee))
for frame in range(1, 50):
    scene.frame_set(frame)
    for side, upper, lower, knee_obj in legs:
        hip = pelvis.location + Vector((0, side * .14, -.02))
        ankle = Vector((0, side * .14, .18))
        direction = ankle - hip
        distance = direction.length
        assert distance < .96
        axis = direction.normalized()
        forward = Vector((1, 0, 0))
        bend = (forward - axis * forward.dot(axis)).normalized()
        knee = hip + axis * (distance / 2) + bend * math.sqrt(.48**2 - (distance / 2)**2)
        knee_obj.location = knee
        knee_obj.keyframe_insert(data_path="location", frame=frame)
        for obj, a, b in ((upper, hip, knee), (lower, knee, ankle)):
            obj.location = (a + b) / 2
            rotation = Vector((0, 0, 1)).rotation_difference((b - a).normalized())
            if rotation.dot(obj.rotation_quaternion) < 0:
                rotation.negate()
            obj.rotation_quaternion = rotation
            obj.keyframe_insert(data_path="location", frame=frame)
            obj.keyframe_insert(data_path="rotation_quaternion", frame=frame)

held = []
for frame in range(1, 23):
    scene.frame_set(frame)
    held.append(arms[0][2].matrix_world.copy())
release = held[-1].translation.copy()
velocity = (release - held[-2].translation) * 24
if velocity.length > 4.5:
    velocity *= 4.5 / velocity.length
ground_height = .24
impact_time = (velocity.z + math.sqrt(velocity.z**2 + 10 * (release.z - ground_height))) / 5

net = joint("Net | held then released")
def strand(name, points, cyclic=False):
    data = bpy.data.curves.new(name, "CURVE")
    data.dimensions = "3D"
    data.bevel_depth, data.bevel_resolution = .012, 1
    spline = data.splines.new("POLY")
    spline.points.add(len(points) - 1)
    for p, xyz in zip(spline.points, points):
        p.co = (*xyz, 1)
    spline.use_cyclic_u = cyclic
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.parent = net
    data.materials.append(rope)

def ring(r, z):
    return [(r * math.cos(2 * math.pi * i / 32), r * math.sin(2 * math.pi * i / 32), z) for i in range(32)]
for r in (.25, .5, .75, 1):
    strand("Net ring", ring(r, -.22 * (1 - r)), True)
for i in range(16):
    a = 2 * math.pi * i / 16
    strand("Net spoke", [(r * math.cos(a), r * math.sin(a), -.22 * (1 - r)) for r in (0, .25, .5, .75, 1)])

net.rotation_mode = "QUATERNION"
last_q = None
for frame in range(1, 50):
    if frame <= 22:
        pos = held[frame - 1].translation
        q = held[frame - 1].to_quaternion()
        size = .17
    else:
        t = min((frame - 22) / 24, impact_time)
        pos = release + velocity * t + Vector((0, 0, -2.5 * t * t))
        pos.z = max(ground_height, pos.z)
        u = min(1, (frame - 22) / 24 / .45)
        u = u * u * (3 - 2 * u)
        q = held[-1].to_quaternion().slerp(Quaternion((1, 0, 0, 0)), u)
        size = .17 + .73 * u
    if last_q is not None and q.dot(last_q) < 0:
        q.negate()
    last_q = q.copy()
    net.location, net.rotation_quaternion = pos, q
    net.scale = (size,) * 3
    for path in ("location", "rotation_quaternion", "scale"):
        net.keyframe_insert(data_path=path, frame=frame)
bag = anim_utils.animdata_get_channelbag_for_assigned_slot(net.animation_data)
for curve in bag.fcurves:
    for key in curve.keyframe_points:
        key.interpolation = "LINEAR"

bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.name = "Deck"
bpy.context.object.data.materials.append(floor_mat)
camera_data = bpy.data.cameras.new("Study camera")
camera = bpy.data.objects.new("Study camera", camera_data)
scene.collection.objects.link(camera)
camera.location = (5, -6, 6)
camera.rotation_euler = (Vector((0, 0, .85)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera_data.type, camera_data.ortho_scale = "ORTHO", 6.8
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 800, 500
scene.render.resolution_percentage = 100
scene.frame_set(22)
release_error = (net.matrix_world.translation - arms[0][2].matrix_world.translation).length
assert release_error < 1e-5, release_error
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / "fishing_cast_study.blend"))
print(f"Release error {release_error:.8f}, launch velocity {tuple(round(v, 3) for v in velocity)}")
