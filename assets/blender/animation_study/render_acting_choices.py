"""Render key beats of the saved acting comparison."""
from pathlib import Path
import bpy

scene = bpy.context.scene
out = Path(bpy.data.filepath).parent
scene.render.resolution_x, scene.render.resolution_y = 1000, 420
scene.cycles.samples = 8
for frame in (1, 14, 32, 49, 64, 85):
    scene.frame_set(frame)
    scene.render.filepath = str(out / f"acting_review_{frame:02}.png")
    bpy.ops.render.render(write_still=True)
