"""Compare Blender NLA Replace, Add and Combine on overlapping actions."""
import bpy
import math
from pathlib import Path
from mathutils import Vector, Euler, Quaternion

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start,scene.frame_end,scene.render.fps = 1,49,24
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_shadows = True
scene.world.color = (.06,.10,.14)

def make_action(obj,name,keys,quaternion=False):
    for frame,angles in keys:
        if quaternion:
            obj.rotation_quaternion = Euler(angles,'XYZ').to_quaternion()
        else:
            obj.rotation_euler = angles
        obj.keyframe_insert(data_path='rotation_quaternion' if quaternion else 'rotation_euler',frame=frame)
    data = obj.animation_data
    action = data.action
    action.name = name
    slot = data.action_slot
    data.action = None
    return action,slot

def build(mode,x,color,quaternion=False):
    label = mode+(' quaternion' if quaternion else ' Euler')
    root = bpy.data.objects.new(label,None)
    scene.collection.objects.link(root)
    root.location.x = x
    root.location.y = 1.4 if quaternion else 0
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12)
    body = bpy.context.object
    body.name,body.parent,body.location,body.scale = mode+' body',root,(0,0,0),(.7,.2,.2)
    mat = bpy.data.materials.new(mode+' color')
    mat.diffuse_color = (*color,1)
    body.data.materials.append(mat)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12,ring_count=8)
    nose = bpy.context.object
    nose.name,nose.parent,nose.location,nose.scale = mode+' nose',root,(.63,0,0),(.13,.12,.12)
    nose.data.materials.append(mat)
    root.rotation_mode = 'QUATERNION' if quaternion else 'XYZ'
    base,base_slot = make_action(root,label+' base',[(1,(.4,0,.3)),(49,(.4,0,.3))],quaternion)
    layer,layer_slot = make_action(root,label+' layer',[(1,(.8,.5,.6)),(13,(.8,.5,.6)),
        (25,(.2,.8,-.3))],quaternion)
    data = root.animation_data
    for label,action,slot,start,blend in [('Base',base,base_slot,1,'REPLACE'),
            ('Layer',layer,layer_slot,13,mode)]:
        track = data.nla_tracks.new()
        track.name = label
        strip = track.strips.new(label,start,action)
        strip.action_slot = slot
        strip.blend_type = blend
        strip.extrapolation = 'NOTHING'
        if label=='Layer':
            strip.scale = 1.5
            strip.use_animated_influence = True
            strip.influence = .5
            strip.keyframe_insert(data_path='influence',frame=13)
            strip.keyframe_insert(data_path='influence',frame=49)
    return root

roots = [build('REPLACE',-2,(.05,.6,.7)),build('ADD',0,(.95,.4,.08)),build('COMBINE',2,(.45,.7,.2))]
quats = [build('REPLACE',-2,(.05,.6,.7),True),build('ADD',0,(.95,.4,.08),True),build('COMBINE',2,(.45,.7,.2),True)]
scene.frame_set(25)
rotations = [o.evaluated_get(bpy.context.evaluated_depsgraph_get()).rotation_euler.copy() for o in roots]
print('NLA FRAME 25', [tuple(round(v,5) for v in q) for q in rotations])
print('QUATERNION FRAME 25', [tuple(round(v,5) for v in o.evaluated_get(bpy.context.evaluated_depsgraph_get()).rotation_quaternion) for o in quats])
assert abs(rotations[0].x-.6)<.001 and abs(rotations[1].x-.8)<.001, rotations
camera_data = bpy.data.cameras.new('NLA camera')
camera = bpy.data.objects.new('NLA camera',camera_data)
scene.collection.objects.link(camera)
camera.location = (0,-6,8)
camera.rotation_euler = (Vector((0,.7,0))-camera.location).to_track_quat('-Z','Y').to_euler()
camera_data.type,camera_data.ortho_scale = 'ORTHO',6.5
scene.camera = camera
scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 800,360,100
for label,frame in (('Base only',1),('Layer begins',13),('Overlap',25),('Layer ends',49)):
    scene.timeline_markers.new(label,frame=frame)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'nla_blend_study.blend'))
