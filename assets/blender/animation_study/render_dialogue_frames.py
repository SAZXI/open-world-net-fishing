"""Render dialogue study samples to the supplied temporary directory."""
import bpy
import sys
from pathlib import Path

folder = Path(sys.argv[sys.argv.index("--") + 1])
scene = bpy.context.scene
scene.render.resolution_x = scene.render.resolution_y = 320
for frame in (1, 5, 8, 12, 15, 17, 20, 24, 26, 28, 31, 36, 40, 44, 48, 51):
    scene.frame_set(frame)
    scene.render.filepath = str(folder / f"{frame:02}.png")
    bpy.ops.render.render(write_still=True)
