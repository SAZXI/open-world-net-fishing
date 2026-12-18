"""Add an animated root trajectory and reconstructed walk for visual review."""
import bpy
import json
from pathlib import Path
from mathutils import Vector, Quaternion
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
scene = bpy.context.scene
track = json.loads((out/"walk_root_track.json").read_text(encoding="utf-8"))
in_place = bpy.data.objects["In-place walk"]

def empty(name):
    obj = bpy.data.objects.new(name,None)
    scene.collection.objects.link(obj)
    obj.empty_display_size = .12
    return obj

stage = empty("Reconstructed stage offset")
stage.location.x = 2
trajectory = empty("Extracted planar trajectory")
trajectory.parent = stage
trajectory.rotation_mode = "QUATERNION"
for row in track["samples"]:
    trajectory.location = (row["x"],row["y"],0)
    trajectory.rotation_quaternion = Quaternion((0,0,1),row["yaw"])
    trajectory.keyframe_insert(data_path="location",frame=row["frame"])
    trajectory.keyframe_insert(data_path="rotation_quaternion",frame=row["frame"])
bag = anim_utils.animdata_get_channelbag_for_assigned_slot(trajectory.animation_data)
for curve in bag.fcurves:
    for key in curve.keyframe_points:
        key.interpolation = "LINEAR"
reconstructed = in_place.copy()
reconstructed.name = "Reconstructed walk"
scene.collection.objects.link(reconstructed)
reconstructed.parent = trajectory
reconstructed.location = (0,0,0)
in_place.location.x = -2

def material(name,color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color,1)
    return mat

def skeleton(rig,mat):
    vertices,faces,groups = [],[],{}
    for bone in rig.data.bones:
        length = bone.length
        if length < .001:
            continue
        width = min(.035,length*.12)
        local = [(0,0,0),(width,length*.35,0),(0,length*.35,width),
                 (-width,length*.35,0),(0,length*.35,-width),(0,length,0)]
        first = len(vertices)
        vertices.extend(tuple(bone.matrix_local @ Vector(p)) for p in local)
        groups[bone.name] = list(range(first,first+6))
        for i in range(4):
            a,b = first+1+i,first+1+(i+1)%4
            faces.extend([(first,a,b),(first+5,b,a)])
    mesh = bpy.data.meshes.new(rig.name+" display")
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    obj = bpy.data.objects.new(rig.name+" bones",mesh)
    scene.collection.objects.link(obj)
    obj.parent = rig
    obj.data.materials.append(mat)
    for name,indices in groups.items():
        obj.vertex_groups.new(name=name).add(indices,1,"REPLACE")
    mod = obj.modifiers.new("Pose display","ARMATURE")
    mod.object = rig
    rig.show_in_front = False
    rig.hide_set(True)
    return obj

teal = material("In-place teal",(.12,.72,.58))
amber = material("Reconstruction amber",(.95,.56,.18))
skeleton(in_place,teal)
skeleton(reconstructed,amber)
floor = bpy.data.meshes.new("Stage")
floor.from_pydata([(-8,-5,-.05),(8,-5,-.05),(8,5,-.05),(-8,5,-.05)],[],[(0,1,2,3)])
floor.update()
deck = bpy.data.objects.new("Stage",floor)
scene.collection.objects.link(deck)
deck.data.materials.append(material("Stage gray",(.13,.19,.23)))
label_mat = material("Text",(.82,.9,.95))
for label,x in (("IN PLACE",-2),("ROOT REAPPLIED",2)):
    data = bpy.data.curves.new(label,"FONT")
    data.body,data.align_x,data.size = label,"CENTER",.24
    obj = bpy.data.objects.new(label,data)
    scene.collection.objects.link(obj)
    obj.location = (x,-2.15,-.035)
    data.materials.append(label_mat)
camdata = bpy.data.cameras.new("Root study camera")
cam = bpy.data.objects.new("Root study camera",camdata)
scene.collection.objects.link(cam)
cam.location = (7,-9,6)
cam.rotation_euler = (Vector((0,0,.7))-cam.location).to_track_quat("-Z","Y").to_euler()
camdata.type,camdata.ortho_scale = "ORTHO",8
scene.camera = cam
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.render.resolution_x,scene.render.resolution_y = 1000,650
scene.render.resolution_percentage = 100
scene.frame_set(scene.frame_start)
for area in bpy.context.screen.areas:
    if area.type == "VIEW_3D":
        view = area.spaces.active.region_3d
        view.view_rotation = Vector((-4,5,-4)).to_track_quat("-Z","Y")
        view.view_location = (0,0,.8)
        view.view_distance = 9
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"walk_root_demo.blend"))
