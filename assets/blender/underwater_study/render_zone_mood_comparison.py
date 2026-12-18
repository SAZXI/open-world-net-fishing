"""Render the same underwater study with four zone-specific lighting moods.

Run with Blender 5.3.1 in background mode from the project root. The source
scene is opened read-only; this script writes only PNG comparison renders.
"""

from __future__ import annotations

from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"


MOODS = {
    "Driftshore": {
        "density": 0.0012,
        "volume_color": (0.22, 0.52, 0.60, 1.0),
        "background_color": (0.015, 0.105, 0.16, 1.0),
        "background_strength": 0.48,
        "exposure": 0.65,
        "sun_energy": 2.4,
        "fill_energy": 8200.0,
        "deep_fill_energy": 5200.0,
        "shaft_left": 7600.0,
        "shaft_right": 3600.0,
        "plankton_emission": 0.15,
        "coral_emission": 0.0,
        "coral_pink": (0.72, 0.16, 0.31, 1.0),
        "coral_gold": (0.92, 0.42, 0.11, 1.0),
    },
    "Bluewide": {
        "density": 0.0020,
        "volume_color": (0.15, 0.39, 0.59, 1.0),
        "background_color": (0.006, 0.045, 0.095, 1.0),
        "background_strength": 0.42,
        "exposure": 0.38,
        "sun_energy": 1.9,
        "fill_energy": 6200.0,
        "deep_fill_energy": 4700.0,
        "shaft_left": 7800.0,
        "shaft_right": 4700.0,
        "plankton_emission": 0.19,
        "coral_emission": 0.0,
        "coral_pink": (0.52, 0.17, 0.34, 1.0),
        "coral_gold": (0.70, 0.34, 0.16, 1.0),
    },
    "DeepReef": {
        "density": 0.0030,
        "volume_color": (0.11, 0.30, 0.47, 1.0),
        "background_color": (0.004, 0.022, 0.065, 1.0),
        "background_strength": 0.36,
        "exposure": 0.08,
        "sun_energy": 1.3,
        "fill_energy": 4300.0,
        "deep_fill_energy": 3500.0,
        "shaft_left": 5600.0,
        "shaft_right": 3000.0,
        "plankton_emission": 0.27,
        "coral_emission": 0.08,
        "coral_pink": (0.46, 0.15, 0.36, 1.0),
        "coral_gold": (0.57, 0.28, 0.13, 1.0),
    },
    "SunkenReach": {
        "density": 0.0030,
        "volume_color": (0.085, 0.20, 0.37, 1.0),
        "background_color": (0.002, 0.010, 0.035, 1.0),
        "background_strength": 0.32,
        "exposure": 0.32,
        "sun_energy": 0.75,
        "fill_energy": 3600.0,
        "deep_fill_energy": 5600.0,
        "shaft_left": 3000.0,
        "shaft_right": 1800.0,
        "plankton_emission": 0.72,
        "coral_emission": 0.32,
        "coral_pink": (0.32, 0.12, 0.42, 1.0),
        "coral_gold": (0.56, 0.25, 0.12, 1.0),
    },
}


def set_material_base_color(name: str, color: tuple[float, float, float, float]) -> None:
    material = bpy.data.materials.get(name)
    if material is None:
        raise RuntimeError(f"Missing material: {name}")
    shader = material.node_tree.nodes.get("Principled BSDF")
    if shader is not None:
        shader.inputs["Base Color"].default_value = color
    material.diffuse_color = color


def set_emission(name: str, strength: float) -> None:
    material = bpy.data.materials.get(name)
    if material is None:
        raise RuntimeError(f"Missing material: {name}")
    shader = material.node_tree.nodes.get("Principled BSDF")
    if shader is not None and "Emission Strength" in shader.inputs:
        if "Emission Color" in shader.inputs and "Base Color" in shader.inputs:
            shader.inputs["Emission Color"].default_value = shader.inputs["Base Color"].default_value
        shader.inputs["Emission Strength"].default_value = strength


def render_mood(name: str, values: dict[str, object]) -> None:
    scene = bpy.context.scene
    world = scene.world
    if world is None or world.node_tree is None:
        raise RuntimeError("Study scene has no node-based world")

    background = next((node for node in world.node_tree.nodes if node.bl_idname == "ShaderNodeBackground"), None)
    volume = next((node for node in world.node_tree.nodes if node.bl_idname == "ShaderNodeVolumePrincipled"), None)
    if background is None or volume is None:
        raise RuntimeError("Study world is missing the expected background or volume node")

    background.inputs["Color"].default_value = values["background_color"]
    background.inputs["Strength"].default_value = values["background_strength"]
    volume.inputs["Color"].default_value = values["volume_color"]
    volume.inputs["Density"].default_value = values["density"]
    scene.view_settings.exposure = values["exposure"]

    bpy.data.lights["Shallow_Directional_Sun"].energy = values["sun_energy"]
    bpy.data.lights["Soft_Shallow_Fill"].energy = values["fill_energy"]
    bpy.data.lights["Cool_Deep_Fill"].energy = values["deep_fill_energy"]
    bpy.data.lights["Shallow_Soft_Shaft_Left"].energy = values["shaft_left"]
    bpy.data.lights["Shallow_Soft_Shaft_Right"].energy = values["shaft_right"]

    set_material_base_color("Coral_Soft_Coral", values["coral_pink"])
    set_material_base_color("Coral_Warm_Accent", values["coral_gold"])
    set_emission("Plankton_Faint_Cyan", values["plankton_emission"])
    set_emission("Coral_Soft_Coral", values["coral_emission"])

    scene.render.filepath = str(RENDER_DIR / f"zone_mood_{name.lower()}.png")
    bpy.ops.render.render(write_still=True)
    print(f"Rendered {name}: density={values['density']}, exposure={values['exposure']}")


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.eevee.volumetric_samples = 48
    for mood_name, settings in MOODS.items():
        render_mood(mood_name, settings)
