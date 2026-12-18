"""Compare linear skinning with a pose-driven corrective shape key."""
import bpy
import math
from mathutils import Vector
from pathlib import Path

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
scene.frame_start,scene.frame_end,scene.render.fps = 1,49,24
scene.render.engine = 'BLENDER_WORKBENCH'
scene.display.shading.color_type = 'MATERIAL'
scene.display.shading.show_cavity = True
scene.world.color = (.06,.10,.14)
maximum = math.radians(120)
rings,sides,radius = 33,16,.25

def build(name,x,correct):
    arm = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name,arm)
    scene.collection.objects.link(rig)
    rig.location.x = x
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    upper = arm.edit_bones.new('Upper')
    upper.head,upper.tail = (0,-1,0),(0,0,0)
    lower = arm.edit_bones.new('Lower')
    lower.head,lower.tail = (0,0,0),(0,1,0)
    lower.parent,lower.use_connect = upper,True
    bpy.ops.object.mode_set(mode='OBJECT')
    verts,faces = [],[]
    for i in range(rings):
        y = -1+2*i/(rings-1)
        for j in range(sides):
            a = math.tau*j/sides
            verts.append((radius*math.cos(a),y,radius*math.sin(a)))
    for i in range(rings-1):
        for j in range(sides):
            a,b = i*sides+j,i*sides+(j+1)%sides
            faces.append((a,a+sides,b+sides,b))
    mesh = bpy.data.meshes.new(name+' tube')
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj = bpy.data.objects.new(name+' mesh',mesh)
    scene.collection.objects.link(obj)
    obj.parent = rig
    mat = bpy.data.materials.new(name+' color')
    mat.diffuse_color = ((.08,.65,.49,1) if correct else (.95,.38,.08,1))
    mesh.materials.append(mat)
    gu,gl = obj.vertex_groups.new(name='Upper'),obj.vertex_groups.new(name='Lower')
    weights = []
    for i in range(rings):
        y = -1+2*i/(rings-1)
        t = max(0,min(1,(y+.4)/.8))
        w = t*t*(3-2*t)
        weights.append(w)
        ids = list(range(i*sides,(i+1)*sides))
        gu.add(ids,1-w,'REPLACE'); gl.add(ids,w,'REPLACE')
    if correct:
        obj.shape_key_add(name='Basis')
        key = obj.shape_key_add(name='Joint width correction')
        for i,w in enumerate(weights):
            factor = 1/math.sqrt(1-2*w*(1-w)*(1-math.cos(maximum)))
            for j in range(sides):
                v = key.data[i*sides+j]
                v.co.x *= factor
        driver = key.driver_add('value').driver
        var = driver.variables.new()
        var.name,var.type = 'angle','TRANSFORMS'
        target = var.targets[0]
        target.id,target.bone_target = rig,'Lower'
        target.transform_type,target.transform_space,target.rotation_mode = 'ROT_Z','LOCAL_SPACE','XYZ'
        driver.expression = '1/max(0.5,cos(min(abs(angle),2.0943951023931953)/2))-1'
    mod = obj.modifiers.new('Linear skin','ARMATURE')
    mod.object = rig
    bone = rig.pose.bones['Lower']
    bone.rotation_mode = 'XYZ'
    for frame,angle in ((1,0),(25,maximum),(49,0)):
        bone.rotation_euler.z = angle
        bone.keyframe_insert(data_path='rotation_euler',frame=frame)
    return obj

plain = build('Uncorrected',-1.5,False)
corrected = build('Corrected',1.5,True)
def width(obj):
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = ev.to_mesh()
    a,b = mesh.vertices[16*sides].co,mesh.vertices[16*sides+8].co
    value = (a-b).length/2
    ev.to_mesh_clear()
    return value
scene.frame_set(25)
a,b = width(plain),width(corrected)
assert abs(a-.125)<.001 and abs(b-.25)<.001,(a,b)
print('CORRECTIVE WIDTH',a,b)
camera_data = bpy.data.cameras.new('Correction camera')
camera = bpy.data.objects.new('Correction camera',camera_data)
scene.collection.objects.link(camera)
camera.location = (4,-6,6)
camera.rotation_euler = (-camera.location).to_track_quat('-Z','Y').to_euler()
camera_data.type,camera_data.ortho_scale = 'ORTHO',5.5
scene.camera = camera
scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 800,400,100
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'corrective_shape_study.blend'))
