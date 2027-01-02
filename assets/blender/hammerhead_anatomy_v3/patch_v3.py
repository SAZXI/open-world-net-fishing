from pathlib import Path
p=Path('build_double_rare.py')
s=p.read_text(encoding='utf-8')
a=s.index("'Hammerhead':(");b=s.index("'Oarfish':(",a)
s=s[:a]+"""'Hammerhead':(
[(-2.595,.655,.035,-.042),(-2.55,.747,.054,-.052),(-2.47,.789,.066,-.061),(-2.36,.784,.071,-.068),(-2.27,.724,.078,-.083),(-2.18,.594,.094,-.104),(-2.085,.427,.119,-.129),(-1.99,.330,.151,-.159),(-1.89,.319,.199,-.190),(-1.77,.330,.249,-.217),(-1.60,.350,.303,-.246),(-1.44,.372,.352,-.276),(-1.24,.389,.393,-.303),(-.98,.393,.418,-.326),(-.70,.381,.421,-.319),(-.42,.352,.395,-.301),(-.14,.323,.363,-.277),(.15,.287,.318,-.244),(.43,.243,.264,-.210),(.69,.199,.213,-.175),(.93,.158,.165,-.140),(1.17,.123,.125,-.111),(1.4,.094,.094,-.085),(1.6,.074,.069,-.065),(1.78,.060,.053,-.052),(1.88,.055,.049,-.047)],
'455551 687771 87938A B9BDB0 DFE1D1 5F6F67 394B46 6C7D72 9DA59A 5B645E 566460 182622 E9E9D8 80877D',(-2.39,.003,.039)),
"""+s[b:]
s=s.replace("rings=14 if species=='Hammerhead'", "rings=24 if species=='Hammerhead'")
s=s.replace("v.append((x,y+hammer_sweep(x,y),z))","v.append(hammer_section(x,y,z,w))")
s=s.replace("    fork(1.85,.92,.61,1.48,.72)", """    # Asymmetric shark tail: a long notched upper lobe and shorter lower lobe.
    edge([(1.75,.025),(1.92,.151),(2.15,.564),(2.42,1.009),(2.61,1.265),(2.66,1.201),(2.57,.949),(2.48,.830),(2.42,.849),(2.33,.683),(2.18,.382),(2.10,.113),(2.02,-.107),(1.75,-.041)],(2.084,.22),.040)
    edge([(1.86,.020),(2.10,-.081),(2.21,-.300),(2.30,-.604),(2.23,-.656),(2.04,-.454),(1.93,-.234),(1.80,-.057)],(2.018,-.214),.032)""")
s=s.replace("edge([(-1.06,.445),(-.83,1.020),(-.68,1.081),(-.60,.914),(-.54,.738),(-.31,.581),(.01,.426),(-.46,.402)],(-.59,.661),.055)","edge([(-1.29,.352),(-1.10,.642),(-.944,.968),(-.805,1.198),(-.751,1.215),(-.713,1.160),(-.702,1.055),(-.675,.854),(-.592,.654),(-.451,.515),(-.211,.388),(-.573,.374)],(-.735,.585),.048)")
s=s.replace("paired(.368,-1.45,-.169,1.04,.63,.32,'fin');belly(.56,-.245,.69)", """paired(.295,-1.57,-.131,.93,.69,.22,'fin')
    paired(.197,.22,-.161,.44,.245,.098,'fin')
    belly(.72,-.114,.53)""")
s=s.replace("for y in (-1.54,-1.465,-1.39,-1.31,-1.23):\n            line(s,(y,.062),(y+.053,-.168),.008,'gill',.011)","for k in range(5):\n            y=-1.803+k*.068\n            line(s,(y,.079-k*.010),(y+.033,-.111+k*.006),.006,'gill',.005)")
s=s.replace("if species!='MantaRay':\n    for side in (-1,1):face(side,*eye)", "if species=='Hammerhead':\n    for side in (-1,1): hammer_eye(side,*eye)\nelif species!='MantaRay':\n    for side in (-1,1):face(side,*eye)")
s=s.replace("if species=='Hammerhead':\n    tail=tail.replace","if species=='Hammerhead':\n    tail=tail.replace(\"stats['triangles']<900\",\"stats['triangles']<1800\")\n    tail=tail.replace",1)
s=s.replace("cam.location=(.25,-.28,12)", "cam.location=(0,0,12)").replace("Vector((0,-.275,0))","Vector((0,0,0))").replace("cam.rotation_euler.rotate_axis('Z',.44)","cam.rotation_euler.rotate_axis('Z',1.57079632679)").replace("scene.render.resolution_x=900;scene.render.resolution_y=920","scene.render.resolution_x=1100;scene.render.resolution_y=560")
s=s.replace("bpy.ops.wm.read_factory_settings(use_empty=True)''',1)","""cam.location=(12,0,0)
cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=5.80
scene.render.filepath=str(out/'Hammerhead - Side QA.png')
bpy.ops.render.render(write_still=True)
ground.hide_render=True
cam.location=(1,-.05,-12)
cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
cam.rotation_euler.rotate_axis('Z',-1.57079632679)
scene.render.filepath=str(out/'Hammerhead - Underside QA.png')
bpy.ops.render.render(write_still=True)
bpy.ops.wm.read_factory_settings(use_empty=True)''',1)""")
s=s.replace("cam.data.ortho_scale=6.95","cam.data.ortho_scale=5.80")
p.write_text(s,encoding='utf-8')
p=Path('hammerhead_geometry.py')
s=p.read_text(encoding='utf-8-sig')
s=s[s.index('def refine_mouth'):]
s=s.replace('assert n==14','assert n==24').replace('((.053,.995,.75),(.101,.908,.35))','((.023,.985,.64),(.043,.955,.26))').replace('v[0][1]-.125','v[0][1]-.045')
s=s.replace("points=[(-.37,-2.275),(-.24,-2.242),(0,-2.223),(.24,-2.242),(.37,-2.275)]","points=[(x,-2.355+.19*(abs(x)/.33)**1.6) for x in [-.33,-.272,-.204,-.136,-.068,0,.068,.136,.204,.272,.33]]")
s=s.replace('(y-.011,y+.011)','(y-.006,y+.006)')
s="""from math import exp,sqrt
def hammer_section(x,y,z,w):
    # Broad, thin blade with a central notch, paired shallow scallops,
    # and outer eye lobes. Blend into the round shark shoulder.
    h=max(0,min(1,(-y-1.92)/.62))
    u=abs(x)/w
    blade=u**.82
    x=(1-h)*x+h*(1 if x>=0 else -1)*w*blade
    shift=.077*exp(-(blade/.105)**2)+.065*exp(-((blade-.70)/.075)**2)+.121*blade**5
    return (x,y+h*shift,z*(1-.18*h*blade)+.013*h*blade**3)

def hammer_eye(side,y,z,r):
    outer=[(y+r*cos(j*pi/6),z+r*.83*sin(j*pi/6)) for j in range(12)]
    inner=[(y+(a-y)*.66,z+(b-z)*.66) for a,b in outer]
    vv=[surf(side,a,b,.005) for a,b in outer]+[surf(side,a,b,.020) for a,b in inner]+[surf(side,y,z,.026),surf(side,y,z,-.010)]
    assert all(v is not None for v in vv)
    ff=[]
    for j in range(12):
        k=(j+1)%12
        ff.extend([(j,k,k+12,j+12),(j+12,k+12,24),(k,j,25)])
    mesh(vv,ff,['socket','eye','socket']*12)

"""+s
p.write_text(s,encoding='utf-8')
p=Path('validate_fbx.py')
s=p.read_text().replace("ids='Marlin Sailfish MantaRay Hammerhead Oarfish StormEel PearlShark GiantGrouper Anglerfish'.split()","ids=['Hammerhead']").replace("Double Rare - FBX Readback.json","Hammerhead - FBX Readback.json")
p.write_text(s)
