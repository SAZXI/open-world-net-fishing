"""Author a short stylized fish leap with overlapping fin motion and a splash."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 1, 72, 24
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = 640, 360, 100
shade = scene.display.shading
shade.light, shade.color_type, shade.background_type = 'STUDIO', 'MATERIAL', 'WORLD'
shade.show_shadows, shade.show_cavity = True, True
shade.cavity_type = 'BOTH'
scene.world.color = (.055,.10,.15)
scene.view_settings.view_transform = 'Standard'

def material(name,rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb,1)
    return m
water = material('Deep teal water',(.025,.23,.29))
line_mat = material('Water glints',(.13,.46,.52))
body_mat = material('Amber fish',(.95,.38,.075))
fin_mat = material('Coral fins',(.85,.17,.08))
eye_mat = material('Eye',(.025,.035,.045))
foam = material('Foam',(.68,.91,.88))
mark = material('Gold markings',(.95,.70,.25))

def group(name,parent=None):
    o = bpy.data.objects.new(name,None)
    scene.collection.objects.link(o)
    o.parent = parent
    o.empty_display_size = .12
    return o

def sphere(name,parent,loc,scale,mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12)
    o = bpy.context.object
    o.name, o.parent, o.location, o.scale = name,parent,loc,scale
    o.data.materials.append(mat)
    for face in o.data.polygons: face.use_smooth = True
    return o

def fin(name,parent,vertices,mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],[tuple(range(len(vertices)))])
    mesh.update()
    o = bpy.data.objects.new(name,mesh)
    scene.collection.objects.link(o)
    o.parent = parent
    o.data.materials.append(mat)
    mod = o.modifiers.new('Fin thickness','SOLIDIFY')
    mod.thickness = .025
    return o

def ring(name,radius,width,mat):
    bpy.ops.mesh.primitive_torus_add(major_segments=64,minor_segments=6,
        major_radius=radius,minor_radius=width)
    o = bpy.context.object
    o.name = name
    o.data.materials.append(mat)
    return o

bpy.ops.mesh.primitive_plane_add(size=200)
floor = bpy.context.object
floor.name = 'Water surface'
floor.data.materials.append(water)
for i in range(14):
    x = -6+((i*37)%120)/10
    y = -2.8+((i*53)%60)/10
    if abs(y)<.7: y += 1.1
    o = ring('Surface ripple',.15+(i%4)*.06,.009,line_mat)
    o.location, o.scale = (x,y,.015),(2.3,.55,1)

root = group('Fish body motion')
sphere('Body',root,(0,0,0),(.55,.22,.27),body_mat)
for side in (-1,1):
    sphere('Eye',root,(.34,side*.17,.08),(.075,.045,.075),eye_mat)
    sphere('Eye glint',root,(.365,side*.207,.105),(.018,.012,.018),foam)
    for x in (-.24,-.09):
        stripe=sphere('Flank marking',root,(x,side*.198,.015),(.025,.019,.13),mark)
        stripe.rotation_euler.y=-.22
    fin('Pectoral fin',root,[(.08,side*.13,-.03),(-.18,side*.41,-.14),(-.23,side*.14,-.08)],fin_mat)
fin('Dorsal fin',root,[(.15,0,.19),(-.13,0,.43),(-.31,0,.18)],fin_mat)
tail = group('Tail overlap',root)
tail.location = (-.42,0,0)
sphere('Tail stem',tail,(-.13,0,0),(.22,.12,.13),body_mat)
fin('Tail fan',tail,[(-.24,0,0),(-.48,0,.29),(-.43,0,0),(-.48,0,-.26)],fin_mat)

def smooth(t): return t*t*(3-2*t)
def hermite(a,b,va,vb,t):
    return (2*t**3-3*t*t+1)*a+(t**3-2*t*t+t)*va+(-2*t**3+3*t*t)*b+(t**3-t*t)*vb
for frame in range(1,73):
    if frame<17:
        t=(frame-1)/16
        x=hermite(-3.2,-2.4,0,2.56,t)
        z=-.14-.23*math.sin(math.pi*t)**2+.14*t**24
        pitch=math.radians(-8+60*t**5)
    elif frame<=47:
        t=(frame-17)/30
        x=-2.4+4.8*t
        z=4*1.55*t*(1-t)
        pitch=math.atan2(4*1.55*(1-2*t),4.8)
    else:
        t=(frame-47)/25
        x=hermite(2.4,3.2,4,0,t)
        z=-.65*(1-math.exp(-8*t))+.1*smooth(t)
        pitch=math.radians(-52+45*smooth(t))
    root.location = (x,0,z)
    root.rotation_euler = (0,-pitch,0)
    root.keyframe_insert(data_path='location',frame=frame)
    root.keyframe_insert(data_path='rotation_euler',frame=frame)
    tail.rotation_euler = (0,.12*math.sin(frame*.55-.8),.38*math.sin(frame*.55-1.4))
    tail.keyframe_insert(data_path='rotation_euler',frame=frame)

for i in range(22):
    angle=math.tau*((i*7)%22)/22
    speed=.6+(i%5)*.22
    rise=1.7+(i%4)*.42
    drop=sphere('Splash droplet',None,(0,0,0),(.03,.03,.05),foam)
    for frame in range(46,65):
        t=max(0,(frame-47)/24)
        height=rise*t-4.905*t*t
        visible=frame>=47 and height>0
        drop.location=(2.4+math.cos(angle)*speed*t,math.sin(angle)*speed*t,max(.02,height))
        size=(.75+(i%3)*.2) if visible else .0001
        drop.scale=(.03*size,.03*size,.055*size)
        drop.keyframe_insert(data_path='location',frame=frame)
        drop.keyframe_insert(data_path='scale',frame=frame)
for delay in (0,4):
    ripple=ring('Landing ripple',.5,.015,foam)
    ripple.location=(2.4,0,.025+delay*.001)
    for frame,scale in ((1,.0001),(46+delay,.0001),(47+delay,.25),(60+delay,1.7),(72,2.1)):
        ripple.scale=(scale,scale*.75,1)
        ripple.keyframe_insert(data_path='scale',frame=frame)

camera_data=bpy.data.cameras.new('Leap camera')
camera=bpy.data.objects.new('Leap camera',camera_data)
scene.collection.objects.link(camera)
camera.location=(4,-10,5.3)
camera.rotation_euler=(Vector((0,0,.8))-camera.location).to_track_quat('-Z','Y').to_euler()
camera_data.type, camera_data.ortho_scale = 'ORTHO', 7.8
scene.camera=camera
for name,frame in (('Anticipation',8),('Takeoff',17),('Apex',32),('Contact',47),('Settle',72)):
    scene.timeline_markers.new(name,frame=frame)
scene.frame_set(32)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/'fish_leap_study.blend'))
