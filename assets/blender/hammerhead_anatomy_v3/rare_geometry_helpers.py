import sys, math, json, re
from pathlib import Path
from math import sin,cos,pi
from mathutils import Vector
from mathutils.bvhtree import BVHTree
dest=Path(sys.argv[sys.argv.index('--')+1]); species=sys.argv[sys.argv.index('--')+2]
pilot=dest/'MahiMahi'/'build_mir_mahi.py'
if not pilot.exists(): pilot=dest/'MahiMahi'/'build_mir_mahi.py'
template=pilot.read_text(encoding='utf-8')
out=dest/species;out.mkdir(exist_ok=True)
head=template.split('PAL=dict',1)[0].replace('out=Path(sys.argv[sys.argv.index("--")+1])','')
exec(head)
# Values are authored from snout to tail peduncle: width, dorsal height, belly height.
DES={
'Tuna':(
 [(-2.23,.045,.035,-.08),(-2.12,.17,.18,-.245),(-1.91,.31,.335,-.38),(-1.56,.45,.515,-.49),(-1.18,.52,.595,-.555),(-.68,.54,.605,-.56),(-.17,.50,.543,-.484),(.33,.42,.429,-.384),(.77,.325,.326,-.285),(1.10,.23,.224,-.193),(1.40,.145,.139,-.115),(1.65,.088,.083,-.075),(1.86,.06,.058,-.055)],
 '18384D 285674 5286A1 9BB8C5 DDE7DF 29485A 435F6A 395E73 C3A843 315768 334955 151F25 E9F3EF 233740'),
'Swordfish':(
 [(-2.98,.034,.02,-.026),(-2.48,.052,.024,-.038),(-1.99,.084,.051,-.097),(-1.79,.173,.204,-.199),(-1.54,.302,.395,-.32),(-1.25,.402,.49,-.411),(-.85,.46,.524,-.447),(-.43,.432,.475,-.40),(.03,.357,.371,-.332),(.51,.28,.273,-.248),(.96,.183,.171,-.161),(1.4,.105,.10,-.101),(1.83,.062,.058,-.058)],
 '273D54 435D76 708EA4 A0B8C3 E3E6D9 31465A 597184 516F88 A8BFC7 485E72 3D5163 141C27 EAF2F0 354D61'),
'Sturgeon':(
 [(-2.53,.075,-.13,-.195),(-2.3,.15,-.064,-.25),(-2.08,.235,.11,-.29),(-1.82,.326,.252,-.34),(-1.48,.407,.336,-.405),(-1.11,.44,.393,-.413),(-.69,.458,.411,-.41),(-.2,.43,.384,-.37),(.29,.382,.308,-.293),(.72,.294,.24,-.238),(1.11,.209,.163,-.161),(1.48,.137,.107,-.104),(1.85,.08,.064,-.062)],
 '3D4B3E 526355 788474 909880 C8C8A6 626A53 4F614F 6F775D BFBFA2 626951 5B6854 182620 E8E9CE 454E3C'),
'MoonCarp':(
 [(-1.94,.102,.036,-.263),(-1.80,.206,.21,-.358),(-1.57,.316,.372,-.449),(-1.30,.406,.551,-.557),(-.98,.478,.674,-.626),(-.58,.50,.721,-.65),(-.19,.476,.67,-.596),(.20,.412,.579,-.497),(.58,.327,.422,-.365),(.89,.236,.284,-.252),(1.17,.16,.159,-.156),(1.4,.106,.103,-.094),(1.62,.077,.075,-.072)],
 '425970 647F93 A0B5BD C5D0CD E6E8D7 7A97A1 556E86 9BADA9 EBDCB5 829799 616E75 202D34 F0F5EB 586477'),
'MorayEel':(
 [(-2.55,.106,.102,-.123),(-2.41,.194,.216,-.20),(-2.16,.252,.304,-.249),(-1.89,.266,.325,-.25),(-1.57,.251,.295,-.227),(-1.16,.222,.249,-.207),(-.69,.21,.222,-.185),(-.22,.196,.199,-.163),(.27,.173,.169,-.142),(.72,.146,.137,-.113),(1.17,.123,.109,-.092),(1.62,.091,.08,-.068),(2.03,.063,.053,-.044),(2.4,.029,.025,-.023),(2.68,.012,.011,-.009)],
 '314838 3E5B3D 657748 8A8755 C2B77D 535D3F 3F4D36 67734A B39A55 555F38 4D6145 18241B EAE4B1 332C22'),
'Stingray':(
 [(-1.64,.06,.011,-.009),(-1.55,.30,.09,-.06),(-1.34,.65,.167,-.104),(-1.02,1.13,.228,-.141),(-.68,1.64,.266,-.154),(-.34,1.97,.265,-.157),(-.10,2.10,.238,-.151),(.15,1.91,.217,-.143),(.42,1.54,.189,-.132),(.70,1.13,.153,-.12),(.94,.70,.121,-.106),(1.12,.35,.093,-.083),(1.24,.13,.071,-.068)],
 '796647 927851 A08860 B29C72 E1D5AF 846C4B 6D5B42 9E8964 577989 776848 635840 24251E EDE5CA 64583F'),
'Halibut':(
 [(-2.30,.071,.057,-.041),(-2.16,.253,.117,-.075),(-1.94,.448,.159,-.102),(-1.61,.656,.191,-.124),(-1.23,.81,.217,-.139),(-.81,.911,.23,-.15),(-.36,.93,.218,-.152),(.08,.871,.201,-.143),(.49,.762,.176,-.128),(.85,.604,.144,-.108),(1.17,.431,.117,-.092),(1.46,.264,.086,-.072),(1.69,.137,.049,-.048)],
 '5D6045 717154 817A5C A09876 E3DCC0 665D46 524E37 81785A A59D77 625D43 54533C 25281C F0ECD2 4E4B38'),
'ArcticChar':(
 [(-2.18,.061,.005,-.12),(-2.06,.154,.153,-.23),(-1.87,.258,.298,-.334),(-1.62,.356,.407,-.415),(-1.30,.432,.495,-.465),(-.93,.462,.523,-.491),(-.52,.461,.507,-.46),(-.11,.415,.438,-.394),(.32,.347,.351,-.319),(.71,.264,.257,-.238),(1.05,.18,.169,-.168),(1.37,.12,.109,-.117),(1.68,.074,.069,-.077)],
 '343F47 4C5E61 71878A AD683F E4AA74 9B542E 734331 E5D2A7 F5DDA9 52666D 495B59 151C20 FDF0D4 344349')
}
from colorsys import hsv_to_rgb
anchors,palette=DES[species]; palkeys='back top jade gold cream tail tailshade fin spot gill socket eye spark mouth'.split(); PAL=dict(zip(palkeys,palette.split()))
def srgb(k):return tuple(int(PAL[k][i:i+2],16)/255 for i in (0,2,4))+(1,)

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
flat=species in ('Stingray','Halibut')
def mesh(v,f,col):
  k=len(V); V.extend(tuple(x) for x in v); F.extend(tuple(k+j for j in a) for a in f); C.extend([col]*len(f) if isinstance(col,str) else col)
def fin(pts,mid,w,axis=(1,0,0),col='tail',shade=None):
  k=len(pts); vec=Vector(axis).normalized()*w
  mesh(pts+[Vector(mid)+vec,Vector(mid)-vec],[(i,(i+1)%k,k) for i in range(k)]+[((i+1)%k,i,k+1) for i in range(k)],[col]*k+[shade or col]*k)
def zfin(pts,mid,w=.037,col='tail',shade=None):fin([(0,y,z) for y,z in pts],(0,*mid),w,col=col,shade=shade)
def tube(points,rs,radials,col):
  vv=[];ff=[]
  for i,(p,r) in enumerate(zip(points,rs)):
    p=Vector(p); tangent=(Vector(points[min(i+1,len(points)-1)])-Vector(points[max(i-1,0)])).normalized(); b=tangent.cross(Vector((0,0,1))).normalized(); c=tangent.cross(b).normalized()
    for j in range(radials):
      a=j*2*pi/radials; vv.append(p+r*(b*cos(a)+c*sin(a)))
  for i in range(len(points)-1):
    for j in range(radials):ff.append((i*radials+j,i*radials+(j+1)%radials,(i+1)*radials+(j+1)%radials,(i+1)*radials+j))
  ff.extend([tuple(range(radials-1,-1,-1)),tuple((len(points)-1)*radials+j for j in range(radials))]);mesh(vv,ff,col)
def build_torso():
  rr=[]
  for i,a in enumerate(anchors[:-1]):
    rr.append(a);b=anchors[i+1]
    if (i in (1,4) and len(anchors)<15 and species not in ('Sturgeon','ArcticChar')):rr.append(tuple((a[j]+b[j])/2 for j in range(4)))
  rr.append(anchors[-1]);aa=[0,30,60,90,120,150,180,210,240,270,300,330]; n=len(aa)
  v=[];f=[];co=[]
  for y,w,top,bottom in rr:
    for d in aa:
      a=d*pi/180
      if flat:
        k=cos(a); x=w*sin(a); mid=.015*(x/.95) if species=='Halibut' else 0
        z=mid+(top if k>=0 else -bottom)*k*(.87+.13*abs(k))
      else:x=w*sin(a); z=(top+bottom)/2+(top-bottom)/2*cos(a)
      if species=='MorayEel':x+=.17*max(0,(y+1.6)/4.3)*sin(y*1.9)
      v.append((x,y,z))
  for i in range(len(rr)-1):
    for j in range(n):
      a=min(aa[j]+15,360-aa[j]-15);k=(j+1)%n
      f.append((i*n+j,(i+1)*n+j,(i+1)*n+k,i*n+k))
      co.append(('back' if a<31 else 'top' if a<61 else 'jade' if a<91 else 'gold' if a<121 else 'cream') if not flat else ('back' if a<31 else 'top' if a<61 else 'jade' if a<91 else 'gold' if a<121 else 'cream'))
  f.extend([tuple(range(n-1,-1,-1)),tuple((len(rr)-1)*n+j for j in range(n))]);co.extend(['gold','tail']);refine_mouth(v,f,co,n,species);mesh(v,f,co)
  return BVHTree.FromPolygons([Vector(x) for x in v],f)
bvh=build_torso()
def surf(s,y,q,d=0):
  if flat:
    t,_,_,_=bvh.ray_cast(Vector((q,y,3)),Vector((0,0,-1)),6)
    return None if t is None else (q,y,t.z+d)
  t,_,_,_=bvh.ray_cast(Vector((3*s,y,q)),Vector((-s,0,0)),6)
  return None if t is None else (t.x+d*s,y,q)
def patch(s,coords,col,d=.012):
  cy=sum(a for a,b in coords)/len(coords);cz=sum(b for a,b in coords)/len(coords)
  v=[surf(s,y,z,d) for y,z in coords]
  mid=surf(s,cy,cz,d+.002); bot=surf(s,cy,cz,-.018)
  if any(p is None for p in v) or mid is None or bot is None:return False
  k=len(v);mesh(v+[mid,bot],[(i,(i+1)%k,k) for i in range(k)]+[((i+1)%k,i,k+1) for i in range(k)],col);return True
def dots(s,items,col='spot',d=.013):
  for y,q,ry,rq,ang in items:
    patch(s,[(y+ry*cos(j*pi/3+ang),q+rq*sin(j*pi/3+ang)) for j in range(6)],col,d)
def face(s,y,q,r=.080):
  coords=[(y+r*cos(i*pi/4),q+r*.94*sin(i*pi/4)) for i in range(8)]
  inner=[(y+(a-y)*.66,q+(b-q)*.66) for a,b in coords]
  v=[surf(s,a,b,.016) for a,b in coords]+[surf(s,a,b,.054) for a,b in inner]+[surf(s,y,q,.065),surf(s,y,q,-.01)]
  assert all(a is not None for a in v),(species,y,q)
  f=[(i,(i+1)%8,(i+1)%8+8,i+8) for i in range(8)]+[(i+8,(i+1)%8+8,16) for i in range(8)]+[((i+1)%8,i,17) for i in range(8)]
  mesh(v,f,['socket']*8+['eye']*8+['socket']*8)
  patch(s,[(y-r*.35,q+r*.28),(y-r*.11,q+r*.29),(y-r*.10,q+r*.04),(y-r*.34,q+r*.04)],'spark',.070)
def line(s,a,b,w,col,d=.01):
  y,z=a; yy,zz=b; dy=yy-y; dz=zz-z; ll=math.hypot(dy,dz); dy,dz=dy*w/ll,dz*w/ll
  return patch(s,[(y-dz,z+dy),(y+dz,z-dy),(yy+dz,zz-dy),(yy-dz,zz+dy)],col,d)
def fork(root,length,height,up=1.0,lo=1.0,wide=.045):
  zfin([(root-.12,-.048),(root-.12,.048),(root+.24,.087),(root+length*.62,.035),(root+length*.62,-.035),(root+.24,-.087)],(root+.14,0),wide,'tail','tailshade')
  for s,f in ((1,up),(-1,lo)):
    zfin([(root-.11,s*.045),(root+.18,s*.16*height),(root+length*.54,s*.62*height*f),(root+length,s*height*f),(root+length*.87,s*.53*height*f),(root+length*.56,s*.12*height),(root+length*.54,s*.01),(root+.02,0)],(root+length*.43,s*.27*height*f),wide,'tail','tailshade')
def fan(root,length,height,scallop=.1):
  zfin([(root-.11,.045),(root+.23,height*.65),(root+length*.8,height),(root+length,height*.72),(root+length*(1-scallop),.02),(root+length,-height*.65),(root+length*.83,-height),(root+.20,-height*.68),(root-.10,-.05)],(root+length*.51,0),.06,'tail','tailshade')
def paired(x,y,z,l,w,d,col='fin'):
  for s in (-1,1):
    fin([(s*x,y,z),(s*(x+.046),y+.05,z+.07),(s*(x+w),y+l,z-d*.62),(s*(x+w*.69),y+l*.86,z-d),(s*(x+.082),y+.22,z-.12)],(s*(x+w*.34),y+.30,z-d*.47),.037,(s*.68,0,-.73),col,'tailshade')
def belly(y,z,l):
  zfin([(y-.1,z+.035),(y+.07,z-.10),(y+.36*l,z-.18),(y+l,z-.095),(y+l*.78,z+.075),(y+.18*l,z+.09)],(y+l*.43,z-.055),.028,'fin')
if species=='Tuna':
  fork(1.84,.85,.65)
  zfin([(-1.05,.57),(-.81,.962),(-.56,.79),(-.09,.51),(-.4,.50)],(-.60,.66),.064)
  zfin([(.39,.40),(.59,.58),(.81,.35),(.98,.272),(.58,.26)],(.66,.37),.043)
  paired(.43,-1.17,-.126,.93,.33,.27,'tail');belly(.08,-.357,.82)
  for yy, zz in [(1.04,.234),(1.23,.175),(1.40,.142),(1.55,.117),(1.68,.096)]:
    for s in (-1,1):
      z=s*zz;zfin([(yy-.055,z-s*.045),(yy,z+s*.07),(yy+.11,z-s*.05)],(yy+.03,z-s*.004),.023,'spot')
  for s in (-1,1):
    face(s,-1.85,.038,.079); line(s,(-1.61,.21),(-1.57,-.16),.012,'gill')
elif species=='Swordfish':
  fork(1.8,1.02,.73,1.07,.99)
  zfin([(-1.44,.37),(-1.24,1.07),(-1.052,.91),(-.82,.63),(-.31,.45),(-.78,.39)],(-.99,.61),.052)
  zfin([(.64,.237),(.89,.407),(1.13,.215),(1.31,.125)],(.91,.232),.033)
  paired(.334,-1.32,-.072,1.15,.46,.28,'tail');belly(.64,-.228,.56)
  for s in (-1,1):
    face(s,-1.82,.032,.076);line(s,(-1.52,.217),(-1.46,-.14),.011,'gill')

elif species=='Sturgeon':
  fork(1.81,.84,.43,1.43,.84)
  zfin([(.64,.256),(.85,.55),(1.06,.331),(1.48,.11),(.95,.19)],(.98,.31),.043)
  paired(.32,-1.64,-.177,.75,.46,.225,'tail');belly(.865,-.184,.58)
  for s in (-1,1):
    face(s,-1.98,.024,.062)
    for j in range(2):
      x=s*(.051+j*.063)
      tube([(x,-2.23,-.205),(x*1.44,-2.18,-.36),(x*1.55,-2.07,-.387)],[.015,.011,.006],5,'fin')
    for i,y in enumerate([-1.43,-1.15,-.87,-.58,-.29,0,.27,.53,.78,1.02,1.24]):
      w=.105-i*.0035; z=.045-i*.0028
      patch(s,[(y-w,z),(y-.014,z+.054-i*.002),(y+w,z+.004),(y,z-.043+i*.002)],'spot',.017)
  for j,(y,h) in enumerate([(-1.39,.337),(-1.13,.39),(-.85,.406),(-.57,.403),(-.28,.386),(.01,.345),(.29,.305),(.55,.267),(.78,.225),(1.02,.176)]):
    fin([(-.065,y-.075,h-.035),(.067,y-.075,h-.035),(.075,y+.09,h-.04),(-.077,y+.09,h-.037)],(0,y,h-.025),.067,(0,0,1),'spot','tailshade')
elif species=='MoonCarp':
  fan(1.6,.75,.50,.22)
  zfin([(-.99,.65),(-.75,.946),(-.46,.91),(-.14,.814),(.11,.601),(.43,.418),(-.17,.56)],(-.37,.719),.048,'tail')
  paired(.34,-1.29,-.145,.59,.34,.27);belly(.51,-.338,.62)
  for s in (-1,1):
    face(s,-1.57,.032,.083)
    for j in range(1):
      tube([(s*.18,-1.81,-.179),(s*.266,-1.94,-.18),(s*.302,-1.99,-.218)],[.021,.013,.006],5,'fin')
    for a,b in zip([(-1.34,.32),(-1.29,.14),(-1.30,-.074)],[(-1.29,.14),(-1.30,-.074),(-1.36,-.257)]):line(s,a,b,.011,'gill')
    # Curved segmented inlay, widest at center and tapered toward both tips.
    arc=[(-.22,.382),(-.39,.312),(-.49,.17),(-.46,.026),(-.33,-.089),(-.13,-.125),(.054,-.061)]
    inner=[(-.22,.382),(-.30,.268),(-.35,.144),(-.322,.024),(-.22,-.044),(-.092,-.079),(.054,-.061)]
    for i in range(len(arc)-1):
      coords=list(dict.fromkeys([arc[i],arc[i+1],inner[i+1],inner[i]]));patch(s,coords,'spot',.023)
    dots(s,[(.15,.238,.052,.044,.03),(.34,.164,.039,.032,.30)])
elif species=='MorayEel':
  # A continuous back and anal fin, conforming to the slight lateral body curve.
  def ec(y):return .17*max(0,(y+1.6)/4.3)*sin(y*1.9)
  for coords,mid in [([(-1.85,.293),(-1.39,.447),(-.79,.425),(-.15,.37),(.56,.302),(1.16,.231),(1.76,.146),(2.2,.088),(2.66,.028),(2.69,.002),(1.88,.053),(.66,.111),(-.66,.182),(-1.58,.242)],(-.18,.232)), ([(.20,-.13),(.53,-.252),(1.22,-.211),(1.90,-.128),(2.48,-.07),(2.69,-.009),(2.13,-.019),(1.12,-.064),(.28,-.104)],(1.24,-.129))]:
    fin([(ec(y),y,z) for y,z in coords],(ec(mid[0]),*mid),.038,(1,0,0),'tail','tailshade')
  for s in (-1,1):
    face(s,-2.12,.054,.066)

    dots(s,[(-1.68,.11,.078,.055,.2),(-1.39,-.05,.103,.066,.72),(-1.12,.101,.068,.052,.6),(-.76,-.03,.12,.055,.22),(-.48,.089,.072,.042,.46),(-.18,-.065,.105,.047,.61),(.11,.05,.095,.045,.52),(.41,-.029,.076,.046,.12),(.70,.039,.10,.040,.77),(1,-.024,.084,.035,.29),(1.3,.039,.072,.031,.43),(1.61,-.033,.064,.026,.1),(1.97,.014,.057,.021,.51),(2.20,-.009,.044,.017,.25)])
elif species=='Stingray':
  tube([(0,1.17,-.004),(.006,1.52,-.01),(.084,1.94,.035),(.173,2.35,.10),(.24,2.81,.125),(.24,3.11,.086)],[.086,.063,.042,.03,.017,.009],7,'tailshade')
  # Small pelvic lobes add a distinct break between disc and tail.
  for s in (-1,1):
    fin([(s*.20,.945,-.014),(s*.68,.876,.012),(s*.495,1.24,.025),(s*.16,1.39,.017)],(s*.38,1.08,.018),.033,(0,0,1),'tail')
    face(s,-1.12,s*.29,.064)
  dots(1,[(-.94,x,.051,.047,.33) for x in (-.81,-.59,.62,.86)]+[(-.49,x,.064,.052,.41) for x in (-1.43,-1.13,-.80,.77,1.07,1.37)]+[(.01,x,.06,.052,.18) for x in (-1.55,-1.26,-.93,.86,1.19,1.57)]+[(.46,x,.043,.039,.41) for x in (-.91,-.67,.70,.92)],'spot',.010)
elif species=='Halibut':
  fan(1.68,.73,.385,.16) if not flat else fin([(-.10,1.55,0),(-.29,1.91,.011),(-.43,2.38,.013),(-.15,2.34,.013),(.02,2.28,0),(.27,2.37,-.013),(.40,2.32,-.015),(.247,1.89,-.007),(.10,1.55,0)],(0,1.95,0),.046,(0,0,1),'tail')
  for s,w,y0,y1 in ((-1,1.05,-1.92,1.48),(1,1.01,-1.75,1.46)):
    fin([(s*.23,y0,0),(s*.63,-1.52,.004),(s*.91*w,-1.02,.017),(s*1.02*w,-.40,.017),(s*.97*w,.18,.018),(s*.76,.72,.008),(s*.52,1.18,.006),(s*.24,y1,.01),(s*.42,.42,.014),(s*.64,-.54,.026),(s*.47,-1.28,.013)],(s*.69,-.49,.011),.035,(0,0,1),'tail','tailshade')
  face(1,-1.89,.16,.071);face(1,-1.63,.29,.080)
  line(1,(-2.12,-.165),(-1.86,-.31),.014,'mouth')
  dots(1,[(-1.16,-.33,.12,.078,.4),(-1.12,.49,.067,.074,.81),(-.82,-.66,.075,.079,0),(-.75,.26,.089,.072,.3),(-.52,-.24,.051,.07,.6),(-.46,.61,.104,.07,0),(-.18,-.59,.074,.06,.2),(.08,.39,.075,.096,.25),(.20,-.31,.055,.08,.16),(.54,.49,.069,.05,.01),(.65,-.39,.061,.052,.72),(.91,.13,.081,.05,.22),(1.14,-.18,.059,.039,.25)])
elif species=='ArcticChar':
  fork(1.65,.63,.44,1,.91)
  zfin([(-1.21,.475),(-.96,.786),(-.64,.749),(-.22,.47),(-.58,.405)],(-.75,.571),.045)
  zfin([(.63,.25),(.83,.383),(.97,.324),(1.13,.172),(.81,.177)],(.89,.25),.03)
  paired(.349,-1.35,-.173,.66,.34,.22)
  for s in (-1,1):
    fin([(s*x,y,z) for x,y,z in [(.335,-1.36,-.160),(.385,-1.31,-.143),(.676,-.693,-.299),(.683,-.692,-.323)]],(s*.48,-1.045,-.222),.009,(s*.68,0,-.73),'fin')
    face(s,-1.83,.036,.071);line(s,(-1.49,.198),(-1.43,-.185),.013,'gill')
    dots(s,[(-1.23,.17,.029,.028,.51),(-1.03,.274,.039,.033,.44),(-.91,-.08,.043,.038,.1),(-.69,.095,.046,.043,.66),(-.50,.292,.04,.029,.12),(-.34,-.118,.035,.032,.68),(-.15,.116,.043,.031,.22),(.05,.233,.029,.029,.14),(.23,-.064,.044,.033,.42),(.44,.096,.036,.031,.25),(.67,-.047,.038,.024,.1),(.92,.068,.028,.023,.26),(1.15,.036,.026,.023,.67)])
  belly(.25,-.315,.84)
# Reuse Mir's validated Blender export workflow, not any Codex geometry.
tail=template[template.index('# Build one mesh'):]
tail=tail.replace('MahiMahi',species).replace('Mahi Mahi',re.sub(r'(?<=[a-z])(?=[A-Z])',' ',species)).replace('Mahi matte',species+' matte')
tail=tail.replace("ranges=[(-2.02,-1.18),(-1.18,.26),(.26,1.63),(1.63,2.58)]","ranges=[(-1.94,-1.12),(-1.12,.23),(.23,1.63),(1.63,2.55)]")
if flat:
  tail=tail.replace("cam.location=(10,-1.28,2.22)","cam.location=(3,-.85,10)").replace("cam.data.ortho_scale=6.65","cam.data.ortho_scale=7.8")
if species=='Swordfish': tail=tail.replace('cam.data.ortho_scale=6.65','cam.data.ortho_scale=7.35')
tail=tail.replace("scene.cycles.samples=22","scene.cycles.samples=16").replace("scene.render.resolution_x=1400;scene.render.resolution_y=820","scene.render.resolution_x=1050;scene.render.resolution_y=690")
tail=tail.replace("README","README")
exec(tail)
