from pathlib import Path
import sys,re
from math import sin,cos,pi
from mathutils import Vector
from mathutils.bvhtree import BVHTree
args=sys.argv[sys.argv.index('--')+1:]
root=Path(args[0]); species=args[1]; out=root/species;out.mkdir(exist_ok=True)
template=(root/'blender_export_template.py').read_text(encoding='utf-8')
helper=(root/'rare_geometry_helpers.py').read_text(encoding='utf-8')
mouth=(root/'mouth_profiles.py').read_text(encoding='utf-8')
exec(template.split('PAL=dict',1)[0].replace('out=Path(sys.argv[sys.argv.index("--")+1])',''))
# y along body; width; dorsal and ventral silhouettes. Baked matte color roles follow.
D={
'Marlin':(
[(-3.46,.015,.021,-.014),(-3.07,.033,.031,-.024),(-2.71,.055,.052,-.044),(-2.41,.099,.105,-.092),(-2.19,.165,.221,-.168),(-1.96,.238,.344,-.260),(-1.68,.338,.500,-.375),(-1.34,.432,.637,-.459),(-.96,.480,.697,-.490),(-.55,.468,.660,-.462),(-.13,.399,.531,-.392),(.31,.323,.401,-.319),(.73,.251,.293,-.248),(1.13,.180,.194,-.163),(1.48,.101,.109,-.096),(1.73,.068,.069,-.066),(1.89,.062,.058,-.059)],
'263951 3A5F90 6498BA 9CC0C9 D9E4D7 355E8A 294469 7AABBE B4D5DB 3D627F 48586A 182838 EEF4E3 416283',(-2.13,.094,.060)),
'Sailfish':(
[(-3.13,.012,.019,-.014),(-2.76,.030,.029,-.021),(-2.44,.056,.057,-.043),(-2.18,.111,.133,-.103),(-1.92,.186,.250,-.177),(-1.68,.267,.385,-.244),(-1.37,.344,.476,-.317),(-1.05,.385,.512,-.352),(-.71,.375,.500,-.347),(-.32,.343,.430,-.312),(.07,.289,.357,-.268),(.43,.230,.280,-.211),(.79,.176,.206,-.167),(1.12,.113,.116,-.107),(1.43,.074,.074,-.069),(1.65,.057,.059,-.055),(1.81,.054,.050,-.049)],
'30385D 444F85 6576A7 A1B6CB DCE1D7 475BAB 36467A 738DD0 A3CBE3 495C86 4C567A 172438 F5F1E2 4B537C',(-1.90,.165,.073)),
'MantaRay':(
[(-1.69,.084,.051,-.028),(-1.58,.271,.104,-.051),(-1.39,.544,.164,-.086),(-1.17,.856,.224,-.121),(-.93,1.190,.253,-.143),(-.68,1.530,.268,-.162),(-.38,1.890,.274,-.165),(-.13,2.230,.271,-.157),(.11,2.570,.235,-.135),(.33,2.770,.203,-.108),(.56,2.210,.161,-.101),(.78,1.53,.129,-.096),(1.00,1.02,.108,-.085),(1.19,.673,.092,-.072),(1.39,.356,.072,-.061),(1.60,.141,.049,-.046)],
'293A56 425772 637896 9DAEB9 DFE2D1 4A647B 34495F 8096A5 9BB9BE 677C8B 465873 192A38 F0EAD9 566578',(-1.24,.442,.064)),
'Hammerhead':(
[(-2.595,.655,.035,-.042),(-2.55,.747,.054,-.052),(-2.47,.789,.066,-.061),(-2.36,.784,.071,-.068),(-2.27,.724,.078,-.083),(-2.18,.594,.094,-.104),(-2.085,.427,.119,-.129),(-1.99,.330,.151,-.159),(-1.89,.319,.199,-.190),(-1.77,.330,.249,-.217),(-1.60,.350,.303,-.246),(-1.44,.372,.352,-.276),(-1.24,.389,.393,-.303),(-.98,.393,.418,-.326),(-.70,.381,.421,-.319),(-.42,.352,.395,-.301),(-.14,.323,.363,-.277),(.15,.287,.318,-.244),(.43,.243,.264,-.210),(.69,.199,.213,-.175),(.93,.158,.165,-.140),(1.17,.123,.125,-.111),(1.4,.094,.094,-.085),(1.6,.074,.069,-.065),(1.78,.060,.053,-.052),(1.88,.055,.049,-.047)],
'455551 687771 87938A B9BDB0 DFE1D1 5F6F67 394B46 6C7D72 9DA59A 5B645E 566460 182622 E9E9D8 80877D',(-2.39,.019,.043)),
'Oarfish':(
[(-2.39,.067,.060,-.108),(-2.26,.129,.175,-.180),(-2.12,.177,.291,-.245),(-1.93,.187,.377,-.295),(-1.69,.181,.412,-.325),(-1.40,.164,.392,-.307),(-1.09,.149,.362,-.278),(-.74,.132,.314,-.248),(-.39,.118,.269,-.222),(.01,.100,.232,-.194),(.41,.089,.191,-.159),(.84,.073,.151,-.120),(1.27,.057,.112,-.091),(1.69,.041,.088,-.066),(2.09,.024,.058,-.045),(2.45,.013,.035,-.028),(2.78,.008,.016,-.012),(2.99,.006,.009,-.006)],
'60758B 8DA1AD B5C3C4 CED9CD EDDFC5 C36367 8D485B D67A72 526C80 687E88 627685 192A35 FLFFEF 546978'.replace('FLFFEF','F8F4DF'),(-2.13,.111,.073)),
'StormEel':(
[(-2.60,.105,.058,-.123),(-2.48,.167,.162,-.183),(-2.29,.227,.247,-.241),(-2.07,.248,.302,-.258),(-1.82,.261,.311,-.257),(-1.52,.249,.284,-.241),(-1.18,.238,.257,-.234),(-.81,.230,.236,-.216),(-.42,.212,.223,-.200),(-.01,.194,.193,-.183),(.41,.170,.166,-.151),(.83,.146,.137,-.124),(1.23,.120,.110,-.106),(1.63,.083,.076,-.072),(2.04,.057,.052,-.049),(2.43,.032,.034,-.025),(2.77,.014,.014,-.010),(2.98,.007,.008,-.006)],
'323648 4A5275 616A90 7C8EA5 B7B8AD 555B83 43466F 646D9D 9DDCD7 444C70 566581 192433 F6EEC9 435270',(-2.18,.090,.066)),
'PearlShark':(
[(-2.59,.052,.018,-.088),(-2.47,.143,.081,-.149),(-2.31,.224,.152,-.218),(-2.11,.295,.252,-.280),(-1.86,.362,.332,-.359),(-1.59,.410,.416,-.408),(-1.28,.465,.492,-.440),(-.94,.471,.515,-.447),(-.59,.442,.479,-.422),(-.23,.395,.425,-.381),(.16,.337,.366,-.321),(.56,.267,.292,-.253),(.94,.191,.204,-.181),(1.29,.128,.128,-.118),(1.57,.082,.077,-.070),(1.77,.063,.061,-.056),(1.91,.060,.051,-.049)],
'536779 778FA3 9DB7C0 B6C7C8 E6E2CE 859EAD 5F788D ACC1BB DBDAD0 667E8B 6F8593 1C2B34 F7F2D8 60777B',(-2.04,.100,.064)),
'GiantGrouper':(
[(-1.95,.175,.100,-.220),(-1.82,.298,.259,-.354),(-1.63,.412,.431,-.480),(-1.40,.498,.568,-.574),(-1.14,.579,.690,-.639),(-.84,.613,.749,-.686),(-.52,.615,.766,-.694),(-.18,.591,.732,-.645),(.15,.526,.660,-.563),(.44,.447,.542,-.472),(.70,.367,.423,-.377),(.93,.285,.300,-.277),(1.15,.205,.218,-.207),(1.35,.146,.153,-.140),(1.53,.107,.094,-.090),(1.70,.094,.076,-.073)],
'505849 69715A 849072 A7A686 D0C298 777F65 576555 8F926D B8B285 626956 68735D 1D2E28 F2ECD1 595F48',(-1.58,.200,.101)),
'Anglerfish':(
[(-1.74,.145,.018,-.219),(-1.62,.296,.140,-.420),(-1.46,.433,.327,-.570),(-1.25,.511,.512,-.683),(-.99,.594,.613,-.770),(-.70,.634,.684,-.811),(-.38,.650,.694,-.779),(-.09,.617,.627,-.689),(.19,.549,.556,-.597),(.44,.473,.473,-.493),(.67,.380,.382,-.377),(.89,.284,.289,-.275),(1.09,.208,.202,-.191),(1.27,.145,.130,-.132),(1.44,.103,.081,-.078),(1.57,.081,.066,-.063)],
'384553 49566A 657182 8A8192 B8A597 6A6C85 454E69 877A91 E9C77C 596477 60667C 152429 F9E5B1 61566B',(-1.415,.156,.096)),
}
anchors,palette,eye=D[species]
keys='back top jade gold cream tail tailshade fin spot gill socket eye spark mouth'.split()
PAL=dict(zip(keys,palette.split()))
def srgb(k):return tuple(int(PAL[k][i:i+2],16)/255 for i in (0,2,4))+(1,)
def torso_color(i,j,a):
    if species=='Marlin' and i in (7,9,11,13) and 50<a<113:
        return 'top' if a<69 else 'jade' if a>92 else 'fin'
    if species=='Sailfish' and a<98 and 8<=i<=14 and i%2==0:
        return 'top' if a<70 else 'gold'
    if species=='StormEel' and 3<i<15 and i%4<2 and a<109:
        return 'tailshade' if a<73 else 'top'
    if species=='GiantGrouper' and 3<=i<=12 and 48<a<107:
        # Varied moss islands on curved torso faces, not raised decals.
        flank=(j<5); k=(i*3+2*j+(0 if flank else 1))%11
        if k<3:return 'tailshade'
        if k in (5,9):return 'spot' if i in (5,9,11) else 'fin'
    if species=='Oarfish' and 58<a<120:return 'jade' if a<95 else 'gold'
    return 'back' if a<38 else 'top' if a<73 else 'jade' if a<103 else 'gold' if a<142 else 'cream'
geometry=helper[helper.index('def refine_mouth'):helper.index("if species=='Tuna':\n  fork")]
marker=geometry.index('V=[]; F=[]; C=[]')
mouth=mouth.replace('ReefRay','MantaRay')
mouth=mouth.replace("reach,level,jaw,leng,dark=LIP_ART[species]",'''arts={'Marlin':(.046,.40,.002,.10,.07),'Sailfish':(.048,.40,.002,.10,.07),
 'Hammerhead':(.063,.37,.001,.10,.10),'Oarfish':(.059,.45,-.005,.69,.50),
 'StormEel':(.087,.40,.008,.91,.54),'PearlShark':(.077,.33,.007,.10,.10),
 'GiantGrouper':(.085,.39,.012,.93,.55),'Anglerfish':(.073,.35,.015,.96,.50)}
    reach,level,jaw,leng,dark=arts[species]''')
mouth=mouth.replace("if i in (2,7) and (leng>=.80 or j>0):base='mouth'","if i in (2,7) and (leng>=.80 or (leng>=.5 and j>0)):base='mouth'")
mouth=mouth.replace("'mouth' if i in (2,7) else","'mouth' if i in (2,7) and leng>=.5 else")
mouth=mouth.replace("if species=='MantaRay':rings=(rings[0],rings[2])","if species=='MantaRay':rings=(rings[0],rings[2])")
geometry=mouth+'\n'+geometry[marker:]
if species=='Hammerhead':
    geometry=geometry.replace('def refine_mouth(', 'def original_fish_mouth(',1)
    anchor=geometry.index('V=[]; F=[]; C=[]')
    geometry=geometry[:anchor]+(root/'hammerhead_geometry.py').read_text(encoding='utf-8-sig')+chr(10)*2+geometry[anchor:]

geometry=geometry.replace("('Stingray','Halibut')","('MantaRay','Halibut')")
geometry=geometry.replace("if (i in (1,4) and len(anchors)<15 and species not in ('Sturgeon','ArcticChar')):rr.append(tuple((a[j]+b[j])/2 for j in range(4)))","")
rings=32 if species=='Hammerhead' else 10
geometry=geometry.replace('[0,30,60,90,120,150,180,210,240,270,300,330]',repr([i*360/rings for i in range(rings)])).replace('aa[j]+15,360-aa[j]-15','aa[j]+180/rings,360-aa[j]-180/rings')
if species=='Hammerhead':
    geometry=geometry.replace('v.append((x,y,z))','v.append(hammer_section(x,y,z,w))',1)
geometry=re.sub(r'^      co.append\(\(.*?\)\)$','      co.append(torso_color(i,j,a))',geometry,flags=re.M)
geometry=geometry.replace("if species=='MorayEel':x+=.17*max(0,(y+1.6)/4.3)*sin(y*1.9)","if species=='StormEel':x+=.14*max(0,(y+1.4)/4.4)*sin(y*1.95)")
geometry=geometry.replace("col='spot',d=.013","col='spot',d=.008")
geometry=geometry.replace("b=tangent.cross(Vector((0,0,1))).normalized(); c=tangent.cross(b).normalized()","b=tangent.cross(Vector((1,0,0)) if abs(tangent.z)>.88 else Vector((0,0,1))).normalized(); c=tangent.cross(b).normalized()")
exec(geometry)

def edge(pts,mid,w=.042,c='tail'):
    zfin(pts,mid,w,c,'tailshade')
def cheeks(y,z,yy,zz):
    for s in (-1,1):line(s,(y,z),(yy,zz),.010,'gill',.009)
def specks(coords,col='spot'):
    for s in (-1,1):dots(s,coords,col,.010)
def ribbon(profile,c='tail',secondary='tailshade'):
    # Closed, lightly cambered fin ribbon in axial sections.
    vv=[];ff=[];cc=[]
    for p in profile:
        y,lo,hi,*offset=p; x=offset[0] if offset else 0
        w=.019 if hi-lo>.12 else .011
        vv.extend([(x-w,y,lo),(x+w,y,lo),(x+w*.62,y,hi),(x-w*.62,y,hi)])
    for i in range(len(profile)-1):
        for k in range(4):
            j=(k+1)%4
            ff.append((4*i+k,4*(i+1)+k,4*(i+1)+j,4*i+j))
            cc.append(secondary if k==0 or (i%3==1 and k!=2 and species!='Sailfish') else ('fin' if species=='Sailfish' and i in (2,7) else c))
    end=(len(profile)-1)*4
    ff.extend([(0,1,2,3),(end+3,end+2,end+1,end)]);cc.extend([secondary,c])
    mesh(vv,ff,cc)
def bulb(x,y,z,rad):
    n=7; verts=[(x,y,z+rad)]
    for t,w in ((.49,.77),(-.28,.95),(-.73,.56)):
        verts.extend((x+rad*w*cos(2*pi*k/n),y+rad*w*sin(2*pi*k/n),z+rad*t) for k in range(n))
    last=len(verts);verts.append((x,y,z-rad*.91))
    faces=[];cs=[]
    for i in range(n):
        j=(i+1)%n
        faces.append((0,1+i,1+j));cs.append('spark')
        for l in range(2):
            k=1+l*n;faces.append((k+i,k+n+i,k+n+j,k+j));cs.append('spot' if l==0 else 'fin')
        faces.append((1+2*n+i,last,1+2*n+j));cs.append('fin')
    mesh(verts,faces,cs)

if species=='Marlin':
    fork(1.87,1.04,.73,1.08,.96,.050)
    edge([(-1.41,.556),(-1.23,.929),(-1.12,.987),(-.99,.857),(-.68,.688),(-.18,.555),(.06,.448),(-.43,.465)],(-.82,.660),.055)
    edge([(.59,.311),(.80,.472),(1.08,.236),(1.34,.123),(.90,.199)],(.92,.31),.030)
    paired(.354,-1.68,-.177,1.0,.43,.32,'fin');belly(.49,-.279,.57)
    cheeks(-1.83,.25,-1.66,-.193)
    for s in (-1,1):
        line(s,(-2.43,-.054),(-2.23,-.069),.008,'mouth',.009)
elif species=='Sailfish':
    fork(1.78,.97,.64,1.05,.97)
    ribbon([(-1.43,.433,.536),(-1.32,.474,1.04),(-1.13,.490,1.435),(-.88,.477,1.638),(-.62,.445,1.566),(-.35,.407,1.434),(-.06,.362,1.242),(.24,.292,1.002),(.54,.230,.855),(.83,.162,.657),(1.13,.110,.465),(1.43,.065,.256),(1.63,.050,.117)],'tail','tailshade')
    paired(.270,-1.61,-.149,.96,.42,.31,'fin');belly(.57,-.231,.56)
    for s in (-1,1):
        tube([(s*.16,-1.25,-.267),(s*.25,-.96,-.394),(s*.31,-.54,-.483),(s*.33,-.18,-.465)],[.022,.018,.012,.005],5,'tail')
        line(s,(-2.23,-.045),(-1.98,-.051),.008,'mouth',.009)
    specks([(-1.15,.194,.035,.027,.1),(-.86,.207,.041,.025,.5),(-.51,.153,.050,.030,.2),(-.21,.176,.043,.022,.8),(.08,.089,.053,.026,.2),(.44,.109,.037,.020,.1)])
elif species=='MantaRay':
    tube([(0,1.51,-.009),(.014,1.81,-.004),(.087,2.20,.023),(.170,2.65,.049),(.245,3.02,.035),(.32,3.33,.014)],[.065,.052,.037,.025,.013,.007],6,'tailshade')
    for s in (-1,1):
        tube([(s*.20,-1.40,-.012),(s*.34,-1.57,-.022),(s*.42,-1.79,.012),(s*.507,-1.96,.072),(s*.46,-2.04,.108)],[.103,.100,.084,.062,.031],7,'tail')
        fin([(s*.175,1.09,-.014),(s*.58,1.121,.018),(s*.56,1.43,.034),(s*.13,1.56,.014)],(s*.372,1.28,.020),.036,(0,0,1),'tail')
        face(s,eye[0],s*eye[1],eye[2])
    dots(1,[(-.86,x,.037,.038,.33) for x in(-.70,.70)]
           +[(-.36,x,.062,.057,.17) for x in(-1.51,-1.27,-1.05,1.05,1.27,1.51)]
           +[(.10,x,.069,.063,.39) for x in(-1.87,-1.62,1.62,1.87)]
           +[(.53,x,.044,.044,.29) for x in(-1.65,-1.33,1.33,1.65)],'spot',.010)
elif species=='Hammerhead':
    # Asymmetric shark tail: a long notched upper lobe and shorter lower lobe.
    edge([(1.735,.040),(1.885,.152),(1.990,.374),(2.102,.627),(2.249,.842),(2.436,1.038),(2.496,1.061),(2.515,1.001),(2.462,.847),(2.384,.724),(2.339,.745),(2.320,.612),(2.212,.421),(2.141,.210),(2.147,-.067),(1.943,-.126),(1.735,-.040)],(2.121,.262),.065)
    edge([(1.836,.040),(2.088,-.016),(2.215,-.201),(2.318,-.454),(2.378,-.595),(2.340,-.637),(2.241,-.581),(2.084,-.472),(1.965,-.376),(1.902,-.233),(1.771,-.052)],(2.036,-.227),.060)
    edge([(-1.29,.352),(-1.10,.642),(-.944,.968),(-.805,1.198),(-.751,1.215),(-.713,1.160),(-.702,1.055),(-.675,.854),(-.592,.654),(-.451,.515),(-.211,.388),(-.573,.374)],(-.735,.585),.048)
    edge([(.74,.214),(.92,.391),(1.12,.264),(1.36,.134),(.94,.166)],(1.02,.248),.031)
    for side in (-1,1):
        profile=[(.277,-1.56,-.125),(.53,-1.40,-.17),(.79,-1.19,-.234),(.99,-.88,-.292),(.96,-.83,-.318),(.73,-.91,-.313),(.52,-1.006,-.273),(.33,-1.231,-.199),(.283,-1.30,-.156)]
        fin([(side*x,y,z) for x,y,z in profile],(side*.537,-1.22,-.204),.030,(side*.31,0,-.95),'fin','tailshade')
    paired(.197,.22,-.161,.44,.245,.098,'fin')
    belly(.72,-.114,.53)
    for s in (-1,1):
        for k in range(5):
            y=-1.803+k*.068
            line(s,(y,.079-k*.010),(y+.033,-.111+k*.006),.006,'gill',.005)
    paint_ventral_crease()
elif species=='Oarfish':
    ribbon([(-2.11,.259,.624),(-1.89,.343,.726),(-1.62,.371,.616),(-1.34,.351,.494),(-.96,.313,.459),(-.56,.263,.394),(-.13,.225,.351),(.29,.183,.296),(.72,.142,.247),(1.14,.105,.198),(1.56,.078,.152),(1.98,.053,.115),(2.35,.032,.076),(2.69,.014,.046),(2.98,.007,.015)])
    for j,(yy,zz) in enumerate([(-2.35,.93),(-2.16,1.08),(-1.85,.99)]):
        tube([(0,-2.11+j*.058,.308+j*.039),(0,-2.183+j*.095,.585+j*.09),
              (.019,yy,zz)],[.024,.016,.005],5,'fin')
    for s in (-1,1):
        tube([(s*.074,-1.95,-.162),(s*.134,-1.776,-.462),(s*.162,-1.430,-.767),(s*.169,-1.136,-.853)],[.029,.024,.018,.006],6,'fin')
    specks([(-1.57,.061,.055,.032,.2),(-.78,-.039,.060,.027,.2),(.10,.049,.055,.024,.3),(1.12,-.008,.039,.016,.43)])
elif species=='StormEel':
    def ec(y):return .14*max(0,(y+1.4)/4.4)*sin(y*1.95)
    rr=[(-1.92,.266,.329),(-1.66,.264,.443),(-1.29,.237,.419),(-.92,.201,.418),(-.53,.185,.352),(-.12,.158,.330),(.30,.139,.279),(.70,.117,.242),(1.09,.097,.189),(1.49,.065,.142),(1.88,.049,.106),(2.24,.031,.076),(2.61,.013,.045),(2.95,.003,.011)]
    ribbon([(*a,ec(a[0])) for a in rr],'tail','tailshade')
    edge([(.41,-.13),(.79,-.215),(1.36,-.166),(1.90,-.123),(2.47,-.060),(2.96,-.004),(2.32,-.018),(1.34,-.078),(.55,-.111)],(1.44,-.11),.031)
    cheek_y=-1.99;cheeks(cheek_y,.13,-1.90,-.152)
    for s in (-1,1):
        for y,q,k in [(-1.59,.108,1),(-.98,.075,-1),(-.43,.080,1),(.14,.065,-1),(.74,.059,1),(1.28,.041,-1),(1.75,.025,1),(2.17,.015,-1)]:
            patch(s,[(y-.146,q*.92*k),(y-.004,-q*.24*k),(y+.008,q*.21*k),(y+.153,-q*.62*k),
                     (y-.015,-q*.17*k),(y-.032,-q*.53*k)],'spot',.011)
elif species=='PearlShark':
    fork(1.86,.94,.66,1.41,.77)
    edge([(-1.10,.469),(-.82,1.161),(-.67,1.063),(-.46,.749),(-.106,.426),(-.53,.376)],(-.605,.658),.061)
    edge([(.78,.224),(1.03,.419),(1.19,.347),(1.48,.118),(1.12,.138)],(1.12,.225),.037)
    paired(.365,-1.70,-.192,1.22,.77,.325,'fin');belly(.56,-.254,.58)
    for s in (-1,1):
        for y in (-1.70,-1.62,-1.54,-1.46,-1.38):
            line(s,(y,.091),(y+.044,-.138),.0075,'gill',.010)
        line(s,(-2.32,-.129),(-2.05,-.167),.008,'mouth',.010)
    specks([(-.72,.206,.049,.027,.1),(-.42,.161,.058,.035,.32),(-.14,.209,.047,.030,.33),(.14,.172,.047,.027,.4),(.47,.149,.044,.025,.13),(.80,.080,.038,.020,.27)],'spot')
elif species=='GiantGrouper':
    fan(1.68,.76,.443,.04)
    edge([(-1.12,.632),(-.91,.948),(-.79,.872),(-.59,.977),(-.46,.893),(-.28,.940),(.015,.772),(.31,.605),(.58,.429),(.80,.305),(.21,.517),(-.46,.664)],(-.37,.738),.057)
    paired(.485,-1.26,-.260,.87,.47,.29,'fin');paired(.400,-.48,-.405,.56,.29,.20,'tail');belly(.41,-.431,.67)
    cheeks(-1.29,.259,-1.15,-.285)
    # Body markings are integrated by torso_color; a few shoulder spots break the edge.
    specks([(-1.01,.271,.057,.036,.25),(-.64,.349,.063,.039,.6),(-.26,.235,.074,.043,.24),(.21,.342,.051,.040,.5),(.57,.195,.053,.033,.17)],'spot')
elif species=='Anglerfish':
    fan(1.54,.59,.32,.07)
    edge([(-.59,.663),(-.39,.932),(-.19,.848),(.03,.905),(.28,.734),(.52,.444),(.14,.496)],(-.04,.683),.054)
    paired(.423,-1.103,-.307,.66,.40,.26,'fin');belly(.38,-.451,.55)
    cheeks(-1.27,.186,-1.15,-.361)
    tube([(0,-1.21,.499),(.014,-1.275,.755),(.036,-1.43,.932),(.062,-1.65,1.010),(.089,-1.855,.977),(.106,-1.981,.885),(.117,-2.009,.786)],[.057,.046,.037,.031,.025,.019,.016],7,'fin')
    bulb(.117,-2.008,.712,.113)
    specks([(-1.09,.297,.049,.043,.3),(-.90,.384,.059,.047,.8),(-.70,.218,.060,.049,.6),(-.52,.348,.065,.052,.5),(-.36,.164,.052,.045,.11),(-.10,.281,.057,.044,.27),(.17,.344,.061,.039,.66),(.25,.150,.057,.041,.26),(.55,.209,.047,.039,.32)],'tail')

if species=='Hammerhead':
    for side in (-1,1): hammer_eye(side,*eye)
elif species!='MantaRay':
    for side in (-1,1):face(side,*eye)
# Sweep whole assemblies, including markings and fin bases, not just the skin.
if species=='MantaRay':
    V=[(x,y+.22*(abs(x)/2.77)**1.75,z+.22*max(0,(abs(x)-.8)/1.97)**1.55) for x,y,z in V]
elif species=='Oarfish':
    V=[(x+.24*max(0,(y+1.05)/4.15)*sin((y+.34)*1.79),y,z+.06*max(0,(y+.5)/3.6)*sin(y*1.15)) for x,y,z in V]
elif species=='StormEel':
    V=[(x+.18*max(0,(y+.87)/4.)*sin((y-.35)*2.3),y,z+.05*max(0,(y+.8)/3.8)*sin(y*1.72)) for x,y,z in V]
tail=template[template.index('# Build one mesh'):]
name=re.sub(r'(?<=[a-z])(?=[A-Z])',' ',species)
tail=tail.replace('MahiMahi',species).replace('Mahi Mahi',name).replace('Mahi matte',name+' matte').replace('MAHI VERIFIED',species+' VERIFIED')
head=min(v[1] for v in V);tip=max(v[1] for v in V);bodyend=anchors[-1][0]
split=max(eye[0]+eye[2]+.23,head+(bodyend-head)*.32)
mid=split+(bodyend-split)*.48
aft=max(mid+.18,bodyend-(.70 if species in ('Oarfish','StormEel') else .22))
ranges=list(zip((head,split,mid,aft),(split,mid,aft,tip)))
bands=[(split-.12,split+.18),(mid-.31,mid+.32),(aft-.22,aft+.22)]
tail=re.sub(r'ranges=\[.*?\]; prev=None','ranges='+repr(ranges)+'; prev=None',tail,count=1)
tail=tail.replace('[(-1.37,-.91),(-.15,.64),(1.43,1.94)]',repr(bands))
tail=tail.replace('scene.cycles.samples=22','scene.cycles.samples=12').replace('scene.render.resolution_x=1400;scene.render.resolution_y=820','scene.render.resolution_x=1100;scene.render.resolution_y=720')
span=max(4.8,(tip-head)*1.20)
if species in ('MantaRay','Hammerhead','Anglerfish'):
    cams={'MantaRay':((3.0,-3.5,10.8),(0,.14,.04),8.60),'Hammerhead':((10,-3.8,4.4),(0,-.07,.04),5.85),'Anglerfish':((9.3,-2.6,2.8),(0,-.17,.12),5.57)}
    cam,pivot,span=cams[species]
    tail=tail.replace('cam.location=(10,-1.28,2.22)','cam.location='+repr(cam)).replace('Vector((0,.22,.02))','Vector('+repr(pivot)+')')
tail=tail.replace('cam.data.ortho_scale=6.65','cam.data.ortho_scale='+repr(span))
tail=tail.replace('location=(0,0,-.72)','location=(0,0,'+repr(min(-.72,min(v[2] for v in V)-.15))+')')
tail=tail.replace("('Stingray','Halibut')","('MantaRay','Halibut','Hammerhead')")
if species in ('Marlin','Sailfish'):
    tail=tail.replace("target_y= -1.48 if fish_type=='Swordfish' else (-.91 if flat_front else -1.28)","target_y=-2.08")
if species=='Hammerhead':
    tail=tail.replace("stats['triangles']<900","stats['triangles']<2400")
    tail=tail.replace('cam.location=(4.4,-8.5,1.30)','cam.location=(4,-7,4.4)').replace("target_y= -1.48 if fish_type=='Swordfish' else (-.91 if flat_front else -1.28)","target_y=-1.96")
    tail=tail.replace('bpy.ops.wm.read_factory_settings(use_empty=True)','''
ground.hide_render=False
cam.location=(0,0,12)
cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=5.80
cam.rotation_euler.rotate_axis('Z',1.57079632679)
scene.render.resolution_x=1100;scene.render.resolution_y=560
scene.render.filepath=str(out/'Hammerhead - Dorsal QA.png')
bpy.ops.render.render(write_still=True)
cam.location=(12,0,.03)
cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=5.80
scene.render.filepath=str(out/'Hammerhead - Side QA.png')
bpy.ops.render.render(write_still=True)
ground.hide_render=True
cam.location=(0,0,-12)
cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
cam.rotation_euler.rotate_axis('Z',1.57079632679)
scene.render.filepath=str(out/'Hammerhead - Underside QA.png')
bpy.ops.render.render(write_still=True)
cam.location=(5.2,-6.9,2.05)
target=Vector((0,-2.17,.01))
cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=2.43
scene.render.resolution_x=960;scene.render.resolution_y=600
scene.render.filepath=str(out/'Hammerhead - Rounded Lobe QA.png')
bpy.ops.render.render(write_still=True)
bpy.ops.wm.read_factory_settings(use_empty=True)''',1)
exec(tail)
