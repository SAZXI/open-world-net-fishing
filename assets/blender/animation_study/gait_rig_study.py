"""Build a planar walking rig on an animated deck. Run with Blender 5.3."""
import bpy
import math
import sys
from mathutils import Vector
from pathlib import Path
from bpy_extras import anim_utils

OUT = Path(__file__).resolve().parent
running = '--' in sys.argv and 'run' in sys.argv[sys.argv.index('--')+1:]
mode = 'run' if running else 'walk'
speed, period, stance, lift = (2.1, 0.9, 0.32, 0.24) if running else (1.25, 0.8, 0.62, 0.16)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene['gait_mode'] = mode
scene.render.fps = 24
scene.frame_start, scene.frame_end = 1, 49

def material(name, rgb):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*rgb, 1)
    return mat

green = material('Left leg', (0.08, 0.65, 0.46))
amber = material('Right leg', (0.95, 0.48, 0.08))
bodymat = material('Body', (0.36, 0.55, 0.65))
deckmat = material('Deck', (0.16, 0.23, 0.28))
deck = bpy.data.objects.new('Animated deck space', None)
scene.collection.objects.link(deck)

def parent_to_deck(obj):
    obj.parent = deck
    return obj

def sphere(name, location, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8, location=location)
    obj = bpy.context.object
    obj.name, obj.scale = name, scale
    obj.data.materials.append(mat)
    return parent_to_deck(obj)

bpy.ops.mesh.primitive_cube_add(size=1, location=(2.1 if running else 1.25, 0, -0.08))
floor = bpy.context.object
floor.name, floor.scale = 'Walking surface', (9.5 if running else 7, 2, 0.16)
floor.data.materials.append(deckmat)
parent_to_deck(floor)

armdata = bpy.data.armatures.new('Walking skeleton')
rig = bpy.data.objects.new('Walking rig', armdata)
scene.collection.objects.link(rig)
parent_to_deck(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode='EDIT')
for side, y in [('L', -0.12), ('R', 0.12)]:
    for name, head, tail in [
        ('Upper', (0,y,0.82), (0,y,0.34)),
        ('Lower', (0,y,0.34), (0,y,-0.14)),
        ('Foot', (0,y,-0.14), (0.16,y,-0.14))]:
        bone = armdata.edit_bones.new(name+'.'+side)
        bone.head, bone.tail = head, tail
        if name != 'Upper':
            parent_name = 'Upper' if name == 'Lower' else 'Lower'
            bone.parent = armdata.edit_bones[parent_name+'.'+side]
            bone.use_connect = True
bpy.ops.object.mode_set(mode='OBJECT')

def rigid_mesh(bone_name, head, tail, radius, mat):
    a, b = Vector(head), Vector(tail)
    direction = b-a
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=direction.length,
        location=(a+b)/2)
    obj = bpy.context.object
    obj.name = bone_name+' mesh'
    obj.rotation_euler = direction.to_track_quat('Z','Y').to_euler()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    obj.data.materials.append(mat)
    obj.parent = rig
    group = obj.vertex_groups.new(name=bone_name)
    group.add(list(range(len(obj.data.vertices))), 1, 'REPLACE')
    mod = obj.modifiers.new('Rigid skin', 'ARMATURE')
    mod.object = rig

for side, y, mat in [('L', -0.12, green), ('R', 0.12, amber)]:
    rigid_mesh('Upper.'+side, (0,y,0.82), (0,y,0.34), 0.07, mat)
    rigid_mesh('Lower.'+side, (0,y,0.34), (0,y,-0.14), 0.055, mat)
    rigid_mesh('Foot.'+side, (0,y,-0.095), (0.16,y,-0.095), 0.045, mat)

torso = sphere('Torso', (0,0,1.03), (0.13,0.18,0.27), bodymat)
head_obj = sphere('Head', (0,0,1.37), (0.12,0.12,0.14), bodymat)

def solve(t, offset, y):
    phase = t/period+offset
    index = math.floor(phase)
    phase -= index
    anchor = speed*((index-offset)*period+stance*period/2)
    if phase < stance:
        x, z = anchor, 0
    else:
        u = (phase-stance)/(1-stance)
        x = anchor+speed*period*u*u*(3-2*u)
        z = lift*math.sin(math.pi*u)**2
    if running:
        step, contact = period/2, stance*period
        flight = step-contact
        elapsed = t%step
        if elapsed < contact:
            height = 0.78-9.81*flight*contact/(2*math.pi)*math.sin(math.pi*elapsed/contact)
        else:
            air = elapsed-contact
            height = 0.78+9.81*air*(flight-air)/2
    else:
        height = 0.82+0.025*math.cos(4*math.pi*t/period)
    hip = Vector((speed*t, y, height))
    target = Vector((x,y,z))
    delta = target-hip
    distance = delta.length
    direction = delta.normalized()
    bend_dir = Vector((-direction.z, 0, direction.x))
    bend = math.sqrt(max(0, 0.48**2-(distance/2)**2))
    knee = hip+direction*(distance/2)+bend_dir*bend
    return hip, knee, target

def pose_bone(name, head, tail, frame):
    bone = rig.pose.bones[name]
    rest = armdata.bones[name].matrix_local.to_quaternion()
    direction = (tail-head).normalized()
    rotation = (rest @ Vector((0,1,0))).rotation_difference(direction) @ rest
    from mathutils import Matrix
    bone.matrix = Matrix.Translation(head) @ rotation.to_matrix().to_4x4()
    bone.rotation_mode = 'QUATERNION'
    for prop in ('location', 'rotation_quaternion', 'scale'):
        bone.keyframe_insert(data_path=prop, frame=frame, group=name)
    bpy.context.view_layer.update()

for tick in range(193):
    frame = 1+tick/4
    t = tick/96
    angle = 0.12*math.sin(1.7*t)
    deck.location = (0.45*math.sin(1.1*t), 0, 0.16*math.sin(1.7*t))
    deck.rotation_euler[1] = -angle
    deck.keyframe_insert(data_path='location', frame=frame)
    deck.keyframe_insert(data_path='rotation_euler', frame=frame)
    for side, offset, y in [('L', 0, -0.12), ('R', 0.5, 0.12)]:
        hip, knee, target = solve(t, offset, y)
        pose_bone('Upper.'+side, hip, knee, frame)
        pose_bone('Lower.'+side, knee, target, frame)
        pose_bone('Foot.'+side, target, target+Vector((0.16,0,0)), frame)
    hip, _, _ = solve(t, 0, 0)
    torso.location = hip+Vector((0,0,0.21))
    head_obj.location = hip+Vector((0,0,0.55))
    torso.keyframe_insert(data_path='location', frame=frame)
    head_obj.keyframe_insert(data_path='location', frame=frame)

for obj in (deck, rig, torso, head_obj):
    bag = anim_utils.animdata_get_channelbag_for_assigned_slot(obj.animation_data)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = 'LINEAR'

center = 2.1 if running else 1.25
bpy.ops.object.camera_add(location=(center,-7,2.6))
camera = bpy.context.object
camera.rotation_euler = (Vector((center,0,0.75))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type, camera.data.ortho_scale = 'ORTHO', 6.5 if running else 4.5
scene.camera = camera
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.light = 'STUDIO'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = 900, 500, 100
scene.frame_set(12)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/('run_rig_study.blend' if running else 'gait_rig_study.blend')))
