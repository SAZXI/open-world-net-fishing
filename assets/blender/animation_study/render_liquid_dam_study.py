"""Render four cached frames for visual review without modifying the blend."""
from pathlib import Path
import bpy

out = Path(bpy.data.filepath).parent
scene = bpy.context.scene
scene.render.resolution_x, scene.render.resolution_y = 640, 480
scene.render.resolution_percentage = 100
scene.cycles.samples = 8
for frame in (1, 12, 22, 36):
    scene.frame_set(frame)
    scene.render.filepath = str(out / f"review_{frame:02d}.png")
    bpy.ops.render.render(write_still=True)
