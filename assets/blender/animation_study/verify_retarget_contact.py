"""Verify planted-foot error and copied local rotations in the saved scene."""
import bpy
import math
from mathutils import Vector

source, copied, corrected = (bpy.data.objects[n] for n in ('Source contact','Rotation transfer','Contact IK'))
def basis(obj,label):
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    bone = ev.pose.bones[label]
    rest = obj.data.bones[label].matrix_local.to_quaternion()
    pose = bone.matrix.to_quaternion()
    if bone.parent:
        rest = obj.data.bones[bone.parent.name].matrix_local.to_quaternion().inverted() @ rest
        pose = bone.parent.matrix.to_quaternion().inverted() @ pose
    return rest.inverted() @ pose
def error(obj,offset):
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return ((ev.matrix_world @ ev.pose.bones['Lower'].tail)-Vector((offset+.15,0,0))).length
maxima, rotation_error = [0,0,0], 0
for frame in range(1,50):
    bpy.context.scene.frame_set(frame)
    for i,(obj,offset) in enumerate(((source,-4),(copied,0),(corrected,4))):
        maxima[i] = max(maxima[i],error(obj,offset))
    for label in ('Upper','Lower'):
        q = basis(source,label).inverted() @ basis(copied,label)
        rotation_error = max(rotation_error,2*math.atan2(math.sqrt(q.x*q.x+q.y*q.y+q.z*q.z),abs(q.w)))
assert maxima[0]<.003 and maxima[1]>.25 and maxima[2]<.003 and rotation_error<.001, (maxima,rotation_error)
print('CONTACT VERIFIED', {'frames':49,'foot_errors':maxima,'local_copy_error_rad':rotation_error})
