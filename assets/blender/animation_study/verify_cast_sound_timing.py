"""Verify the scene anchors used by the cast sound pass."""
import bpy

scene = bpy.context.scene
net = bpy.data.objects['Net | held then released']
hand = bpy.data.objects['Wrist']
scene.frame_set(43)
release_error = (net.matrix_world.translation-hand.matrix_world.translation).length
assert release_error < 1e-5, release_error
heights = []
for frame in range(44, 97):
    scene.frame_set(frame)
    heights.append((frame,net.matrix_world.translation.z))
contact = next(frame for frame,z in heights if z <= .24001)
assert contact == 67, contact
assert dict(heights)[66] > .24
print(f'Sound anchors verified. Release frame 43, contact frame {contact}, release error {release_error:.3g}.')
