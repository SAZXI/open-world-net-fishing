"""Isolate underwater volume density in the unchanged v9 scene.

Camera, terrain, materials, lights, volume color, and exposure remain fixed.
Only the world volume density changes; the source blend is never saved.
"""

from __future__ import annotations

from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"
DENSITIES = (("clear", 0.0), ("haze", 0.000015))


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    world = scene.world
    if world is None or world.node_tree is None:
        raise RuntimeError("Study scene has no node-based world")
    volume = next((node for node in world.node_tree.nodes if node.bl_idname == "ShaderNodeVolumePrincipled"), None)
    if volume is None:
        raise RuntimeError("Study scene has no Principled Volume node")

    for label, density in DENSITIES:
        volume.inputs["Density"].default_value = density
        scene.render.filepath = str(RENDER_DIR / f"visibility_fog_{label}.png")
        bpy.ops.render.render(write_still=True)
        print(f"Rendered fog density: {label} ({density})")
