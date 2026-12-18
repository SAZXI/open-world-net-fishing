"""Check the saved cast's hand contact, release, expansion and landing."""
import bpy
from mathutils import Vector

scene = bpy.context.scene
net = bpy.data.objects["Net | held then released"]
wrist = bpy.data.objects["Wrist"]
assert scene.timeline_markers["Release"].frame == 22
error = 0
for frame in range(1, 23):
    scene.frame_set(frame)
    error = max(error, (net.matrix_world.translation - wrist.matrix_world.translation).length)
assert error < 1e-5, error
leg_error = 0
for frame in range(1, 50):
    scene.frame_set(frame)
    for suffix, side in (("", -1), (".001", 1)):
        thigh = bpy.data.objects["Thigh" + suffix]
        shin = bpy.data.objects["Shin" + suffix]
        knee = bpy.data.objects["Knee" + suffix].matrix_world.translation
        ankle = bpy.data.objects["Root"].matrix_world @ Vector((0, side * .14, .18))
        def end(obj):
            return obj.matrix_world.translation + obj.matrix_world.to_quaternion() @ Vector((0, 0, .24))
        leg_error = max(leg_error, (end(thigh) - knee).length, (end(shin) - ankle).length)
assert leg_error < 1e-4, leg_error
scene.frame_set(22)
release = net.matrix_world.translation.copy()
scene.frame_set(27)
flight = net.matrix_world.translation.copy()
assert (flight - release).length > .3
scene.frame_set(49)
landed = net.matrix_world.translation.copy()
size = net.scale.x
scene.frame_set(43)
assert (net.matrix_world.translation - landed).length < 1e-5
assert abs(landed.z - .24) < 1e-5 and abs(size - .9) < 1e-5
print(f"Saved cast verified. Hand error {error:.8f}, leg endpoint error {leg_error:.8f}, landing height {landed.z:.4f}, net scale {size:.4f}")
