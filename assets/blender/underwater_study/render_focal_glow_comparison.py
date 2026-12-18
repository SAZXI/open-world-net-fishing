"""Compare restrained and excessive coral glow in the unchanged v9 scene.

The source scene is opened fresh and never saved. Only the coral material
emission is changed; terrain, camera, haze, and lighting remain fixed.
"""

from __future__ import annotations

from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"
MATERIALS = ("Coral_Soft_Coral", "Coral_Warm_Accent")
STRENGTHS = (("off", 0.0), ("restrained", 0.25), ("overpowering", 2.0))


def set_emission(strength: float) -> None:
    for name in MATERIALS:
        material = bpy.data.materials.get(name)
        if material is None or material.node_tree is None:
            raise RuntimeError(f"Missing node material: {name}")
        shader = material.node_tree.nodes.get("Principled BSDF")
        if shader is None:
            raise RuntimeError(f"Missing Principled BSDF in {name}")
        shader.inputs["Emission Color"].default_value = shader.inputs["Base Color"].default_value
        shader.inputs["Emission Strength"].default_value = strength


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    for label, strength in STRENGTHS:
        set_emission(strength)
        scene.render.filepath = str(RENDER_DIR / f"focal_glow_{label}.png")
        bpy.ops.render.render(write_still=True)
        print(f"Rendered focal glow: {label} ({strength})")
