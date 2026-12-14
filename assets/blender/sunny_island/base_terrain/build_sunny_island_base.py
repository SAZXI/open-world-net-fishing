"""Sunny Island | run in a fresh Steam Blender 5.3 scene. -- --check skips save."""
import bpy, bmesh, sys, random
from pathlib import Path
from mathutils import Vector, Quaternion
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().with_name("sunny_island_base.blend")
CHECK = "--check" in sys.argv
PLOTS = [(-115,-110,14),(-130,-70,15),(-125,-25,16),(-110,15,18),(-85,50,24),
         (65,45,28),(95,15,24),(115,-15,18),(110,-45,16),(85,-75,14)]
TURF, LIP, BEVEL = 1.25, .5, .45
rng = random.Random(1029)
scene = bpy.context.scene
assert bpy.context.mode == 'OBJECT'
assert not set(bpy.data.objects.keys()) - {'Cube','Camera','Light'}, "Use an empty scene"
assert CHECK or not OUT.exists(), "Preserve the previous review file"
for obj in list(scene.objects):
    bpy.data.objects.remove(obj, do_unlink=True)
scene.unit_settings.system = 'NONE'
scene.cursor.location = (0,0,0)
col = bpy.data.collections.new('COL-Terrain_Base')
scene.collection.children.link(col)

def swatch(name, code):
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
    [(-137,-91),(-139,-106),(-132,-121),(-123,-131),(-109,-134),(-97,-130),(-88,-119),(-87,-106),(-93,-96),(-103,-91)],
    [(-137,-89.8),(-148,-84),(-153,-71),(-151,-59),(-145,-48),(-117,-48),(-105,-52),(-101,-67),(-104,-81),(-103,-89.8)],
    [(-145,-46.8),(-151,-36),(-149,-19),(-143,-9),(-134,-5),(-95,-5),(-93,-17),(-98,-30),(-98,-40),(-117,-46.8)],
    [(-134,-3.8),(-138,8),(-131,24),(-119,33),(-97,33),(-78,29),(-76,15),(-84,6),(-95,-3.8)],
    [(-119,34.2),(-115,50),(-104,64),(-88,74),(-70,72),(-59,62),(-57,49),(-65,37),(-78,30.2),(-97,34.2)],
    [(36,45),(40,62),(56,74),(75,71),(87,59),(91,44),(82,29),(57,29),(43,34)],
    [(57,27.8),(82,27.8),(92,39),(108,36),(118,25),(122,11),(116,1),(91,1),(78,4),(69,16)],
    [(91,-.2),(116,-.2),(127,5),(140,-3),(144,-15),(137,-26),(126,-29),(92,-29),(85,-22),(84,-11)],
    [(92,-30.2),(126,-30.2),(134,-38),(132,-51),(122,-61),(102,-60),(79,-60),(75,-49),(81,-37)],
    [(79,-61.2),(102,-61.2),(113,-67),(107,-81),(95,-93),(81,-98),(68,-92),(61,-81),(63,-69)]]
    for poly,(_,_,z) in zip(outlines,PLOTS):
        slab(poly,z,4.4)
    return outlines

def build_mountain():
    # Interlocking highlands. The open cut on the eastern side leads down
    # from a recessed headwater shelf to a second, wider catch basin.
    ridges = [
    (35,6,[(-109,61),(-96,88),(-72,99),(-56,83),(-53,60),(-68,46),(-74,67),(-92,71)]),
    (41,6,[(-77,33),(-67,45),(-61,70),(-37,86),(-11,75),(6,62),(14,45),(9,32),(-11,29),(-25,34),(-39,30),(-56,36)]),
    (53,6,[(-91,85),(-80,106),(-53,118),(-23,129),(1,124),(25,129),(49,111),(58,88),(49,68),(40,63),(33,82),(12,94),(-38,83),(-61,71)]),
    (48,5,[(36,50),(42,77),(40,97),(57,106),(76,95),(82,79),(72,67),(54,64),(46,52)]),
    (69,7,[(-72,65),(-70,88),(-59,103),(-30,116),(-8,110),(18,115),(39,105),(43,88),(36,72),(32,82),(29,98),(12,95),(7,71),(-2,53),(-20,45),(-40,51),(-58,48)]),
    (98,6,[(-58,78),(-50,94),(-31,103),(-14,101),(-2,106),(20,106),(34,100),(36,88),(32,79),(26,81),(25,91),(19,95),(11,92),(8,79),(5,68),(-9,60),(-31,61),(-43,67)]),
    (81,3,[(8,73),(10,93),(18,99),(29,96),(32,82),(29,70),(17,69)]),
    (43,3,[(9,40),(10,73),(27,80),(37,69),(35,53),(30,38),(19,36)]),
    (16,3,[(12,23),(11,41),(21,48),(33,44),(37,32),(29,22),(22,20)]),
    (23,4,[(-65,31),(-48,42),(-22,36),(3,35),(14,27),(6,22),(-14,24),(-36,21),(-53,25)]),
    (19,4,[(34,27),(39,45),(56,38),(73,27),(81,13),(70,8),(54,21)])]
    for i,(h,f,p) in enumerate(ridges):
        slab(p,h,f,i not in (6,7,8),i in (2,7))
    return ridges

def build_fractures(wings,ridges):
    # Shorter, sheared buttresses break up the long walls below the walking surface.
    for poly,z in [(p,c[2]) for p,c in zip(wings,PLOTS)]+[(p,h) for h,f,p in ridges[:6]]:
        p = ccw(poly)
        for a,b in zip(p,p[1:]+p[:1]):
            length = (b-a).length
            if length<10 or rng.random()<.36:
                continue
            u = (b-a).normalized()
            v = Vector((u.y,-u.x))
            c = a.lerp(b,rng.uniform(.38,.62))
            if 1<c.x<43 and c.y>26 or 48<c.x<73 and c.y<0:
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
    (6,-18,-5,34),(29,-6,36,29),
    (39,-4,47,35),(48,-5,59,28),(52,-9,75,22),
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
    data.name = cove.name
    for o in [cove,cliffs,turf]:
        clear_berths(o)
        for p in o.data.polygons:
            p.use_smooth = False
    assert {p.material_index for p in cliffs.data.polygons} == {0,1}
    assert {p.material_index for p in cove.data.polygons} == {0}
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
    print('Plot errors',faults,'slabs',count,dark,flush=True)
    total = sum(r['triangles'] for r in report.values())
    print('Total',total,flush=True)
    assert not faults and 5500<=total<=8500
    for o in objs[:-1]:
        r = report[o.name]
        assert not (r['bad'] or r['tiny'] or r['loose']) and r['minimumVolume']>0
    if not CHECK:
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
        assert 'FINISHED' in bpy.ops.wm.save_as_mainfile(filepath=str(OUT),check_existing=False)
    return dict(objects=report,total=total,slabs=count,dark=dark)

result = build()

