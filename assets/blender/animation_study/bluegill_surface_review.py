"""Render evaluated Bluegill source poses into a separate review image."""
import bpy
import json
import math
import runpy
import sys
from pathlib import Path
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parent
source_scene = bpy.context.scene
fish = bpy.data.objects["Fish_Bluegill"]
rig = bpy.data.objects["FishRig_Bluegill"]
tracks = rig.animation_data.nla_tracks
origin = rig.matrix_world.translation.copy()
samples = []
report = {"source": "common_fish_batch.blend", "mesh": fish.name, "fps": source_scene.render.fps, "clips": {}}
intensity_review = "--intensity" in sys.argv
smooth_review = "--smooth" in sys.argv
assert not (intensity_review and smooth_review)
if smooth_review:
    experiment = runpy.run_path(str(out / "bluegill_weight_smoothing.py"))
    original = experiment["original"]
    target = experiment["smoothed"][1]
    keys, head = experiment["keys"], experiment["head"]
    candidate = []
    for i,w in enumerate(original):
        blend = 0 if w[head]>=.9 else .25
        mixed = [(1-blend)*a+blend*b for a,b in zip(w,target[keys[i]])]
        total = sum(mixed)
        candidate.append([v/total for v in mixed] if total else w)
cases = ([("Flop_Loop", [1, 5, 12, 19], None), ("Flop_Loop", [1, 5, 12, 19], None)]
         if smooth_review else
         [("Flop_Loop", [1, 5, 12, 19], 1.0), ("Flop_Loop", [1, 5, 12, 19], .7)]
         if intensity_review else
         [("Swim_Loop", [1, 8, 16, 23], None), ("Flop_Loop", [1, 7, 13, 19], None)])
for row, (clip, frames, influence) in enumerate(cases):
    if smooth_review:
        experiment["apply"](original if row==0 else candidate)
    for track in tracks:
        track.mute = track.name != clip
    if influence is not None:
        strip = tracks[clip].strips[0]
        strip.use_animated_influence = True
        strip.influence = influence
        strip.keyframe_insert(data_path="influence", frame=1)
    label = clip if influence is None else f"Flop {influence:.0%}"
    if smooth_review:
        label = "Original" if row==0 else "Light smoothing"
    reference = None
    displacement = {}
    for col, frame in enumerate(frames):
        source_scene.frame_set(frame)
        deps = bpy.context.evaluated_depsgraph_get()
        evaluated = fish.evaluated_get(deps)
        mesh = bpy.data.meshes.new_from_object(evaluated, preserve_all_data_layers=True, depsgraph=deps)
        positions = [evaluated.matrix_world @ v.co for v in mesh.vertices]
        if reference is None:
            reference = positions
        displacement[str(frame)] = max((a-b).length for a,b in zip(positions, reference))
        offset = Vector(((col-1.5)*3.7, 1.8-row*3.6, 0))
        transform = (Matrix.Translation(offset) @ Matrix.Rotation(-math.pi/2, 4, "Z")
                     @ Matrix.Translation(-origin) @ evaluated.matrix_world)
        samples.append((mesh, transform, label + "  |  " + str(frame), offset))
    report["clips"][label] = {"frames": frames, "max_vertex_displacement_from_first": displacement}

# All snapshots are static evaluated meshes in a new scene. The source file is never saved.
review = bpy.data.scenes.new("Bluegill surface review")
bpy.context.window.scene = review
for mesh, transform, title, offset in samples:
    obj = bpy.data.objects.new(title, mesh)
    review.collection.objects.link(obj)
    obj.matrix_world = transform
    curve = bpy.data.curves.new("Frame label", "FONT")
    curve.body = title
    curve.size = .25
    curve.align_x = "CENTER"
    label = bpy.data.objects.new("Frame label", curve)
    review.collection.objects.link(label)
    label.location = offset + Vector((0, -1.45, 0))

camera_data = bpy.data.cameras.new("Review camera")
camera_data.type = "ORTHO"
camera_data.ortho_scale = 15.5
camera = bpy.data.objects.new("Review camera", camera_data)
review.collection.objects.link(camera)
camera.location = (0, 0, 18)
camera.rotation_euler = (0, 0, 0)
review.camera = camera
light_data = bpy.data.lights.new("Softbox", "AREA")
light_data.energy = 1800
light_data.shape = "DISK"
light_data.size = 9
light = bpy.data.objects.new("Softbox", light_data)
review.collection.objects.link(light)
light.location = (0, 0, 10)
world = bpy.data.worlds.new("Review world")
world.color = (.18, .18, .18)
review.world = world
review.render.engine = "BLENDER_EEVEE"
review.render.resolution_x = 1600
review.render.resolution_y = 850
review.render.resolution_percentage = 100
review.render.image_settings.file_format = "PNG"
prefix = ("bluegill_smoothing_review" if smooth_review else
          "bluegill_intensity_review" if intensity_review else "bluegill_surface_review")
review.render.filepath = str(out / (prefix + ".png"))
(out / (prefix + ".json")).write_text(json.dumps(report, indent=2), encoding="utf-8")
bpy.ops.render.render(write_still=True)
camera.location = (0, -10, 18)
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
oblique = ("bluegill_smoothing_oblique.png" if smooth_review else
           "bluegill_intensity_oblique.png" if intensity_review else "bluegill_surface_oblique.png")
review.render.filepath = str(out / oblique)
bpy.ops.render.render(write_still=True)
print("Bluegill surface review written", flush=True)
