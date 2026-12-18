"""Verify the saved retarget or twist study after reopening it."""
import bpy
import math

scene = bpy.context.scene
if "Target | long chain" in bpy.data.objects:
    source = bpy.data.objects["Source | short chain"]
    target = bpy.data.objects["Target | long chain"]
    assert target.animation_data and target.animation_data.action
    assert all(not target.pose.bones[n].constraints for n in ("Upper", "Lower"))
    worst = 0
    for frame in range(1, 26):
        scene.frame_set(frame)
        for name in ("Upper", "Lower"):
            a = source.pose.bones[name].matrix.to_quaternion()
            b = target.pose.bones[name].matrix.to_quaternion()
            worst = max(worst, a.rotation_difference(b).angle)
    assert worst < 1e-3, worst
    print(f"Saved retarget verified, maximum rotation difference {worst:.8f} rad")
else:
    scene.frame_set(25)
    def radius(name):
        obj = bpy.data.objects[name + " cylinder"]
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = evaluated.to_mesh()
        value = sum(math.hypot(v.co.x, v.co.z) for v in mesh.vertices[8*16:9*16]) / 16
        evaluated.to_mesh_clear()
        return value
    linear, volume = radius("Linear blend"), radius("Preserve volume")
    assert abs(linear - 0.5 * math.cos(math.radians(85))) < 1e-4
    assert abs(volume - 0.5) < 1e-4
    print(f"Saved twist verified, radii {linear:.6f} and {volume:.6f}")
