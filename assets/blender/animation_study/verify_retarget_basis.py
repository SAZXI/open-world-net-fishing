"""Check global rest-relative rotations in the saved retarget study."""
import bpy
import math

source, converted, direct = (bpy.data.objects[n] for n in ('Source','Converted','Direct copy'))
def delta(obj,name):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    return evaluated.pose.bones[name].matrix.to_quaternion() @ obj.data.bones[name].matrix_local.to_quaternion().inverted()
def error(a,b):
    q = a.inverted() @ b
    return 2*math.atan2(math.sqrt(q.x*q.x+q.y*q.y+q.z*q.z),abs(q.w))
maxima = [0,0]
for frame in range(1,50):
    bpy.context.scene.frame_set(frame)
    for name in ('Upper','Lower'):
        reference = delta(source,name)
        for i,obj in enumerate((converted,direct)):
            maxima[i] = max(maxima[i],error(reference,delta(obj,name)))
assert maxima[0] < .0001 and maxima[1] > .3, maxima
print('BASIS VERIFIED', {'frames':49,'converted_max_rad':maxima[0],'direct_max_rad':maxima[1]})
