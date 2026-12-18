"""Run with ik_pole_study.blend open in background Blender."""
import bpy

rig = bpy.data.objects['IK pole study']
target = bpy.data.objects['IK pole study Target']
pole = bpy.data.objects['IK pole study Pole']
ik = rig.pose.bones['Lower'].constraints[0]
assert ik.type == 'IK' and ik.chain_count == 2 and not ik.use_stretch
assert ik.target == target and ik.pole_target == pole
errors = []
for frame in range(1, 50):
    bpy.context.scene.frame_set(frame)
    evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
    tip = evaluated.matrix_world @ evaluated.pose.bones['Lower'].tail
    errors.append((tip-target.matrix_world.translation).length)
assert max(errors) < .003, max(errors)
print('IK VERIFIED', {'frames': len(errors), 'max_target_error': max(errors),
    'pole_angle_degrees': ik.pole_angle*180/3.141592653589793})
