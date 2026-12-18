"""Render the saved acting comparison to an H.264 video."""
from pathlib import Path
import bpy

scene = bpy.context.scene
out = Path(bpy.data.filepath).parent
scene.render.resolution_x, scene.render.resolution_y = 1000, 420
scene.render.resolution_percentage = 100
scene.cycles.samples = 8
scene.render.image_settings.media_type = "VIDEO"
scene.render.ffmpeg.format = "MPEG4"
scene.render.ffmpeg.codec = "H264"
scene.render.ffmpeg.constant_rate_factor = "MEDIUM"
scene.render.filepath = str(out / "acting_choices_playback")
bpy.ops.render.render(animation=True)
