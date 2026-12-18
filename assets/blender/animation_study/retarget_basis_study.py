"""Compare local quaternion copying with rest-basis conversion on two chains."""
import bpy
import math
from mathutils import Vector, Quaternion
from pathlib import Path

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 1, 49, 24
names = ('Upper','Lower')

def chain(name,x,lengths,heading,rolls):
    data = bpy.data.armatures.new(name)
    obj = bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    obj.location.x = x
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode='EDIT')
    direction = Quaternion((0,0,1),heading) @ Vector((0,1,0))
    head, parent = Vector((0,0,0)), None
    for label,length,roll in zip(names,lengths,rolls):
        bone = data.edit_bones.new(label)
        bone.head, bone.tail, bone.roll = head, head+direction*length, roll
        if parent:
            bone.parent, bone.use_connect = parent, True
        parent, head = bone, bone.tail.copy()
    bpy.ops.object.mode_set(mode='OBJECT')
    return obj

source = chain('Source',-4,(1,.8),0,(0,0))
correct = chain('Converted',0,(1.3,.9),math.radians(25),(math.radians(70),math.radians(-35)))
naive = chain('Direct copy',4,(1.3,.9),math.radians(25),(math.radians(70),math.radians(-35)))
for obj in (source,correct,naive):
    obj.show_in_front = True
    for bone in obj.pose.bones:
        bone.rotation_mode = 'QUATERNION'

previous = {}
for frame in range(1,50):
    phase = math.tau*(frame-1)/48
    for index,name in enumerate(names):
        q = Quaternion((1,0,0),(.65-index*.15)*math.sin(phase-index*.6)) @ Quaternion((0,0,1),.4*math.cos(phase+index*.4))
        source.pose.bones[name].rotation_quaternion = q
        source.pose.bones[name].keyframe_insert(data_path='rotation_quaternion',frame=frame,group=name)
        rs = source.data.bones[name].matrix_local.to_quaternion()
        rt = correct.data.bones[name].matrix_local.to_quaternion()
        converted = rt.inverted() @ rs @ q @ rs.inverted() @ rt
        for obj,value in ((correct,converted),(naive,q.copy())):
            key = (obj.name,name)
            if key in previous:
                value.make_compatible(previous[key])
            previous[key] = value.copy()
            obj.pose.bones[name].rotation_quaternion = value
            obj.pose.bones[name].keyframe_insert(data_path='rotation_quaternion',frame=frame,group=name)

def delta(obj,name):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return evaluated.pose.bones[name].matrix.to_quaternion() @ obj.data.bones[name].matrix_local.to_quaternion().inverted()

def error(a,b):
    relative = a.inverted() @ b
    return 2*math.atan2(math.sqrt(relative.x**2+relative.y**2+relative.z**2),abs(relative.w))

errors = [0,0]
for frame in range(1,50):
    scene.frame_set(frame)
    for name in names:
        ref = delta(source,name)
        for i,obj in enumerate((correct,naive)):
            errors[i] = max(errors[i],error(ref,delta(obj,name)))
assert errors[0] < .002 and errors[1] > .3, errors
print('RETARGET BASIS', {'converted_max_rad':errors[0],'direct_max_rad':errors[1]})
scene.frame_set(13)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'retarget_basis_study.blend'))
