import bpy, bmesh, sys, math, json, pathlib
root=pathlib.Path(sys.argv[sys.argv.index('--')+1])
ids='GreatWhite WhaleShark TigerShark MakoShark ThresherShark BluefinTuna MolaMola Sawfish Coelacanth'.split()
records=[]
for name in ids:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(root/name/f'Fish_{name}.fbx'))
    ob,=[o for o in bpy.context.scene.objects if o.type=='MESH']
    rig,=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
    assert len(ob.data.materials)==1
    express=bmesh.new()
    express.from_mesh(ob.data)
    assert all(e.is_manifold for e in express.edges)
    faces=set(express.faces)
    vols=[]
    while faces:
        seed=faces.pop(); island=[seed]; frontier=[seed]
        while frontier:
            for edge in frontier.pop().edges:
                for nb in edge.link_faces:
                    if nb in faces: faces.remove(nb); island.append(nb); frontier.append(nb)
        vol=0
        for f in island:
            xyz=[v.co for v in f.verts]; vol+=sum(xyz[0].dot(xyz[i].cross(xyz[i+1])) for i in range(1,len(xyz)-1))/6
        vols.append(vol)
    assert min(vols)>1e-10, (name,min(vols))
    express.free()
    names=['Spine_Head','Spine_Mid','Spine_Tail','Tail_Fin']
    chain=[rig.data.bones[n] for n in names]
    assert chain[0].parent is None and all(chain[i].parent==chain[i-1] for i in range(1,4))
    head=rig.matrix_world@chain[0].head_local; end=rig.matrix_world@chain[-1].tail_local
    ax=end-head
    assert ax.length>1 and ax.y>abs(ax.z) and ax.y>abs(ax.x), (name,tuple(ax))
    assert all(abs(math.fsum(g.weight for g in v.groups)-1)<1e-5 for v in ob.data.vertices)
    bpy.context.view_layer.update()
    evaluated=ob.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh=evaluated.to_mesh()
    coords=[evaluated.matrix_world@v.co for v in mesh.vertices]
    evaluated.to_mesh_clear()
    bounds=[(min(v[j] for v in coords),max(v[j] for v in coords)) for j in range(3)]
    assert all(math.isfinite(q) for ab in bounds for q in ab)
    records.append(dict(id=name,shells=len(vols),minimum_signed_volume=min(vols),rig_axis_blender=list(ax.normalized()),rest_bounds=bounds))
    print(name,'outward closed meshes and four linked bones',flush=True)
(root/'Super Rare - FBX Readback.json').write_text(json.dumps(records,indent=2)+'\n',encoding='utf-8')

