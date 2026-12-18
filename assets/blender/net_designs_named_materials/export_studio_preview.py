"""Export the named Blender meshes for a temporary, local Studio preview."""
import json
from collections import defaultdict
from pathlib import Path

import bpy

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here / "net_designs_named.blend"))
bpy.context.view_layer.update()
names = ("Twine", "Rope", "Reed", "Bamboo", "Iron", "Steel", "Silver",
         "LanternNet", "NightNet", "TideNet", "BubbleNet", "MagnetNet",
         "StormNet", "ChainNet", "GoldenNet")


def axis(v):
    return (v.x, v.z, -v.y)


def srgb(c):
    return round(255 * max(0, min(1, 12.92*c if c < .0031308 else 1.055*c**(1/2.4)-.055)))


result = {}
for name in names:
    root = bpy.data.objects[name]
    groups = defaultdict(list)
    for obj in (root, *root.children):
        mesh = obj.data
        mesh.calc_loop_triangles()
        transform = obj.matrix_world
        normal_transform = transform.to_3x3().inverted().transposed()
        for tri in mesh.loop_triangles:
            mat = mesh.materials[tri.material_index]
            coords = [axis(transform @ mesh.vertices[i].co - root.location) for i in tri.vertices]
            normal = axis((normal_transform @ tri.normal).normalized())
            groups[mat.name].append((coords, normal))
    chunks = []
    for mat_name, triangles in groups.items():
        mat = bpy.data.materials[mat_name]
        rgb = [srgb(c) for c in mat.diffuse_color[:3]]
        for start in range(0, len(triangles), 6000):
            subset = triangles[start:start+6000]
            points = [p for tri, _ in subset for p in tri]
            center = [(min(p[i] for p in points)+max(p[i] for p in points))/2 for i in range(3)]
            vertices, indices, normals, lookup = [], [], [], {}
            for tri, normal in subset:
                face = []
                for p in tri:
                    key = tuple(round(p[i]-center[i], 4) for i in range(3))
                    if key not in lookup:
                        lookup[key] = len(vertices)
                        vertices.append(key)
                    face.append(lookup[key])
                indices.append(face)
                normals.append([round(v, 3) for v in normal])
            chunks.append({"role": mat_name.split(" | ")[-1], "rgb": rgb,
                           "center": [round(v, 4) for v in center],
                           "vertices": vertices, "faces": indices, "normals": normals})
    result[name] = chunks
    print("EXPORT", name, len(chunks), flush=True)
(here / "studio_preview.json").write_text(json.dumps(result, separators=(",", ":")), encoding="utf-8")
