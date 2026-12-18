"""Build the 15 editable net designs, FBX references, and a contact sheet.

Run with Blender 5.3: blender --background --factory-startup --python-exit-code 1 --python build_net_designs.py
The geometry follows the native Studio implementation in NetNetModel.luau.
"""
import json
import math
import re
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from distinct_weaves import make_distinct_net, shape_vertices
ROOT = HERE.parent.parent.parent
PROFILES = json.loads((HERE / "net_designs.json").read_text(encoding="utf-8"))
MOTIFS = json.loads((HERE / "net_motifs.json").read_text(encoding="utf-8"))
FINISHES = json.loads((HERE / "net_finish.json").read_text(encoding="utf-8"))
THEMES = json.loads((HERE / "net_themes.json").read_text(encoding="utf-8"))
DISTINCTIONS = json.loads((HERE / "net_distinctions.json").read_text(encoding="utf-8"))
CONFIG = (ROOT / "src/ReplicatedStorage/Shared/NetConfig.luau").read_text(encoding="utf-8")
RADII = {m[0]: float(m[1])/2 for m in re.findall(
    r'Id = "([^"]+)"[\s\S]*?RingDiameter = ([\d.]+)', CONFIG)}
OUT = HERE / "exports"
OUT.mkdir(exist_ok=True)
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)

V = Vector
TAU = math.tau


def linear(c):
    c = c/255
    return c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4


def rgba(hex_color):
    return tuple(linear(int(hex_color[i:i+2], 16)) for i in (0, 2, 4)) + (1,)


def basis(origin, x, y, z):
    return Matrix(((x.x, y.x, z.x, origin.x),
                   (x.y, y.y, z.y, origin.y),
                   (x.z, y.z, z.z, origin.z),
                   (0, 0, 0, 1)))


def along(a, b):
    x = (b-a).normalized()
    ref = V((0, 0, 1)) if abs(x.y) > .98 else V((0, 1, 0))
    z = x.cross(ref).normalized()
    return basis((a+b)/2, x, z.cross(x).normalized(), z)


def turn(axis, angle):
    return Matrix.Rotation(angle, 4, axis)


def translate(v):
    return Matrix.Translation(V(v))


def logical_to_blender(p):
    return (p.x, -p.z, p.y)


class NetMesh:
    def __init__(self, radius):
        self.radius = radius
        self.vertices, self.faces, self.roles = [], [], []

    def geometry(self, vertices, faces, role, frame=None):
        frame = frame or Matrix.Identity(4)
        offset = len(self.vertices)
        self.vertices.extend(logical_to_blender((frame @ V(p))*self.radius) for p in vertices)
        self.faces.extend(tuple(offset+i for i in f) for f in faces)
        self.roles.extend([role]*len(faces))

    def piece(self, kind, size, frame, role):
        x, y, z = (v/2 for v in size)
        if kind == "box":
            v = [(-x,-y,-z),(x,-y,-z),(x,y,-z),(-x,y,-z),
                 (-x,-y,z),(x,-y,z),(x,y,z),(-x,y,z)]
            f = [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]
        elif kind == "wedge":
            v = [(-x,-y,-z),(x,-y,-z),(x,-y,z),(-x,-y,z),(-x,y,z),(x,y,z)]
            f = [(0,1,2,3),(3,2,5,4),(0,3,4),(1,5,2),(0,4,5,1)]
        elif kind == "cylinder":
            v = [(xx, y*math.cos(TAU*i/8), z*math.sin(TAU*i/8))
                 for xx in (-x,x) for i in range(8)]
            f = [tuple(reversed(range(8))), tuple(range(8,16))]
            f += [(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)]
        else:
            # A low-sided ellipsoid with single vertices at the poles.
            v = [(0,0,-z)]
            for j in range(1,4):
                lat = -math.pi/2 + math.pi*j/4
                v += [(x*math.cos(lat)*math.cos(TAU*i/8),
                       y*math.cos(lat)*math.sin(TAU*i/8), z*math.sin(lat)) for i in range(8)]
            v.append((0,0,z))
            f = [((i+1)%8+1,i+1,0) for i in range(8)]
            for j in range(2):
                a = 1+j*8
                f += [(a+i,a+(i+1)%8,a+8+(i+1)%8,a+8+i) for i in range(8)]
            f += [(17+i,17+(i+1)%8,25) for i in range(8)]
        self.geometry(v, f, role, frame)

    def rod(self, a, b, width, role):
        self.piece("cylinder", ((b-a).length*1.04,width,width), along(a,b), role)

    def strand(self, a, b, lift, width, role, steps=8):
        delta = (b-a)/3
        p1 = a+delta+V((0,lift*4/3,0))
        p2 = b-delta+V((0,lift*4/3,0))
        points = []
        for i in range(steps+1):
            t = i/steps
            points.append(a*(1-t)**3 + p1*3*(1-t)**2*t + p2*3*(1-t)*t*t + b*t**3)
        self.tube(points, width/2, role, 5)

    def tube(self, points, radius, role, sides, closed=False):
        # One continuous shell, with shared rings at every bend.
        verts, faces = [], []
        count = len(points)
        for i,p in enumerate(points):
            prev = points[(i-1)%count] if closed else points[max(0,i-1)]
            nxt = points[(i+1)%count] if closed else points[min(count-1,i+1)]
            tangent = (nxt-prev).normalized()
            ref = V((0,0,1)) if abs(tangent.y)>.98 else V((0,1,0))
            u = tangent.cross(ref).normalized()
            v = tangent.cross(u).normalized()
            verts += [p + radius*(u*math.cos(TAU*j/sides)+v*math.sin(TAU*j/sides))
                      for j in range(sides)]
        for i in range(count if closed else count-1):
            for j in range(sides):
                a=i*sides+j
                b=i*sides+(j+1)%sides
                c=((i+1)%count)*sides+(j+1)%sides
                d=((i+1)%count)*sides+j
                faces.append((a,b,c,d))
        if not closed:
            faces.append(tuple(reversed(range(sides))))
            faces.append(tuple(range((count-1)*sides,count*sides)))
        self.geometry(verts,faces,role)

    def ribbon(self, points, width, height, role, closed=False):
        # Chamfered, low relief strokes follow the canopy surface.
        profile=[(-1,0),(-.72,.75),(.72,.75),(1,0),(.72,-.75),(-.72,-.75)]
        verts,faces=[],[]
        n=len(points)
        for i,p in enumerate(points):
            prev=points[(i-1)%n] if closed else points[max(0,i-1)]
            nxt=points[(i+1)%n] if closed else points[min(n-1,i+1)]
            tangent=nxt-prev
            side=V((-tangent.z,0,tangent.x)).normalized()
            verts += [p+side*(u*width)+V((0,v*height,0)) for u,v in profile]
        for i in range(n if closed else n-1):
            for j in range(6):
                a=i*6+j; b=i*6+(j+1)%6
                c=((i+1)%n)*6+(j+1)%6; d=((i+1)%n)*6+j
                faces.append((a,b,c,d))
        if not closed:
            faces += [tuple(reversed(range(6))),tuple(range((n-1)*6,n*6))]
        self.geometry(verts,faces,role)


def rounded_path(path):
    # Round each corner while retaining the original symbol's proportions.
    pts=[V((x,y)) for x,y in path]
    closed=(pts[0]-pts[-1]).length < 1e-6
    if closed: pts.pop()
    result=[]
    for i,p in enumerate(pts):
        if not closed and i in (0,len(pts)-1):
            result.append(p)
            continue
        before,after=pts[(i-1)%len(pts)],pts[(i+1)%len(pts)]
        a=p+(before-p)*.20
        b=p+(after-p)*.20
        for j in range(4):
            t=j/3
            result.append(a*(1-t)**2+p*(2*t*(1-t))+b*t*t)
    return result,closed


def make_net(p):
    m = NetMesh(RADII[p["id"]])
    style = p["style"]
    finish = FINISHES[style]
    dome = p["depth"] * finish["lift"]
    rim_count = p["floats"] * 4
    def rim_radius(a):
        return 1-finish["scallop"]*(1-math.cos(a*p["floats"]))/2
    def rim_point(a, inset, height):
        r=rim_radius(a)*inset
        return V((math.cos(a)*r,height,math.sin(a)*r))
    def fit(v):
        if math.hypot(v.x,v.z) > .99:
            r=rim_radius(math.atan2(v.z,v.x))
            return V((v.x*r,v.y,v.z*r))
        return v
    # The fittings share the rim surface. Their sections and colors follow
    # each net's material while retaining the approved integrated silhouette.
    theme=THEMES[p["id"]]
    pattern=theme["pattern"]
    steps=64 if p["id"]=="Rope" else 48
    count=p["floats"]*steps
    sides=12 if p["id"]=="Rope" else 8
    verts,faces=[],[]
    for i in range(count):
        a=TAU*i/count
        phase=abs(((i+steps//2)%steps)/steps-.5)
        barrel=max(0,min(1,(.145-phase)/.025))
        collar=max(0,1-abs(phase-.125)/.022)
        if pattern=="nodes":
            collar=max(0,1-abs(phase-.105)/.035)
            barrel=max(0,1-(phase/.17)**4) if phase<.17 else 0
        elif pattern in ("forge","lantern","poles"):
            collar=max(0,min(1,(.034-abs(phase-.122))/.012))
            barrel=max(0,min(1,(.16-phase)/.018))
        elif pattern=="pearl":
            barrel=max(0,1-(phase/.18)**2) if phase<.18 else 0
            collar=max(0,1-abs(phase-.13)/.035)
        elif pattern=="wave":
            collar=max(0,1-abs(phase-.115)/.038)
        elif pattern=="chain":
            # Paired shoulders suggest a compact chain connector.
            collar=max(0,1-abs(phase-.065)/.025,1-abs(phase-.145)/.025)
            barrel=max(0,min(1,(.17-phase)/.025))
        elif pattern=="storm":
            collar=max(0,1-abs(phase-.12)/.025)
            barrel=max(0,min(1,(.16-phase)/.02))
        elif pattern=="crown":
            collar=max(0,min(1,(.04-abs(phase-.12))/.015))
            barrel=max(0,min(1,(.16-phase)/.02))
        elif pattern=="moon":
            barrel=max(0,1-(phase/.18)**2) if phase<.18 else 0
            collar=max(0,1-abs(phase-.13)/.04)
        elif pattern=="bubble":
            barrel=max(0,1-(phase/.17)**2) if phase<.17 else 0
            collar=max(0,1-abs(phase-.14)/.025)
        r=rim_radius(a)
        for j in range(sides):
            t=TAU*j/sides
            twist=1+theme["twist"]*(1-barrel)*math.cos(3*t+steps*a)
            radius=(.031+.010*barrel*theme["barrel"]+.020*collar*theme["collar"])*twist
            def section(v):
                return math.copysign(abs(v)**theme["section"],v)
            rr=r+radius*section(math.cos(t))
            vertical=radius*section(math.sin(t))
            if pattern=="wave":
                vertical += .003*math.sin(a*p["floats"]*2)
            if pattern=="storm":
                vertical *= 1+.18*collar
            verts.append(V((math.cos(a)*rr,vertical,math.sin(a)*rr)))
    for i in range(count):
        for j in range(sides):
            faces.append((i*sides+j,i*sides+(j+1)%sides,
                          ((i+1)%count)*sides+(j+1)%sides,((i+1)%count)*sides+j))
    first=len(m.roles)
    m.geometry(verts,faces,"rim")
    for i in range(count):
        phase=abs(((i+steps//2)%steps)/steps-.5)
        role="accent" if .10 <= phase <= .145 else "binding" if phase<.10 else "rim"
        if pattern=="nodes":
            role="accent" if .085<=phase<=.115 else "binding" if phase<.15 else "rim"
        elif pattern in ("forge","lantern","poles"):
            role="accent" if .105<=phase<=.14 else "binding" if phase<.155 else "rim"
            if pattern=="poles" and phase<.095 and (i//steps)%2:
                role="thread"
        elif pattern=="pearl":
            role="accent" if .115<=phase<=.145 else "binding" if phase<.115 else "rim"
        elif pattern=="wave":
            role="accent" if .105<=phase<=.135 else "binding" if phase<.105 else "rim"
        elif pattern=="chain":
            role="accent" if .05<=phase<=.08 or .13<=phase<=.15 else "binding" if phase<.16 else "rim"
        elif pattern in ("storm","crown","moon","bubble"):
            role="accent" if .115<=phase<=.145 else "binding" if phase<.115 else "rim"
        for j in range(sides):
            face_role=role
            if pattern=="lantern" and phase<.09 and j in (1,2):
                face_role="accent"
            elif pattern=="moon" and phase<.10 and j==1:
                face_role="accent"
            elif pattern=="chain" and phase<.04 and j in (0,3,4):
                face_role="dark"
            elif pattern=="crown" and phase<.09 and j in (1,2):
                face_role="accent"
            m.roles[first+i*sides+j]=face_role
    inner_pts=[rim_point(TAU*i/rim_count,.91,.018) for i in range(rim_count)]
    m.tube(inner_pts,.009,"binding",6,True)

    def motif_point(i, uv, height):
        angle=TAU*(i+.5)/p["floats"]
        radial=V((math.cos(angle),0,math.sin(angle)))
        tangent=V((-math.sin(angle),0,math.cos(angle)))
        flat=radial*(.70+uv[1]*.15)+tangent*(uv[0]*min(.21,.90/p["floats"]))
        return flat+V((0,dome*(1-flat.length_squared)+height,0))

    # Clip the mesh cords where they meet a symbol. Their ends join its
    # rounded strokes, leaving the symbol clear of crossing strands.
    cuts=[]
    for i in range(p["floats"]):
        for path in MOTIFS[style]:
            coords,closed=rounded_path(path)
            pts=[motif_point(i,v,0) for v in coords]
            if closed: pts.append(pts[0])
            cuts.extend(zip(pts,pts[1:]))
    def cross2(a,b):
        return a.x*b.z-a.z*b.x
    def woven_strand(a,b,width,role):
        d=b-a
        intervals=[]
        for c,e in cuts:
            v=e-c
            den=cross2(d,v)
            if abs(den)<1e-8: continue
            t=cross2(c-a,v)/den
            u=cross2(c-a,d)/den
            if 0<t<1 and 0<=u<=1:
                sine=abs(den)/max(math.hypot(d.x,d.z)*math.hypot(v.x,v.z),1e-8)
                half=min(.045,.006/max(sine,.15))/math.hypot(d.x,d.z)
                intervals.append((max(0,t-half),min(1,t+half)))
        intervals.sort()
        cursor=0
        def section(lo,hi):
            if hi-lo<1e-5: return
            q0=a+d*lo
            q1=a+d*hi
            if lo>0: q0.y=dome*(1-q0.x*q0.x-q0.z*q0.z)
            if hi<1: q1.y=dome*(1-q1.x*q1.x-q1.z*q1.z)
            span=(q1-q0)
            lift=dome*(span.x*span.x+span.z*span.z)/4
            m.strand(q0,q1,lift,width,role,max(2,math.ceil(4*math.hypot(span.x,span.z))))
        for lo,hi in intervals:
            if lo>cursor: section(cursor,lo)
            cursor=max(cursor,hi)
        if cursor<1: section(cursor,1)

    for sign in (-1,1):
        a=math.radians(p["angle"]*sign)
        d,n=V((math.cos(a),0,math.sin(a))),V((-math.sin(a),0,math.cos(a)))
        for i in range(-p["lines"]+1,p["lines"]):
            t=i/p["lines"]
            mid,half=n*t,math.sqrt(1-t*t)
            woven_strand(fit(mid-d*half),fit(mid+d*half),p["thread"],
                     "thread" if (i+p["lines"])%2==0 else "threadShade")
    for i in range(p["spokes"]):
        a=math.pi*i/p["spokes"]+.12
        d=V((math.cos(a),0,math.sin(a)))
        woven_strand(fit(-d),fit(d),p["thread"]*1.55,"spoke")
    def lp(i):
        a=TAU*i/(p["floats"]*2)
        r=.97 if i%2==0 else .85
        return V((math.cos(a)*r,dome*(1-r*r),math.sin(a)*r))
    for i in range(p["floats"]*2):
        m.strand(lp(i),lp(i+1),.002,p["thread"]*1.5,"binding",3)
    for i in range(p["floats"]):
        for path in MOTIFS[style]:
            coords,closed=rounded_path(path)
            m.ribbon([motif_point(i,v,.002) for v in coords],p["thread"]*.90,
                     p["thread"]*.24,"motif",closed)
    # One clean inner seam separates the symbol band from the center.
    seam_pts=[]
    for i in range(p["floats"]*4):
        a=TAU*i/(p["floats"]*4)
        r=.52-.035*math.cos(a*p["floats"])
        seam_pts.append(V((math.cos(a)*r,dome*(1-r*r)+.008,math.sin(a)*r)))
    m.tube(seam_pts,p["thread"]*.625,"binding",6,True)
    seal=.18*finish["crest"]
    m.piece("cylinder",(.045,seal*2,seal*2),
            translate((0,dome+.018,0)) @ turn("Z",math.pi/2),"seal")
    def seal_point(i):
        a=TAU*i/10
        return V((math.cos(a)*seal,dome+.045,math.sin(a)*seal))
    m.tube([seal_point(i) for i in range(10)],.008,"binding",6,True)
    def mark(uv):
        return V((uv[0]*seal*.69,dome+.0465,uv[1]*seal*.69))
    for path in MOTIFS[style]:
        coords,closed=rounded_path(path)
        m.ribbon([mark(v)-V((0,.007,0)) for v in coords],.0065,.0025,"accent",closed)
    return m


def materials(p):
    theme=THEMES[p["id"]]
    colors = dict(zip(("rim","binding","thread","accent","dark"),theme["colors"]))
    result = {}
    for role,c in colors.items():
        mat=bpy.data.materials.new(p["id"]+" | "+role)
        mat.diffuse_color=rgba(c)
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value=rgba(c)
        finish=theme["finish"]
        shader.inputs["Metallic"].default_value=.6 if finish=="metal" and role in ("rim","binding","dark") else .0
        shader.inputs["Roughness"].default_value=.38 if finish=="metal" else .32 if finish=="crystal" else .72
        result[role]=mat
    for role,a,b,t in (("seal","dark","rim",.18),("threadShade","thread","dark",.13),("spoke","binding","thread",.45),
                       ("motif","binding","thread",.55),("sideInlay","dark","rim",.38),("sideBand","binding","rim",.55)):
        mat=bpy.data.materials.new(p["id"]+" | "+role)
        mat.diffuse_color=tuple((1-t)*x+t*y for x,y in zip(result[a].diffuse_color,result[b].diffuse_color))
        mat.use_nodes=True
        mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=mat.diffuse_color
        result[role]=mat
    return result


objects=[]
for p in PROFILES:
    design=DISTINCTIONS[p["id"]]
    if design["weave"]=="approved":
        data=make_net(p)
    else:
        data=make_distinct_net(p,design,NetMesh,RADII[p["id"]],THEMES[p["id"]])
        data.vertices=shape_vertices(data.vertices,RADII[p["id"]],design)
    mesh=bpy.data.meshes.new(p["id"]+" mesh")
    mesh.from_pydata(data.vertices,[],data.faces)
    mesh.update()
    mats=materials(p)
    slots=list(mats)
    for key in slots: mesh.materials.append(mats[key])
    for poly,role in zip(mesh.polygons,data.roles): poly.material_index=slots.index(role)
    mesh.calc_loop_triangles()
    assert len(mesh.loop_triangles)<20000, (p["id"],len(mesh.loop_triangles))
    obj=bpy.data.objects.new(p["id"],mesh)
    bpy.context.scene.collection.objects.link(obj)
    objects.append(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    bpy.ops.export_scene.fbx(filepath=str(OUT/(p["id"]+".fbx")),use_selection=True,
        object_types={"MESH"},axis_forward="-Z",axis_up="Y",apply_unit_scale=True,
        add_leaf_bones=False,bake_anim=False)
    print("NET",p["id"],"triangles",len(mesh.loop_triangles),flush=True)

gallery=bpy.data.collections.new("Presentation")
bpy.context.scene.collection.children.link(gallery)
for i,obj in enumerate(objects):
    x=(i%5-2)*18.5
    y=(1-i//5)*20
    obj.location=(x,y,.45)
    bpy.ops.mesh.primitive_cube_add(size=1,location=(x,y,.12))
    base=bpy.context.object
    base.name="Display | "+obj.name
    base.dimensions=(17.4,17.4,.3)
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    bevel=base.modifiers.new("Soft slate edges","BEVEL")
    bevel.width=.10
    bevel.segments=1
    bpy.ops.object.modifier_apply(modifier=bevel.name)
    for coll in list(base.users_collection): coll.objects.unlink(base)
    gallery.objects.link(base)
    mat=bpy.data.materials.get("Display slate")
    if not mat:
        mat=bpy.data.materials.new("Display slate")
        mat.diffuse_color=rgba("263E4A")
    base.data.materials.append(mat)
    curve=bpy.data.curves.new("Label","FONT")
    curve.body=obj.name.replace("Net","").upper()
    curve.align_x="CENTER"
    curve.size=.85
    label=bpy.data.objects.new("Label | "+obj.name,curve)
    gallery.objects.link(label)
    label.location=(x,y-8.15,.33)
    textmat=bpy.data.materials.get("Label ivory") or bpy.data.materials.new("Label ivory")
    textmat.diffuse_color=rgba("F5E4B7")
    curve.materials.append(textmat)

bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.1))
floor=bpy.context.object
floor.name="Backdrop"
floor.data.materials.append(bpy.data.materials["Display slate"])
bpy.ops.object.camera_add(location=(0,-38,120))
camera=bpy.context.object
camera.rotation_euler=(V((0,0,0))-camera.location).to_track_quat("-Z","Y").to_euler()
camera.data.type="ORTHO"
camera.data.ortho_scale=101
scene=bpy.context.scene
scene.camera=camera
scene.render.engine="BLENDER_WORKBENCH"
scene.display.shading.light="STUDIO"
scene.display.shading.studio_light="paint.sl"
scene.display.shading.color_type="MATERIAL"
scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=True
scene.display.shading.cavity_type="BOTH"
scene.view_settings.view_transform="Standard"
scene.render.resolution_x=2400
scene.render.resolution_y=1520
scene.render.resolution_percentage=100
scene.render.image_settings.file_format="PNG"
(HERE/"previews").mkdir(exist_ok=True)
scene.render.filepath=str(HERE/"previews"/"net_designs_contact.png")
bpy.ops.object.select_all(action="DESELECT")
objects[0].select_set(True)
bpy.context.view_layer.objects.active=objects[0]
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"net_designs.blend"))
bpy.ops.render.render(write_still=True)
print("Net design gallery complete",flush=True)
