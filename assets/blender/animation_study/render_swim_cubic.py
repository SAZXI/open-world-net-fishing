"""Render the revised swim loop at half speed for visual review."""
import bpy
from pathlib import Path

scene = bpy.context.scene
scene.render.resolution_percentage = 60
scene.render.fps = 12
scene.render.image_settings.media_type = "VIDEO"
scene.render.ffmpeg.format = "MPEG4"
scene.render.ffmpeg.codec = "H264"
scene.render.filepath = str(Path(bpy.data.filepath).parent/"swim_wave_cubic_review")
bpy.ops.render.render(animation=True)
