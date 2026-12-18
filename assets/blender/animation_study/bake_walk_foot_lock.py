"""Bake the sampled blocked-root and foot-lock study onto the recorded rig."""
import bpy
import json
from pathlib import Path
from mathutils import Matrix, Vector

out = Path(__file__).resolve().parent
track = json.loads((out/"walk_root_track.json").read_text(encoding="utf-8"))
bake = json.loads((out/"walk_ik_bake.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
rig = bpy.data.objects["Recorded walk"]
def planar(row):
    return Matrix.Translation((row["x"],row["y"],0)) @ Matrix.Rotation(row["yaw"],4,"Z")
origin = planar(track["samples"][0])
names = ["root","lhipjoint","rhipjoint"] + [s+n for s in ("l","r") for n in ("femur","tibia","foot")]
original = []
for row in bake["frames"]:
    scene.frame_set(row["frame"])
    original.append({n:rig.pose.bones[n].matrix.copy() for n in names})

previous = {}
def write_pose(name,pose,parent,frame,location=False):
    pb = rig.pose.bones[name]
    bone = pb.bone
    args = {}
    if bone.parent:
        args = {"parent_matrix":parent,"parent_matrix_local":bone.parent.matrix_local}
    basis = bone.convert_local_to_pose(pose,bone.matrix_local,invert=True,**args)
    q = basis.to_quaternion()
    if name in previous:
        q.make_compatible(previous[name])
    previous[name] = q.copy()
    pb.rotation_mode = "QUATERNION"
    pb.rotation_quaternion = q
    pb.keyframe_insert(data_path="rotation_quaternion",frame=frame,group=name)
    if location:
        pb.location = basis.to_translation()
        pb.keyframe_insert(data_path="location",frame=frame,group=name)

def aimed(base,head,tail):
    q = base.to_quaternion()
    old = q @ Vector((0,1,0))
    direction = (tail-head).normalized()
    rotation = old.rotation_difference(direction) @ q
    return Matrix.LocRotScale(head,rotation,Vector((1,1,1)))

for row,source in zip(bake["frames"],original):
    frame = row["frame"]
    correction = origin @ planar(row["correction"]) @ origin.inverted()
    write_pose("root",correction @ source["root"],None,frame,True)
    for side in ("l","r"):
        leg = row["legs"][side]
        if leg is None:
            # Insert the original local rotations at this frame.
            for part in ("femur","tibia","foot"):
                name = side+part
                parent = rig.data.bones[name].parent.name
                write_pose(name,correction @ source[name],correction @ source[parent],frame)
            continue
        hip,knee,ankle = (origin @ Vector(leg[n]) for n in ("hip","knee","ankle"))
        femur = aimed(correction @ source[side+"femur"],hip,knee)
        tibia = aimed(correction @ source[side+"tibia"],knee,ankle)
        foot = correction @ source[side+"foot"]
        foot.translation = ankle
        parent = rig.data.bones[side+"femur"].parent.name
        write_pose(side+"femur",femur,correction @ source[parent],frame)
        write_pose(side+"tibia",tibia,femur,frame)
        write_pose(side+"foot",foot,tibia,frame)

rig.name = "Blocked walk with foot correction"
rig.location = (0,0,0)
other = bpy.data.objects.get("Filtered walk | radius 4")
if other:
    other.hide_viewport = True
    other.hide_render = True

def material(name,color):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color,1)
    return mat
vertices,faces,groups = [],[],{}
for bone in rig.data.bones:
    length = bone.length
    if length < .001:
        continue
    w = min(.04,length*.12)
    shape = [(0,0,0),(w,length*.35,0),(0,length*.35,w),
             (-w,length*.35,0),(0,length*.35,-w),(0,length,0)]
    first = len(vertices)
    vertices.extend(tuple(bone.matrix_local @ Vector(p)) for p in shape)
    groups[bone.name] = list(range(first,first+6))
    for i in range(4):
        a,b = first+1+i,first+1+(i+1)%4
        faces.extend([(first,a,b),(first+5,b,a)])
mesh = bpy.data.meshes.new("Baked pose display")
mesh.from_pydata(vertices,[],faces)
mesh.update()
display = bpy.data.objects.new("Baked skeleton display",mesh)
scene.collection.objects.link(display)
display.parent = rig
display.data.materials.append(material("Skeleton teal",(.12,.72,.58)))
for name,indices in groups.items():
    display.vertex_groups.new(name=name).add(indices,1,"REPLACE")
mod = display.modifiers.new("Pose display","ARMATURE")
mod.object = rig
rig.show_in_front = False
floor = bpy.data.meshes.new("Floor")
floor.from_pydata([(-6,-6,-.05),(6,-6,-.05),(6,6,-.05),(-6,6,-.05)],[],[(0,1,2,3)])
floor.update()
deck = bpy.data.objects.new("Floor",floor)
scene.collection.objects.link(deck)
deck.data.materials.append(material("Floor gray",(.13,.19,.23)))
camera_data = bpy.data.cameras.new("Review camera")
camera = bpy.data.objects.new("Review camera",camera_data)
scene.collection.objects.link(camera)
camera.location = (5,-6,4)
camera.rotation_euler = (Vector((0,.8,.7))-camera.location).to_track_quat("-Z","Y").to_euler()
camera_data.type,camera_data.ortho_scale = "ORTHO",4.5
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.render.resolution_x,scene.render.resolution_y = 800,600
scene.render.resolution_percentage = 100
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"walk_foot_lock_baked.blend"))
print("WALK_FOOT_LOCK_BAKED",len(bake["frames"]))
