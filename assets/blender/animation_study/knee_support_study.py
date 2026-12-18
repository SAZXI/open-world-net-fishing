"""Bake reach-only and knee-limited pelvis solutions to a two-leg rig."""
import bpy
import json
import math
from pathlib import Path
from mathutils import Matrix, Vector
from bpy_extras import anim_utils

out=Path(__file__).resolve().parent
data=json.loads((out/"knee_support_cache.json").read_text(encoding="utf-8"))
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.frame_start,scene.frame_end=1,61
scene.render.fps=30

def material(name,color):
    mat=bpy.data.materials.new(name)
    mat.diffuse_color=(*color,1)
    return mat

def pose_matrix(bone,head,direction):
    q=Vector((0,0,-1)).rotation_difference(direction.normalized()) @ bone.matrix_local.to_quaternion()
    return Matrix.LocRotScale(head,q,Vector((1,1,1)))

def build(mode,stage,color):
    arm=bpy.data.armatures.new(mode)
    rig=bpy.data.objects.new(mode,arm)
    scene.collection.objects.link(rig)
    rig.location.x=stage
    bpy.context.view_layer.objects.active=rig
    rig.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for j,(a,b,_,_) in enumerate(data["legs"]):
        x=data["offsets"][j][0]
        upper=arm.edit_bones.new("Upper"+str(j))
        upper.head=(x,0,.85);upper.tail=(x,0,.85-a)
        lower=arm.edit_bones.new("Lower"+str(j))
        lower.head=upper.tail;lower.tail=(x,0,.85-a-b)
        lower.parent=upper;lower.use_connect=True
    bpy.ops.object.mode_set(mode="OBJECT")
    rig.select_set(False)
    vertices=[];faces=[];weights=[]
    def segment(x,z0,z1,r,name):
        start=len(vertices);n=12
        for z in (z0,z1):
            for k in range(n):
                t=2*math.pi*k/n
                vertices.append((x+r*math.cos(t),r*math.sin(t),z));weights.append(name)
        for k in range(n):
            faces.append((start+k,start+(k+1)%n,start+n+(k+1)%n,start+n+k))
        faces.extend([tuple(start+k for k in reversed(range(n))),tuple(start+n+k for k in range(n))])
    for j,(a,b,_,_) in enumerate(data["legs"]):
        x=data["offsets"][j][0]
        segment(x,.85,.85-a,.038,"Upper"+str(j))
        segment(x,.85-a,.85-a-b,.028,"Lower"+str(j))
    mesh=bpy.data.meshes.new(mode+" segments")
    mesh.from_pydata(vertices,[],faces);mesh.update()
    body=bpy.data.objects.new(mode+" segments",mesh)
    scene.collection.objects.link(body);body.parent=rig
    body.data.materials.append(material(mode,color))
    groups={name:body.vertex_groups.new(name=name) for name in set(weights)}
    for i,name in enumerate(weights):groups[name].add([i],1,"REPLACE")
    mod=body.modifiers.new("Rigid segments","ARMATURE");mod.object=rig
    previous={}
    for frame,row in enumerate(data["frames"],1):
        root=row[mode]
        for j,(a,b,_,_) in enumerate(data["legs"]):
            off=data["offsets"][j];foot=data["feet"][j]
            h=Vector((root[0]+off[0],0,root[1]+off[1]))
            f=Vector((foot[0],0,foot[1]))
            delta=f-h;distance=delta.length;u=delta.normalized()
            bend=Vector((-u.z,0,u.x))
            along=(a*a-b*b+distance*distance)/(2*distance)
            knee=h+u*along+bend*math.sqrt(max(0,a*a-along*along))
            upper=rig.pose.bones["Upper"+str(j)];lower=rig.pose.bones["Lower"+str(j)]
            um=pose_matrix(upper.bone,h,knee-h)
            lm=pose_matrix(lower.bone,knee,f-knee)
            ub=upper.bone.matrix_local.inverted() @ um
            lb=(um @ upper.bone.matrix_local.inverted() @ lower.bone.matrix_local).inverted() @ lm
            uq,lq=ub.to_quaternion(),lb.to_quaternion()
            if j in previous:
                uq.make_compatible(previous[j][0]);lq.make_compatible(previous[j][1])
            previous[j]=(uq.copy(),lq.copy())
            upper.location=ub.to_translation()
            upper.rotation_quaternion=uq;lower.rotation_quaternion=lq
            upper.keyframe_insert(data_path="location",frame=frame)
            upper.keyframe_insert(data_path="rotation_quaternion",frame=frame)
            lower.keyframe_insert(data_path="rotation_quaternion",frame=frame)
    ad=rig.animation_data
    bag=anim_utils.action_get_channelbag_for_slot(ad.action,ad.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:key.interpolation="LINEAR"
    return rig

build("reach",-1.55,(.9,.32,.14))
build("limited",1.55,(.02,.55,.48))
floor_mesh=bpy.data.meshes.new("Floor")
floor_mesh.from_pydata([(-4,-1,.07),(4,-1,.07),(4,1,.07),(-4,1,.07)],[],[(0,1,2,3)])
floor=bpy.data.objects.new("Floor",floor_mesh);scene.collection.objects.link(floor)
floor.data.materials.append(material("Floor",(.12,.19,.23)))
cam_data=bpy.data.cameras.new("Review");cam_data.type="ORTHO";cam_data.ortho_scale=6.4
cam=bpy.data.objects.new("Review",cam_data);scene.collection.objects.link(cam)
cam.location=(0,-8,3);cam.rotation_euler=(Vector((0,0,.55))-cam.location).to_track_quat("-Z","Y").to_euler()
scene.camera=cam
light_data=bpy.data.lights.new("Softbox","AREA")
light_data.energy=700;light_data.size=5
light=bpy.data.objects.new("Softbox",light_data);scene.collection.objects.link(light)
light.location=(0,-3,5)
light.rotation_euler=(Vector((0,0,.5))-light.location).to_track_quat("-Z","Y").to_euler()
world=bpy.data.worlds.new("World");world.color=(.15,.15,.15);scene.world=world
scene.render.engine="BLENDER_EEVEE"
scene.render.resolution_x=1200;scene.render.resolution_y=600;scene.render.resolution_percentage=100
scene.frame_set(31)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"knee_support_study.blend"))
