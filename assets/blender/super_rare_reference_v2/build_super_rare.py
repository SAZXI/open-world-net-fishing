from pathlib import Path
import sys,re,math
from math import sin,cos,pi,sqrt,exp
from mathutils import Vector
from mathutils.bvhtree import BVHTree
argv=sys.argv[sys.argv.index('--')+1:]
root=Path(argv[0]);species=argv[1];out=root/species;out.mkdir(exist_ok=True)
sys.path.insert(0,str(root))
from species_data import DATA,EYES
template=(root/'blender_export_template.py').read_text(encoding='utf-8')
exec(template.split('PAL=dict',1)[0].replace('out=Path(sys.argv[sys.argv.index("--")+1])',''))
anchors,palette=DATA[species]
from reference_v2 import configure, sculpt
anchors,palette=configure(species,anchors,palette)
name=re.sub(r'(?<=[a-z])(?=[A-Z])',' ',species)
PAL=dict(zip('back top jade gold cream tail tailshade fin spot gill socket eye spark mouth'.split(),palette.split()))
if species=='WhaleShark': PAL['mist']='7C9BA1'
if species=='MolaMola': PAL['mist']='94A3A0'
def srgb(k):return tuple(int(PAL[k][i:i+2],16)/255 for i in (0,2,4))+(1,)
helper=(root/'rare_geometry_helpers.py').read_text(encoding='utf-8')
part=helper[helper.index('V=[]; F=[]; C=[]'):helper.index('def build_torso')]
part=part.replace("b=tangent.cross(Vector((0,0,1))).normalized()","b=tangent.cross(Vector((1,0,0)) if abs(tangent.z)>.85 else Vector((0,0,1))).normalized()")
exec(part)
count={'WhaleShark':28,'MolaMola':24,'Sawfish':20,'Coelacanth':22}.get(species,22)
def angle(j):
    return min(j%count,(-j)%count)
def band(i,j):
    deg=min((j+.5)*360/count,360-(j+.5)*360/count)
    col='back' if deg<32 else 'top' if deg<62 else 'jade' if deg<93 else 'gold' if deg<108 else 'cream'
    if species=='GreatWhite':
        threshold=98
        col=('back' if deg<42 else 'top') if deg<threshold else 'cream'
    if species=='MakoShark':
        col='back' if deg<54 else 'top' if deg<84 else 'jade' if deg<101 else 'cream'
    if species=='BluefinTuna':
        col='back' if deg<46 else 'top' if deg<66 else 'jade' if deg<86 else 'gold' if deg<119 else 'cream'
    return col
def weld_spot(v,fs,cs,face,col,i,j,tone='spot'):
    # Four-sided pigment inset on the exact body surface; no raised discs.
    corners=[Vector(v[k]) for k in face]
    def mix(a,b):
        q=(corners[0]*(1-a)+corners[1]*a)*(1-b)+(corners[3]*(1-a)+corners[2]*a)*b
        return tuple(q)
    k=len(v)
    uv=.83+(.05*((i*7+j*5)%6))
    u=.50+.081*sin(i*2+j);w=.50+.063*sin(j*2-i)
    along=(.145 if species=='WhaleShark' else .19)*uv
    across=(.239 if species=='WhaleShark' else .23)*uv
    octagon=[(-.52,-1),(.52,-1),(1,-.52),(1,.52),(.52,1),(-.52,1),(-1,.52),(-1,-.52)]
    v.extend(mix(u+along*x,w+across*y) for x,y in octagon)
    for a in range(4):
        z=(a+1)%4
        fs.append((face[a],face[z],k+2*a+1,k+2*a));cs.append(col)
        fs.append((face[z],k+2*z,k+2*a+1));cs.append(col)
    fs.append(tuple(range(k,k+8)));cs.append(tone)
def faint_bar(v,fs,cs,face,col,i,j):
    corners=[Vector(v[k]) for k in face]
    def mix(a,b):
        return tuple((corners[0]*(1-a)+corners[1]*a)*(1-b)+(corners[3]*(1-a)+corners[2]*a)*b)
    k=len(v);u=.53+.13*sin(j*.67+i*.31)
    v.extend([mix(u-.085,.10),mix(u+.085,.10),mix(u+.085,.90),mix(u-.085,.90)])
    for a in range(4):
        z=(a+1)%4;fs.append((face[a],face[z],k+z,k+a));cs.append(col)
    fs.append((k,k+1,k+2,k+3));cs.append('mist')
def make_skin():
    rr=[]; stripe_data={}
    for i,a in enumerate(anchors):
        rr.append(a)
        if species=='TigerShark' and 2<=i<=12:
            b=anchors[i+1]
            wide=.30+.055*sin(i*1.76)
            for t in (.35-wide/2,.35+wide/2):
                ix=len(rr);rr.append(tuple(x+(y-x)*t for x,y in zip(a,b)))
                stripe_data[ix]=i
    n=count; v=[];f=[];c=[]
    for k,(y,w,up,down) in enumerate(rr):
        for j in range(n):
            a=2*pi*j/n; side=sin(a); z=cos(a)
            if species=='GreatWhite':z+=.057*sin(y*2.1+.7)*exp(-((z+.12)/.44)**2)
            # Broad flattened snouts still have real cheek volume.
            if species in ('WhaleShark','Sawfish'):
                side=math.copysign(abs(side)**(.77 if species=='WhaleShark' else .83),side)
                z=math.copysign(abs(z)**(.85 if species=='WhaleShark' else .90),z)
            mid=(up+down)*.5
            stagger=(.042*sin(a*3+stripe_data[k]*1.31)+.033*cos(a)*sin(stripe_data[k]*1.3)) if k in stripe_data else 0
            v.append((w*side,y+stagger,mid+(up-down)*.5*z))
    for i in range(len(rr)-1):
        for j in range(n):
            k=(j+1)%n;face=(i*n+j,(i+1)*n+j,(i+1)*n+k,i*n+k); col=band(i,j)
            cell=min(j,n-1-j)
            if i in stripe_data and i+1 in stripe_data and stripe_data[i]==stripe_data[i+1]:
                idx=stripe_data[i]
                cutoff=5+(1 if idx%4==1 else 0)-(1 if idx>=10 else 0)
                if 1<=cell<=cutoff:col='jade' if cell==cutoff else ('gill' if idx%4==2 else 'spot')

            spotted=(species=='WhaleShark' and 0<=i<=15 and 0<=cell<=9 and (i+cell)%2==0) or (species=='Coelacanth' and 2<=i<=11 and 2<=cell<=8 and (i*5+cell*3)%9<=2)
            if spotted:weld_spot(v,f,c,face,col,i,j)
            elif species=='MolaMola' and 2<=i<=11 and 3<=cell<=8 and (i*5+cell*7)%13 in (0,3,4):
                weld_spot(v,f,c,face,col,i,j,'mist')
            elif species=='WhaleShark' and 3<=i<=13 and i%2==0 and 3<=cell<=8:
                faint_bar(v,f,c,face,col,i,j)
            else:f.append(face);c.append(col)
    # Two curved rows and a rounded nose pole. Never leave a flat head cap.
    prev=list(range(n)); y,w,hi,lo=rr[0]; mid=(hi+lo)*.5
    if species=='WhaleShark': cap=((.029,.98,.88),(.063,.93,.56),(.091,.81,.25)); finish=.105
    elif species in ('TigerShark','MolaMola'): cap=((.028,.89,.71),(.059,.65,.43)); finish=.081
    else: cap=((.028,.83,.68),(.061,.53,.41));finish=.085
    for d,xs,zs in cap:
        row=[]
        for j in range(n):
            x,_,z=v[j];row.append(len(v));v.append((x*xs,y-d+.018*abs(x)/w,mid+(z-mid)*zs))
        for j in range(n):
            k=(j+1)%n;f.append((prev[j],prev[k],row[k],row[j]));c.append(band(0,j))
        prev=row
    p=len(v);v.append((0,y-finish,mid))
    for j in range(n):f.append((prev[j],prev[(j+1)%n],p));c.append(band(0,j))
    f.append(tuple((len(rr)-1)*n+j for j in range(n)));c.append('tail')
    mesh(v,f,c)
    return BVHTree.FromPolygons([Vector(x) for x in v],f)
bvh=make_skin()
part=helper[helper.index('def surf'):helper.index("if species=='Tuna':\n  fork")]
part=part.replace('surf(s,a,b,.016)','surf(s,a,b,.006)').replace('surf(s,a,b,.054)','surf(s,a,b,.022)').replace('surf(s,y,q,.065)','surf(s,y,q,.029)').replace("'spark',.070","'spark',.034")
exec(part)
def nacelle(outline,center,w=.042,col='tail',shade='tailshade'):
    zfin(outline,center,w,col,shade)
def flipper(x,y,z,sweep,width,drop,col='fin'):
    for side in (-1,1):
        profile=[(x,y,z+.036),(x+width*.42,y+sweep*.24,z-drop*.20),(x+width*.84,y+sweep*.64,z-drop*.61),(x+width,y+sweep,z-drop),(x+width*.91,y+sweep*1.08,z-drop*.99),(x+width*.53,y+sweep*.78,z-drop*.76),(x+.043,y+sweep*.29,z-drop*.28),(x-.018,y+sweep*.19,z+.018)]
        fin([(side*u,v,w) for u,v,w in profile],(side*(x+width*.35),y+sweep*.43,z-drop*.29),.034,(side*.40,0,-.92),col,'tailshade')
def crescent(y,upper=1,lower=.8,sweep=.83,thick=.053,broad=1):
    nacelle([(y-.15,.054),(y+.08,.166),(y+sweep*.37,upper*.54),(y+sweep*.78,upper*.89),(y+sweep,upper),(y+sweep*1.05,upper*.88),(y+sweep*.78,upper*.61),(y+sweep*.55,upper*.28),(y+sweep*.43,-.01),(y+sweep*.65,-lower*.43),(y+sweep*.95,-lower*.91),(y+sweep*.77,-lower),(y+sweep*.36,-lower*.73),(y+.04,-.145),(y-.15,-.054)],(y+sweep*.26,-.008),thick*broad)
def cheek_lines(start,steps=5,high=.13,low=-.176,space=.073):
    for s in (-1,1):
        for j in range(steps):
            y=start+j*space;a=high-.011*j;b=low+.013*j
            line(s,(y,a),(y+.051,b),.006,'gill',.009)
def ventral(xs,curve,width=.008):
    # Paint a small closed strip onto the underside, rather than cutting a hole.
    vv=[]
    for x in xs:
        y=curve(x)
        for yy in (y-width,y+width):
            hit,_,_,_=bvh.ray_cast(Vector((x,yy,-2)),Vector((0,0,1)),5)
            if hit is None:return
            vv.extend((tuple(hit+Vector((0,0,-.005))),tuple(hit+Vector((0,0,.014)))))
    ff=[]
    for i in range(len(xs)-1):
        a=4*i;b=a+4;ff.extend([(a,a+2,b+2,b),(a+1,b+1,b+3,a+3),(a,b,b+1,a+1),(a+2,a+3,b+3,b+2)])
    end=len(vv)-4;ff.extend([(0,1,3,2),(end,end+2,end+3,end+1)])
    mesh(vv,ff,'mouth')
def dorsal(points,center,w=.049,col='tail'):nacelle(points,center,w,col)
def keels(y,base=.040,length=.42):
    for s in (-1,1):
        fin([(s*.031,y-.22,.004),(s*(.08+base),y-.08,.006),(s*(.09+base),y+.04,.004),(s*.043,y+length*.40,.001)],(s*.078,y-.025,.006),.018,(0,0,1),'tailshade')
def front_lip(xs):
    vv=[]
    for x in xs:
        z=-.056+.029*(abs(x)/.50)**1.7
        for zz in (z-.006,z+.006):
            hit,_,_,_=bvh.ray_cast(Vector((x,-4,zz)),Vector((0,1,0)),4.5)
            if hit is None:return
            vv.extend((tuple(hit+Vector((0,-.006,0))),tuple(hit+Vector((0,.008,0)))))
    ff=[]
    for i in range(len(xs)-1):
        a=4*i;b=a+4;ff.extend([(a,a+2,b+2,b),(a+1,b+1,b+3,a+3),(a,b,b+1,a+1),(a+2,a+3,b+3,b+2)])
    end=len(vv)-4;ff.extend([(0,1,3,2),(end,end+2,end+3,end+1)])
    mesh(vv,ff,'mouth')
if species=='GreatWhite':
    dorsal([(-1.36,.548),(-1.15,.829),(-.93,1.195),(-.83,1.322),(-.78,1.286),(-.70,1.068),(-.59,.872),(-.35,.698),(-.06,.508),(-.53,.529)],(-.765,.740),.068)
    dorsal([(.87,.247),(1.04,.385),(1.13,.306),(1.36,.125),(1.09,.150)],(1.11,.221),.032)
    flipper(.407,-1.66,-.183,1.01,.87,.354);flipper(.251,.51,-.218,.48,.29,.11)
    belly(.94,-.170,.45);crescent(1.87,1.02,.96,.69,.063);keels(1.66);cheek_lines(-1.778)
    ventral([j*.039 for j in range(-8,9)],lambda x:-2.209+.25*(abs(x)/.32)**1.7)
elif species=='WhaleShark':
    dorsal([(-.80,.614),(-.56,.830),(-.33,1.124),(-.14,1.193),(-.09,1.159),(-.10,.965),(.02,.772),(.26,.605),(.50,.42),(-.05,.51)],(-.10,.773),.070)
    dorsal([(.88,.29),(1.07,.436),(1.19,.427),(1.26,.309),(1.46,.15),(1.16,.185)],(1.18,.266),.033)
    flipper(.658,-1.45,-.213,1.01,1.02,.31);flipper(.350,.63,-.238,.54,.42,.133)
    belly(1.01,-.17,.43);crescent(1.93,1.08,.76,.90,.063);keels(1.69);cheek_lines(-1.730,5,.165,-.177,.099)
    front_lip([j*.052 for j in range(-9,10)])
elif species=='TigerShark':
    dorsal([(-1.15,.475),(-.95,.73),(-.73,1.064),(-.64,1.090),(-.58,.997),(-.55,.824),(-.39,.668),(-.11,.493),(-.52,.459)],(-.614,.703),.052)
    dorsal([(.62,.241),(.88,.417),(1.01,.394),(1.09,.262),(1.39,.108),(.98,.148)],(.99,.258),.039)
    flipper(.413,-1.53,-.154,1.14,.71,.269);flipper(.233,.51,-.193,.47,.37,.135)
    belly(.84,-.182,.48);crescent(1.76,1.13,.623,1.01,.061);cheek_lines(-1.651)
    ventral([j*.039 for j in range(-8,9)],lambda x:-2.161+.26*(abs(x)/.325)**1.7)
elif species=='MakoShark':
    dorsal([(-1.25,.484),(-1.03,.744),(-.82,1.00),(-.748,1.044),(-.69,1.01),(-.62,.815),(-.47,.65),(-.16,.456),(-.61,.464)],(-.686,.681),.047)
    dorsal([(.98,.166),(1.13,.242),(1.34,.095),(1.19,.098)],(1.15,.169),.026)
    flipper(.315,-1.64,-.147,.56,.46,.219);flipper(.18,.63,-.161,.40,.22,.082)
    belly(1.01,-.135,.31);crescent(1.84,1.02,1.00,.69,.058);keels(1.67,.063);cheek_lines(-1.842)
    ventral([j*.032 for j in range(-8,9)],lambda x:-2.298+.23*(abs(x)/.272)**1.7)
elif species=='ThresherShark':
    dorsal([(-1.05,.446),(-.87,.718),(-.68,.934),(-.61,.920),(-.57,.795),(-.51,.655),(-.19,.441),(-.55,.418)],(-.624,.636),.045)
    dorsal([(.84,.169),(1.03,.276),(1.29,.104),(1.07,.109)],(1.04,.176),.025)
    flipper(.307,-1.49,-.129,1.13,.82,.292);flipper(.200,.55,-.167,.52,.30,.127);belly(.91,-.135,.42)
    nacelle([(1.60,.05),(1.78,.161),(2.0,.456),(2.34,.876),(2.60,1.30),(2.76,1.70),(2.84,2.128),(2.93,2.39),(3.02,2.52),(3.10,2.43),(3.16,2.20),(3.13,1.93),(3.01,1.59),(2.85,1.225),(2.63,.864),(2.34,.51),(2.12,.225),(2.05,-.024),(2.16,-.270),(2.31,-.597),(2.22,-.677),(2.02,-.562),(1.83,-.295),(1.59,-.06)],(2.13,.375),.056)
    cheek_lines(-1.594)
    ventral([j*.032 for j in range(-7,8)],lambda x:-2.068+.193*(abs(x)/.24)**1.7)
elif species=='BluefinTuna':
    dorsal([(-1.04,.62),(-.85,.845),(-.68,1.062),(-.59,.953),(-.53,.743),(-.19,.553),(-.48,.55)],(-.60,.683),.051)
    dorsal([(.20,.448),(.37,.774),(.47,.693),(.57,.435),(.80,.306),(.54,.342)],(.48,.476),.035)
    flipper(.414,-1.51,-.137,.87,.53,.244);belly(.30,-.407,.59);crescent(1.83,.99,.91,.76,.059);keels(1.70)
    for yy in (1.02,1.17,1.32,1.46,1.59,1.71):
        for side in (-1,1):
            idx=2 if side>0 else 3
            def contour(y):
                for A,B in zip(anchors,anchors[1:]):
                    if A[0]<=y<=B[0]:return A[idx]+(B[idx]-A[idx])*(y-A[0])/(B[0]-A[0])
                return anchors[-1][idx]
            z=contour(yy)
            nacelle([(yy-.072,contour(yy-.072)-side*.036),(yy+.016,z+side*.066),(yy+.093,contour(yy+.093)-side*.029)],(yy+.012,z+side*.008),.019,'spot','spot')
    for s in (-1,1):
        line(s,(-1.75,.22),(-1.57,-.22),.010,'gill',.011)
        line(s,(-2.145,-.065),(-1.915,-.122),.008,'mouth',.009)
elif species=='MolaMola':
    dorsal([(-.12,.787),(.135,1.01),(.38,1.34),(.66,1.71),(.79,1.74),(.89,1.62),(.93,1.39),(.94,1.15),(1.15,.676),(.99,.499),(.59,.68),(.30,.78)],(.66,1.11),.063)
    nacelle([(-.12,-.839),(.166,-1.104),(.45,-1.423),(.72,-1.68),(.85,-1.672),(.929,-1.51),(.94,-1.26),(.98,-.97),(1.12,-.661),(.98,-.504),(.51,-.725),(.22,-.80)],(.69,-1.10),.060,'tail')
    # Scalloped rear clavus, not a forked tail.
    nacelle([(1.18,.413),(1.32,.437),(1.47,.345),(1.49,.305),(1.455,.268),(1.514,.208),(1.526,.164),(1.495,.117),(1.54,.063),(1.55,.010),(1.537,-.034),(1.508,-.068),(1.53,-.122),(1.52,-.175),(1.473,-.207),(1.485,-.266),(1.46,-.323),(1.411,-.35),(1.37,-.416),(1.18,-.407)],(1.36,0),.119,'tail','tailshade')
    for s in (-1,1):
        fin([(s*.30,-.76,.045),(s*.408,-.62,.165),(s*.52,-.39,.11),(s*.52,-.28,.002),(s*.43,-.34,-.084),(s*.31,-.57,-.03)],(s*.422,-.49,.040),.025,(s*.59,0,.81),'fin')
        line(s,(-1.269,-.025),(-1.119,-.043),.009,'mouth',.009)
        line(s,(-.886,.100),(-.799,-.136),.010,'gill',.009)
elif species=='Sawfish':
    # This long flattened outline is a counted, removable visual mesh detail.
    for s in (-1,1):
        for j in range(22):
            y=-3.475+j*.065
            xb=.079+j*.00535
            outx=xb+.053+.030*j/21
            fin([(s*(xb-.018),y-.018,.002),(s*outx,y-.004,.001),(s*(outx+.008),y+.012,-.003),(s*(xb-.014),y+.036,.003)],(s*(xb+.024),y+.010,.002),.012,(0,0,1),'spot','tail')
    dorsal([(-.88,.321),(-.65,.614),(-.47,.924),(-.38,.944),(-.31,.849),(-.25,.631),(-.01,.299),(-.40,.286)],(-.399,.516),.039)
    dorsal([(.41,.198),(.61,.481),(.755,.657),(.84,.654),(.87,.477),(1.17,.113),(.73,.150)],(.77,.357),.037)
    flipper(.367,-1.81,-.106,.91,1.0,.105);flipper(.246,.15,-.157,.54,.46,.13)
    crescent(1.68,.77,.277,.76,.049)
    ventral([j*.035 for j in range(-8,9)],lambda x:-1.977+.177*(abs(x)/.28)**1.6)
elif species=='Coelacanth':
    dorsal([(-.89,.567),(-.70,.856),(-.53,1.026),(-.35,.938),(-.23,.829),(-.17,.65),(-.16,.535),(-.48,.549)],(-.46,.736),.043)
    dorsal([(.29,.393),(.47,.629),(.67,.697),(.88,.582),(.96,.414),(1.01,.22),(.67,.298)],(.693,.471),.043)
    # Paired, visibly fleshy fin roots instead of planar fins attached to the skin.
    for side in (-1,1):
        for x,y,z,sweep in ((.37,-1.30,-.156,.63),(.33,-.26,-.37,.61)):
            tube([(side*x,y,z),(side*(x+.23),y+sweep*.42,z-.12),(side*(x+.43),y+sweep*.88,z-.264)],[.101,.119,.043],8,'fin')
            fin([(side*(x+.20),y+sweep*.38,z-.09),(side*(x+.40),y+sweep*.60,z-.16),(side*(x+.57),y+sweep*.89,z-.22),(side*(x+.56),y+sweep*1.14,z-.325),(side*(x+.38),y+sweep*1.15,z-.355),(side*(x+.27),y+sweep*.86,z-.28)],(side*(x+.412),y+sweep*.85,z-.246),.044,(side*.44,0,-.90),'fin','tailshade')
        line(side,(-1.50,.236),(-1.34,-.245),.009,'gill',.011)
        line(side,(-1.925,-.070),(-1.67,-.120),.008,'mouth',.010)
    belly(.57,-.235,.57)
    nacelle([(1.61,.088),(1.81,.260),(2.04,.481),(2.24,.529),(2.39,.482),(2.52,.286),(2.49,.156),(2.36,.090),(2.61,.109),(2.78,.058),(2.78,-.057),(2.64,-.106),(2.38,-.088),(2.49,-.155),(2.52,-.274),(2.41,-.458),(2.23,-.514),(2.04,-.460),(1.83,-.271),(1.62,-.089)],(2.18,.005),.077)
for s in (-1,1):
    if species!='Sawfish':
        face(s,*EYES[species])
    else:
        # The eyes sit on the upper surface of this ray-like head.
        x=s*.278;y=-1.880;r=.041
        def eye_surface(a,b,d):
            hit,_,_,_=bvh.ray_cast(Vector((a,b,2)),Vector((0,0,-1)),4)
            assert hit is not None
            return tuple(hit+Vector((0,0,d)))
        outline=[(x+r*cos(i*pi/4),y+r*.92*sin(i*pi/4)) for i in range(8)]
        eye_v=[eye_surface(a,b,.002) for a,b in outline]+[eye_surface(x+(a-x)*.68,y+(b-y)*.68,.016) for a,b in outline]+[eye_surface(x,y,.023),eye_surface(x,y,-.012)]
        eye_f=[];eye_c=[]
        for i in range(8):
            j=(i+1)%8
            eye_f.extend([(i,j,8+j,8+i),(8+i,8+j,16),(j,i,17)])
            eye_c.extend(('socket','eye','socket'))
        mesh(eye_v,eye_f,eye_c)
V=sculpt(species,V)
# Existing Fishnett export, axis convention and skinning workflow.
tail=template[template.index('# Build one mesh'):]
tail=tail.replace("stats['triangles']<900","stats['triangles']<4500")
tail=tail.replace('MahiMahi',species).replace('Mahi Mahi',name).replace('Mahi matte',name+' matte').replace('MAHI VERIFIED',species+' VERIFIED')
head=min(v[1] for v in V);tip=max(v[1] for v in V);bodyend=anchors[-1][0]
split=max(EYES[species][0]+.40,head+(bodyend-head)*.32)
mid=split+(bodyend-split)*.47
aft=max(mid+.15,bodyend-.16)
ranges=list(zip((head,split,mid,aft),(split,mid,aft,tip)))
bands=[(split-.09,split+.22),(mid-.27,mid+.31),(aft-.17,aft+.15)]
tail=re.sub(r'ranges=\[.*?\]; prev=None','ranges='+repr(ranges)+'; prev=None',tail,count=1)
tail=tail.replace('[(-1.37,-.91),(-.15,.64),(1.43,1.94)]',repr(bands))
fit=max((tip-head)*1.23,(max(v[2] for v in V)-min(v[2] for v in V))*1.87,4.5)
center=(tip+head)*.5
vertical=(max(v[2] for v in V)+min(v[2] for v in V))*.5
cz=vertical*.82 if species=='ThresherShark' else .15
tail=tail.replace('scene.cycles.samples=22','scene.cycles.samples=8').replace('scene.render.resolution_x=1400;scene.render.resolution_y=820','scene.render.resolution_x=940;scene.render.resolution_y=630')
tail=tail.replace('location=(0,0,-.72)','location=(0,0,'+repr(min(v[2] for v in V)-.18)+')')
eye_angle=(9.0,-3.4,3.1) if species not in ('WhaleShark','Sawfish') else (7.,-4.6,4.8)
tail=tail.replace('cam.location=(10,-1.28,2.22)','cam.location='+repr(eye_angle)).replace('Vector((0,.22,.02))','Vector('+repr((0,center,cz))+')').replace('cam.data.ortho_scale=6.65','cam.data.ortho_scale='+repr(fit))
# Three exact inspection views in addition to the lineup view.
a=tail.index('# Render close, front-quarter');b=tail.index('bpy.ops.wm.read_factory_settings(use_empty=True)',a)
tail=tail[:a]+"""
ground.hide_render=True
area('Soft underside',(1,-4,-5),350,5,(.97,.98,1))
scene.render.resolution_x=880;scene.render.resolution_y=540
for suffix,loc,target,span,roll in [
    ('Side QA',(12,center,vertical),(0,center,vertical),fit,0),
    ('Top QA',(0,center,11),(0,center,0),fit,pi*.5),
    ('Mouth QA',(5,EYES[species][0]-7,-2.0),(0,EYES[species][0]-.28,-.011),3.9 if species=='Sawfish' else (2.72 if species=='WhaleShark' else 2.35),0),
]:
    cam.location=loc
    cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
    if roll:cam.rotation_euler.rotate_axis('Z',roll)
    cam.data.ortho_scale=span
    scene.render.filepath=str(out/(DISPLAY+' - '+suffix+'.png'))
    bpy.ops.render.render(write_still=True)
"""+tail[b:]
DISPLAY=name
exec(tail)

