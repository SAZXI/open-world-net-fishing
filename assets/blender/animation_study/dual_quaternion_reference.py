"""Evaluate rigid translated and rotated bones with Blender's armature modifier."""
import bpy
import json
import math
from mathutils import Quaternion, Vector
from pathlib import Path

out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
arm = bpy.data.armatures.new("Reference")
rig = bpy.data.objects.new("Reference",arm)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for name in ("A","B"):
    bone = arm.edit_bones.new(name)
    bone.head, bone.tail = (0,0,0),(0,1,0)
bpy.ops.object.mode_set(mode="OBJECT")
specs = [((0,0,1),65,(.4,-.2,.3)),((1,1,0),-70,(-.3,.5,.1))]
transforms = []
for name,(axis,angle,location) in zip(("A","B"),specs):
    q = Quaternion(Vector(axis).normalized(),math.radians(angle))
    bone = rig.pose.bones[name]
    bone.rotation_mode = "QUATERNION"
    bone.rotation_quaternion = q
    bone.location = location
    transforms.append({"rotation":[q.x,q.y,q.z,q.w],"translation":list(location)})
points = [(1,0,0),(0,1,0),(0,0,1),(.3,-.7,.8),(-.6,.2,.1)]
weights = [0,.2,.5,.8,1]
outputs = {}
for preserve in (False,True):
    mesh = bpy.data.meshes.new("Points")
    mesh.from_pydata(points,[],[])
    obj = bpy.data.objects.new("Skin",mesh)
    scene.collection.objects.link(obj)
    a,b = obj.vertex_groups.new(name="A"),obj.vertex_groups.new(name="B")
    for i,w in enumerate(weights):
        a.add([i],1-w,"REPLACE")
        b.add([i],w,"REPLACE")
    mod = obj.modifiers.new("Skin","ARMATURE")
    mod.object = rig
    mod.use_deform_preserve_volume = preserve
    bpy.context.view_layer.update()
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    outputs["dual" if preserve else "linear"] = [list(v.co) for v in evaluated.data.vertices]
report = {"transforms":transforms,"points":points,"b_weights":weights,"outputs":outputs,
          "blender":bpy.app.version_string}
(out/"dual_quaternion_reference.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("DUAL_REFERENCE_WRITTEN")
