"""Validate source meshes and round-trip every exported FBX in Blender."""
import json
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

here = Path(__file__).resolve().parent
profiles = json.loads((here / "net_designs.json").read_text(encoding="utf-8"))
bpy.ops.wm.open_mainfile(filepath=str(here / "net_designs.blend"))


def inspect(mesh):
    mesh.calc_loop_triangles()
    bm = bmesh.new()
    bm.from_mesh(mesh)
    result = {
        "triangles": len(mesh.loop_triangles),
        "nonmanifold": sum(not e.is_manifold for e in bm.edges),
        "inconsistent": sum(e.is_manifold and not e.is_contiguous for e in bm.edges),
        "degenerate": sum(f.calc_area() < 1e-8 for f in bm.faces),
        "volume": round(bm.calc_volume(signed=True), 5),
    }
    bm.free()
    return result


def bounds(objects):
    pts = [o.matrix_world @ v.co for o in objects for v in o.data.vertices]
    return [max(p[i] for p in pts)-min(p[i] for p in pts) for i in range(3)]


expected = {}
for profile in profiles:
    name = profile["id"]
    obj = bpy.data.objects[name]
    result = inspect(obj.data)
    assert result["nonmanifold"] == result["inconsistent"] == result["degenerate"] == 0, (name, result)
    assert result["volume"] > 0, (name, result)
    assert result["triangles"] < 20000, (name, result)
    # World dimensions are independent of the gallery placement.
    expected[name] = (bounds([obj]), result)

bpy.ops.wm.read_factory_settings(use_empty=True)
for profile in profiles:
    name = profile["id"]
    path = here / "exports" / (name + ".fbx")
    assert path.stat().st_size > 0
    bpy.ops.import_scene.fbx(filepath=str(path))
    objects = [o for o in bpy.context.selected_objects if o.type == "MESH"]
    assert len(objects) == 1, (name, len(objects))
    bpy.context.view_layer.update()
    dims = bounds(objects)
    source_dims, source = expected[name]
    assert max(abs(a-b) for a,b in zip(dims,source_dims)) < .002, (name,dims,source_dims)
    imported = inspect(objects[0].data)
    assert imported["triangles"] == source["triangles"], (name, imported, source)
    assert len(objects[0].data.materials) >= 5, (name, "missing materials")
    print("QA", name, source["triangles"], "dimensions", [round(v,3) for v in dims], flush=True)
    bpy.ops.object.delete(use_global=False)
print("All net source and FBX checks passed", flush=True)
