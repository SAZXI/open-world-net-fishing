"""Read-only FBX import checks using Blender. No source files are saved."""
import json
import math
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[1]
files = sorted((root / "assets").rglob("*.fbx"))
results = []
for file in files:
    row = {"file": file.relative_to(root).as_posix(), "issues": []}
    try:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.fbx(filepath=str(file))
        meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
        row["meshes"] = len(meshes)
        row["armatures"] = [obj.name for obj in bpy.data.objects if obj.type == "ARMATURE"]
        row["actions"] = [action.name for action in bpy.data.actions]
        if not meshes:
            row["issues"].append("No mesh imported")
        for obj in meshes:
            if not obj.data.vertices or not obj.data.polygons:
                row["issues"].append("Empty mesh: " + obj.name)
            if any(not all(math.isfinite(v) for v in vertex.co) for vertex in obj.data.vertices):
                row["issues"].append("Nonfinite vertices: " + obj.name)
            if any(face.area <= 0 for face in obj.data.polygons):
                row["issues"].append("Zero-area faces: " + obj.name)
        active_batch = any(part in file.as_posix() for part in
                           ("/common_fish/fbx/", "/uncommon_fish/fbx/", "/unusual_fish/fbx/"))
        if active_batch:
            expected = ["Spine_Head", "Spine_Mid", "Spine_Tail", "Tail_Fin"]
            rigs = [obj for obj in bpy.data.objects if obj.type == "ARMATURE"]
            if len(rigs) != 1 or set(rigs[0].data.bones.keys()) != set(expected):
                row["issues"].append("Unexpected fish bone set")
            else:
                bones = rigs[0].data.bones
                for parent, child in zip(expected, expected[1:]):
                    if not bones[child].parent or bones[child].parent.name != parent:
                        row["issues"].append("Unexpected parent for " + child)
                for obj in meshes:
                    for vertex in obj.data.vertices:
                        weights = [g.weight for g in vertex.groups
                                   if obj.vertex_groups[g.group].name in expected and g.weight > 0]
                        if not weights or len(weights) > 4 or abs(sum(weights) - 1) > 0.001:
                            row["issues"].append("Invalid skin weights: " + obj.name)
                            break
    except Exception as exc:
        row["issues"].append(type(exc).__name__ + ": " + str(exc))
    results.append(row)
    print("FBX AUDIT", len(results), "/", len(files), row["file"], flush=True)
(root / "tools/fbx_file_audit.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
print("FBX AUDIT COMPLETE", flush=True)
