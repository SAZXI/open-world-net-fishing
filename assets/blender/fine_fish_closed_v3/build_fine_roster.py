from pathlib import Path
import sys, re
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from math import sin,cos,pi
args=sys.argv[sys.argv.index('--')+1:]
root=Path(args[0]); species=args[1]; out=root/species
out.mkdir(exist_ok=True)
template=(root/'blender_export_template.py').read_text(encoding='utf-8')
helper=(root/'rare_geometry_helpers.py').read_text(encoding='utf-8')
exec(template.split('PAL=dict',1)[0].replace('out=Path(sys.argv[sys.argv.index("--")+1])',''))
# Fishnett Fine-tier species profiles: (axial position, half-width, back, belly).
DES = {
'Salmon': (
[(-2.07,.095,.031,-.152),(-1.96,.188,.155,-.231),(-1.81,.253,.267,-.313),(-1.62,.326,.365,-.374),(-1.39,.396,.457,-.432),(-1.10,.441,.528,-.477),(-.80,.462,.559,-.493),(-.47,.446,.530,-.480),(-.14,.412,.467,-.422),(.18,.363,.388,-.348),(.50,.289,.293,-.265),(.80,.208,.208,-.187),(1.08,.149,.146,-.134),(1.34,.101,.097,-.093),(1.57,.073,.070,-.067),(1.72,.076,.068,-.063)],
'344C65 547386 93B4BF ACBFC0 E2E7DA 668293 475F76 A59F8F 344D60 597981 526674 142630 EDF6ED 3F4F57',
(.102,.030,.087,.127,.010,-.077), (-1.73,.083,.075)),
'Walleye': (
[(-2.06,.115,.041,-.164),(-1.94,.216,.106,-.230),(-1.78,.278,.214,-.268),(-1.59,.325,.315,-.312),(-1.35,.378,.417,-.359),(-1.12,.400,.457,-.389),(-.87,.414,.470,-.400),(-.57,.394,.448,-.384),(-.25,.351,.409,-.347),(.07,.314,.366,-.305),(.37,.271,.305,-.258),(.65,.215,.245,-.203),(.94,.159,.170,-.150),(1.23,.104,.112,-.104),(1.46,.071,.074,-.069),(1.61,.072,.072,-.062)],
'475039 63704A 928651 B6A365 E0CEA3 80734B 605B40 A88D56 ECE5BA 656248 969D7E 26342C FBF3CD 494734',
(.110,.037,.084,.118,.023,-.078),(-1.67,.077,.092)),
'Clownfish': (
[(-1.46,.089,.021,-.147),(-1.37,.173,.171,-.249),(-1.23,.247,.317,-.362),(-1.10,.301,.416,-.429),(-.99,.337,.488,-.485),(-.95,.350,.519,-.501),(-.68,.390,.622,-.591),(-.63,.398,.632,-.598),(-.34,.412,.655,-.620),(.02,.381,.607,-.566),(.10,.365,.565,-.523),(.15,.348,.539,-.501),(.40,.289,.438,-.400),(.46,.270,.405,-.362),(.78,.184,.253,-.231),(1.00,.125,.142,-.134),(1.04,.110,.126,-.117),(1.20,.090,.089,-.086),(1.24,.088,.084,-.081),(1.37,.076,.073,-.068)],
'B45223 E78633 F39845 E78036 F4BC76 E3732C 7F452C DF7D34 F1E5C6 393135 965834 201C22 FCF3DC 694135',
(.075,.032,.081,.105,.015,-.078),(-1.207,.065,.083)),
'Angelfish': (
[(-1.49,.068,.001,-.126),(-1.40,.124,.122,-.218),(-1.28,.173,.262,-.309),(-1.15,.210,.433,-.404),(-1.09,.221,.487,-.451),(-.91,.250,.607,-.546),(-.84,.271,.660,-.586),(-.58,.293,.735,-.635),(-.28,.281,.777,-.626),(-.17,.269,.735,-.601),(.08,.246,.664,-.545),(.17,.232,.604,-.499),(.45,.181,.453,-.364),(.56,.163,.396,-.309),(.76,.130,.266,-.212),(.87,.112,.210,-.169),(1.06,.081,.113,-.098),(1.23,.061,.071,-.064)],
'81735C A8A289 D6BA78 DBBF95 E6D9B8 BFA778 747570 D3B46D F5E8C7 454B52 685A42 232A30 F9ECBE 5C5043',
(.059,.027,.065,.098,.012,-.069),(-1.175,.101,.075)),
'ReefRay': (
[(-1.63,.057,.020,-.014),(-1.56,.26,.086,-.055),(-1.43,.48,.156,-.084),(-1.26,.73,.204,-.119),(-1.04,.96,.234,-.135),(-.84,1.19,.251,-.144),(-.66,1.49,.260,-.150),(-.45,1.83,.251,-.147),(-.20,2.08,.231,-.140),(.02,2.26,.208,-.123),(.20,1.94,.187,-.116),(.40,1.56,.161,-.105),(.56,1.17,.143,-.092),(.73,.83,.123,-.086),(.91,.51,.102,-.081),(1.08,.24,.085,-.071),(1.22,.105,.064,-.060)],
'205452 33736C 52A298 7AB7AA D8D7AC 47918B 315F60 73A398 A4D9BC 476C63 426D5E 152B2C F0F1C6 305752',
None, (-1.08,.275,.066)),
'KelpEel': (
[(-2.56,.096,.055,-.112),(-2.44,.152,.142,-.168),(-2.25,.213,.218,-.205),(-2.03,.238,.252,-.209),(-1.76,.246,.271,-.219),(-1.48,.248,.262,-.222),(-1.16,.239,.242,-.202),(-.80,.229,.223,-.193),(-.42,.210,.211,-.181),(-.02,.190,.190,-.160),(.40,.171,.167,-.143),(.81,.149,.140,-.124),(1.20,.118,.111,-.101),(1.61,.093,.086,-.077),(1.96,.064,.061,-.055),(2.27,.039,.039,-.035),(2.55,.017,.019,-.017),(2.73,.008,.011,-.009)],
'354D44 4D7161 709477 8FAD89 C3CCA1 4D766B 345953 60907B B8BC7A 3E5C51 516D58 182C29 F0EAC1 314A40',
(.098,.030,.086,.111,.030,-.043),(-2.22,.036,.055)),
'Pufferfish': (
[(-1.41,.075,.020,-.155),(-1.32,.162,.172,-.253),(-1.22,.269,.325,-.353),(-1.08,.387,.474,-.487),(-.90,.505,.600,-.626),(-.70,.602,.699,-.738),(-.47,.668,.761,-.789),(-.22,.690,.777,-.815),(.04,.677,.750,-.792),(.28,.628,.694,-.738),(.51,.548,.604,-.640),(.70,.438,.492,-.511),(.88,.317,.359,-.377),(1.02,.207,.219,-.232),(1.13,.129,.131,-.147),(1.24,.085,.074,-.081)],
'847152 A49A61 BCB47C D1C397 ECE0B9 9BA278 747C63 B29665 C9B47D 8C7651 8C8156 262E24 F8EFD2 625537',
(.070,.040,.094,.115,.025,-.069),(-1.126,.129,.100)),
'Barracuda': (
[(-2.58,.100,.020,-.134),(-2.47,.139,.049,-.172),(-2.31,.168,.114,-.205),(-2.12,.192,.173,-.229),(-1.92,.235,.220,-.241),(-1.70,.261,.270,-.273),(-1.43,.292,.299,-.292),(-1.12,.301,.328,-.300),(-.79,.294,.321,-.286),(-.46,.272,.292,-.261),(-.09,.242,.245,-.224),(.29,.207,.193,-.185),(.64,.165,.151,-.143),(.97,.122,.115,-.110),(1.29,.087,.082,-.079),(1.56,.069,.058,-.057),(1.76,.067,.060,-.057)],
'334C60 587988 8BB1B2 A9C6BE DCE0C8 557D89 375965 7B9EA0 BBCC9C 3D5861 526B69 17262C ECF3DC 334953',
(.095,.041,.112,.172,.046,-.077),(-2.16,.065,.070)),
}
anchors,palette,mouth,eye=DES[species]
palkeys='back top jade gold cream tail tailshade fin spot gill socket eye spark mouth'.split()
PAL=dict(zip(palkeys,palette.split()))
def srgb(k):return tuple(int(PAL[k][i:i+2],16)/255 for i in (0,2,4))+(1,)

def torso_color(i,j,a):
    a=abs(a)
    y=(anchors[i][0]+anchors[i+1][0])*.5
    if species=='Clownfish':
        if any(lo<y<hi for lo,hi in [(-.95,-.68),(.15,.40),(1.04,1.20)]):
            return 'spot' if a<128 else 'cream'
        if any(lo<y<hi for lo,hi in [(-.99,-.95),(-.68,-.63),(.10,.15),(.40,.46),(1.00,1.04),(1.20,1.24)]):
            return 'gill'
    if species=='Angelfish' and any(lo<y<hi for lo,hi in [(-1.15,-1.09),(-.91,-.84),(-.17,.08),(.56,.76)]):
        return 'gill' if a<130 else 'tailshade'
    if species=='KelpEel' and a<104 and i in (4,5,8,9,12,15):
        return 'tailshade' if a<71 else 'top'
    if species=='Barracuda' and a<98 and i in (6,8,10,12):
        return 'top' if a<70 else 'jade'
    return 'back' if a<38 else 'top' if a<73 else 'jade' if a<103 else 'gold' if a<142 else 'cream'

geometry=helper[helper.index('def refine_mouth'):helper.index("if species=='Tuna':\n  fork")]
if mouth:
    geometry=geometry.replace('"MahiMahi":(.118,.031,.071,.115,.014,-.29),',repr(species)+':'+repr(mouth)+',')
else:
    geometry=geometry.replace("'Stingray'","'ReefRay'").replace('"Stingray"','"ReefRay"')
geometry=geometry.replace("('Stingray','Halibut')","('ReefRay','Halibut')")
geometry=geometry.replace("if (i in (1,4) and len(anchors)<15 and species not in ('Sturgeon','ArcticChar')):rr.append(tuple((a[j]+b[j])/2 for j in range(4)))","")
geometry=geometry.replace('[0,30,60,90,120,150,180,210,240,270,300,330]','list(range(0,360,36))').replace('aa[j]+15,360-aa[j]-15','aa[j]+18,360-aa[j]-18')
geometry=re.sub(r'^      co.append\(\(.*?\)\)$','      co.append(torso_color(i,j,a))',geometry,flags=re.M)
geometry=geometry.replace("col='spot',d=.013","col='spot',d=.008")
if species=='Walleye':
    geometry=geometry.replace("['eye']*8","['spot']*8")
    q=geometry.index("  patch(s,[(y-r*.35")
    q_end=geometry.index("\n",q)
    geometry=geometry[:q]+"""  patch(s,[(y+r*.39*cos(i*pi/4),q+r*.35*sin(i*pi/4)) for i in range(8)],'eye',.064)
  patch(s,[(y-r*.23,q+r*.27),(y-r*.06,q+r*.28),(y-r*.06,q+r*.12),(y-r*.23,q+r*.12)],'spark',.071)"""+geometry[q_end:]

geometry=geometry.replace('def refine_mouth(', 'def refine_ventral_mouth(',1)
geometry=geometry.replace('(.075,-1.27,.72)','(.057,-1.22,.62)')
mark=geometry.index('V=[]; F=[]; C=[]')
geometry=geometry[:mark]+(root/'mouth_profiles.py').read_text(encoding='utf-8-sig')+chr(10)*2+geometry[mark:]
exec(geometry)
def edge(pts,mid,w,col='tail'):
    zfin(pts,mid,w,col,'tailshade')
def cheek(ystart,ztop,yend,zbottom,width=.010):
    for s in (-1,1):line(s,(ystart,ztop),(yend,zbottom),width,'gill')
def spots(coords,col='spot'):
    for s in (-1,1):
        dots(s,coords,col,.010)
if species=='Salmon':
    fork(1.68,.73,.49,1,.92)
    edge([(-.97,.50),(-.72,.87),(-.47,.845),(-.25,.70),(-.07,.416),(-.58,.44)],(-.51,.617),.051)
    edge([(.66,.239),(.84,.392),(1.02,.365),(1.12,.145),(.81,.176)],(.87,.253),.032)
    paired(.35,-1.44,-.157,.76,.32,.235,'fin');paired(.29,-.13,-.22,.48,.22,.16,'tail');belly(.67,-.18,.63)
    cheek(-1.48,.194,-1.35,-.211)
    spots([(-1.15,.28,.039,.025,.2),(-.98,.37,.031,.025,.6),(-.86,.21,.044,.028,.15),(-.67,.326,.034,.024,.73),(-.49,.40,.030,.023,.1),(-.37,.239,.038,.025,.2),(-.21,.329,.031,.024,.24),(-.01,.247,.036,.021,.5),(.19,.295,.026,.020,.2),(.38,.173,.032,.018,.3),(.63,.156,.029,.017,.2)])
elif species=='Walleye':
    fork(1.58,.72,.48,1,.93)
    edge([(-1.12,.432),(-.95,.799),(-.82,.731),(-.70,.806),(-.53,.724),(-.37,.749),(-.18,.585),(-.06,.384),(-.68,.373)],(-.60,.566),.050)
    edge([(.10,.34),(.29,.62),(.48,.588),(.72,.372),(.98,.176),(.46,.251)],(.43,.399),.042)
    zfin([(1.99,-.257),(2.31,-.446),(2.225,-.270),(2.14,-.203),(2.07,-.238)],(2.176,-.282),.030,'spot')
    paired(.302,-1.40,-.139,.67,.31,.22,'fin');belly(.37,-.259,.65);cheek(-1.39,.19,-1.27,-.197)
    spots([(-1.09,.220,.046,.028,.1),(-.81,.28,.044,.025,.2),(-.48,.21,.062,.033,.5),(-.19,.216,.067,.034,.4),(.14,.158,.054,.031,.3),(.49,.093,.054,.028,.25)],'tailshade')
elif species=='Clownfish':
    # One closed tail. The dark edging is shared geometry, not overlapping trim.
    ts=[(1.27,.062,.045),(1.47,.197,.054),(1.68,.355,.053),(1.82,.410,.042),(1.94,.408,.029),(2.00,.297,.014)]
    tv=[];tf=[];tc=[]
    for y,h,w in ts:
        for i in range(8):
            a=i*pi/4;f=abs(cos(a))
            tv.append((w*sin(a),y+(.090*f if y>1.75 else .040*f),h*cos(a)))
    for j in range(len(ts)-1):
        for i in range(8):
            k=(i+1)%8
            tf.append((8*j+i,8*(j+1)+i,8*(j+1)+k,8*j+k));tc.append('gill' if j>=3 else 'tail')
    tf.extend([tuple(range(7,-1,-1)),tuple((len(ts)-1)*8+i for i in range(8))]);tc.extend(['tail','gill'])
    mesh(tv,tf,tc)
    edge([(-.75,.55),(-.67,.78),(-.52,.891),(-.28,.906),(-.02,.784),(.22,.601),(.44,.395),(-.11,.52)],(-.21,.68),.063)
    paired(.30,-1.02,-.153,.62,.28,.20,'fin');belly(.222,-.419,.56);cheek(-1.07,.182,-.99,-.241,.009)

elif species=='Angelfish':
    fan(1.20,.60,.43,.16)
    edge([(-.92,.578),(-.65,.982),(-.27,1.39),(.05,1.60),(.35,1.17),(.68,.635),(.96,.227),(.36,.491),(-.25,.639)],(.055,.865),.044)
    edge([(-.54,-.58),(-.28,-.941),(.00,-1.22),(.22,-1.37),(.52,-.914),(.91,-.241),(.35,-.421),(-.09,-.544)],(.226,-.713),.045,'fin')
    paired(.223,-.984,-.098,.56,.20,.22,'fin')
    for s in (-1,1):
        tube([(s*.13,-.88,-.466),(s*.17,-.72,-.80),(s*.21,-.44,-1.19),(s*.23,-.16,-1.38)],[.029,.021,.012,.006],5,'spot')
    cheek(-.99,.217,-.87,-.22)
elif species=='ReefRay':
    tube([(0,1.14,-.005),(0,1.45,-.007),(.072,1.80,.015),(.142,2.18,.060),(.187,2.54,.070),(.214,2.77,.064)],[.080,.060,.041,.026,.017,.009],7,'tailshade')
    for s in (-1,1):
        fin([(s*.22,.775,-.013),(s*.63,.784,.009),(s*.59,1.093,.021),(s*.16,1.35,.015)],(s*.364,1.021,.015),.044,(0,0,1),'tail')
    raymarks=[(-1.03,x,.056,.045,.33) for x in (-.67,-.46,.46,.67)]
    raymarks += [(-.71,x,.060,.058,.14) for x in (-1.11,-.88,-.62,.62,.88,1.11)]
    raymarks += [(-.37,x,.051,.057,.41) for x in (-1.53,-1.18,-.92,.92,1.18,1.53)]
    raymarks += [(-.06,x,.053,.058,.23) for x in (-1.78,-1.47,-1.13,.99,1.29,1.68)]
    raymarks += [(.31,x,.045,.049,.31) for x in (-1.27,-.95,.95,1.27)]
    dots(1,raymarks,'spot',.009)
elif species=='KelpEel':
    edge([(-1.73,.258),(-1.49,.408),(-.94,.395),(-.31,.338),(.26,.27),(.88,.213),(1.51,.146),(2.11,.100),(2.55,.054),(2.77,.005),(2.26,.012),(1.17,.091),(.16,.145),(-.98,.218)],(.24,.215),.041)
    edge([(.29,-.118),(.72,-.200),(1.25,-.171),(1.78,-.118),(2.20,-.075),(2.78,-.005),(2.10,-.017),(1.07,-.059),(.43,-.106)],(1.22,-.112),.034,'tail')
    paired(.205,-1.92,-.088,.51,.20,.127,'fin');cheek(-1.97,.103,-1.90,-.157,.009)
    spots([(-1.58,.067,.078,.029,.2),(-1.23,-.028,.084,.027,.24),(-.82,.09,.099,.029,.2),(-.46,-.057,.093,.029,.36),(.12,.064,.078,.026,.42),(.47,-.023,.074,.020,.31),(.93,.056,.070,.019,.2),(1.24,-.015,.062,.016,.33)])
elif species=='Pufferfish':
    fan(1.21,.56,.284,.04)
    edge([(.51,.58),(.68,.755),(.83,.677),(1.03,.312),(.75,.38)],(.78,.552),.048)
    paired(.443,-.926,-.079,.45,.29,.14);belly(.65,-.355,.39);cheek(-.93,.225,-.835,-.218,.011)
    for s in (-1,1):
        # Low, rounded quills in staggered rows rather than long spikes.
        pts=[(-.75,.38),(-.54,.515),(-.29,.40),(-.18,.557),(.08,.421),(.33,.35),(.53,.23),(-.61,-.14),(-.31,-.16),(-.01,-.18),(.28,-.11)]
        for i,(y,zz) in enumerate(pts):
            rc=.075 if i<7 else .067
            q=[surf(s,y+rc*cos(2*pi*j/5),zz+.82*rc*sin(2*pi*j/5),-.004) for j in range(5)]
            mid=surf(s,y,zz,.029 if i<7 else .023)
            if mid and all(q):fin(q,mid,.050,(s,0,0),'spot','tailshade')
elif species=='Barracuda':
    fork(1.73,.88,.61,.96,1.0)
    edge([(-.98,.291),(-.76,.681),(-.52,.524),(-.38,.313),(-.24,.252),(-.67,.273)],(-.622,.411),.043)
    edge([(.67,.146),(.89,.395),(1.11,.321),(1.36,.10),(.91,.116)],(.98,.234),.034)
    paired(.225,-1.85,-.116,.72,.32,.22,'fin');belly(.67,-.153,.69);cheek(-1.81,.107,-1.68,-.165)
    for s in (-1,1):
        for y in (-.95,-.54,-.13,.24,.61):
            patch(s,[(y-.088,.151),(y+.01,.155),(y+.096,.063),(y+.018,.019)],'tailshade',.009)

ey,eq,er=eye
if species=='ReefRay':
    face(-1,ey,-eq,er)
    face(1,ey,eq,er)
else:
    for side in (-1,1):face(side,ey,eq,er)

# Distance-based joints built around each fish's own anatomical proportions.
tail=template[template.index('# Build one mesh'):]
name=re.sub(r'(?<=[a-z])(?=[A-Z])',' ',species)
tail=tail.replace('MahiMahi',species).replace('Mahi Mahi',name).replace('Mahi matte',name+' matte').replace('MAHI VERIFIED',species+' VERIFIED')
head=min(v[1] for v in V); tip=max(v[1] for v in V); bodyend=anchors[-1][0]
split=max(ey+er+.20,head+(bodyend-head)*.29)
mid=split+(bodyend-split)*.47
aft=max(mid+.19,bodyend-(.65 if species=='KelpEel' else .21))
ranges=list(zip((head,split,mid,aft),(split,mid,aft,tip)))
bands=[(split-.15,split+.18),(mid-.32,mid+.33),(aft-.24,aft+.24)]
tail=re.sub(r'ranges=\[.*?\]; prev=None','ranges='+repr(ranges)+'; prev=None',tail,count=1)
tail=tail.replace('[(-1.37,-.91),(-.15,.64),(1.43,1.94)]',repr(bands))
tail=tail.replace('scene.cycles.samples=22','scene.cycles.samples=14').replace('scene.render.resolution_x=1400;scene.render.resolution_y=820','scene.render.resolution_x=1100;scene.render.resolution_y=720')
tail=tail.replace('cam.data.ortho_scale=6.65','cam.data.ortho_scale='+repr(max(5.92 if species=='Angelfish' else 4.55, (tip-head)*1.17)))
tail=tail.replace('location=(0,0,-.72)','location=(0,0,'+repr(min(-.72,min(v[2] for v in V)-.16))+')')
if species=='ReefRay':
    tail=tail.replace('cam.location=(10,-1.28,2.22)','cam.location=(3.5,-2.0,11)').replace('cam.data.ortho_scale='+repr(max(4.55,(tip-head)*1.17)),'cam.data.ortho_scale=7.45')
    tail=tail.replace("('Stingray','Halibut')","('ReefRay','Halibut')").replace('("Stingray","Halibut")','("ReefRay","Halibut")')
exec(tail)
