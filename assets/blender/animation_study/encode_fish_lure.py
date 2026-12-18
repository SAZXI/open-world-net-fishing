"""Encode numbered fish acting PNG frames with Blender's sequencer."""
import bpy
import sys
from pathlib import Path

args=sys.argv[sys.argv.index("--")+1:]
folder=Path(args[0]).resolve()
output=Path(args[1]).resolve()
frames=[folder/f"frame_{i:03}.png" for i in range(1,49)]
assert all(p.is_file() for p in frames)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.frame_start,scene.frame_end=1,48
scene.render.fps=24
scene.render.resolution_x,scene.render.resolution_y=640,360
scene.render.resolution_percentage=100
scene.render.engine="BLENDER_WORKBENCH"
scene.view_settings.view_transform="Standard"
editor=scene.sequence_editor_create()
strip=editor.strips.new_image("Fish acting frames",str(frames[0]),channel=1,frame_start=1)
for frame in frames[1:]:
    strip.elements.append(frame.name)
assert strip.frame_final_duration==48,strip.frame_final_duration
scene.render.use_sequencer=True
scene.render.image_settings.media_type="VIDEO"
scene.render.ffmpeg.format="MPEG4"
scene.render.ffmpeg.codec="H264"
scene.render.ffmpeg.audio_codec="NONE"
scene.render.ffmpeg.constant_rate_factor="HIGH"
scene.render.filepath=str(output)
scene.render.use_file_extension=False
bpy.ops.render.render(animation=True)
assert output.is_file(),output
print("Encoded",output)
