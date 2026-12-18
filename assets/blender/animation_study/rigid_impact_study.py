"""Simulate two restitution settings, then bake their sampled bounce paths."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start,scene.frame_end,scene.render.fps = 1,100,24
scene.gravity = (0,0,-9.81)
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.world.color = (.06,.10,.14)

def material(name,rgb):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*rgb,1)
    return m
floor_mat = material('Floor',(.16,.24,.30))
low_mat = material('Low restitution',(.95,.38,.08))
high_mat = material('High restitution',(.05,.65,.55))
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,-.1))
floor = bpy.context.object
floor.name,floor.scale = 'Floor',(8,5,.2)
bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
floor.data.materials.append(floor_mat)
bpy.ops.rigidbody.object_add(type='PASSIVE')
floor.rigid_body.collision_shape = 'BOX'
floor.rigid_body.restitution = 1
floor.rigid_body.friction = 0
balls = []
for x,e,mat in ((-1,.2,low_mat),(1,.8,high_mat)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=16,radius=.25,location=(x,0,2))
    obj = bpy.context.object
    obj.name = 'Ball e '+str(e)
    obj.data.materials.append(mat)
    bpy.ops.rigidbody.object_add()
    body = obj.rigid_body
    body.collision_shape,body.mass,body.restitution = 'SPHERE',1,e
    body.friction,body.linear_damping,body.angular_damping = 0,0,0
    body.use_deactivation = False
    balls.append(obj)
world = scene.rigidbody_world
world.substeps_per_frame,world.solver_iterations = 10,20
print('BODY SETTINGS',[(o.name,o.rigid_body.restitution,o.rigid_body.type) for o in [floor,*balls]])
world.point_cache.frame_start,world.point_cache.frame_end = 1,100
out = Path(__file__).resolve().parent
bpy.context.preferences.filepaths.save_version = 0
scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=str(out/'rigid_impact_setup.blend'))
bpy.ops.wm.open_mainfile(filepath=str(out/'rigid_impact_setup.blend'))
scene = bpy.context.scene
floor = bpy.data.objects['Floor']
balls = [bpy.data.objects['Ball e 0.2'],bpy.data.objects['Ball e 0.8']]
samples = [[],[]]
for frame in range(1,101):
    scene.frame_set(frame)
    deps = bpy.context.evaluated_depsgraph_get()
    for i,obj in enumerate(balls):
        samples[i].append(obj.evaluated_get(deps).matrix_world.translation.copy())

def rebound(points):
    hit = next(i for i in range(1,len(points)-1) if points[i].z<points[i-1].z and points[i+1].z>points[i].z)
    top = next(i for i in range(hit+1,len(points)-1) if points[i].z>=points[i-1].z and points[i+1].z<points[i].z)
    apex = points[top].z
    return hit+1,apex,math.sqrt(max(0,(apex-.25)/(2-.25)))
results = [rebound(points) for points in samples]
print('BULLET REBOUNDS',results)
assert abs(results[0][2]-.2)<.1 and abs(results[1][2]-.8)<.1,results

# Remove simulation ownership and key the observed transforms for portable playback.
scene.frame_set(1)
for obj,points in zip(balls,samples):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.rigidbody.object_remove()
    for frame,p in enumerate(points,1):
        obj.location = p
        obj.keyframe_insert(data_path='location',frame=frame)
bpy.ops.object.select_all(action='DESELECT')
floor.select_set(True)
bpy.context.view_layer.objects.active = floor
bpy.ops.rigidbody.object_remove()
camera_data = bpy.data.cameras.new('Impact camera')
camera = bpy.data.objects.new('Impact camera',camera_data)
scene.collection.objects.link(camera)
camera.location = (4,-7,4)
camera.rotation_euler = (Vector((0,0,1))-camera.location).to_track_quat('-Z','Y').to_euler()
camera_data.type,camera_data.ortho_scale = 'ORTHO',5
scene.camera = camera
scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 640,360,100
scene.frame_set(45)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'rigid_impact_study.blend'))
