"""Verify the saved dialogue study and packed audio."""
import bpy

scene = bpy.context.scene
sound = scene.sequence_editor.strips["Dialogue take"].sound
assert sound.packed_file is not None
mouth = bpy.data.objects["Mouth shapes"]
keys = mouth.data.shape_keys.key_blocks
assert len(keys) == 9 and "Smile" in keys
assert max(abs(a.co.x-b.co.x) for a,b in zip(keys["Smile"].data, keys["Basis"].data)) < 1e-5
assert max(abs(a.co.z-b.co.z) for a,b in zip(keys["Smile"].data, keys["Basis"].data)) < .05
values = []
for frame in range(1, 52):
    scene.frame_set(frame)
    values.append(max(k.value for k in keys if k.name not in ("Basis", "Smile")))
assert max(values) > .8 and min(values) < .1
for step in range(201):
    frame = 1 + step / 4
    scene.frame_set(int(frame), subframe=frame % 1)
    weights = [k.value for k in keys if k.name not in ("Basis", "Smile")]
    assert min(weights) >= -1e-5 and sum(weights) <= 1.001, (frame, weights)
scene.frame_set(31)
assert keys["Smile"].value > .65
blink_frame = 1 + .57 * 24
scene.frame_set(int(blink_frame), subframe=blink_frame % 1)
blink = bpy.data.objects["Blink control"].scale.z
assert blink < .05
scene.frame_set(1)
print("Saved dialogue verified. Packed sound, changing mouth shapes, and blink checked.")
