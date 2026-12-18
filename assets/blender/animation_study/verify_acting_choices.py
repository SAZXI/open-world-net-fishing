"""Check saved acting poses and the net transfer against the authored samples."""
import json
from pathlib import Path
import bpy
from mathutils import Vector

data = json.loads((Path(__file__).resolve().parent / "acting_choices_cache.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1, 85, 24)
peak = 0
for variant, offset in (("eager", -2.25), ("reluctant", .45)):
    for frame, pose in enumerate(data[variant], 1):
        scene.frame_set(frame)
        deps = bpy.context.evaluated_depsgraph_get()
        for name, p, depth in (("Head", pose["head"], 0), ("Hand", pose["arm"]["hand"], -.10),
                               ("Rear hand", pose["offArm"]["hand"], .10),
                               ("Net grip", pose["net"]["position"], -.10)):
            obj = bpy.data.objects[variant + " | " + name].evaluated_get(deps)
            expected = Vector((p[0] + offset, depth, p[1]))
            peak = max(peak, (obj.matrix_world.translation - expected).length)
assert peak < 1e-5, peak
print("ACTING STUDY VERIFIED", {"frames_per_variant": 85, "max_position_error": peak})
