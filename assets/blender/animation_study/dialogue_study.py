"""Build a shape-key dialogue study from the local synthesized speech cues."""
import bpy
import json
import math
import sys
from pathlib import Path
from mathutils import Vector
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
data_dir = out.parents[1] / "animation_study"
custom = "--" in sys.argv
take_path = Path(sys.argv[sys.argv.index("--")+1]) if custom else data_dir / "dialogue_take.json"
take = json.loads(take_path.read_text(encoding="utf-8-sig"))
assert take["audio"] == "dialogue_take.wav", "Use the study's recorded audio"
assert take["cues"] and all(a["timeMs"] < b["timeMs"] for a,b in zip(take["cues"],take["cues"][1:]))
shapes = json.loads((data_dir / "viseme_shapes.json").read_text(encoding="utf-8"))
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.render.fps = 24
scene.frame_start, scene.frame_end = 1, 51

def material(name, rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb, 1)
    return m

skin = material("Clay skin", (.72, .38, .23))
white = material("Eye white", (.9, .86, .75))
dark = material("Mouth and pupils", (.055, .025, .035))
lip = material("Lip rim", (.43, .14, .11))
brow = material("Brows", (.18, .075, .045))

def empty(name, parent=None, loc=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    scene.collection.objects.link(obj)
    obj.parent, obj.location = parent, loc
    obj.empty_display_size = .08
    return obj

def sphere(name, parent, loc, scale, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12)
    obj = bpy.context.object
    obj.name, obj.parent, obj.location, obj.scale = name, parent, loc, scale
    obj.data.materials.append(mat)
    return obj

head = empty("Head motion")
sphere("Head", head, (0, 0, 0), (.85, .60, 1), skin)
sphere("Nose", head, (0, -.58, .02), (.12, .17, .20), skin)
eyes, pupils, brows = [], [], []
for side in (-1, 1):
    eye = empty("Blink control", head, (side * .31, -.535, .23))
    eyes.append(eye)
    sphere("Eye", eye, (0, 0, 0), (.23, .07, .15), white)
    pupils.append(sphere("Pupil", eye, (0, -.065, 0), (.075, .035, .09), dark))
    obj = sphere("Brow", head, (side * .31, -.53, .47), (.25, .065, .045), brow)
    obj.rotation_euler.y = side * .16
    brows.append(obj)

# A lip rim and a dark interior share the same shape keys.
names = list(shapes["shapes"])
segments = 32
def mouth_points(width, height):
    points = []
    for outer in (False, True):
        w, h = (width + .035, height + .025) if outer else (width, height)
        for i in range(segments):
            a = 2 * math.pi * i / segments
            points.append((w * math.cos(a), -.615 if outer else -.620, -.38 + h * math.sin(a)))
    return points

mesh = bpy.data.meshes.new("Mouth mesh")
faces = [tuple(range(segments))]
for i in range(segments):
    j = (i + 1) % segments
    faces.append((i, j, j + segments, i + segments))
mesh.from_pydata(mouth_points(*shapes["shapes"]["neutral"]), [], faces)
mesh.update()
mouth = bpy.data.objects.new("Mouth shapes", mesh)
scene.collection.objects.link(mouth)
mouth.parent = head
mesh.materials.append(dark)
mesh.materials.append(lip)
for face in mesh.polygons:
    face.material_index = 0 if face.index == 0 else 1
mouth.shape_key_add(name="Basis")
keys = {}
for name in names:
    if name == "neutral":
        continue
    key = mouth.shape_key_add(name=name)
    for vertex, co in zip(key.data, mouth_points(*shapes["shapes"][name])):
        vertex.co = co
    keys[name] = key
smile = mouth.shape_key_add(name="Smile", from_mix=False)
for vertex, base in zip(smile.data, mesh.shape_keys.key_blocks["Basis"].data):
    x, y, z = base.co
    vertex.co = (x, y, z + .045 * (abs(x) / .265) ** 2)

teeth = sphere("Upper teeth", head, (0, -.635, -.35), (.2, .012, .025), white)
tongue = sphere("Tongue", head, (0, -.633, -.48), (.15, .012, .035), lip)

def key_pose(ms, name):
    frame = 1 + ms * 24 / 1000
    for shape, key in keys.items():
        key.value = 1 if shape == name else 0
        key.keyframe_insert(data_path="value", frame=frame)
    width, height = shapes["shapes"][name]
    show_teeth = name in ("teeth", "bite", "wide")
    show_tongue = name in ("open", "tongue")
    teeth.location.z = -.38 + height * .57
    teeth.scale = (width * .75 if show_teeth else .0001, .012, min(.025, height * .35) if show_teeth else .0001)
    tongue.location.z = -.38 - height * .60
    tongue.scale = (width * .62 if show_tongue else .0001, .012, height * .24 if show_tongue else .0001)
    for obj in (teeth, tongue):
        obj.keyframe_insert(data_path="location", frame=frame)
        obj.keyframe_insert(data_path="scale", frame=frame)

cues = take["cues"]
mapping = shapes["mapping"]
key_pose(0, mapping[cues[0]["viseme"]])
previous_name = mapping[cues[0]["viseme"]]
for i in range(1, len(cues)):
    cue, previous = cues[i], cues[i - 1]
    next_time = cues[i + 1]["timeMs"] if i + 1 < len(cues) else cue["timeMs"] + 60
    start = cue["timeMs"] - min(35, (cue["timeMs"] - previous["timeMs"]) * .45)
    end = cue["timeMs"] + min(12, (next_time - cue["timeMs"]) * .2)
    name = mapping[cue["viseme"]]
    key_pose(start, previous_name)
    key_pose(end, name)
    previous_name = name
    scene.timeline_markers.new(f"Viseme {cue['viseme']}", frame=round(1 + cue["timeMs"] * 24 / 1000))
for frame, amount in ((1, 0), (9, .10), (20, .05), (31, .70), (40, .55), (51, .20)):
    smile.value = amount
    smile.keyframe_insert(data_path="value", frame=frame)
bag = anim_utils.animdata_get_channelbag_for_assigned_slot(mesh.shape_keys.animation_data)
for curve in bag.fcurves:
    for key in curve.keyframe_points:
        key.interpolation = "BEZIER"
        key.handle_left_type = key.handle_right_type = "AUTO_CLAMPED"

for eye in eyes:
    for center in (.57, 1.68):
        for t, height in ((center - .075, 1), (center, .04), (center + .075, 1)):
            eye.scale = (1, 1, height)
            eye.keyframe_insert(data_path="scale", frame=1 + t * 24)
    eye.scale = (1, 1, 1)
for frame, yaw, pitch in ((1, 0, 0), (9, -5, 2), (20, 3, -2), (30, 5, 1), (42, 0, 0), (51, 0, 0)):
    head.rotation_euler = (math.radians(pitch), 0, math.radians(yaw))
    head.keyframe_insert(data_path="rotation_euler", frame=frame)

for frame, gaze, lift in ((1, 0, 0), (6, -.035, .012), (16, -.025, .018),
                          (24, .035, .012), (34, .025, .006), (44, 0, 0), (51, 0, 0)):
    for pupil in pupils:
        pupil.location.x = gaze
        pupil.keyframe_insert(data_path="location", frame=frame)
    for obj in brows:
        obj.location.z = .47 + lift
        obj.keyframe_insert(data_path="location", frame=frame)

editor = scene.sequence_editor_create()
sound = editor.strips.new_sound(name="Dialogue take", filepath=str(data_dir / take["audio"]), channel=1, frame_start=1)
camera_data = bpy.data.cameras.new("Face camera")
camera = bpy.data.objects.new("Face camera", camera_data)
scene.collection.objects.link(camera)
camera.location = (0, -6, .3)
camera.rotation_euler = (Vector((0, 0, 0)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera_data.type, camera_data.ortho_scale = "ORTHO", 2.7
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x, scene.render.resolution_y = 640, 640
scene.render.resolution_percentage = 100
bpy.ops.file.pack_all()
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out / ("dialogue_alignment_custom.blend" if custom else "dialogue_study.blend")))
print("Dialogue study saved. Packed audio:", bool(sound.sound.packed_file))
