import bpy, bmesh, math, os, sys, json, struct, zlib, importlib.util
from mathutils import Vector, Matrix
from math import sin, cos, pi
from pathlib import Path
ROOT=Path(os.environ["FISH_REPO"])
OUT=Path(os.environ["FISH_RARE_OUT"])
for d in ("Masters","FBX","Textures","Review"):
    (OUT/d).mkdir(parents=True,exist_ok=True)
spec=importlib.util.spec_from_file_location("fish_reference",ROOT/"assets/blender/common_fish/generate_common_fish.py")
ref=importlib.util.module_from_spec(spec)
sys.modules[spec.name]=ref
spec.loader.exec_module(ref)

# Length, width radius, height radius, start and end of the trunk, body profile,
# dorsal/anal/pectoral shapes and tail style are authored independently.
T=[0,.035,.08,.15,.24,.35,.48,.61,.73,.83,.91,.97,1]
PROFILES={
"MahiMahi":(5.2,.095,.165,-.50,.29,[.48,.84,1,1.03,1,.91,.78,.62,.45,.30,.20,.15,.13],[.66,.95,1.05,1.06,1,.90,.78,.63,.46,.29,.19,.15,.14], "Slender",["12534F","278B83","D7C478","267669","D3A541","29A8D1","243E43","D9A84C","151F29","F2E9CB"]),
"Tuna":(5.4,.115,.145,-.50,.30,[.12,.45,.70,.91,1,1,.94,.81,.62,.42,.25,.17,.14],[.17,.50,.73,.92,1,1,.92,.77,.57,.37,.22,.16,.13],"Slender",["294D70","648DA8","D9E2DD","426F89","C7AA43","E3C455","314B60","B9A45B","172635","F5EED8"]),
"Swordfish":(5.6,.105,.13,-.25,.30,[.12,.47,.71,.88,1,1,.93,.79,.59,.39,.24,.17,.13],[.20,.48,.71,.90,1,.98,.89,.75,.54,.36,.23,.17,.12],"Slender",["334D63","758FA1","E0DFCB","526F84","BAC5C5","9AB6BE","344B59","B6A57D","172533","F4E9CD"]),
"Sturgeon":(5.3,.105,.115,-.50,.32,[.05,.28,.50,.73,.91,1,.96,.80,.59,.40,.25,.19,.16],[.07,.23,.44,.65,.87,1,.98,.84,.62,.44,.30,.22,.18],"Bottom",["53614F","818B73","D3CDB1","677762","AAB098","B8B99E","455644","B8A976","23352D","E9DFC2"]),
"MoonCarp":(4.2,.15,.19,-.50,.27,[.20,.53,.78,.94,1,1,.94,.80,.61,.40,.24,.17,.14],[.17,.48,.74,.92,1,1,.94,.81,.63,.43,.27,.19,.16],"Oval",["687C89","A9B7B9","E5E2D2","84999D","C4B997","DDD0AC","647B83","C5AC73","252B35","F6EAD2"]),
"MorayEel":(5.6,.065,.082,-.50,.40,[.30,.79,.99,1,.91,.80,.73,.65,.52,.38,.24,.15,.06],[.35,.83,1,.98,.91,.82,.72,.63,.50,.37,.23,.14,.06],"Slender",["303F2E","526746","AAA678","40583A","9A7637","C39545","2D392A","AD8A4C","19251F","E4D8A8"]),
"Stingray":(4.8,.14,.065,-.47,.13,[.10,.39,.64,.83,1,1,.97,.89,.72,.49,.30,.20,.13],[.12,.39,.65,.88,1,.98,.86,.70,.51,.36,.23,.15,.11],"Flat",["82704F","B39B72","E2D5B5","9E855D","BFA77A","528B9B","796448","C6AD80","283232","EFE2C1"]),
"Halibut":(4.8,.21,.055,-.48,.30,[.16,.47,.73,.91,1,.98,.91,.81,.65,.46,.29,.19,.13],[.20,.48,.72,.90,1,.99,.91,.78,.60,.43,.27,.18,.13],"Flat",["4E5940","77805A","DED4B4","65724D","8D9468","A4A77B","49553D","B4A477","222C25","E8DCB8"]),
"ArcticChar":(4.3,.105,.145,-.50,.29,[.13,.46,.72,.90,1,1,.93,.82,.63,.43,.27,.18,.14],[.15,.47,.73,.91,1,.98,.93,.80,.63,.43,.27,.19,.14],"Slender",["343E46","63747A","D69B6B","B76C3F","DAA65F","E4CB95","3C4C51","E9CDA2","202A30","F3E1BD"])
}
ROLES=["back","flank","belly","fin","accent","mark","gill","iris","pupil","light"]
IDS=list(PROFILES)
def rgb(h):
    return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def atlas():
    w,h=512,256
    rows=[]
    for y in range(h):
        row=bytearray([28,34,39,255]*w)
        rr=(h-1-y)//16
        if rr<len(IDS):
            for col,hx in enumerate(PROFILES[IDS[rr]][-1]):
                c=bytes.fromhex(hx)+bytes([255])
                row[col*16*4:(col+1)*16*4]=c*16
        rows.append(b"\x00"+row)
    def chunk(tag,data):
        return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
    png=b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",w,h,8,6,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(rows),9))+chunk(b"IEND",b"")
    (OUT/"Textures/Rare_Fish_Palette.png").write_bytes(png)
def interp(t,vals):
    t=max(0,min(1,t))
    for i in range(len(T)-1):
        if t<=T[i+1]:
            a=(t-T[i])/(T[i+1]-T[i])
            return vals[i]*(1-a)+vals[i+1]*a
    return vals[-1]
class Sculpt:
    def __init__(self):
        self.v=[];self.f=[];self.roles=[];self.lock={}
    def vert(self,p,lock=None):
        i=len(self.v);self.v.append(tuple(p))
        if lock:self.lock[i]=lock
        return i
    def face(self,vs,role):
        self.f.append(tuple(vs));self.roles.append(ROLES.index(role))
    def solid(self,points,offset,role,lock=None):
        # Closed polygon with a small, actual thickness.
        a=[self.vert(Vector(p)-Vector(offset)*.5,lock) for p in points]
        b=[self.vert(Vector(p)+Vector(offset)*.5,lock) for p in points]
        self.face(a[::-1],role);self.face(b,role)
        for i in range(len(a)):
            j=(i+1)%len(a);self.face([a[i],a[j],b[j],b[i]],role)
    def ellipsoid(self,center,axes,role,lock=None,n=8):
        c=Vector(center);u,v,w=map(Vector,axes)
        bot=self.vert(c-w,lock);rings=[]
        for a in (-pi/4,0,pi/4):
            rings.append([self.vert(c+cos(a)*(cos(2*pi*i/n)*u+sin(2*pi*i/n)*v)+sin(a)*w,lock) for i in range(n)])
        top=self.vert(c+w,lock)
        for i in range(n):
            j=(i+1)%n;self.face([bot,rings[0][j],rings[0][i]],role)
            for a,b in zip(rings,rings[1:]):self.face([a[i],a[j],b[j],b[i]],role)
            self.face([rings[-1][i],rings[-1][j],top],role)
    def eye(self,c,normal,u,v,r):
        c=Vector(c);n=Vector(normal).normalized();u=Vector(u).normalized();v=Vector(v).normalized()
        rings=[]
        for rad,depth in [(1.16,-.008),(1,.015),(.70,.031),(.43,.040)]:
            rings.append([self.vert(c+u*(r*rad*cos(2*pi*i/8))+v*(r*rad*sin(2*pi*i/8))+n*depth,"Spine_Head") for i in range(8)])
        for k,role in enumerate(["gill","iris","pupil"]):
            for i in range(8):
                j=(i+1)%8;self.face([rings[k][i],rings[k][j],rings[k+1][j],rings[k+1][i]],role)
        tip=self.vert(c+n*.048,"Spine_Head")
        for i in range(8):
            self.face([rings[-1][i],rings[-1][(i+1)%8],tip],"pupil" if i!=1 else "light")
        self.face(rings[0][::-1],"gill")

N=12
class Body:
    def __init__(self,sp):
        self.sp=sp
        self.L,self.W,self.H,self.start,self.end,self.wp,self.hp,_,_=PROFILES[sp]
    def raw_section(self,t):
        w=self.L*self.W*interp(t,self.wp)
        h=self.L*self.H*interp(t,self.hp)
        z=0.0
        if self.sp=="MahiMahi": z=self.L*.022*(1-t)**2
        if self.sp=="Sturgeon": z=-self.L*.018*(1-t)
        if self.sp in ("Halibut","Stingray"): z=self.L*.006*sin(pi*t)
        return w,h,z
    def section(self,t):
        t=max(0,min(1,t))
        f=t*15; i=min(14,int(f)); a=f-i
        x=self.raw_section(i/15); y=self.raw_section((i+1)/15)
        return tuple(v*(1-a)+w*a for v,w in zip(x,y))
    def shift(self,t):
        return self.L*.018*sin(pi*t)*(1-.3*t) if self.sp=="Halibut" else 0
    def y(self,t):
        return self.L*(self.start+(self.end-self.start)*t)
    def ring(self,t):
        w,h,z=self.section(t)
        return [(self.shift(t)+w*cos(2*pi*i/N),self.y(t),z+h*sin(2*pi*i/N)) for i in range(N)]
    def surface(self,t,q,side=1,top=False):
        w,h,z=self.section(t)
        ring=[(w*cos(2*pi*i/N),h*sin(2*pi*i/N)) for i in range(N)]
        fixed=q*(w if top else h)
        hits=[]
        for (x1,z1),(x2,z2) in zip(ring,ring[1:]+ring[:1]):
            a,b=(x1,x2) if top else (z1,z2)
            if min(a,b)-1e-8<=fixed<=max(a,b)+1e-8 and abs(b-a)>1e-8:
                u=(fixed-a)/(b-a)
                hits.append((z1+(z2-z1)*u) if top else (x1+(x2-x1)*u))
        if top:return Vector((self.shift(t)+fixed,self.y(t),z+max(hits or [0])))
        return Vector((self.shift(t)+side*max(hits or [0]),self.y(t),z+fixed))
    def build(self,m):
        rings=[[m.vert(p) for p in self.ring(i/15)] for i in range(16)]
        m.face(rings[0][::-1],"flank");m.face(rings[-1],"fin")
        for k,(a,b) in enumerate(zip(rings,rings[1:])):
            for i in range(N):
                j=(i+1)%N
                zz=sin(2*pi*(i+.5)/N)
                role="back" if zz>.48 else "belly" if zz<-.48 else "flank"
                if self.sp in ("MahiMahi","ArcticChar") and -.51<zz<-.1:
                    role="accent"
                if self.sp=="Sturgeon" and zz>.85:role="accent"
                m.face([a[i],a[j],b[j],b[i]],role)
    def mark(self,m,t,q,dt,dq,side=1,top=False,role="mark",kind="diamond"):
        shape=[(-1,0),(-.35,.85),(.65,.65),(1,0),(.25,-.8),(-.65,-.6)] if kind=="patch" else [(-1,0),(0,1),(1,0),(0,-1)]
        pts=[]
        normal=Vector((0,0,1)) if top else Vector((side,0,0))
        for a,b in shape:
            p=self.surface(max(.002,min(.998,t+a*dt)),max(-.98,min(.98,q+b*dq)),side,top)
            pts.append(p)
        # A center fan follows the curved surface, keeping small markings visible.
        outside=[m.vert(p+normal*self.L*.002) for p in pts]
        inside=[m.vert(p-normal*self.L*.004) for p in pts]
        center=m.vert(self.surface(t,q,side,top)+normal*self.L*.003)
        for i in range(len(pts)):
            j=(i+1)%len(pts)
            m.face([outside[i],outside[j],center],role)
            m.face([outside[i],inside[i],inside[j],outside[j]],role)
        m.face(inside[::-1],role)
def fin(m,points,thick,role="fin",axis=(1,0,0)):
    m.solid(points,Vector(axis)*thick,role)
def vertical(m, yz,L,thick,role="fin",x=0):
    fin(m,[(x,y*L,z*L) for y,z in yz],thick*L,role)
def rooted_fin(m,b,outline,thick,role="fin",sign=1):
    # Follow the body inside its surface so the fin has a continuous root.
    lo=max(b.start+.004,min(p[0] for p in outline))
    hi=min(b.end-.004,max(p[0] for p in outline))
    root=[]
    for i in range(5):
        y=hi+(lo-hi)*i/4
        t=(y-b.start)/(b.end-b.start)
        w,h,z=b.section(t)
        root.append((y,(z+sign*h*.63)/b.L))
    vertical(m,outline+root,b.L,thick,role)
def paired_pectoral(m,b,root=.23,sweep=.17,spread=.14):
    L=b.L;t=root;y=b.y(t);w,h,z=b.section(t)
    for side in (-1,1):
        pts=[(side*w*.84,y-.035*L,z),
             (side*(w+spread*L*.70),y+sweep*L*.20,z-.032*L),
             (side*(w+spread*L),y+sweep*L,z-.062*L),
             (side*(w+spread*L*.45),y+sweep*L*.80,z-.045*L),
             (side*w*.88,y+.05*L,z-.023*L)]
        fin(m,pts,.018*L,"fin",(0,0,1))
def tail(m,b,style):
    L=b.L;root=b.end
    if style=="fan":
        yz=[(root-.025,.024),(.42,.13),(.49,.115),(.51,.06),(.51,-.06),(.49,-.115),(.42,-.13),(root-.025,-.024)]
    elif style=="sickle":
        yz=[(root-.025,.018),(.37,.046),(.44,.145),(.50,.19),(.465,.08),(.435,0),(.465,-.08),(.50,-.19),(.44,-.145),(.37,-.046),(root-.025,-.018)]
    elif style=="unequal":
        yz=[(root-.025,.025),(.38,.065),(.50,.145),(.48,.07),(.435,.012),(.48,-.045),(.46,-.095),(.37,-.04),(root-.025,-.025)]
    elif style=="round":
        yz=[(root-.025,.02),(.40,.09),(.49,.095),(.51,.045),(.51,-.045),(.49,-.095),(.40,-.09),(root-.025,-.02)]
    else:
        yz=[(root-.025,.018),(.39,.043),(.50,.135),(.475,.064),(.435,0),(.475,-.064),(.50,-.135),(.39,-.043),(root-.025,-.018)]
    vertical(m,yz,L,.022,"fin")
def tube_y(m,sections,L,role,n=8):
    rings=[]
    for y,wx,h,z in sections:
        rings.append([m.vert((L*wx*cos(2*pi*i/n),L*y,L*(z+h*sin(2*pi*i/n)))) for i in range(n)])
    m.face(rings[0][::-1],role);m.face(rings[-1],role)
    for a,b in zip(rings,rings[1:]):
        for i in range(n):
            j=(i+1)%n;m.face([a[i],a[j],b[j],b[i]],role)
def build_torso(m,b):b.build(m)
def build_head_and_mouth(m,b):
    L=b.L
    if b.sp=="Swordfish":
        tube_y(m,[(-.53,.0015,.002,0),(-.46,.017,.009,0),(-.34,.032,.018,0),(-.22,.048,.042,0)],L,"accent",6)
    elif b.sp=="MorayEel":
        # Lower jaw separated by a dark slit under the upper snout.
        m.ellipsoid((0,-.489*L,-.052*L),[(.052*L,0,0),(0,.053*L,0),(0,0,.025*L)],"flank","Spine_Head",8)
        for side in (-1,1):
            m.solid([(side*.047*L,-.515*L,-.013*L),(side*.061*L,-.462*L,-.025*L),
                     (side*.046*L,-.490*L,-.042*L)],(side*.009*L,0,0),"pupil","Spine_Head")
    else:
        for side in (-1,1):
            t=.012
            p=b.surface(t,-.20,side)
            m.solid([p+Vector((side*.004,-.008*L,0)),p+Vector((side*.005,.033*L,.008*L)),
                     p+Vector((side*.005,.027*L,-.005*L))],(side*.006*L,0,0),"gill","Spine_Head")
def build_operculum(m,b):
    if b.sp in ("Halibut","Stingray"):return
    for side in (-1,1):
        pts=[]
        for t,q in [(.18,.67),(.207,.34),(.214,-.06),(.201,-.42),(.176,-.64),
                    (.184,-.39),(.196,-.04),(.19,.31)]:
            p=b.surface(t,q,side);p.x+=side*.001;pts.append(p)
        m.solid(pts,(side*.007*b.L,0,0),"gill","Spine_Head")
def build_eyes(m,b):
    L=b.L
    if b.sp in ("Halibut","Stingray"):
        ts=(.09,.16) if b.sp=="Halibut" else (.15,.15)
        for k,t in enumerate(ts):
            q=(.33 if k==0 else .48) if b.sp=="Halibut" else (-.36 if k==0 else .36)
            c=b.surface(t,q,top=True)
            m.eye(c,(0,0,1),(1,0,0),(0,1,0),L*(.024 if b.sp=="Halibut" else .018))
    else:
        for side in (-1,1):
            c=b.surface(.075 if b.sp=="MorayEel" else .09,.27,side)
            m.eye(c,(side,0,0),(0,1,0),(0,0,1),L*(.022 if b.sp in ("Tuna","Swordfish","Sturgeon") else .026))
def build_fins(m,b):
    L=b.L;sp=b.sp
    if sp=="Stingray":
        # Closed, tapered wing sections with a curved leading and trailing edge.
        sec=[(.06,-.34,.10,.042),(.16,-.34,.12,.039),(.27,-.26,.065,.029),
             (.37,-.15,-.005,.016),(.43,-.065,-.045,.005)]
        for side in (-1,1):
            rings=[]
            for x,front,back,h in sec:
                cy=(front+back)/2;ry=(back-front)/2
                rings.append([m.vert((side*x*L,(cy+ry*cos(2*pi*i/8))*L,h*sin(2*pi*i/8)*L)) for i in range(8)])
            m.face(rings[0][::-1],"back");m.face(rings[-1],"fin")
            for a,c in zip(rings,rings[1:]):
                for i in range(8):
                    j=(i+1)%8;m.face([a[i],a[j],c[j],c[i]],"back" if i<4 else "belly")
        tube_y(m,[(.10,.021,.021,0),(.22,.015,.015,0),(.39,.009,.009,-.005),(.53,.002,.003,-.015)],L,"fin",6)
        return
    if sp=="Halibut":
        # Solid perimeter fins, low and long, rooted along each body edge.
        for side in (-1,1):
            points=[]
            for t in (.14,.28,.46,.64,.81,.94):
                w,h,z=b.section(t);points.append((b.shift(t)+side*w*.91,b.y(t),z))
            for t,fac in reversed(list(zip((.14,.28,.46,.64,.81,.94),(1.08,1.24,1.25,1.22,1.19,1.05)))):
                w,h,z=b.section(t);points.append((b.shift(t)+side*w*fac,b.y(t),z-.008*L))
            fin(m,points,.015*L,"fin",(0,0,1))
        fin(m,[(0,.265*L,0),(.075*L,.40*L,0),(.07*L,.49*L,0),
               (0,.51*L,0),(-.07*L,.49*L,0),(-.075*L,.40*L,0)],.014*L,"fin",(0,0,1))
        return
    if sp=="MahiMahi":
        rooted_fin(m,b,[(-.43,.12),(-.39,.27),(-.28,.29),(-.12,.255),(.05,.20),(.20,.12),(.28,.04)],.027)
        rooted_fin(m,b,[(-.04,-.105),(.08,-.17),(.21,-.13),(.28,-.04)],.021,sign=-1)
        tail(m,b,"sickle")
    elif sp=="Tuna":
        rooted_fin(m,b,[(-.27,.10),(-.18,.235),(-.09,.24),(.02,.11)],.025)
        rooted_fin(m,b,[(.01,.10),(.10,.19),(.19,.10),(.23,.05)],.021,"accent")
        rooted_fin(m,b,[(.01,-.10),(.10,-.18),(.20,-.075)],.021,"accent",sign=-1)
        for side in (-1,1):
            for k in range(3):
                y=.19+k*.039
                z=side*(.055-k*.012)
                vertical(m,[(y,z),(y+.022,z+side*.046),(y+.034,z*.75)],L,.013,"accent")
        tail(m,b,"sickle")
    elif sp=="Swordfish":
        rooted_fin(m,b,[(-.21,.08),(-.13,.245),(-.06,.22),(.02,.105),(.14,.045)],.026)
        rooted_fin(m,b,[(.03,-.08),(.12,-.16),(.22,-.045)],.021,sign=-1)
        tail(m,b,"sickle")
    elif sp=="Sturgeon":
        rooted_fin(m,b,[(.04,.075),(.13,.17),(.22,.12),(.29,.04)],.026)
        rooted_fin(m,b,[(.08,-.075),(.17,-.14),(.27,-.04)],.022,sign=-1)
        tail(m,b,"unequal")
    elif sp=="MoonCarp":
        rooted_fin(m,b,[(-.28,.13),(-.15,.225),(.02,.23),(.16,.14),(.22,.08)],.025)
        rooted_fin(m,b,[(.02,-.14),(.12,-.215),(.23,-.09)],.021,sign=-1)
        tail(m,b,"fan")
    elif sp=="MorayEel":
        yz=[]
        for t in (.17,.30,.45,.60,.75,.88,.98):
            w,h,z=b.section(t);yz.append((b.y(t)/L,(z+h)/L+.035*sin(pi*t)))
        for t in (.98,.88,.75,.60,.45,.30,.17):
            w,h,z=b.section(t);yz.append((b.y(t)/L,(z+h*.55)/L))
        vertical(m,yz,L,.018)
        yz=[]
        for t in (.48,.62,.77,.9,1):
            w,h,z=b.section(t);yz.append((b.y(t)/L,(z-h)/L-.025*sin(pi*t)))
        for t in (1,.9,.77,.62,.48):
            w,h,z=b.section(t);yz.append((b.y(t)/L,(z-h*.55)/L))
        vertical(m,yz,L,.015)
    elif sp=="ArcticChar":
        rooted_fin(m,b,[(-.22,.11),(-.13,.20),(-.04,.22),(.06,.12)],.024)
        rooted_fin(m,b,[(.10,.075),(.16,.13),(.20,.075)],.018,"fin")
        rooted_fin(m,b,[(.03,-.10),(.15,-.17),(.22,-.06)],.021,"fin",sign=-1)
        vertical(m,[(-.22,.11),(-.13,.20),(-.115,.195),(-.205,.105)],L,.026,"light")
        tail(m,b,"round")
    if sp!="MorayEel":
        paired_pectoral(m,b,.23,.14,.085 if sp in ("Tuna","Swordfish") else .10)
    if sp=="MoonCarp":
        for side in (-1,1):
            m.ellipsoid((side*.035*L,-.495*L,-.015*L),
                [(.008*L,0,0),(0,.045*L,0),(0,0,.008*L)],"accent","Spine_Head",6)
def build_species_landmarks(m,b):
    sp=b.sp
    if sp=="MahiMahi":
        for side in (-1,1):
            for t,q in zip((.25,.37,.50,.62,.74),(.42,.23,.46,.18,.34)):
                b.mark(m,t,q,.020,.14,side,role="mark")
    elif sp in ("Tuna","Swordfish"):
        pass
    elif sp=="Sturgeon":
        for t in (.23,.35,.47,.59,.71,.82):
            # Low roof-shaped scutes, sunk into the dorsal ridge.
            base=[]
            for dt,q in [(-.034,0),(0,.28),(.034,0),(0,-.28)]:
                p=b.surface(t+dt,q,top=True);p.z-=.003
                base.append(m.vert(p))
            tip=m.vert(b.surface(t,0,top=True)+Vector((0,0,.018*b.L)))
            m.face(base[::-1],"accent")
            for i in range(4):m.face([base[i],base[(i+1)%4],tip],"accent")
        for t in (.28,.43,.58,.73):
            for side in (-1,1):b.mark(m,t,.04,.029,.18,side,role="accent")
    elif sp=="MoonCarp":
        for side in (-1,1):
            # A crescent made from one closed, concave inlay.
            pts=[]
            for dt,q in [(-.05,.55),(.045,.42),(.075,.15),(.045,-.10),(-.05,-.23),
                         (.005,.02),(.020,.17),(.005,.33)]:
                p=b.surface(.48+dt,q,side);p.x+=side*.002;pts.append(p)
            m.solid(pts,(side*.007*b.L,0,0),"accent")
    elif sp=="MorayEel":
        for side in (-1,1):
            for t,q in zip((.24,.39,.54,.69,.83),(.30,-.25,.35,-.20,.16)):
                b.mark(m,t,q,.041,.32,side,role="mark")
    elif sp=="Stingray":
        # Sparse blue marks on the central disc.
        for t,q in ((.35,-.62),(.48,.62),(.60,-.58),(.68,.46)):
            b.mark(m,t,q,.025,.12,top=True,role="mark")
    elif sp=="Halibut":
        for t,q in ((.27,.25),(.34,-.48),(.42,.54),(.48,-.22),(.55,.29),(.62,-.55),(.69,.48),(.76,-.15)):
            b.mark(m,t,q,.026,.13,top=True,role="mark",kind="patch")
    elif sp=="ArcticChar":
        for side in (-1,1):
            for t,q in zip((.26,.38,.50,.62,.74),(.25,.48,.12,.43,.18)):
                b.mark(m,t,q,.017,.12,side,role="light")

def create_mesh(m,sp,collection):
    mesh=bpy.data.meshes.new("Fish_"+sp+"_Mesh")
    bm=bmesh.new()
    lock=bm.verts.layers.int.new("headlock")
    verts=[]
    for i,p in enumerate(m.v):
        v=bm.verts.new(p);v[lock]=int(i in m.lock);verts.append(v)
    bm.verts.ensure_lookup_table()
    for f,role in zip(m.f,m.roles):
        face=bm.faces.new([verts[i] for i in f]);face.material_index=role
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.normal_update()
    bm.to_mesh(mesh);bm.free();mesh.update()
    obj=bpy.data.objects.new("Fish_"+sp,mesh);collection.objects.link(obj)
    ci=mesh.attributes.get("headlock")
    locks={i:"Spine_Head" for i in range(len(mesh.vertices)) if ci and ci.data[i].value}
    if ci:mesh.attributes.remove(ci)
    return obj,locks

def make_material(sp):
    img=bpy.data.images.load(str(OUT/"Textures/Rare_Fish_Palette.png"),check_existing=True)
    img.pack()
    mat=bpy.data.materials.new("Rare_Palette");mat.use_nodes=True
    mat.diffuse_color=(.5,.5,.5,1)
    nodes=mat.node_tree.nodes
    tex=nodes.new("ShaderNodeTexImage");tex.image=img;tex.interpolation="Closest"
    bs=nodes.get("Principled BSDF")
    bs.inputs["Roughness"].default_value=.85
    bs.inputs["Specular IOR Level"].default_value=.15
    mat.node_tree.links.new(tex.outputs["Color"],bs.inputs["Base Color"])
    return mat

def paint(obj,sp,mat):
    mesh=obj.data
    roles=[p.material_index for p in mesh.polygons]
    mesh.materials.clear();mesh.materials.append(mat)
    uv=mesh.uv_layers.new(name="PaletteUV")
    col=mesh.color_attributes.new(name="Col",type="BYTE_COLOR",domain="CORNER")
    row=IDS.index(sp)
    for poly,ri in zip(mesh.polygons,roles):
        poly.material_index=0;poly.use_smooth=False
        c=(*rgb(PROFILES[sp][-1][ri]),1)
        for li in poly.loop_indices:
            uv.data[li].uv=((ri*16+8)/512,(row*16+8)/256)
            col.data[li].color_srgb=c
    mesh.color_attributes.active_color=col
    mesh.color_attributes.render_color_index=0
    mesh.update()

def export_fbx(arm,obj,sp):
    ref.reset_pose_to_identity(arm)
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True);obj.select_set(True);bpy.context.view_layer.objects.active=arm
    bpy.ops.export_scene.fbx(filepath=str(OUT/"FBX"/("Fish_"+sp+".fbx")),
        use_selection=True,global_scale=1.0,apply_unit_scale=True,apply_scale_options="FBX_SCALE_ALL",
        axis_forward="-Z",axis_up="Y",object_types={"ARMATURE","MESH"},
        use_mesh_modifiers=False,mesh_smooth_type="FACE",colors_type="SRGB",
        add_leaf_bones=False,use_armature_deform_only=True,primary_bone_axis="Y",secondary_bone_axis="X",
        bake_anim=True,bake_anim_use_all_bones=True,bake_anim_use_nla_strips=True,
        bake_anim_use_all_actions=False,bake_anim_force_startend_keying=True,
        bake_anim_step=1.0,bake_anim_simplify_factor=0.0,path_mode="COPY",embed_textures=True)

def roundtrip(sp):
    prev=bpy.context.window.scene
    scene=bpy.data.scenes.new("Roundtrip")
    bpy.context.window.scene=scene
    oldact=set(bpy.data.actions)
    bpy.ops.import_scene.fbx(filepath=str(OUT/"FBX"/("Fish_"+sp+".fbx")))
    objs=list(scene.objects)
    arm=next(o for o in objs if o.type=="ARMATURE")
    mesh=next(o for o in objs if o.type=="MESH")
    bones=[b.name for b in arm.data.bones]
    assert bones==list(ref.BONE_NAMES),(sp,bones)
    hy=(arm.matrix_world@arm.data.bones["Spine_Head"].head_local).y
    ty=(arm.matrix_world@arm.data.bones["Tail_Fin"].tail_local).y
    assert hy<ty,(sp,hy,ty)
    assert mesh.data.uv_layers and mesh.data.color_attributes,(sp,"missing UV/color")
    colors=mesh.data.color_attributes
    ca=colors.active_color or colors[0]
    samples=[tuple(round(x,3) for x in d.color_srgb[:3]) for d in ca.data]
    assert len(set(samples))>=5,(sp,"lost color",len(set(samples)))
    maxinf=max(len(v.groups) for v in mesh.data.vertices)
    sums=[sum(g.weight for g in v.groups) for v in mesh.data.vertices]
    assert maxinf<=4 and max(abs(x-1) for x in sums)<.001,(sp,"weights")
    actions=list(set(bpy.data.actions)-oldact)
    result={}
    for name in ("Swim_Loop","Flop_Loop"):
        candidates=[a for a in actions if name in a.name]
        assert candidates,(sp,name,[a.name for a in actions])
        act=candidates[0]
        arm.animation_data_create()
        arm.animation_data.action=act
        if len(act.slots):arm.animation_data.action_slot=act.slots[0]
        for tr in arm.animation_data.nla_tracks:tr.mute=True
        start,end=map(int,act.frame_range)
        positions=[]
        for frame in (start,round(start+(end-start)*.25),round(start+(end-start)*.50),round(start+(end-start)*.75)):
            scene.frame_set(frame);bpy.context.view_layer.update()
            dg=bpy.context.evaluated_depsgraph_get()
            ev=mesh.evaluated_get(dg);tmp=ev.to_mesh()
            positions.append([ev.matrix_world@v.co for v in tmp.vertices])
            ev.to_mesh_clear()
        motion=max((a-b).length for a,b in zip(positions[0],positions[1]))
        assert motion>.001,(sp,name,"no deformation",motion)
        result[name]={"frames":[start,end],"sample_displacement":round(motion,5)}
    out={"bones":bones,"head_y":round(hy,4),"tail_y":round(ty,4),
         "uv":True,"vertex_color_roles":len(set(samples)),"max_influences":maxinf,
         "max_weight_error":max(abs(x-1) for x in sums),"actions":result}
    bpy.context.window.scene=prev
    for o in objs:bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.scenes.remove(scene)
    for a in actions:
        if a.users==0:bpy.data.actions.remove(a)
    return out

def review(obj,sp):
    # Four linked display instances of the authored mesh, with no extra asset geometry.
    old=bpy.context.window.scene
    sc=bpy.data.scenes.new("Review")
    bpy.context.window.scene=sc
    base=Matrix(((0,1,0),(0,0,1),(1,0,0)))
    top=Matrix(((0,1,0),(-1,0,0),(0,0,1)))
    bottom=Matrix(((0,1,0),(1,0,0),(0,0,-1)))
    quarter=Matrix.Rotation(math.radians(28),3,"Y")@Matrix.Rotation(math.radians(-12),3,"X")@base
    instances=[]
    for pos,rot in [((-3.7,2.45,0),base),((3.7,2.45,0),quarter),
                    ((-3.7,-2.45,0),top),((3.7,-2.45,0),bottom)]:
        o=bpy.data.objects.new("Review view",obj.data);sc.collection.objects.link(o)
        o.location=pos;o.rotation_euler=rot.to_euler();instances.append(o)
    camdata=bpy.data.cameras.new("Review camera");cam=bpy.data.objects.new("Review camera",camdata)
    sc.collection.objects.link(cam);cam.location=(0,0,20);cam.rotation_euler=(0,0,0)
    camdata.type="ORTHO";camdata.ortho_scale=14.8;sc.camera=cam
    sc.render.engine="BLENDER_WORKBENCH"
    sc.render.resolution_x=1536;sc.render.resolution_y=1024;sc.render.resolution_percentage=100
    sc.display.shading.light="STUDIO";sc.display.shading.studio_light="paint.sl"
    sc.display.shading.color_type="VERTEX";sc.display.shading.show_shadows=False
    sc.display.shading.show_cavity=True;sc.display.shading.cavity_type="WORLD"
    sc.display.shading.cavity_ridge_factor=.15;sc.display.shading.cavity_valley_factor=.15
    sc.display.shading.background_type="WORLD"
    world=bpy.data.worlds.new("Review world");world.color=(.15,.19,.23);sc.world=world
    sc.view_settings.view_transform="Standard"
    sc.render.image_settings.file_format="PNG"
    sc.render.filepath=str(OUT/"Review"/("Fish_"+sp+"_Views.png"))
    bpy.ops.render.render(write_still=True)
    bpy.context.window.scene=old
    for o in instances+[cam]:bpy.data.objects.remove(o,do_unlink=True)
    bpy.data.scenes.remove(sc);bpy.data.cameras.remove(camdata)
    if world.users==0:bpy.data.worlds.remove(world)

def make(sp):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    sc=bpy.context.scene;sc.render.fps=30
    col=bpy.data.collections.new("Fish_"+sp);sc.collection.children.link(col)
    b=Body(sp);m=Sculpt()
    build_torso(m,b);build_head_and_mouth(m,b);build_operculum(m,b)
    build_eyes(m,b);build_fins(m,b);build_species_landmarks(m,b)
    obj,locks=create_mesh(m,sp,col)
    paint(obj,sp,make_material(sp))
    arm=ref.build_fish_armature("FishRig_"+sp,b.L,col)
    ref.bind_spine_weights(obj,arm,b.L,locks)
    ref.create_rotation_only_actions(arm,"Bottom" if b.sp in ("Halibut","Stingray","Sturgeon") else PROFILES[sp][-2])
    ref.reset_pose_to_identity(arm)
    qa=ref.verify_mesh_hygiene(obj,900)
    bpy.ops.object.select_all(action="DESELECT");obj.select_set(True);bpy.context.view_layer.objects.active=obj
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Masters"/("Fish_"+sp+".blend")))
    export_fbx(arm,obj,sp)
    qa["roundtrip"]=roundtrip(sp)
    review(obj,sp)
    print("RARE_OK "+sp+" "+json.dumps(qa),flush=True)
    return qa

atlas()
requested=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
if not requested:raise RuntimeError("Specify species IDs or ALL")
if requested==["CHECK"]:
    for sp in IDS:
        b=Body(sp);m=Sculpt()
        build_torso(m,b);build_head_and_mouth(m,b);build_operculum(m,b)
        build_eyes(m,b);build_fins(m,b);build_species_landmarks(m,b)
        print("TRI_CHECK",sp,sum(len(f)-2 for f in m.f),flush=True)
    sys.exit(0)
if requested==["ALL"]:requested=IDS
results={}
for sp in requested:results[sp]=make(sp)
report=OUT/"Validation.json"
previous=json.loads(report.read_text()) if report.exists() else {}
previous.update(results)
report.write_text(json.dumps(previous,indent=2),encoding="utf8")
print("RARE_COMPLETE "+",".join(requested),flush=True)
