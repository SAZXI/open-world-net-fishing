def finish_shading(mesh):
    # Preserve geometry. Smooth the torso/muzzle and eyes; leave small
    # inlay patches crisp, and retain creases on thin fins and quills.
    from collections import defaultdict
    incident=defaultdict(list)
    for face in mesh.polygons:
        for k in face.vertices:incident[k].append(face.index)
    unused=set(range(len(mesh.polygons))); islands=[]
    while unused:
        first=unused.pop(); part=[first]; queue=[first]
        while queue:
            f=mesh.polygons[queue.pop()]
            for v in f.vertices:
                for other in incident[v]:
                    if other in unused:unused.remove(other);part.append(other);queue.append(other)
        islands.append(part)
    torso=set(max(islands,key=len))
    smooth=set(torso)
    for group in islands:
        if group[0] in torso:continue
        # Fin and lash assemblies are substantially larger than markings.
        coords=[mesh.vertices[v].co for i in group for v in mesh.polygons[i].vertices]
        extent=max(max(c[a] for c in coords)-min(c[a] for c in coords) for a in range(3))
        keys={C[i] for i in group}
        if extent>.26 or ('eye' in keys and 'socket' in keys):
            smooth.update(group)
    edges=defaultdict(list)
    for p in mesh.polygons:
        p.use_smooth=p.index in smooth
        for key in p.edge_keys:edges[tuple(sorted(key))].append(p.index)
    for e in mesh.edges:
        touch=edges.get(tuple(sorted(e.vertices)),[])
        e.use_edge_sharp=False
        if len(touch)==2:
            a,b=touch
            if a in smooth and b in smooth and not (a in torso and b in torso):
                e.use_edge_sharp=mesh.polygons[a].normal.dot(mesh.polygons[b].normal)<.46
    mesh.update()
    return len(torso),len(smooth)
def verify_roundtrip_normals(mesh):
    # A flat face repeats the same loop normal at every corner.
    normals=mesh.corner_normals
    varied=0
    for p in mesh.polygons:
        first=normals[p.loop_start].vector
        if any((n.vector-first).length>.013 for n in (normals[i] for i in p.loop_indices)):varied+=1
    return varied
