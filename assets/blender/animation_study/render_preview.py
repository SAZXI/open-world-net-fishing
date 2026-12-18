"""Render a sampled study frame without saving changes to the source scene."""
import bpy
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
scene = bpy.context.scene
scene.frame_set(7)
camera_data = bpy.data.cameras.new("Study preview camera")
camera = bpy.data.objects.new("Study preview camera", camera_data)
scene.collection.objects.link(camera)
camera.location = (0, -11, 9)
camera.rotation_euler = (Vector((0, 0, 1.5)) - camera.location).to_track_quat("-Z", "Y").to_euler()
camera_data.type = "ORTHO"
camera_data.ortho_scale = 13
scene.camera = camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.display.shading.light = "STUDIO"
scene.display.shading.color_type = "MATERIAL"
scene.display.shading.show_shadows = True
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = 1400
scene.render.resolution_y = 700
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(out / "study_frame_07.png")
bpy.ops.render.render(write_still=True)
