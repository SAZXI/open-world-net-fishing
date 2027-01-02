import bpy, bmesh, math, sys, os, json
from pathlib import Path
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.geometry import tessellate_polygon
from math import sin,cos,pi
out=Path(sys.argv[sys.argv.index("--")+1])
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
PAL=dict(back="175C5D",top="28797B",jade="69A768",gold="E3C437",cream="F3E6AA",tail="BEC63F",tailshade="A1A63A",fin="B7AE36",spot="286B9A",gill="5C7033",socket="3E554A",eye="141D19",spark="E3EDD7",mouth="54552A")
def srgb(k): return tuple(int(PAL[k][i:i+2],16)/255 for i in (0,2,4))+(1,)

def refine_mouth(v,f,co,n,species):
    # Replace the head cap. The tail closure does not change.
    assert all(i<n for i in f[-2])
    tail=f.pop();tail_col=co.pop();f.pop();co.pop()
    special=species in ('Swordfish','Sturgeon','Stingray','Halibut')
    ys=[v[i][1] for i in range(n)]
    tip=min(ys)
    if special:
        # Keep the bill, shovel snout or disc nose closed with a rounded chisel
        # front. Put the actual slit on the ventral surface, under the snout.
        zlo=min(v[i][2] for i in range(n));zhi=max(v[i][2] for i in range(n));zm=(zlo+zhi)/2
        ext, target, slit = {"Swordfish":(.14,-1.74,.70),"Sturgeon":(.115,-2.0,.61),"Stingray":(.075,-1.27,.72),"Halibut":(.083,-1.93,.70)}[species]
        ztip=zm+(.012 if species=='Swordfish' else -.004)
        middle=len(v)
        for i in range(n):
            x,y,z=v[i]; v.append((x*.47,y-ext*.68+.025*abs(x),ztip+(z-zm)*.44))
        p=len(v);v.append((0,tip-ext,ztip))
        for i in range(n):
            j=(i+1)%n
            f.extend([(i,j,middle+j,middle+i),(middle+i,middle+j,p)])
            co.extend([co[i],co[i]])
        best=None
        for k,face in enumerate(f[:(len(v)-2*n-1)//n*n]):
            if len(face)!=4:continue
            vv=[v[i] for i in face];mx=sum(q[0] for q in vv)/4;my=sum(q[1] for q in vv)/4;mz=sum(q[2] for q in vv)/4
            if mx<0 or mz>=-.013:continue
            score=abs(my-target)*2.4+abs(mx)*1.7+mz*.14
            if best is None or score<best[0]:best=(score,k,mx,my,mz)
        if best:
            _,k,mx,my,mz=best;outer=f[k];old=co[k];start=len(v)
            vv=[v[i] for i in outer]
            # Width is the transverse dimension, so the slit reads as a short lip
            # under the face, not like a line across the front cap.
            for x,y,z in vv:v.append((mx+(x-mx)*slit,my+(y-my)*.235,z*.22+mz*.78))
            for x,y,z in v[start:start+4]:v.append((mx+(x-mx)*.79,my+(y-my)*.75,z+.040))
            f[k]=(start+4,start+5,start+6,start+7);co[k]='mouth'
            for i in range(4):
                j=(i+1)%4
                f.extend([(outer[i],outer[j],start+j,start+i),(start+i,start+j,start+4+j,start+4+i)])
                co.extend([old,'gill'])
    else:
        # Fresh, closed inset cavity: outer contour, shaped crests of the lips,
        # recessed inner rim and the cavity floor sharing vertices.
        zlo=min(v[i][2] for i in range(n));zhi=max(v[i][2] for i in range(n));zm=(zlo+zhi)*.5
        width, gape, reach, depth, jaw, center = {
          "MahiMahi":(.118,.031,.071,.115,.014,-.29),
          "Tuna":(.095,.025,.086,.101,-.006,-.032),
          "MoonCarp":(.083,.034,.098,.100,.020,-.137),
          "MorayEel":(.128,.060,.100,.211,.041,-.035),
          "ArcticChar":(.096,.035,.085,.130,.017,-.043)
        }[species]
        outerW=max(abs(v[i][0]) for i in range(n))
        a=len(v)
        for i in range(n):
            x,y,z=v[i];sx=x/max(outerW,.0001);sz=(z-zm)/max((zhi-zlo)*.5,.0001)
            shift=.044*abs(sx)+(.029 if sz>.64 else .012)
            v[i]=(x*max(1.0,width*.90/outerW),y+shift,z)
            crest=tip-reach+.073*abs(sx)-(jaw*max(0,-sz))
            v.append((width*sx,crest,center+gape*sz+.015*(abs(sx)**2)))
        b=len(v)
        for i in range(n):
            x,y,z=v[a+i]
            v.append((x*.78, y+depth*(1-.37*abs(x/width)),center+(z-center)*.73))
        p=len(v);v.append((0,tip+depth*.68,center+.002))
        for i in range(n):
            j=(i+1)%n; z=(v[i][2]+v[j][2])*.5
            front=co[i] if species!='MahiMahi' else ('gold' if z<-.23 else 'jade' if z<-.09 else 'top')
            f.extend([(i,j,a+j,a+i),(a+i,a+j,b+j,b+i),(b+i,b+j,p)])
            co.extend([front,'mouth','mouth'])
    f.append(tail);co.append(tail_col)

V=[]; F=[]; C=[]
def mesh(v,f,colors):
    off=len(V); V.extend(v);F.extend(tuple(off+i for i in face) for face in f);C.extend(colors)
# y, breadth, dorsal Z, belly Z; male forehead, deep front third, tapered rear
rings=[(-2.49,.105,-.19,-.385),(-2.425,.185,.145,-.465),(-2.335,.268,.47,-.525),(-2.19,.335,.63,-.56),(-2.00,.382,.69,-.577),(-1.78,.405,.675,-.575),(-1.53,.413,.635,-.554),(-1.18,.412,.56,-.515),(-.79,.385,.49,-.459),(-.34,.344,.407,-.385),(.15,.29,.325,-.312),(.62,.235,.247,-.235),(1.03,.178,.177,-.171),(1.40,.127,.115,-.114),(1.72,.083,.073,-.074),(1.95,.058,.053,-.056),(2.08,.043,.04,-.042)]
angles=[0,28,55,83,111,140,180,220,249,277,305,332]; n=len(angles)
body=[]
for y,w,zhi,zlo in rings:
    for d in angles:
        a=math.radians(d); body.append((w*sin(a),y,(zhi+zlo)/2+(zhi-zlo)/2*cos(a)))
faces=[]; bands=[]
for i in range(len(rings)-1):
    for j in range(n):
        k=(j+1)%n; face=(i*n+j,(i+1)*n+j,(i+1)*n+k,i*n+k);faces.append(face)
        deg=angles[j] + ((angles[k]-angles[j])%360)/2
        a=min(deg,360-deg)
        bands.append('back' if a<35 else 'top' if a<66 else 'jade' if a<101 else 'gold' if a<135 else 'cream')
faces += [tuple(range(n-1,-1,-1)),tuple((len(rings)-1)*n+j for j in range(n))]
bands+=['gold','tail'];refine_mouth(body,faces,bands,n,'MahiMahi');mesh(body,faces,bands)
bvh=BVHTree.FromPolygons([Vector(p) for p in body],faces)
# Solid tapered planar fins: front/back center and a perimeter shared by both sides.
def fin(outline,rib,thickness,normal,col,shade=None):
    nn=Vector(normal); nn.normalize(); k=len(outline)
    vs=[tuple(Vector(p)) for p in outline]+[tuple(Vector(rib)+nn*thickness),tuple(Vector(rib)-nn*thickness)]
    ff=[(j,(j+1)%k,k) for j in range(k)]+[((j+1)%k,j,k+1) for j in range(k)]
    mesh(vs,ff,[col]*k+[shade or col]*k)
def vz(yz):return [(0,y,z) for y,z in yz]
fin(vz([(-2.245,.53),(-2.09,.91),(-1.78,1.015),(-1.41,.987),(-.99,.864),(-.5,.699),(.02,.54),(.55,.408),(1.09,.296),(1.61,.183),(1.96,.126),(2.025,.038),(1.53,.052),(.62,.16),(-.3,.31),(-1.41,.53)]),(0,-.92,.65),.069,(1,0,0),'back')
# Two sharply forked lobes, shared root, no slot or stray sheets
fin(vz([(1.9,.043),(2.18,.09),(2.55,.37),(3.03,.61),(2.74,.314),(2.48,.038),(2.44,.004),(2.14,-.012),(1.9,-.042)]),(0,2.42,.138),.047,(1,0,0),'tail','tailshade')
fin(vz([(1.9,.038),(2.19,.034),(2.44,-.004),(2.69,-.31),(3.02,-.596),(2.56,-.365),(2.2,-.093),(1.9,-.042)]),(0,2.4,-.14),.046,(1,0,0),'tail','tailshade')
fin(vz([(0.19,-.292),(.46,-.418),(1.10,-.256),(1.66,-.112),(1.73,-.06),(1.14,-.124),(.64,-.202),(.24,-.263)]),(0,.73,-.253),.039,(1,0,0),'gold')
for s in [-1,1]:
    fin([(s*x,y,z) for x,y,z in [(.33,-1.43,-.18),(.38,-1.35,-.08),(.61,-.58,-.05),(.58,-.69,-.20),(.435,-1.10,-.32)]],(s*.445,-1.04,-.169),.046,(s*.74,0,-.64),'fin','gold')
    fin([(s*x,y,z) for x,y,z in [(.115,-1.04,-.467),(.161,-.9,-.48),(.23,-.47,-.635),(.173,-.49,-.601),(.102,-.81,-.494)]],(s*.152,-.76,-.531),.022,(s*.65,0,-.76),'gold')
def surf(s,y,z,delta=0):
    loc,_,_,_=bvh.ray_cast(Vector((s*3,y,z)),Vector((-s,0,0)),6)
    if loc is None: raise ValueError((y,z))
    return (loc.x+s*delta,y,z)
def inlay(s,yz,col,delta=.014):
    cy=sum(y for y,z in yz)/len(yz);cz=sum(z for y,z in yz)/len(yz)
    # use the body surface at every corner and at the center, so markings follow facets
    v=[surf(s,y,z,delta) for y,z in yz]+[surf(s,cy,cz,delta),surf(s,cy,cz,-.012)]
    k=len(yz);ff=[(j,(j+1)%k,k) for j in range(k)]+[((j+1)%k,j,k+1) for j in range(k)]
    mesh(v,ff,[col]*len(ff))
def ring(s,y,z,ry,rz,n,top,base,height):
    pts=[(y+ry*cos(i*2*pi/n),z+rz*sin(i*2*pi/n)) for i in range(n)]
    v=[surf(s,yy,zz,.013) for yy,zz in pts]+[surf(s,y+(yy-y)*.67,z+(zz-z)*.67,height) for yy,zz in pts]+[surf(s,y,z,height+.009),surf(s,y,z,-.014)]
    f=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]+[(i+n,(i+1)%n+n,2*n) for i in range(n)]+[((i+1)%n,i,2*n+1) for i in range(n)]
    mesh(v,f,[base]*n+[top]*n+[base]*n)
for s in [-1,1]:
    ring(s,-2.12,.011,.101,.090,8,'eye','socket',.057)
    # Tiny pair of offset eye highlights included as one very small closed inlay
    inlay(s,[(-2.147,.038),(-2.127,.039),(-2.127,.019),(-2.147,.019)],'spark',.072)
    for y,z,ry,rz,rot in [(-1.09,.174,.062,.053,.26),(-.63,.144,.056,.046,.1),(-.11,.114,.053,.044,.5),(.36,.085,.049,.039,.0),(.81,.056,.044,.035,.35)]:
        inlay(s,[(y+ry*cos(i*pi/3+rot),z+rz*sin(i*pi/3+rot)) for i in range(6)],'spot',.015)
    # Separate narrow sections follow the changing curvature of the cheek
    for (y,z),(y2,z2) in zip([(-1.74,.389),(-1.665,.202),(-1.67,-.033),(-1.75,-.278)],[(-1.665,.202),(-1.67,-.033),(-1.75,-.278),(-1.87,-.444)]):
        inlay(s,[(y-.012,z+.011),(y+.012,z+.011),(y2+.012,z2-.010),(y2-.012,z2-.010)],'gill',.012)

# Build one mesh and recalculate orientation for each closed island.
m=bpy.data.meshes.new("Mahi Mahi - hand-shaped faceted mesh");m.from_pydata(V,[],F);m.update()
bm=bmesh.new();bm.from_mesh(m);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(m);bm.free();m.update()
exec((out.parent/'smooth_finish.py').read_text(encoding='utf-8-sig'))
torso_faces, smooth_faces=finish_shading(m)
obj=bpy.data.objects.new("Fish_MahiMahi",m);bpy.context.collection.objects.link(obj)
attr=m.color_attributes.new(name="Col",type="BYTE_COLOR",domain="CORNER")
uv=m.uv_layers.new(name="PaletteUV")
keys=list(PAL)
for p in m.polygons:
    col=C[p.index]; ix=keys.index(col); coord=((ix+.5)/16,.5)
    for j in p.loop_indices: attr.data[j].color_srgb=srgb(col);uv.data[j].uv=coord
m.color_attributes.active_color=attr
mat=bpy.data.materials.new("Fishnett | Mahi matte colors"); mat.use_nodes=True
n=mat.node_tree.nodes; shader=n.get('Principled BSDF'); shader.inputs['Roughness'].default_value=.84; shader.inputs['Specular IOR Level'].default_value=.18
node=n.new('ShaderNodeVertexColor');node.layer_name="Col";mat.node_tree.links.new(node.outputs['Color'],shader.inputs['Base Color']);m.materials.append(mat)
# UV palette is a separate fallback asset; GLB uses native mesh colors and no tint map.
pal=bpy.data.images.new("MahiMahi_Palette",width=256,height=16,alpha=False)
pal.pixels.foreach_set([q for row in range(16) for px in range(256) for q in srgb(keys[min(px//16,len(keys)-1)])])
# Store byte RGB directly to avoid Blender image color transform ambiguity.
import struct,zlib
def chunk(typ,d):return struct.pack(">I",len(d))+typ+d+struct.pack(">I",zlib.crc32(typ+d)&0xffffffff)
row=bytes(int(PAL[keys[min(px//16,len(keys)-1)]][i:i+2],16) for px in range(256) for i in (0,2,4))
palette_path=out/'Fish_MahiMahi_Palette.png'
palette_path.write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack(">IIBBBBB",256,16,8,2,0,0,0))+chunk(b'IDAT',zlib.compress((b"\0"+row)*16))+chunk(b'IEND',b''))
bpy.data.images.remove(pal)
pal=bpy.data.images.load(str(palette_path));pal.pack()
arm=bpy.data.armatures.new("Mahi Mahi Spine");rig=bpy.data.objects.new("Fish_MahiMahi_Rig",arm);bpy.context.collection.objects.link(rig)
bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode="EDIT")
names=["Spine_Head","Spine_Mid","Spine_Tail","Tail_Fin"]
ranges=[(-2.02,-1.18),(-1.18,.26),(.26,1.63),(1.63,2.58)]; prev=None
for name,(a,b) in zip(names,ranges):
    bone=arm.edit_bones.new(name);bone.head=(0,a,0);bone.tail=(0,b,0)
    if prev:bone.parent=prev;bone.use_connect=True
    prev=bone
bpy.ops.object.mode_set(mode='OBJECT')
vgs=[obj.vertex_groups.new(name=x) for x in names]
for v in m.vertices:
    y=v.co.y
    a,b=0,0
    for k,(lo,hi) in enumerate([(-1.37,-.91),(-.15,.64),(1.43,1.94)]):
        if y>=hi:a=b=k+1
        elif y>=lo:
            a,b=k,k+1;t=(y-lo)/(hi-lo);t=t*t*(3-2*t);break
        else:break
    if a==b:vgs[a].add([v.index],1.0,'REPLACE')
    else:vgs[a].add([v.index],1-t,'REPLACE');vgs[b].add([v.index],t,'REPLACE')
mod=obj.modifiers.new("Fishnett four bone swim rig",'ARMATURE');mod.object=rig;obj.parent=rig
bpy.ops.object.select_all(action='DESELECT');rig.select_set(True);obj.select_set(True);bpy.context.view_layer.objects.active=obj
m.calc_loop_triangles()
bmesh_check=bmesh.new();bmesh_check.from_mesh(m)
stats={"vertices":len(m.vertices),"triangles":len(m.loop_triangles),"nonmanifold_edges":sum(not e.is_manifold for e in bmesh_check.edges),"loose_vertices":sum(not v.link_edges for v in bmesh_check.verts),"degenerate_faces":sum(f.calc_area()<1e-9 for f in bmesh_check.faces),"max_influences":max(len(v.groups) for v in m.vertices),"max_weight_error":max(abs(sum(g.weight for g in v.groups)-1) for v in m.vertices)}
bmesh_check.free()
print(stats,flush=True);assert not any(stats[x] for x in ('nonmanifold_edges','loose_vertices','degenerate_faces'));assert stats['triangles']<900 and stats['max_weight_error'] < 1e-5
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Fish_MahiMahi.blend'))
fbx=out/'Fish_MahiMahi.fbx'
bpy.ops.export_scene.fbx(filepath=str(fbx),use_selection=True,axis_forward='-Z',axis_up='Y',apply_unit_scale=True,apply_scale_options='FBX_SCALE_ALL',object_types={'ARMATURE','MESH'},add_leaf_bones=False,bake_anim=False,colors_type='SRGB',prioritize_active_color=True,mesh_smooth_type='EDGE')
bpy.ops.export_scene.gltf(filepath=str(out/'Fish_MahiMahi.glb'),export_format='GLB',use_selection=True,export_vertex_color='ACTIVE',export_animations=False)
# Render one useful color view, without a shadow/silhouette companion panel.
scene=bpy.context.scene
scene.render.engine='CYCLES';scene.cycles.samples=22
scene.cycles.use_denoising=True
scene.render.resolution_x=1400;scene.render.resolution_y=820;scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard';scene.view_settings.look='None'
world=bpy.data.worlds.new("Warm matte studio");scene.world=world;world.use_nodes=True
wn=world.node_tree.nodes.get('Background'); wn.inputs[0].default_value=(.76,.80,.83,1);wn.inputs[1].default_value=.34
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.72));ground=bpy.context.object
gm=bpy.data.materials.new("Ivory studio sweep");gm.diffuse_color=(.84,.77,.64,1);ground.data.materials.append(gm)
def area(name,pos,power,size,colour):
    dat=bpy.data.lights.new(name,'AREA');dat.energy=power;dat.shape='DISK';dat.size=size;dat.color=colour
    a=bpy.data.objects.new(name,dat);scene.collection.objects.link(a);a.location=pos;a.rotation_euler=(-a.location).to_track_quat('-Z','Y').to_euler()
area("Broad daylight",(5,-4,8),650,7,(1,.96,.87))
area("Soft fill",(4,4,4),340,7,(.85,.93,1))
area("Soft rim",(-4,2,6),470,6,(1,.98,.93))
cam=bpy.data.objects.new("Concept comparison",bpy.data.cameras.new("Concept comparison"));scene.collection.objects.link(cam)
cam.location=(10,-1.28,2.22);cam.rotation_euler=(Vector((0,.22,.02))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=6.65;scene.camera=cam
scene.render.filepath=str(out/'Mahi Mahi - Blender Preview.png');bpy.ops.render.render(write_still=True)

# Render close, front-quarter proof of the real mouth geometry.
flat_front=globals().get('species') in ('Stingray','Halibut')
fish_type=globals().get('species','MahiMahi')
if flat_front or fish_type in ('Swordfish','Sturgeon'):
    ground.hide_render=True
    area("Under-jaw sample",(2,-5,-3),390,5,(.98,.93,.87))
    cam.location=(3.2,-8,-3.5 if flat_front else -1.95)
else:
    cam.location=(4.4,-8.5,1.30)
target_z=.11 if fish_type=='MahiMahi' else -.03
target_y= -1.48 if fish_type=='Swordfish' else (-.91 if flat_front else -1.28)
cam.rotation_euler=(Vector((0,target_y,target_z))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=3.75 if flat_front else (3.25 if fish_type=='Swordfish' else 2.85)
scene.render.resolution_x=920;scene.render.resolution_y=640
scene.render.filepath=str(out/'Mahi Mahi - Mouth QA.png')
bpy.ops.render.render(write_still=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(fbx),colors_type='SRGB')
rm=next(o for o in bpy.context.scene.objects if o.type=='MESH')
rr=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
rm.data.calc_loop_triangles()
ca=rm.data.color_attributes.active_color
from collections import Counter
def colors(me,layer):
    out=Counter()
    for p in me.polygons:
        col=tuple(round(c*255) for c in layer.data[p.loop_start].color_srgb[:3])
        out[col]+=p.loop_total-2
    return out
expected=Counter()
for f,c in zip(F,C):expected[tuple(round(x*255) for x in srgb(c)[:3])]+=len(f)-2
got=colors(rm.data,ca)
stats.update({"roundtrip_triangles":len(rm.data.loop_triangles),"roundtrip_color_count":len(got),"palette_counts_match":expected==got,"roundtrip_bones":list(rr.data.bones.keys()),"baked_animation":False,"studio_import_tested":False})
assert stats["triangles"]==stats["roundtrip_triangles"] and stats["palette_counts_match"] and set(stats["roundtrip_bones"])==set(names), (expected,got,stats)
stats["roundtrip_faces_with_blended_normals"]=verify_roundtrip_normals(rm.data)
stats["source_smooth_faces"]=smooth_faces
stats["source_torso_faces"]=torso_faces
assert stats["roundtrip_faces_with_blended_normals"]>=torso_faces*.65,stats
for bone in rr.pose.bones:
    if bone.name!='Spine_Head':
        bone.rotation_mode='XYZ';bone.rotation_euler.z=.18
bpy.context.view_layer.update(); ev=rm.evaluated_get(bpy.context.evaluated_depsgraph_get());dm=ev.to_mesh()
stats["posed_vertices_finite"]=all(math.isfinite(c) for v in dm.vertices for c in v.co)
ev.to_mesh_clear();assert stats["posed_vertices_finite"]
(out/'Mahi Mahi - Validation.json').write_text(json.dumps(stats,indent=2))
print("MAHI VERIFIED",stats,flush=True)
