"""Compare rotation transfer and planted-foot IK across different leg lengths."""
import bpy
import math
from mathutils import Vector
from pathlib import Path

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 1, 49, 24
names = ('Upper','Lower')

def empty(name,point):
    obj = bpy.data.objects.new(name,None)
    scene.collection.objects.link(obj)
    obj.location = point
    obj.empty_display_type, obj.empty_display_size = 'SPHERE', .12
    return obj

def chain(name,offset,lengths,ik):
    data = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    head, parent = Vector((0,0,0)), None
    tails = (Vector((.15,0,-lengths[0])), Vector((0,0,-sum(lengths))))
    for label,tail in zip(names,tails):
        bone = data.edit_bones.new(label)
        bone.head, bone.tail = head, tail
        if parent:
            bone.parent, bone.use_connect = parent, True
        parent, head = bone, bone.tail.copy()
    bpy.ops.object.mode_set(mode='OBJECT')
    obj.show_in_front = True
    for bone in obj.pose.bones:
        bone.rotation_mode = 'QUATERNION'
    if ik:
        con = obj.pose.bones['Lower'].constraints.new('IK')
        con.target = empty(name+' foot',(offset+.15,0,0))
        con.pole_target = empty(name+' pole',(offset+1,0,.8))
        con.chain_count, con.use_stretch, con.iterations = 2, False, 100
    for frame in range(1,50):
        t = math.tau*(frame-1)/48
        obj.location = (offset+.2*math.sin(t),0,1.4+.04*math.cos(t))
        obj.keyframe_insert(data_path='location',frame=frame)
    return obj

source = chain('Source contact',-4,(.8,.8),True)
copied = chain('Rotation transfer',0,(1.05,.95),False)
correct = chain('Contact IK',4,(1.05,.95),True)
previous = {}
for frame in range(1,50):
    scene.frame_set(frame)
    evaluated = source.evaluated_get(bpy.context.evaluated_depsgraph_get())
    for label in names:
        pose = evaluated.pose.bones[label]
        rest = source.data.bones[label].matrix_local.to_quaternion()
        rotation = pose.matrix.to_quaternion()
        if pose.parent:
            parent_rest = source.data.bones[pose.parent.name].matrix_local.to_quaternion()
            rest = parent_rest.inverted() @ rest
            rotation = pose.parent.matrix.to_quaternion().inverted() @ rotation
        q = rest.inverted() @ rotation
        if label in previous:
            q.make_compatible(previous[label])
        previous[label] = q.copy()
        bone = copied.pose.bones[label]
        bone.rotation_quaternion = q
        bone.keyframe_insert(data_path='rotation_quaternion',frame=frame,group=label)

def foot_error(obj,offset):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    tip = evaluated.matrix_world @ evaluated.pose.bones['Lower'].tail
    return (tip-Vector((offset+.15,0,0))).length

errors = [0,0,0]
for frame in range(1,50):
    scene.frame_set(frame)
    for i,(obj,offset) in enumerate(((source,-4),(copied,0),(correct,4))):
        errors[i] = max(errors[i],foot_error(obj,offset))
assert errors[0] < .003 and errors[1] > .25 and errors[2] < .003, errors
print('CONTACT RETARGET', {'source':errors[0],'rotation_only':errors[1],'contact_ik':errors[2]})
scene.frame_set(13)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'retarget_contact_study.blend'))
