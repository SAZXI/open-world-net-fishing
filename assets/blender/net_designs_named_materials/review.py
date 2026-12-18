"""Check the saved scene and render oblique views of every net."""
import json
import math
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here / "net_designs_named.blend"))
names = ("Twine", "Rope", "Reed", "Bamboo", "Iron", "Steel", "Silver",
         "LanternNet", "NightNet", "TideNet", "BubbleNet", "MagnetNet",
         "StormNet", "ChainNet", "GoldenNet")
report = {}
for name in names:
    obj = bpy.data.objects[name]
    assert obj.type == "MESH" and len(obj.data.vertices) > 0, name
    assert all(math.isfinite(c) for v in obj.data.vertices for c in v.co), name
    assert all(p.area > 1e-10 for p in obj.data.polygons), name
    used = {p.material_index for p in obj.data.polygons}
    assert len(used) >= 3, (name, used)
    for index in used:
        mat = obj.data.materials[index]
        assert mat and mat.use_nodes and any(n.type == "OUTPUT_MATERIAL" for n in mat.node_tree.nodes), name
    triangles = 0
    for part in [obj, *obj.children]:
        assert part.type == "MESH", part.name
        bm = bmesh.new()
        bm.from_mesh(part.data)
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges), part.name
        assert bm.calc_volume(signed=True) > 0, (part.name, "inverted normals")
        bm.free()
        part.data.calc_loop_triangles()
        triangles += len(part.data.loop_triangles)
    report[name] = {"triangles": triangles, "material_roles_used": len(used),
                    "rim_children": len(obj.children)}
(here / "quality_report.json").write_text(json.dumps(report, indent=2), encoding="utf-8")
scene = bpy.context.scene
camera = scene.camera
scene.render.resolution_x, scene.render.resolution_y = 2200, 700
scene.cycles.samples = 16
bpy.context.view_layer.update()
for row, y in enumerate((20, 0, -20), 1):
    for obj in scene.objects:
        if obj.type in {"MESH", "FONT", "CURVE"} and obj.name != "Backdrop":
            obj.hide_render = abs(obj.matrix_world.translation.y-y) > 9.5
    target = Vector((0, y, .4))
    camera.location = target + Vector((0, -21, 38))
    camera.rotation_euler = (target-camera.location).to_track_quat("-Z", "Y").to_euler()
    camera.data.ortho_scale = 96
    scene.render.filepath = str(here / f"previews/side_review_{row}.png")
    bpy.ops.render.render(write_still=True)
print("All 15 net meshes and material assignments verified", flush=True)
