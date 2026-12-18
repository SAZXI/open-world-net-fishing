"""Bake the spacetime foot paths to three articulated Blender legs."""
import bpy
import json
import math
import sys
from pathlib import Path
from mathutils import Matrix, Vector, Quaternion
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
cache = json.loads((out / "spacetime_leg_cache.json").read_text(encoding="utf-8"))
case = "fixed" if "--fixed" in sys.argv else "moving"
data = cache["cases"][case]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 61
scene.render.fps = cache["fps"]
scene["study_case"] = case
down = Vector((0,0,-1))

def material(name,color):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    m.use_nodes=True
    m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(*color,1)
    return m

palette=[material("Original",(.7,.16,.29)),material("Smooth",(.85,.4,.12)),
         material("Ground constrained",(.02,.55,.48))]
floor_mat=material("Ground",(.12,.19,.23))

def make_rig(name,x):
    arm=bpy.data.armatures.new(name)
    obj=bpy.data.objects.new(name,arm)
    scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active=obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    upper=arm.edit_bones.new("Upper")
    upper.head=(0,0,.85);upper.tail=(0,0,.35)
    lower=arm.edit_bones.new("Lower")
    lower.head=(0,0,.35);lower.tail=(0,0,-.15)
    lower.parent=upper;lower.use_connect=True
    bpy.ops.object.mode_set(mode="OBJECT")
    obj.location.x=x
    obj.select_set(False)
    return obj

def make_mesh(rig,mat):
    vertices=[];faces=[];weights=[]
    def cylinder(z0,z1,r,bone):
        start=len(vertices);n=16
        for z in [z0,z1]:
            for j in range(n):
                a=2*math.pi*j/n
                vertices.append((r*math.cos(a),r*math.sin(a),z));weights.append(bone)
        for j in range(n):
            faces.append((start+j,start+(j+1)%n,start+n+(j+1)%n,start+n+j))
        faces.extend([tuple(start+j for j in range(n-1,-1,-1)),tuple(start+n+j for j in range(n))])
    def sphere(z,r,bone):
        start=len(vertices);n=16;rings=8
        for i in range(rings+1):
            phi=math.pi*i/rings
            for j in range(n):
                a=2*math.pi*j/n
                vertices.append((r*math.sin(phi)*math.cos(a),r*math.sin(phi)*math.sin(a),z+r*math.cos(phi)))
                weights.append(bone)
        for i in range(rings):
            for j in range(n):
                a=start+i*n+j;b=start+i*n+(j+1)%n
                faces.append((a,b,b+n,a+n))
    cylinder(.85,.35,.045,"Upper");cylinder(.35,-.15,.035,"Lower")
    sphere(.85,.065,"Upper");sphere(.35,.055,"Lower");sphere(-.15,.035,"Lower")
    mesh=bpy.data.meshes.new(rig.name+" mesh")
    mesh.from_pydata(vertices,[],faces);mesh.update()
    obj=bpy.data.objects.new(rig.name+" segments",mesh)
    scene.collection.objects.link(obj);obj.parent=rig
    obj.data.materials.append(mat)
    groups={n:obj.vertex_groups.new(name=n) for n in ("Upper","Lower")}
    for i,bone in enumerate(weights):groups[bone].add([i],1,"REPLACE")
    mod=obj.modifiers.new("Rigid segments","ARMATURE");mod.object=rig
    return obj

def pose_matrix(bone,head,direction):
    rotation=down.rotation_difference(direction.normalized()) @ bone.matrix_local.to_quaternion()
    return Matrix.LocRotScale(head,rotation,Vector((1,1,1)))

for name,x,mat in zip(("original","smooth","ground"),(-1.9,0,1.9),palette):
    rig=make_rig(name,x)
    make_mesh(rig,mat)
    upper,lower=rig.pose.bones["Upper"],rig.pose.bones["Lower"]
    upper.rotation_mode=lower.rotation_mode="QUATERNION"
    prev_u=prev_l=None
    for i,(hip,foot) in enumerate(zip(data["hip"],data[name])):
        h=Vector((hip[0],0,hip[1]));f=Vector((foot[0],0,foot[1]))
        dx,dz=foot[0]-hip[0],foot[1]-hip[1]
        distance=math.hypot(dx,dz)
        assert 0<distance<1, (name,i,distance)
        side=math.sqrt(max(0,.25-(distance/2)**2))
        k=Vector((hip[0]+dx/2-dz/distance*side,0,hip[1]+dz/2+dx/distance*side))
        um=pose_matrix(upper.bone,h,k-h)
        lm=pose_matrix(lower.bone,k,f-k)
        ub=upper.bone.matrix_local.inverted() @ um
        lb=(um @ upper.bone.matrix_local.inverted() @ lower.bone.matrix_local).inverted() @ lm
        uq,lq=ub.to_quaternion(),lb.to_quaternion()
        if prev_u:uq.make_compatible(prev_u)
        if prev_l:lq.make_compatible(prev_l)
        prev_u,prev_l=uq.copy(),lq.copy()
        upper.location=ub.to_translation()
        upper.rotation_quaternion=uq;lower.rotation_quaternion=lq
        upper.keyframe_insert(data_path="location",frame=i+1,group="Upper")
        upper.keyframe_insert(data_path="rotation_quaternion",frame=i+1,group="Upper")
        lower.keyframe_insert(data_path="rotation_quaternion",frame=i+1,group="Lower")
    ad=rig.animation_data
    bag=anim_utils.action_get_channelbag_for_slot(ad.action,ad.action_slot)
    for curve in bag.fcurves:
        for key in curve.keyframe_points:key.interpolation="LINEAR"
    label=bpy.data.curves.new("Label","FONT");label.body=name;label.align_x="CENTER";label.size=.22
    text=bpy.data.objects.new(name+" label",label);scene.collection.objects.link(text)
    text.location=(x,0,1.18);text.rotation_euler.x=math.radians(70)
    label.materials.append(mat)

mesh=bpy.data.meshes.new("Ground plane")
mesh.from_pydata([(-4,-1,0),(4,-1,0),(4,1,0),(-4,1,0)],[],[(0,1,2,3)]);mesh.update()
floor=bpy.data.objects.new("Ground",mesh);scene.collection.objects.link(floor);floor.data.materials.append(floor_mat)
cam_data=bpy.data.cameras.new("Review camera");cam_data.type="ORTHO";cam_data.ortho_scale=7.2
cam=bpy.data.objects.new("Review camera",cam_data);scene.collection.objects.link(cam)
cam.location=(0,-8,3.5);cam.rotation_euler=(Vector((0,0,.55))-cam.location).to_track_quat("-Z","Y").to_euler()
scene.camera=cam
light_data=bpy.data.lights.new("Softbox","AREA");light_data.energy=700;light_data.size=5
light=bpy.data.objects.new("Softbox",light_data);scene.collection.objects.link(light);light.location=(0,-2,5)
light.rotation_euler=(Vector((0,0,0))-light.location).to_track_quat("-Z","Y").to_euler()
world=bpy.data.worlds.new("World");world.color=(.15,.15,.15);scene.world=world
scene.render.engine="BLENDER_EEVEE"
scene.render.resolution_x,scene.render.resolution_y=1200,480
scene.render.resolution_percentage=100
scene.timeline_markers.new("Contact begins",frame=data["first"]+1)
scene.timeline_markers.new("Contact ends",frame=data["last"]+1)
scene.frame_set(49)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(out / ("spacetime_leg_"+case+".blend")))
