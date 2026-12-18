"""Evaluate a two-bone IK chain and its pole target in Blender 5.3."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
bpy.context.preferences.filepaths.save_version = 0
scene.frame_start, scene.frame_end = 1, 49
scene.render.fps = 24

def make_chain(name, origin):
    data = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, data)
    scene.collection.objects.link(rig)
    rig.location = origin
    bpy.context.view_layer.objects.active = rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    upper = data.edit_bones.new('Upper')
    upper.head, upper.tail = (0, 0, 1.6), (.18, 0, .8)
    lower = data.edit_bones.new('Lower')
    lower.head, lower.tail = upper.tail, (0, 0, 0)
    lower.parent, lower.use_connect = upper, True
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.select_set(False)
    def empty(label, position, display):
        obj = bpy.data.objects.new(name+' '+label, None)
        scene.collection.objects.link(obj)
        obj.empty_display_type, obj.empty_display_size = display, .16
        obj.location = Vector(origin)+Vector(position)
        return obj
    target = empty('Target', (.12, .1, .25), 'SPHERE')
    pole = empty('Pole', (1, 0, .8), 'CONE')
    ik = rig.pose.bones['Lower'].constraints.new('IK')
    ik.target, ik.pole_target = target, pole
    ik.chain_count, ik.use_stretch = 2, False
    ik.iterations = 100
    rig.show_in_front = True
    return rig, target, pole, ik

def evaluate(rig, target, pole):
    bpy.context.view_layer.update()
    evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mat = evaluated.matrix_world
    hip = mat @ evaluated.pose.bones['Upper'].head
    knee = mat @ evaluated.pose.bones['Upper'].tail
    tip = mat @ evaluated.pose.bones['Lower'].tail
    axis = (target.matrix_world.translation-hip).normalized()
    bend = knee-hip
    toward = pole.matrix_world.translation-hip
    bend -= axis*bend.dot(axis)
    toward -= axis*toward.dot(axis)
    alignment = bend.normalized().dot(toward.normalized()) if bend.length > 1e-7 and toward.length > 1e-7 else None
    return (tip-target.matrix_world.translation).length, bend.length, alignment

rig, target, pole, ik = make_chain('IK pole study', (0, 0, 0))
results = []
for i in range(16):
    ik.pole_angle = -math.pi+i*math.tau/16
    error, bend, alignment = evaluate(rig, target, pole)
    results.append((alignment, ik.pole_angle, error, bend))
best = max(results, key=lambda row: row[0])
coarse = best[1]
for i in range(-45, 46):
    ik.pole_angle = coarse+math.radians(i/4)
    error, bend, alignment = evaluate(rig, target, pole)
    results.append((alignment, ik.pole_angle, error, bend))
best = max(results, key=lambda row: row[0])
ik.pole_angle = best[1]
assert best[0] > .98 and best[2] < .002, best
original_pole = pole.location.copy()
pole.location.x *= -1
opposite = evaluate(rig, target, pole)
assert opposite[2] > .98 and opposite[0] < .002, opposite
pole.location = original_pole
target.location = (0, 0, -.5)
unreachable = evaluate(rig, target, pole)
assert unreachable[0] > .4, unreachable
target.location = (0, 0, 1.6-2*math.hypot(.18,.8)+.0001)
straight = evaluate(rig, target, pole)
assert straight[1] < .03, straight
print('POLE STUDY', {'best_angle_deg': math.degrees(best[1]), 'alignment': best[0],
    'target_error': best[2], 'opposite_alignment': opposite[2],
    'unreachable_error': unreachable[0], 'near_straight_bend': straight[1]})

# Animate a reachable target and sweep the pole around the chain.
for frame in range(1, 50):
    t = (frame-1)/48
    target.location = (.15*math.sin(math.tau*t), .12*math.sin(math.tau*t), .25-.2*math.sin(math.pi*t))
    pole.location = (math.cos(math.tau*t), math.sin(math.tau*t), .8)
    target.keyframe_insert(data_path='location', frame=frame)
    pole.keyframe_insert(data_path='location', frame=frame)
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'ik_pole_study.blend'))
