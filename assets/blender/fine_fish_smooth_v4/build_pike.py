# Pike pilot: wedge head, long shoulders, rear-set fins, mid-tone olive flank.
from pathlib import Path
import sys
root = Path(sys.argv[sys.argv.index('--')+1])
out = root / 'Pike'
out.mkdir(exist_ok=True)
template = (root/'blender_export_template.py').read_text(encoding='utf-8')
helper = (root/'rare_geometry_helpers.py').read_text(encoding='utf-8')
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from math import sin, cos, pi
exec(template.split('PAL=dict',1)[0].replace('out=Path(sys.argv[sys.argv.index("--")+1])',''))
species='Pike'
anchors=[
(-2.42,.127,.006,-.123),(-2.31,.163,.027,-.154),(-2.16,.191,.061,-.183),
(-1.99,.220,.122,-.216),(-1.79,.265,.200,-.250),(-1.58,.320,.295,-.302),
(-1.31,.371,.359,-.340),(-.99,.379,.390,-.365),(-.64,.363,.388,-.348),
(-.28,.323,.338,-.300),(.14,.280,.273,-.249),(.55,.215,.199,-.190),
(.92,.166,.143,-.139),(1.23,.117,.103,-.099),(1.54,.077,.072,-.071),(1.80,.069,.061,-.060)]
palkeys='back top jade gold cream tail tailshade fin spot gill socket eye spark mouth'.split()
PAL=dict(zip(palkeys,'374F3A 5C7550 758E54 9FA96A D8CEA5 688651 526A47 9B8755 D7D49A 4C6642 5C6947 172A20 FCEDC1 3B4534'.split()))
def srgb(k): return tuple(int(PAL[k][i:i+2],16)/255 for i in (0,2,4))+(1,)
geometry=helper[helper.index('def refine_mouth'):helper.index("if species=='Tuna':\n  fork")]
geometry=geometry.replace('"MahiMahi":(.118,.031,.071,.115,.014,-.29),','"Pike":(.128,.028,.091,.134,.025,-.059),')
geometry=geometry.replace('[0,30,60,90,120,150,180,210,240,270,300,330]','list(range(0,360,36))').replace('aa[j]+15,360-aa[j]-15','aa[j]+18,360-aa[j]-18')
geometry=geometry.replace("col='spot',d=.013","col='spot',d=.008")
geometry=geometry.replace('def refine_mouth(', 'def refine_ventral_mouth(',1)
mark=geometry.index('V=[]; F=[]; C=[]')
geometry=geometry[:mark]+(root/'mouth_profiles.py').read_text(encoding='utf-8-sig')+chr(10)*2+geometry[mark:]
exec(geometry)
fork(1.78,.78,.43,.96,.92)
zfin([(.63,.173),(.84,.365),(1.08,.467),(1.35,.334),(1.61,.110),(1.13,.102)],(1.115,.248),.051,'tail','tailshade')
belly(.69,-.160,.76)
paired(.267,-1.69,-.185,.69,.30,.22,'fin')
paired(.274,-.61,-.215,.51,.22,.15,'fin')
for s in (-1,1):
    face(s,-1.905,.067,.076)
    line(s,(-1.66,.142),(-1.56,-.204),.012,'gill')
    dots(s,[(-1.19,.131,.068,.031,.2),(-1.02,-.018,.092,.039,.2),(-.86,.169,.073,.032,.4),
            (-.70,.041,.095,.040,.15),(-.52,.179,.078,.033,.35),(-.38,-.077,.086,.031,.3),
            (-.15,.051,.097,.038,.32),(.01,.168,.063,.025,.15),(.22,-.056,.071,.036,.25),
            (.40,.063,.076,.033,.2),(.69,.026,.058,.026,.15),(.93,.045,.048,.020,.21)])
tail=template[template.index('# Build one mesh'):]
tail=tail.replace('MahiMahi',species).replace('Mahi Mahi',species).replace('Mahi matte','Pike matte')
tail=tail.replace("ranges=[(-2.02,-1.18),(-1.18,.26),(.26,1.63),(1.63,2.58)]","ranges=[(-2.46,-1.47),(-1.47,.13),(.13,1.54),(1.54,2.56)]")
tail=tail.replace('scene.cycles.samples=22','scene.cycles.samples=12')
tail=tail.replace('MAHI VERIFIED','PIKE VERIFIED')
exec(tail)
