from pathlib import Path
p=Path('hammerhead_geometry.py')
s=p.read_text()
s=s.replace('assert n==24','assert n==32').replace('((.023,.985,.64),(.043,.955,.26))','((.019,.984,.72),(.036,.945,.36))')
s=s.replace("    return (x,y+h*shift,z*(1-.18*h*blade)+.013*h*blade**3)","""    # Lift the eye shelf and let the upper/lower skin roll into the side.
    # Confine the added volume to the outside lobes, not the scalloped bridge.
    along=exp(-((y+2.40)/.179)**2)
    lobe=exp(-((blade-.884)/.25)**2)*along*h
    crown=exp(-((blade-.76)/.33)**2)*along*h
    z=z*(1+1.32*lobe)+.029*crown+.011*h*blade**3
    if z>=0:
        z+=.030*crown*(1-min(1,blade)**7)
    else:
        z-=.012*lobe
    # Pull the outer equator in very slightly. The lip of the lobe
    # stays rounded rather than flaring into a paper edge.
    x*=1-.022*lobe*blade**4
    return (x,y+h*shift,z)""")
s=s.replace('],z',' ],z') if False else s
s=s.replace("z+r*.83*sin", "z+r*.87*sin").replace("surf(side,a,b,.005)","surf(side,a,b,.0035)").replace("surf(side,a,b,.020)","surf(side,a,b,.012)").replace("surf(side,y,z,.026)","surf(side,y,z,.019)")
p.write_text(s)
p=Path('build_double_rare.py')
s=p.read_text(encoding='utf-8').replace("rings=24 if species=='Hammerhead'","rings=32 if species=='Hammerhead'").replace("(-2.39,.003,.039)","(-2.39,.019,.043)").replace("stats['triangles']<1800","stats['triangles']<2400")
s=s.replace("cam.location=(12,0,0)", "cam.location=(12,0,.03)")
# Add a matched near-eye 3/4 that makes the new brow volume visible.
s=s.replace("bpy.ops.wm.read_factory_settings(use_empty=True)''',1)","""cam.location=(5.2,-6.9,2.05)
target=Vector((0,-2.17,.01))
cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.ortho_scale=2.43
scene.render.resolution_x=960;scene.render.resolution_y=600
scene.render.filepath=str(out/'Hammerhead - Rounded Lobe QA.png')
bpy.ops.render.render(write_still=True)
bpy.ops.wm.read_factory_settings(use_empty=True)''',1)""")
p.write_text(s,encoding='utf-8')
p=Path('package.py')
s=p.read_text().replace('BLENDER V3','BLENDER V4').replace('Hammerhead v3','Hammerhead v4').replace("02   CLOSED MOUTH / CLOSE-UP','Mouth QA","02   ROUNDED EYE LOBES / CLOSE-UP','Rounded Lobe QA")
p.write_text(s)
