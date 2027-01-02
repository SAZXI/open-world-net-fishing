"""Read-only Blender file inspection. Run with Blender 5.3 in background."""
import json
import math
from pathlib import Path
import bpy

root = Path(__file__).resolve().parents[1]
asset_root = root / "assets" / "blender"
files = sorted(p for pattern in ("*.blend", "*.blend1", "*.blend2") for p in asset_root.rglob(pattern))
results = []
for file in files:
    row = {"file": file.relative_to(root).as_posix(), "issues": []}
    try:
        bpy.ops.wm.open_mainfile(filepath=str(file), load_ui=False)
        row["objects"] = len(bpy.data.objects)
        row["meshes"] = len(bpy.data.meshes)
        for image in bpy.data.images:
            if image.source == "FILE" and image.filepath and not image.packed_file:
                target = Path(bpy.path.abspath(image.filepath, library=image.library))
                if not target.exists():
                    row["issues"].append("Missing image: " + str(target))
        for library in bpy.data.libraries:
            target = Path(bpy.path.abspath(library.filepath))
            if not target.exists():
                row["issues"].append("Missing library: " + str(target))
        for mesh in bpy.data.meshes:
            if any(not all(math.isfinite(v) for v in vertex.co) for vertex in mesh.vertices):
                row["issues"].append("Nonfinite mesh vertices: " + mesh.name)
            if any(poly.area <= 0 for poly in mesh.polygons):
                row["issues"].append("Zero-area polygons: " + mesh.name)
    except Exception as exc:
        row["issues"].append(type(exc).__name__ + ": " + str(exc))
    results.append(row)
    print("AUDIT", len(results), "/", len(files), row["file"], flush=True)
output = root / "tools" / "blender_file_audit.json"
output.write_text(json.dumps(results, indent=2), encoding="utf-8")
print("AUDIT COMPLETE", output, flush=True)
