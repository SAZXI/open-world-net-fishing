import bpy
from collections import defaultdict, Counter

here = __import__("pathlib").Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here.parent / "net_designs_color/net_designs.blend"))
for name in ("Twine", "Rope", "Reed", "Iron", "LanternNet", "GoldenNet"):
    mesh = bpy.data.objects[name].data
    parent = list(range(len(mesh.vertices)))
    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for e in mesh.edges:
        a, b = map(find, e.vertices)
        parent[a] = b
    groups = defaultdict(list)
    faces = defaultdict(list)
    for i in range(len(parent)):
        groups[find(i)].append(i)
    for f in mesh.polygons:
        faces[find(f.vertices[0])].append(f)
    sample = []
    for key, indices in list(groups.items())[:8]:
        fs = faces[key]
        sample.append((len(indices), len(fs), list(fs[0].vertices)[:8],
                       mesh.materials[fs[0].material_index].name))
    print("COMPONENTS", name, len(groups), sample, flush=True)
