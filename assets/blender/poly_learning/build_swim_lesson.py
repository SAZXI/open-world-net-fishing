"""Animate the study fish and render four sampled poses without altering the source."""
import bpy
import math
from pathlib import Path
from mathutils import Matrix, Vector
from bpy_extras import anim_utils

OUT = Path(__file__).resolve().parent
scene = bpy.context.scene
rig = bpy.data.objects['Fish | study rig']
parts = [o for o in scene.objects if o.type == 'MESH' and o.name.startswith('Fish |')]
scene.frame_start, scene.frame_end = 1, 32
scene.render.fps = 24

for frame in range(1, 34, 4):
    phase = 2*math.pi*(frame-1)/32
    for name, angle in [('Spine_Head', 2*math.cos(phase)),
                        ('Spine_Mid', 10*math.cos(phase)),
                        ('Spine_Tail', 24*math.cos(phase-.7))]:
        bone = rig.pose.bones[name]
        bone.rotation_mode = 'XYZ'
        bone.rotation_euler = (0, 0, math.radians(angle))
        bone.keyframe_insert(data_path='rotation_euler', frame=frame, group=name)

action = rig.animation_data.action
action.name = 'Study | swim loop'
action.use_cyclic = True
bag = anim_utils.animdata_get_channelbag_for_assigned_slot(rig.animation_data)
assert bag is not None
for curve in bag.fcurves:
    for key in curve.keyframe_points:
        key.interpolation = 'BEZIER'
        key.handle_left_type = 'AUTO_CLAMPED'
        key.handle_right_type = 'AUTO_CLAMPED'
    curve.modifiers.new(type='CYCLES')


def body_positions():
    bpy.context.view_layer.update()
    obj = bpy.data.objects['Fish | torso and mouth']
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    try:
        return [evaluated.matrix_world @ v.co for v in mesh.vertices]
    finally:
        evaluated.to_mesh_clear()


scene.frame_set(1)
first = body_positions()
scene.frame_set(9)
middle = body_positions()
scene.frame_set(33)
last = body_positions()
loop_error = max((a-b).length for a,b in zip(first,last))
movement = max((a-b).length for a,b in zip(first,middle))
assert loop_error < 1e-5 and movement > 0.05, (loop_error, movement)
scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'fish_swim_lesson.blend'))
print(f'Loop error {loop_error:.8f}; sampled movement {movement:.3f}', flush=True)

# Snapshot evaluated meshes into a separate scene for a four-pose contact sheet.
sheet = bpy.data.scenes.new('Swim poses')
for frame, (x,y) in zip((1,9,17,25), ((-2.1,1.7),(2.1,1.7),(-2.1,-1.7),(2.1,-1.7))):
    scene.frame_set(frame)
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    for obj in parts:
        evaluated = obj.evaluated_get(deps)
        mesh = bpy.data.meshes.new_from_object(evaluated, depsgraph=deps)
        copy = bpy.data.objects.new(f'{frame} | {obj.name}', mesh)
        sheet.collection.objects.link(copy)
        copy.matrix_world = Matrix.Translation((x,y,0)) @ evaluated.matrix_world
    text = bpy.data.curves.new('Frame label', 'FONT')
    text.body = f'Frame {frame}'
    text.size = .26
    label = bpy.data.objects.new('Frame label', text)
    sheet.collection.objects.link(label)
    label.location = (x-1.1,y-1.0,-.795)

floor_mesh = bpy.data.meshes.new('Sheet floor')
floor_mesh.from_pydata([(-100,-100,-.8),(100,-100,-.8),(100,100,-.8),(-100,100,-.8)], [], [(0,1,2,3)])
floor_mesh.update()
floor_mesh.materials.append(bpy.data.materials['Study floor'])
sheet.collection.objects.link(bpy.data.objects.new('Sheet floor', floor_mesh))
camera_data = bpy.data.cameras.new('Sheet camera')
camera_data.type = 'ORTHO'
camera_data.ortho_scale = 10
camera = bpy.data.objects.new('Sheet camera', camera_data)
sheet.collection.objects.link(camera)
camera.location = (0,-9,11)
camera.rotation_euler = (Vector((0,0,0))-camera.location).to_track_quat('-Z','Y').to_euler()
sheet.camera = camera
sheet.render.engine = 'BLENDER_WORKBENCH'
sheet.display.shading.light = 'STUDIO'
sheet.display.shading.studio_light = 'paint.sl'
sheet.display.shading.color_type = 'MATERIAL'
sheet.display.shading.show_shadows = True
sheet.view_settings.view_transform = 'Standard'
sheet.render.resolution_x, sheet.render.resolution_y = 1500, 1100
sheet.render.resolution_percentage = 100
sheet.render.image_settings.file_format = 'PNG'
sheet.render.filepath = str(OUT / 'fish_swim_poses.png')
bpy.context.window.scene = sheet
bpy.ops.render.render(write_still=True)
