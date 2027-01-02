"""Read-only GLB import checks using Blender. No source files are saved."""
import json
import math
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[1]
results = []
for file in sorted((root / "assets").rglob("*.glb")):
    row = {"file": file.relative_to(root).as_posix(), "issues": []}
    try:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=str(file))
        meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
        row["meshes"] = len(meshes)
        if not meshes:
            row["issues"].append("No mesh imported")
        for obj in meshes:
            if not obj.data.vertices or not obj.data.polygons:
                row["issues"].append("Empty mesh: " + obj.name)
            if any(not all(math.isfinite(v) for v in vertex.co) for vertex in obj.data.vertices):
                row["issues"].append("Nonfinite vertices: " + obj.name)
            if any(face.area <= 0 for face in obj.data.polygons):
                row["issues"].append("Zero-area faces: " + obj.name)
    except Exception as exc:
        row["issues"].append(type(exc).__name__ + ": " + str(exc))
    results.append(row)
    print("GLB AUDIT", len(results), row["file"], flush=True)
(root / "tools/glb_file_audit.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
print("GLB AUDIT COMPLETE", flush=True)
