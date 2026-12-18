"""Verify the saved Blender study against the source-space FK at every frame."""
import json
from pathlib import Path
import bpy
from mathutils import Matrix, Vector
from bpy_extras.anim_utils import action_get_channelbag_for_slot

data = json.loads((Path(__file__).resolve().parent / "cmu_walk_reference.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1, 316, 120)
conversion = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
scale = .05


def point(p):
    return (conversion @ Vector(p)) * scale


peak = 0.0
for name, sequence in (("Recorded walk", data["raw"]), ("Filtered walk | radius 4", data["filtered"])):
    obj = bpy.data.objects[name]
    anim = obj.animation_data
    bag = action_get_channelbag_for_slot(anim.action, anim.action_slot)
    assert bag and all(len(c.keyframe_points) == len(sequence) for c in bag.fcurves)
    assert all(k.interpolation == "LINEAR" for c in bag.fcurves for k in c.keyframe_points)
    for frame, sample in enumerate(sequence, 1):
        scene.frame_set(frame)
        evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        ends = {}
        for spec, values in zip(data["bones"], sample["rotations"]):
            bone = evaluated.pose.bones[spec["name"]]
            if spec["name"] == "root":
                head = tail = point(sample["root"])
            else:
                head = ends[spec["parent"]]
                rows = [values[i:i + 3] for i in (0, 3, 6)]
                rotation = conversion @ Matrix(rows) @ conversion.transposed()
                direction = point(spec["end"]) - point(spec["start"])
                tail = head + rotation @ direction
                peak = max(peak, (bone.tail - tail).length)
            peak = max(peak, (bone.head - head).length)
            ends[spec["name"]] = tail
assert peak < 5e-5, peak
print("SAVED CMU WALK VERIFIED", {"frames_per_action": len(data["raw"]), "max_error": peak})
