from pathlib import Path
p=Path('build_double_rare.py')
s=p.read_text(encoding='utf-8').replace('import sys,re','import sys,re\nsys.path.insert(0,str(Path(__file__).resolve().parent))\nfrom species_profiles import sculpt_profile')
# Keep established 4-bone weighting and give the body enough loops for a rounded side profile.
s=s.replace("rings=14 if species=='Hammerhead' else 10","rings={'MantaRay':24,'GiantGrouper':22,'Anglerfish':22,'Oarfish':16,'StormEel':18,'PearlShark':22,'Marlin':18,'Sailfish':18}.get(species,14)")
s=s.replace("tail=template[template.index('# Build one mesh'):]","V=sculpt_profile(species,V)\ntail=template[template.index('# Build one mesh'):]\ntail=tail.replace(\"stats['triangles']<900\",\"stats['triangles']<2400\")")
# Avoid protruding bead-like eyes when viewed from the side.
s=s.replace('exec(geometry)',"""geometry=geometry.replace('surf(s,a,b,.016)','surf(s,a,b,.010)').replace('surf(s,a,b,.054)','surf(s,a,b,.026)').replace('surf(s,y,q,.065)','surf(s,y,q,.034)').replace("'spark',.070", "'spark',.039")
exec(geometry)""")
# Distinct crown and proportional fin silhouettes.
s=s.replace('fork(1.87,1.04,.73,1.08,.96,.050)','fork(1.87,1.14,.78,1.13,.98,.050)')
s=s.replace('(-1.12,.987),(-.99,.857),(-.68,.688)','(-1.09,1.121),(-.965,1.086),(-.935,.915),(-.86,.800),(-.68,.688)')
s=s.replace("(s*.33,-.18,-.465)","(s*.34,.10,-.502)")
s=s.replace("(s*.507,-1.96,.072),(s*.46,-2.04,.108)],[.103,.100,.084,.062,.031]","(s*.507,-1.94,.093),(s*.48,-2.035,.163),(s*.421,-2.011,.183)],[.111,.102,.083,.066,.043,.022]")
s=s.replace("for j,(yy,zz) in enumerate([(-2.35,.93),(-2.16,1.08),(-1.85,.99)]):","for j,(yy,zz) in enumerate([(-2.27,1.08),(-2.23,1.18),(-2.16,1.14),(-2.02,1.05),(-1.86,.95)]):")
s=s.replace("(0,-2.11+j*.058,.308+j*.039),(0,-2.183+j*.095,.585+j*.09)","(0,-2.11+j*.045,.315+j*.025),(0,-2.16+j*.061,.585+j*.047)")
s=s.replace('(.41,-.13),(.79,-.215),(1.36,-.166)','(.33,-.111),(.71,-.197),(1.02,-.206),(1.36,-.166)')
s=s.replace('(-1.10,.469),(-.82,1.161),(-.67,1.063),(-.46,.749),(-.106,.426),(-.53,.376)],(-.605,.658)','(-.87,.465),(-.71,.723),(-.52,.975),(-.45,1.035),(-.39,1.010),(-.36,.911),(-.24,.669),(.015,.435),(-.38,.402)],(-.373,.618)')
s=s.replace('    fan(1.68,.76,.443,.04)',"""    edge([(1.61,.083),(1.83,.275),(2.07,.427),(2.27,.448),(2.42,.353),(2.49,.181),(2.51,0),(2.48,-.176),(2.39,-.344),(2.26,-.413),(2.04,-.371),(1.82,-.259),(1.61,-.084)],(2.13,.004),.067)""")
s=s.replace('bulb(.117,-2.008,.712,.113)','bulb(.117,-2.008,.709,.139)')
s=s.replace("'scene.cycles.samples=12'","'scene.cycles.samples=8'").replace("1100;scene.render.resolution_y=720","960;scene.render.resolution_y=640")
# Standardized side and opposing high 3/4 views in addition to head proof.
idx=s.index('exec(tail)')
s=s[:idx]+'''if species!="Hammerhead":
    tail=tail.replace("bpy.ops.wm.read_factory_settings(use_empty=True)", """
ground.hide_render=True
midpoint=(head+tip)*.5
cam.location=(12,midpoint,0.04)
cam.rotation_euler=(Vector((0,midpoint,.04))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=max(4.10,(tip-head)*1.10)
scene.render.resolution_x=850;scene.render.resolution_y=480
scene.render.filepath=str(out/(name+' - Side QA.png'))
bpy.ops.render.render(write_still=True)
if species=='MantaRay':
    cam.location=(0,.10,12)
    cam.rotation_euler=(Vector((0,.10,0))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.rotation_euler.rotate_axis('Z',1.57079632679)
    cam.data.ortho_scale=7.5
    scene.render.resolution_y=660
else:
    cam.location=(-5.2,midpoint-3.8,9.5)
    cam.rotation_euler=(Vector((0,midpoint,0))-cam.location).to_track_quat('-Z','Y').to_euler()
    cam.data.ortho_scale=max(4.5,(tip-head)*1.06)
scene.render.filepath=str(out/(name+' - High QA.png'))
bpy.ops.render.render(write_still=True)
bpy.ops.wm.read_factory_settings(use_empty=True)""",1)
exec(tail)
'''
p.write_text(s,encoding='utf-8')
