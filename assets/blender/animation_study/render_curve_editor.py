"""Render a review frame from the saved curve comparison."""
from pathlib import Path
import bpy

scene = bpy.context.scene
scene.frame_set(21)
scene.cycles.samples = 8
scene.render.filepath = str(Path(bpy.data.filepath).with_name("curve_editor_review.png"))
bpy.ops.render.render(write_still=True)
