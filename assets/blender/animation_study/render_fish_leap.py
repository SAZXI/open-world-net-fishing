"""Render the saved fish leap study to an H.264 MP4 in Blender 5.3."""
import bpy
from pathlib import Path

scene = bpy.context.scene
scene.render.image_settings.media_type = 'VIDEO'
scene.render.ffmpeg.format = 'MPEG4'
scene.render.ffmpeg.codec = 'H264'
scene.render.filepath = str(Path(__file__).resolve().parent/'fish_leap_')
bpy.ops.render.render(animation=True)
