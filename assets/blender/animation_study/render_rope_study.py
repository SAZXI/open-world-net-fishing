"""Render a review frame from the saved rope study without changing the blend."""
from pathlib import Path
import bpy
scene = bpy.context.scene
scene.frame_set(45)
scene.render.filepath = str(Path(bpy.data.filepath).with_name("rope_study_review.png"))
bpy.ops.render.render(write_still=True)
