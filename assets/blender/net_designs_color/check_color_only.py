"""Verify that the color edition preserves the approved net geometry."""
import hashlib
import json
import struct
from pathlib import Path

import bpy

here=Path(__file__).resolve().parent
names=list(json.loads((here/"net_palettes.json").read_text(encoding="utf-8")))


def snapshot(path):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    result={}
    for name in names:
        obj=bpy.data.objects[name]
        mesh=obj.data
        h=hashlib.sha256()
        for v in mesh.vertices:
            h.update(struct.pack("<3f",*v.co))
        for f in mesh.polygons:
            h.update(struct.pack("<II?",len(f.vertices),f.material_index,f.use_smooth))
            for v in f.vertices:
                h.update(struct.pack("<I",v))
        transform=tuple(v for row in obj.matrix_world for v in row)
        slots=tuple(m.name for m in mesh.materials)
        colors=tuple(tuple(m.diffuse_color) for m in mesh.materials)
        result[name]=(h.hexdigest(),transform,slots,colors)
    return result


old=snapshot(here.parent/"net_designs_distinct"/"net_designs.blend")
new=snapshot(here/"net_designs.blend")
for name in names:
    a,b=old[name],new[name]
    assert a[:3]==b[:3], (name,"geometry, transform or material assignment changed")
    assert a[3]!=b[3], (name,"palette unchanged")
    print("COLOR QA",name,"geometry unchanged",flush=True)
print("All 15 color-only checks passed",flush=True)
