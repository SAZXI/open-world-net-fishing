"""Run with animation_study.blend open in Blender 5.3 to test a skinned GLB."""
import bpy
import json
import struct
from pathlib import Path
from mathutils.kdtree import KDTree

out = Path(__file__).resolve().parent
file = out / "fish_roundtrip.glb"
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 49
scene.render.fps, scene.render.fps_base = 24, 1
rig = bpy.data.objects["03 | Fish rig"]
fish = bpy.data.objects["03 | Skinned fish"]

def points(obj, frame):
    bpy.context.scene.frame_set(frame)
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    result = [evaluated.matrix_world @ v.co for v in mesh.vertices]
    evaluated.to_mesh_clear()
    return result

def directed_error(a, b):
    tree = KDTree(len(b))
    for i, p in enumerate(b):
        tree.insert(p, i)
    tree.balance()
    return max(tree.find(p)[2] for p in a)

source = {f: points(fish, f) for f in range(1, 50)}
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
fish.select_set(True)
bpy.context.view_layer.objects.active = rig
bpy.ops.export_scene.gltf(filepath=str(file), export_format="GLB", use_selection=True,
    export_animations=True, export_animation_mode="SCENE", export_frame_range=True,
    export_force_sampling=True, export_skins=True, export_morph=True, export_yup=True)

with file.open("rb") as stream:
    magic, version, size, chunk_size, chunk_type = struct.unpack("<4sIIII", stream.read(20))
    assert magic == b"glTF" and version == 2 and chunk_type == 0x4E4F534A
    gltf = json.loads(stream.read(chunk_size))
assert gltf.get("skins") and gltf.get("animations")
assert any("JOINTS_0" in p["attributes"] and "WEIGHTS_0" in p["attributes"]
           for m in gltf["meshes"] for p in m["primitives"])

# Reset only the in-memory scene. The source blend is never saved.
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps, scene.render.fps_base = 24, 1
bpy.ops.import_scene.gltf(filepath=str(file))
meshes = [obj for obj in scene.objects if obj.type == "MESH"
          and any(mod.type == "ARMATURE" for mod in obj.modifiers)]
assert len(meshes) == 1, [obj.name for obj in meshes]
target = meshes[0]
assert any(mod.type == "ARMATURE" for mod in target.modifiers)
errors = {}
for f in range(1, 50):
    result = points(target, f)
    errors[f] = max(directed_error(source[f], result), directed_error(result, source[f]))
report = {
    "blender": bpy.app.version_string,
    "fps": 24,
    "frames": [1, 49],
    "source_vertices": len(source[1]),
    "imported_vertices": len(target.data.vertices),
    "skins": len(gltf["skins"]),
    "animations": len(gltf["animations"]),
    "max_symmetric_vertex_distance": max(errors.values()),
    "frame_errors": errors,
    "action_ranges": {a.name: list(a.frame_range) for a in bpy.data.actions},
}
(out / "fish_gltf_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
print("GLB round-trip maximum distance:", report["max_symmetric_vertex_distance"])
assert max(errors.values()) < 1e-3, report["max_symmetric_vertex_distance"]
