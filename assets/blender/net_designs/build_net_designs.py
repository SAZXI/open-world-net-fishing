"""Build the 15 editable net designs, FBX references, and a contact sheet.

Run with Blender 5.3: blender --background --factory-startup --python-exit-code 1 --python build_net_designs.py
The geometry follows the native Studio implementation in NetNetModel.luau.
"""
import json
import math
import re
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent.parent
PROFILES = json.loads((HERE / "net_designs.json").read_text(encoding="utf-8"))
MOTIFS = json.loads((HERE / "net_motifs.json").read_text(encoding="utf-8"))
FINISHES = json.loads((HERE / "net_finish.json").read_text(encoding="utf-8"))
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
    metal = p["material"] == "Metal"
    # Continuous perimeter shells avoid overlapping cylinder ends and braid.
    rim_pts=[rim_point(TAU*i/rim_count,1,0) for i in range(rim_count)]
    inner_pts=[rim_point(TAU*i/rim_count,.91,.025) for i in range(rim_count)]
    m.tube(rim_pts,.036 if metal else .031,"rim",8,True)
    m.tube(inner_pts,.0105,"binding",6,True)

    for i in range(p["floats"]):
        a=TAU*i/p["floats"]
        outward=V((math.cos(a),0,math.sin(a)))
        frame=basis(outward,V((-math.sin(a),0,math.cos(a))),V((0,1,0)),-outward)
        def at(kind, pos, size, role, rot=None):
            m.piece(kind,size,frame @ translate(pos) @ (rot or Matrix.Identity(4)),role)
        def bar(a,b,width,role):
            m.rod(frame @ V(a),frame @ V(b),width,role)
        # A single fin grows from each fitting. The extra crossing tie bars
        # previously obscured the silhouette.
        fin=finish["fin"]
        if fin > 0:
            length=max(0,fin-.075)
            if length > 0:
                at("wedge",(0,.005,-.075-length/2),(.072,.055,length),"rim")
        if style=="Cork":
            at("ball",(0,0,0),(.21,.13,.13),"rim")
            at("cylinder",(0,0,0),(.035,.14,.14),"accent")
        elif style=="Spool":
            at("cylinder",(0,0,0),(.20,.10,.10),"binding")
            for x in (-.08,.08): at("cylinder",(x,0,0),(.035,.15,.15),"accent")
        elif style=="Reed":
            for j in (-1,0,1): at("cylinder",(j*.018,0,j*.042),(.23,.045,.045),"rim")
            at("box",(0,0,0),(.038,.10,.16),"accent")
        elif style=="Bamboo":
            at("cylinder",(0,0,0),(.25,.115,.115),"rim")
            for x in (-.09,.02,.09): at("cylinder",(x,0,0),(.022,.135,.135),"binding")
        elif style=="Iron":
            at("box",(0,0,0),(.17,.14,.15),"rim")
            at("box",(0,0,0),(.045,.15,.16),"binding")
            at("ball",(0,.083,0),(.046,.035,.046),"accent")
        elif style=="Steel":
            at("box",(0,0,0),(.19,.095,.17),"rim",turn("Y",math.pi/4))
            at("box",(0,.058,0),(.095,.035,.095),"accent",turn("Y",math.pi/4))
            for x in (-.09,.09): at("box",(x,0,0),(.035,.13,.15),"binding")
        elif style=="Pearl":
            at("ball",(0,.035,0),(.14,.14,.14),"accent")
            for x in (-.085,.085): at("cylinder",(x,0,0),(.035,.13,.13),"binding")
        elif style=="Lantern":
            at("cylinder",(0,.035,0),(.14,.10,.10),"accent",turn("Z",math.pi/2))
            for y in (-.045,.115): at("box",(0,y,0),(.15,.025,.15),"binding",turn("Y",math.pi/4))
            for x in (-.055,.055): bar((x,-.04,0),(x,.11,0),.018,"dark")
        elif style=="Moon":
            for j in (-1,0,1): at("ball",(j*.055,.035+(1-abs(j))*.04,0),(.075,.075,.075),"binding")
            at("box",(.025,.08,-.055),(.055,.055,.055),"accent",turn("Y",math.pi/4) @ turn("Z",math.pi/4))
        elif style=="Wave":
            for j in (-1,0,1):
                at("ball",(j*.065,.025+(1-abs(j))*.04,0),(.085,.065,.12),"accent" if j==0 else "binding")
        elif style=="Bubble":
            for pos,size,role in [((-.025,.035,0),.13,"accent"),((.07,.06,0),.075,"binding"),((-.09,.065,0),.045,"binding")]:
                at("ball",pos,(size,)*3,role)
        elif style=="Magnet":
            at("box",(0,.04,.045),(.19,.06,.045),"rim")
            for x in (-.075,.075):
                at("box",(x,.04,-.015),(.045,.06,.12),"rim")
                at("box",(x,.04,-.078),(.047,.065,.03),"accent")
        elif style=="Bolt":
            at("box",(0,0,0),(.18,.07,.17),"rim",turn("Y",math.pi/4))
            bar((-.06,.05,.06),(.02,.05,.005),.03,"accent")
            bar((.02,.05,.005),(-.02,.05,-.06),.03,"accent")
        elif style=="Chain":
            for j in (-1,1):
                x=j*.065
                for z in (-.045,.045): bar((x-.05,.045,z),(x+.05,.045,z),.022,"binding")
                for dx in (-.05,.05): bar((x+dx,.045,-.045),(x+dx,.045,.045),.022,"accent")
        elif style=="Crown":
            at("box",(0,0,0),(.18,.07,.18),"rim",turn("Y",math.pi/4))
            at("box",(0,.065,0),(.09,.09,.09),"accent",turn("X",math.pi/4) @ turn("Y",math.pi/4))
            for x in (-.08,.08): at("box",(x,.04,0),(.035,.065,.06),"binding")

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
            m.tube([motif_point(i,v,.004) for v in coords],p["thread"]*.90,"motif",6,closed)
    # One clean inner seam separates the symbol band from the center.
    seam_pts=[]
    for i in range(p["floats"]*4):
        a=TAU*i/(p["floats"]*4)
        r=.52-.035*math.cos(a*p["floats"])
        seam_pts.append(V((math.cos(a)*r,dome*(1-r*r)+.016,math.sin(a)*r)))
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
        m.tube([mark(v) for v in coords],.0065,"accent",6,closed)
    return m


def materials(p):
    colors = dict(zip(("rim","binding","thread","accent","dark"),p["colors"]))
    result = {}
    for role,c in colors.items():
        mat=bpy.data.materials.new(p["id"]+" | "+role)
        mat.diffuse_color=rgba(c)
        mat.use_nodes=True
        shader=mat.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value=rgba(c)
        shader.inputs["Metallic"].default_value=.6 if p["material"]=="Metal" and role in ("rim","binding","dark") else .0
        shader.inputs["Roughness"].default_value=.38 if p["material"]=="Metal" else .72
        result[role]=mat
    for role,a,b,t in (("seal","dark","rim",.18),("threadShade","thread","dark",.13),("spoke","binding","thread",.45),
                       ("motif","binding","thread",.35)):
        mat=bpy.data.materials.new(p["id"]+" | "+role)
        mat.diffuse_color=tuple((1-t)*x+t*y for x,y in zip(result[a].diffuse_color,result[b].diffuse_color))
        mat.use_nodes=True
        mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=mat.diffuse_color
        result[role]=mat
    return result


objects=[]
for p in PROFILES:
    data=make_net(p)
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
