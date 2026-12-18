"""Render a sampled cloth pose without changing the saved study."""
import bpy
from pathlib import Path

scene = bpy.context.scene
scene.frame_set(31)
scene.render.filepath = str(Path(__file__).resolve().parent / "cloth_frame_31.png")
bpy.ops.render.render(write_still=True)
