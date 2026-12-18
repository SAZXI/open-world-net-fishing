"""Verify NLA blending in the saved Euler and quaternion comparison."""
import bpy
import math
from mathutils import Euler, Quaternion

scene = bpy.context.scene
base = Euler((.4,0,.3),'XYZ').to_quaternion()
layer = Euler((.8,.5,.6),'XYZ').to_quaternion()
def angle(a,b):
    q = a.normalized().inverted() @ b.normalized()
    return 2*math.atan2(math.sqrt(q.x*q.x+q.y*q.y+q.z*q.z),abs(q.w))
scene.frame_set(1)
for mode in ('REPLACE','ADD','COMBINE'):
    obj = bpy.data.objects[mode+' quaternion']
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    assert angle(ev.rotation_quaternion,base)<.001
scene.frame_set(25)
euler = [bpy.data.objects[mode+' Euler'].evaluated_get(bpy.context.evaluated_depsgraph_get()).rotation_euler.copy()
    for mode in ('REPLACE','ADD','COMBINE')]
assert abs(euler[0].x-.6)<.001 and abs(euler[1].x-.8)<.001 and abs(euler[2].x-.8)<.001
quats = [bpy.data.objects[mode+' quaternion'].evaluated_get(bpy.context.evaluated_depsgraph_get()).rotation_quaternion.copy()
    for mode in ('REPLACE','ADD','COMBINE')]
expected = base @ Quaternion().slerp(layer,.5)
combine_error = angle(quats[2],expected)
assert combine_error<.001,combine_error
layer = bpy.data.objects['COMBINE quaternion'].animation_data.nla_tracks['Layer'].strips[0]
assert abs(layer.scale-1.5)<1e-6 and layer.frame_start==13 and layer.frame_end==49
scene.frame_set(43)
later = bpy.data.objects['COMBINE quaternion'].evaluated_get(bpy.context.evaluated_depsgraph_get()).rotation_quaternion.copy()
assert angle(later,quats[2])>.1
print('NLA VERIFIED', {'euler_x':[q.x for q in euler], 'quaternion_norms':[q.magnitude for q in quats],
    'combine_error_rad':combine_error,'add_vs_combine_rad':angle(quats[1],quats[2])})
