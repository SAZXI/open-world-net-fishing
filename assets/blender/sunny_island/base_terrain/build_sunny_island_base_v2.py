"""Sunny Island | run in a fresh Steam Blender 5.3 scene. -- --check skips save."""
import bpy, bmesh, sys, random
from pathlib import Path
from mathutils import Vector, Quaternion
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().with_name("sunny_island_base_v2.blend")
CHECK = "--check" in sys.argv
PLOTS = [(-115,-110,14),(-130,-70,15),(-125,-25,16),(-110,15,18),(-85,50,24),
         (65,45,28),(95,15,24),(115,-15,18),(110,-45,16),(85,-75,14)]
TURF, LIP, BEVEL = 1.25, .5, .45
rng = random.Random(1029)
scene = bpy.context.scene
assert bpy.context.mode == 'OBJECT'
assert CHECK or not OUT.exists(), "Preserve the previous review file"
LIVE = globals().get('UPDATE_FIRST_PASS',False)
if LIVE:
    col = bpy.data.collections['COL-Terrain_Base']
    original = {o.name:o for o in col.objects if o.name.startswith('GEO-Terrain_')}
    assert len(original)==3
else:
    assert not set(bpy.data.objects.keys()) - {'Cube','Camera','Light'}, "Use an empty scene"
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    scene.unit_settings.system = 'NONE'
    scene.cursor.location = (0,0,0)
    col = bpy.data.collections.new('COL-Terrain_Base')
    scene.collection.children.link(col)

def swatch(name, code):
    if LIVE:
        return bpy.data.materials["MAT-"+name]
    rgb = [v/255 for v in bytes.fromhex(code)]
    rgba = [((v+.055)/1.055)**2.4 if v>.04045 else v/12.92 for v in rgb]+[1]
    m = bpy.data.materials.new('MAT-'+name)
    m.diffuse_color = rgba
    m.roughness = .85
    shader = m.node_tree.nodes.get('Principled BSDF')
    for key,val in [('Base Color',rgba),('Roughness',.85),('Specular IOR Level',.1)]:
        shader.inputs[key].default_value = val
    return m

sand = swatch('Sand_Warm','E2C799')
rock = [swatch('Cliff_Tan','C6A47E'),swatch('Cliff_Tan_Dark','B18D66')]
grass = swatch('Grass_Lime','7FA84B')
red = swatch('ScaleRef','E04F3E')
aqua = swatch('WaterRef','55B5C6')

def mesh(name, verts, faces, mats, index=0):
    d = bpy.data.meshes.new(name)
    d.from_pydata(verts,[],faces)
    for m in mats:
        d.materials.append(m)
    for p in d.polygons:
        p.material_index = index
    d.update()
    o = bpy.data.objects.new(name,d)
    col.objects.link(o)
    return o

def loft(name, rows, mats, index=0):
    n = len(rows[0])
    k = n*(len(rows)-1)
    faces = [list(reversed(range(n))),list(range(k,k+n))]
    for base in range(0,k,n):
        for i in range(n):
            a,b = base+i,base+(i+1)%n
            if name=='Stratum':
                faces.extend([(a,b,b+n),(a,b+n,a+n)])
            else:
                faces.append((a,b,b+n,a+n))
    return mesh(name,[v for row in rows for v in row],faces,mats,index)

def ccw(poly):
    p = [Vector(v) for v in poly]
    return p if sum(a.cross(b) for a,b in zip(p,p[1:]+p[:1]))>0 else p[::-1]

def inset_vectors(p):
    edges = [(b-a).normalized() for a,b in zip(p,p[1:]+p[:1])]
    out = [Vector((e.y,-e.x)) for e in edges]
    return [(a+b)/(1+a.dot(b)) for a,b in zip(out[-1:]+out[:-1],out)]

def row(p,z):
    return [(v.x,v.y,z) for v in p]

slabs, caps = [],[]
def slab(poly, height, flare, turf=True, dark=None):
    # Offset each straight fracture plane independently, with a narrow broken shoulder.
    p = ccw(poly)
    normals = inset_vectors(p)
    z = height-TURF if turf else height
    lean = Vector((rng.uniform(-.24,.24),rng.uniform(-.24,.24)))*flare
    foot = [v+lean+n*flare*rng.uniform(.78,1.13) for v,n in zip(p,normals)]
    shoulder = [v+n*min(.82,flare*.30)*rng.uniform(.65,1.05) for v,n in zip(p,normals)]
    knee = [a.lerp(b,rng.uniform(.34,.66)) for a,b in zip(foot,shoulder)]
    rows = [row(foot,-4),[(v.x,v.y,rng.uniform(.28,.58)*(z+4)-4) for v in knee],
            [(v.x,v.y,z-rng.uniform(.65,1.65)) for v in shoulder],row(p,z)]
    if dark is None:
        dark = len(slabs)%4 == 2
    if not turf and any(min(v.x for v in foot)<x+10 and max(v.x for v in foot)>x-10 and min(v.y for v in foot)<y+12 and max(v.y for v in foot)>y-12 and z>h-TURF for x,y,h in PLOTS):
        return
    slabs.append(loft('Stratum',rows,rock,int(dark)))
    if turf:
        def lip(w,h):
            return row([v+n*w for v,n in zip(p,normals)],h)
        caps.append(loft('Turf',[lip(LIP,z),lip(LIP,height-BEVEL),
                                 lip(LIP-BEVEL,height)],[grass]))

def build_wings():
    outlines = [
    [(-135,-94),(-138,-106),(-130,-121),(-119,-130),(-109,-136),(-92,-133),(-82,-123),(-80,-111),(-88,-100),(-101,-95),(-109,-90)],
    [(-136,-92.5),(-147,-83),(-149,-69),(-145,-56),(-147,-47),(-129,-50),(-111,-46),(-101,-54),(-97,-71),(-101,-86),(-109,-88.7)],
    [(-147,-45.6),(-153,-32),(-149,-18),(-148,-9),(-137,-2),(-117,-6),(-100,-4),(-92,-15),(-94,-32),(-100,-40),(-111,-44.6),(-129,-48.6)],
    [(-136,-.8),(-136,12),(-129,27),(-119,33),(-97,32),(-84,27),(-80,14),(-90,2),(-100,-2.7),(-117,-4.7)],
    [(-119,34.4),(-115,49),(-105,66),(-90,75),(-73,73),(-63,63),(-56,49),(-60,40),(-76,33),(-84,28.4),(-97,33.4)],
    [(44,43),(50,61),(59,74),(78,69),(88,54),(90,43),(81,33),(71,28),(58,29),(49,34)],
    [(59,27.6),(71,26.6),(82,32),(92,40),(104,37),(117,28),(123,15),(119,3),(101,.8),(88,-1),(76,6),(68,17)],
    [(88,-2.4),(101,-.6),(119,1.6),(129,8),(140,-3),(144,-16),(137,-25),(126,-31),(104,-29),(93,-28),(84,-20),(83,-11)],
    [(93,-29.4),(104,-30.4),(126,-32.4),(132,-42),(128,-55),(117,-65),(102,-61),(86,-59),(76,-50),(81,-37)],
    [(86,-60.4),(102,-62.4),(111,-69),(103,-84),(91,-98),(78,-100),(65,-93),(60,-80),(67,-68),(74,-60)]]
    for poly,(_,_,z) in zip(outlines,PLOTS):
        slab(poly,z,4.4)
    return outlines

def build_mountain():
    # Main massif, high saddle and two uneven walls enclosing the spillway.
    ridges = [
    (36,5,[(-110,62),(-99,86),(-76,96),(-62,85),(-55,67),(-68,53),(-72,66),(-93,70)]),
    (50,6,[(-69,44),(-58,67),(-35,81),(-8,76),(16,68),(25,55),(20,41),(7,37),(-5,42),(-17,38),(-29,43),(-46,39),(-57,44)]),
    (56,6,[(-90,85),(-77,109),(-59,115),(-43,129),(-11,135),(8,126),(28,126),(43,112),(49,96),(40,89),(23,96),(-6,91),(-29,85),(-57,90),(-69,72)]),
    (47,5,[(43,57),(47,80),(49,99),(60,109),(77,100),(91,84),(96,64),(86,55),(72,68),(60,65),(50,55)]),
    (72,6,[(-73,71),(-62,94),(-54,106),(-34,113),(-12,116),(6,109),(25,113),(40,105),(44,91),(39,78),(27,78),(21,65),(10,56),(-12,50),(-25,54),(-40,49),(-59,56)]),
    (98,5,[(-56,75),(-51,91),(-35,102),(-18,105),(-4,99),(7,91),(10,80),(4,69),(-11,61),(-29,62),(-44,66)]),
    # U rim, inner walls reach down past the top bed.
    (88,3,[(0,83),(9,101),(26,108),(40,102),(48,91),(46,77),(42,72),(37,79),(38,90),(31,95),(25,92),(22,82),(23,72),(15,68),(4,74)]),
    (81,2,[(20,69),(19,85),(26,97),(39,96),(42,83),(39,71),(34,67),(27,68)]),
    (60,3,[(9,48),(18,76),(25,75),(26,62),(23,53),(25,45),(19,39)]),
    (58,3,[(37,52),(41,63),(39,76),(47,85),(54,77),(52,59),(46,49),(42,46)]),
    (43,2,[(20,46),(23,59),(22,72),(32,76),(44,71),(43,54),(38,43),(32,42),(26,45)]),
    (33,3,[(5,29),(11,42),(21,50),(27,44),(23,34),(22,26),(14,23)]),
    (25.5,3,[(40,34),(38,45),(44,54),(49,46),(52,35),(50,26),(46,22)]),
    (9,2,[(17,27),(24,39),(28,47),(40,46),(43,36),(49,30),(45,20),(40,16),(30,15),(22,20)]),
    (21,4,[(-67,34),(-51,50),(-32,45),(-13,49),(7,43),(12,33),(4,25),(-12,27),(-24,24),(-41,28),(-55,25)]),
    (17,3,[(47,23),(53,32),(66,29),(77,16),(81,8),(70,7),(59,17)]),
    (32,4,[(77,60),(87,78),(98,70),(108,52),(110,39),(100,34),(89,44)])]
    for i,(h,f,p) in enumerate(ridges):
        slab(p,h,f,i not in (7,10,13),i in (2,7,10,13))
    return ridges

def build_fractures(wings,ridges):
    # Shorter, sheared buttresses break up the long walls below the walking surface.
    for poly,z in [(p,c[2]) for p,c in zip(wings,PLOTS)]+[(p,h) for h,f,p in ridges[:6]]:
        p = ccw(poly)
        for a,b in zip(p,p[1:]+p[:1]):
            length = (b-a).length
            if length<12 or rng.random()<.58:
                continue
            u = (b-a).normalized()
            v = Vector((u.y,-u.x))
            c = a.lerp(b,rng.uniform(.38,.62))
            if 2<c.x<56 and c.y>20 or 48<c.x<73 and c.y<0:
                continue
            w = min(11,length*.53)*rng.uniform(.73,1.1)
            d = rng.uniform(2.8,6.7)
            outline = [c+u*x*w+v*y*d for x,y in
                       [(-1,-.55),(-.86,.55),(-.46,1),(.48,.87),(.93,.31),(.78,-.7)]]
            slab(outline,z*rng.uniform(.38,.86),rng.uniform(1.6,3.7),False)

def combine(parts,name,union=False):
    obj = parts[0]
    if union:
        group = bpy.data.collections.new('Construction')
        scene.collection.children.link(group)
        for part in parts[1:]:
            group.objects.link(part)
        mod = obj.modifiers.new('Fuse','BOOLEAN')
        mod.operation = 'UNION'
        mod.operand_type = 'COLLECTION'
        mod.collection = group
        mod.solver = 'MANIFOLD'
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        data = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
        obj.modifiers.clear()
        bpy.data.collections.remove(group)
    else:
        data = bpy.data.meshes.new(name)
        bm = bmesh.new()
        for item in parts:
            bm.from_mesh(item.data)
        bm.to_mesh(data)
        bm.free()
        data.materials.append(grass)
    old = [p.data for p in parts]
    obj.data = data
    for p in parts[1:]:
        bpy.data.objects.remove(p,do_unlink=True)
    for d in old:
        bpy.data.meshes.remove(d)
    if union:
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.001)
        bm.to_mesh(data)
        bm.free()
        data.update()
    obj.name = data.name = 'GEO-Terrain_'+name
    return obj

def build_cove():
    # Cross-sections from submerged toe to upper beach. Keep both berths
    # entirely outside even the underwater footprint.
    profiles = [
    (-94,-93,-111,-91),(-87,-79,-113,-78),(-85,-63,-113,-65),
    (-77,-51,-111,-48),(-76,-39,-109,-37),(-68,-29,-107,-23),
    (-54,-23,-105,-8),(-48,-15,-93,7),(-37,-10,-79,18),
    (-25,-11,-68,33),(-15,-16,-49,40),(-5,-17,-28,34),
    (6,-18,-5,34),(27,-6,28,29),(32,8,32,28),(35,15,36,27),
    (39,13,41,28),(43,4,48,31),(48,-5,59,28),(52,-9,75,22),
    (54,-17,88,11),(61,-28,96,-9),(61,-38,98,-27),
    (57,-48,92,-43),(59,-58,87,-55),(66,-69,80,-70)]
    rows = []
    for x,y,X,Y in profiles:
        a,b = Vector((x,y)),Vector((X,Y))
        rows.append([(*a,-4),(*a.lerp(b,.11),.5),(*a.lerp(b,.33),1.75),
                     (*a.lerp(b,.62),2.65),(*b,3.2)])
    def ribbon(rows):
        n = len(rows[0])
        verts = [v for r in rows for v in r]
        faces = []
        for j in range(len(rows)-1):
            for i in range(n-1):
                a = j*n+i
                faces.extend([(a,a+n,a+n+1),(a,a+n+1,a+1)])
        rim = list(range(0,len(verts),n))+list(range(len(verts)-n+1,len(verts)))+list(range(len(verts)-n-1,0,-n))+list(range(n-2,0,-1))
        lower = []
        for k in rim:
            if verts[k][2]==-4:
                lower.append(k)
            else:
                lower.append(len(verts))
                verts.append((*verts[k][:2],-4))
        for j,b in enumerate(rim):
            f = list(dict.fromkeys([b,rim[j-1],lower[j-1],lower[j]]))
            if len(f)>2:
                faces.append(f)
        faces.append(lower[::-1])
        return mesh('Beach',verts,faces,[sand])
    beach = ribbon(rows)
    spit = ccw([(12.005,-31.5),(15,-35),(19,-34),(23,-26),(24,-16),
                (27,-7),(26,7),(15,8),(12.005,-12)])
    top = ccw([(12.015,-31),(15,-32),(18,-31),(20,-25),(21,-16),
               (23,-7),(22,6),(16,7),(12.015,-12)])
    point = loft('Sandbar',[row(spit,-4),row([a.lerp(b,.64) for a,b in zip(spit,top)],.5),row(top,2.2)],[sand])
    return combine([beach,point],'SandyCove',True)

def helpers():
    square = ccw([(-.85,-.85),(.85,-.85),(.85,.85),(-.85,.85)])
    r = loft('GEO-ScaleRef_R15',[row(square,0),row(square,5.8)],[red])
    r.location = (12,-30,2.2)
    water = mesh('GEO-WaterRef_Z0',[(-220,-200,0),(220,-200,0),(220,200,0),(-220,200,0)],[(0,1,2,3)],[aqua])
    r.hide_render = water.hide_render = True
    water.hide_select = True
    return r,water

def inspect(o):
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    d = ev.to_mesh()
    coords = [ev.matrix_world@v.co for v in d.vertices]
    bounds = [[round(f(axis),4) for axis in zip(*coords)] for f in (min,max)]
    bm = bmesh.new()
    bm.from_mesh(d)
    bad = sum(not e.is_manifold or not e.is_contiguous for e in bm.edges)
    loose = sum(not v.link_faces for v in bm.verts)
    tiny = sum(f.calc_area()<1e-8 for f in bm.faces)
    remaining = set(bm.faces)
    volumes = []
    while remaining:
        stack = [remaining.pop()]
        volume = 0
        while stack:
            f = stack.pop()
            volume += f.calc_area()*f.normal.dot(f.verts[0].co)/3
            for e in f.edges:
                for adj in e.link_faces:
                    if adj in remaining:
                        stack.append(adj)
                        remaining.remove(adj)
        volumes.append(volume)
    d.calc_loop_triangles()
    if o.type == "MESH":
        tris = [set(t.vertices) for t in d.loop_triangles]
        tree = BVHTree.FromPolygons(coords,[list(t.vertices) for t in d.loop_triangles],all_triangles=True)
        crossed = [(i,j) for i,j in tree.overlap(tree) if i<j and not tris[i]&tris[j]]
        print(o.name,'intersections',len(crossed),[str(coords[next(iter(tris[i]))]) for i,j in crossed[:4]],flush=True)
        assert not crossed
    info = dict(bounds=bounds,triangles=len(d.loop_triangles),bad=bad,tiny=tiny,loose=loose,
                shells=len(volumes),minimumVolume=round(min(volumes),3))
    print(o.name,info,flush=True)
    bm.free()
    ev.to_mesh_clear()
    return info

def clear_berths(o):
    d = o.data
    d.calc_loop_triangles()
    for x0,x1,y0,y1 in [(-12,12,-70,-20),(29,49,-46,-9)]:
        box = [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
        for t in d.loop_triangles:
            pts = [d.vertices[i].co.xy for i in t.vertices]
            if max(p.x for p in pts)<x0 or min(p.x for p in pts)>x1 or max(p.y for p in pts)<y0 or min(p.y for p in pts)>y1:
                continue
            for a,b in zip(pts,pts[1:]+pts[:1]):
                axis = (b-a).orthogonal()
                P = [axis.dot(v) for v in pts]
                Q = [axis.dot(Vector(v)) for v in box]
                if max(P)<min(Q) or max(Q)<min(P):
                    break
            else:
                raise ValueError((o.name,box,pts))

def build():
    wings = build_wings()
    ridges = build_mountain()
    build_fractures(wings,ridges)
    # Low tide benches stepping around the interior and outside headlands.
    for h,p in [
        (7,[(-106,-86),(-100,-90),(-92,-77),(-94,-60),(-101,-53),(-108,-66)]),
        (9,[(-103,-40),(-94,-37),(-87,-22),(-89,-8),(-83,6),(-94,8),(-106,-14)]),
        (12,[(-94,7),(-80,24),(-72,30),(-56,34),(-49,29),(-66,21),(-77,10),(-87,2)]),
        (14,[(-121,42),(-121,58),(-111,76),(-96,83),(-90,67),(-106,51)]),
        (11,[(63,19),(76,15),(87,5),(91,-13),(81,-11),(76,1),(66,8)]),
        (8,[(70,-50),(78,-34),(81,-21),(89,-17),(95,-34),(80,-54)]),
        (9,[(121,-57),(135,-49),(137,-35),(133,-21),(122,-23),(117,-44)]),
        (15,[(99,34),(110,48),(123,39),(129,18),(124,6),(114,12)])]:
        slab(p,h,3)
    count = len(slabs)
    dark = sum(s.data.polygons[0].material_index for s in slabs)
    cliffs = combine(slabs,'Cliffs',True)
    turf = combine(caps,'GrassCaps')
    cove = build_cove()
    cut = cove.modifiers.new('Seat beach','BOOLEAN')
    cut.operation = 'DIFFERENCE'
    cut.solver = 'MANIFOLD'
    cut.object = cliffs
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    old = cove.data
    data = bpy.data.meshes.new_from_object(cove.evaluated_get(dg))
    cove.modifiers.clear()
    cove.data = data
    bpy.data.meshes.remove(old)
    # Discard buried offcuts left behind the inside cliff walls.
    bm = bmesh.new()
    bm.from_mesh(data)
    unvisited = set(bm.faces)
    discard = []
    while unvisited:
        queue = [unvisited.pop()]
        patch = []
        while queue:
            face = queue.pop()
            patch.append(face)
            for edge in face.edges:
                for other in edge.link_faces:
                    if other in unvisited:
                        queue.append(other)
                        unvisited.remove(other)
        if sum(f.calc_area() for f in patch)<5:
            discard.extend(patch)
    if discard:
        bmesh.ops.delete(bm,geom=discard,context='FACES')
    bm.to_mesh(data)
    bm.free()
    data.update()
    data.name = cove.name
    for o in [cove,cliffs,turf]:
        clear_berths(o)
        for p in o.data.polygons:
            p.use_smooth = False
    assert {p.material_index for p in cliffs.data.polygons} == {0,1}
    assert {p.material_index for p in cove.data.polygons} == {0}
    if LIVE:
        ref,plane = col.objects['GEO-ScaleRef_R15'],col.objects['GEO-WaterRef_Z0']
    else:
        ref,plane = helpers()
    bpy.context.view_layer.update()
    assert abs(cove.ray_cast((12.4,-30,10),(0,0,-1))[1].z-2.2)<.001
    objs = [cove,cliffs,turf,ref,plane]
    report = {o.name:inspect(o) for o in objs}
    faults = []
    for o in (cliffs,turf):
        tree = BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
        for i,(x,y,z) in enumerate(PLOTS,1):
            target = z-(TURF if o==cliffs else 0)
            hits = [tree.ray_cast((x+a,y+b,130),(0,0,-1))[0] for a in range(-9,10) for b in range(-11,12)]
            off = [v for v in hits if v is None or abs(v.z-target)>.001]
            if off:
                faults.append((o.name,i,len(off),str(off[0])))
    for x,y,z in [(-22,80,98),(31,83,81),(32,56,43),(34,29,9)]:
        peak = max(o.ray_cast((x,y,120),(0,0,-1))[1].z for o in objs[:3])
        assert abs(peak-z)<.001
    print('Plot errors',faults,'slabs',count,dark,flush=True)
    total = sum(r['triangles'] for r in report.values())
    print('Total',total,flush=True)
    assert not faults and 5500<=total<=8500
    for o in objs[:-1]:
        r = report[o.name]
        assert not (r['bad'] or r['tiny'] or r['loose']) and r['minimumVolume']>0
    if LIVE:
        for part,key in zip(objs[:3],('SandyCove','Cliffs','GrassCaps')):
            name = 'GEO-Terrain_'+key
            dest = original[name]
            old_data = dest.data
            dest.data = part.data
            bpy.data.objects.remove(part,do_unlink=True)
            if not old_data.users:
                bpy.data.meshes.remove(old_data)
            dest.data.name = name
        bpy.context.view_layer.update()
        report = {o.name:inspect(o) for o in col.objects}
        assert sum(i['triangles'] for i in report.values())==total
    if not CHECK and not LIVE:
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                space = area.spaces.active
                space.shading.type = 'SOLID'
                space.shading.color_type = 'MATERIAL'
                space.shading.show_cavity = True
                space.shading.cavity_type = 'BOTH'
                space.overlay.show_floor = False
                space.overlay.show_axis_x = space.overlay.show_axis_y = False
                view = space.region_3d
                view.view_rotation = Quaternion((0,0,1),.14) @ Quaternion((1,0,0),.84)
                view.view_location = (0,-4,20)
                view.view_distance = 435
                view.view_perspective = 'ORTHO'
    if not CHECK:
        assert 'FINISHED' in bpy.ops.wm.save_as_mainfile(filepath=str(OUT),check_existing=False)
    return dict(objects=report,total=total,slabs=count,dark=dark)

result = build()

