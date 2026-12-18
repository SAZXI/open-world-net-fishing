"""Extract the two low-poly planks, UVs, and the packed normal map for Studio."""
import bpy
import base64
import json
from array import array
from pathlib import Path

here = Path(__file__).resolve().parent
source = here.parent.parent / "blender" / "poly_learning"
bpy.ops.wm.open_mainfile(filepath=str(source / "plank_bake_lesson.blend"))
scale = 8 / 2.2
parts = []
for name in ("Low | baked plank", "Low | plain plank"):
    obj = bpy.data.objects[name]
    mesh = obj.data
    mesh.calc_loop_triangles()
    coords = [obj.matrix_world @ v.co for v in mesh.vertices]
    points = [[round(v.x*scale, 5), round(v.z*scale, 5), round(-v.y*scale, 5)] for v in coords]
    uv = mesh.uv_layers.active.data
    faces = [[*t.vertices, *[round(c, 6) for i in t.loops for c in uv[i].uv]]
             for t in mesh.loop_triangles]
    parts.append(dict(name=name, vertices=points, faces=faces))

image = bpy.data.images["Plank | tangent normal"]
pixels = array("f", [0]) * (512*512*4)
image.pixels.foreach_get(pixels)
size = 128
rgba = bytearray()
for y in range(size):
    for x in range(size):
        i = 4*((511-y*4)*512+x*4)
        rgba.extend(max(0, min(255, round(pixels[i+c]*255))) for c in range(3))
        rgba.append(255)
output = dict(parts=parts, normal=base64.b64encode(rgba).decode(), size=size)
(here / "bake_preview.json").write_text(json.dumps(output, separators=(",", ":")), encoding="utf-8")
print("BAKE PREVIEW", len(parts), size, len(rgba), flush=True)
