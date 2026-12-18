"""Verify the saved walking rig at keys and between keys."""
import bpy
import math
from mathutils import Vector

scene = bpy.context.scene
rig = bpy.data.objects['Walking rig']
deck = bpy.data.objects['Animated deck space']
running = scene.get('gait_mode') == 'run'

def target(t, offset, y):
    period, stance, speed, lift = (0.9,0.32,2.1,0.24) if running else (0.8,0.62,1.25,0.16)
    cycle = t/period+offset
    index = math.floor(cycle)
    phase = cycle-index
    x = speed*((index-offset)*period+stance*period/2)
    if phase < stance:
        return Vector((x,y,0)), True
    u = (phase-stance)/(1-stance)
    return Vector((x+speed*period*u*u*(3-2*u),y,lift*math.sin(math.pi*u)**2)), False

key_error = mid_error = planted_error = length_error = sole_error = 0
for tick in range(385):
    frame = 1+tick//8
    sub = (tick%8)/8
    scene.frame_set(frame, subframe=sub)
    t = ((frame-1)+sub)/24
    to_deck = deck.matrix_world.inverted() @ rig.matrix_world
    for side, offset, y in [('L',0,-0.12),('R',0.5,0.12)]:
        upper, lower, foot = [rig.pose.bones[n+'.'+side] for n in ('Upper','Lower','Foot')]
        expected, planted = target(t,offset,y)
        actual = to_deck @ foot.head
        error = (actual-expected).length
        if tick%2: mid_error = max(mid_error,error)
        else: key_error = max(key_error,error)
        if planted: planted_error = max(planted_error,error)
        length_error = max(length_error, abs((upper.tail-upper.head).length-0.48),
            abs((lower.tail-lower.head).length-0.48), (upper.tail-lower.head).length,
            (lower.tail-foot.head).length)
        if tick%8 == 0 and planted:
            mesh = bpy.data.objects['Foot.'+side+' mesh'].evaluated_get(bpy.context.evaluated_depsgraph_get())
            transform = deck.matrix_world.inverted() @ mesh.matrix_world
            bottom = min((transform @ v.co).z for v in mesh.data.vertices)
            sole_error = max(sole_error,abs(bottom))

assert key_error < 2e-5, key_error
assert length_error < 2e-5, length_error
assert sole_error < 2e-5, sole_error
assert mid_error < 0.001, mid_error
print(f'Gait rig verified: key {key_error:.3g}, midpoint {mid_error:.3g}, planted {planted_error:.3g}, length {length_error:.3g}, sole {sole_error:.3g}')
