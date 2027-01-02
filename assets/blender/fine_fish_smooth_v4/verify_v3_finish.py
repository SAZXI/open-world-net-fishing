import bpy,sys,pathlib,json,hashlib
root=pathlib.Path(sys.argv[sys.argv.index('--')+1]); old=root.parent/'fine_fish_closed_v3'
ids='Pike Salmon Walleye Clownfish Angelfish ReefRay KelpEel Pufferfish Barracuda'.split()
report=[]
def read(base,name):
    path=base/name/f'Fish_{name}.blend'
    with bpy.data.libraries.load(str(path),link=False) as (src,dst):
        dst.objects=list(src.objects)
    ob,=[o for o in dst.objects if o and o.type=='MESH']
    rig,=[o for o in dst.objects if o and o.type=='ARMATURE']
    m=ob.data
    m.calc_loop_triangles()
    col=m.color_attributes.get('Col')
    uv=m.uv_layers.get('PaletteUV')
    data=[
       [tuple(p.co) for p in m.vertices],
       [tuple(p.vertices) for p in m.polygons],
       [tuple(c.color_srgb) for c in col.data],
       [tuple(c.uv) for c in uv.data],
       [tuple((g.group,g.weight) for g in v.groups) for v in m.vertices],
       [(b.name,b.parent.name if b.parent else None,tuple(b.head_local),tuple(b.tail_local),tuple(tuple(f) for f in b.matrix_local)) for b in rig.data.bones],
       [tuple(x) for x in ob.matrix_world],
       len(m.loop_triangles),
    ]
    curved=0
    for p in m.polygons:
       first=m.corner_normals[p.loop_start].vector
       if any((m.corner_normals[i].vector-first).length>.013 for i in p.loop_indices):curved+=1
    for o in dst.objects:
        if o:bpy.data.objects.remove(o,do_unlink=True)
    return hashlib.sha256(repr(data).encode()).hexdigest(),data[-1],curved
for n in ids:
    a,tn,cn=read(old,n);b,n2,c2=read(root,n)
    assert a==b and tn==n2 and c2>cn,(n,a,b,tn,n2,cn,c2)
    print(n,tn,'tris; face/corner/weights/bones identical; blended-normal faces',cn,'->',c2,flush=True)
    report.append(dict(id=n,triangles=tn,geometry_color_uv_weights_and_rig_identical=True,old_faces_with_blended_normals=cn,new_faces_with_blended_normals=c2))
(root/'Fine Fish - V3 Finish Comparison.json').write_text(json.dumps(report,indent=2)+'\n',encoding='utf8')
