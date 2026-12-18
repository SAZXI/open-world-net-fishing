"""Render the staged cast poses to the directory supplied after --."""
import bpy
import sys
from pathlib import Path

folder = Path(sys.argv[sys.argv.index("--") + 1])
scene = bpy.context.scene
scene.render.resolution_x, scene.render.resolution_y = 560, 350
scene.render.image_settings.file_format = "PNG"
for frame in (1, 9, 16, 19, 22, 27, 35, 43, 49):
    scene.frame_set(frame)
    scene.render.filepath = str(folder / f"{frame:02}.png")
    bpy.ops.render.render(write_still=True)
