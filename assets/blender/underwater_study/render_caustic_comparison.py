"""Compare no caustics, a subtle caustic pass, and an over-strong pass.

This opens the v9 study and writes preview PNGs only; the source .blend is not saved.
Run with Blender 5.3.1 in background mode from the project root.
"""

from __future__ import annotations

from pathlib import Path

import bpy


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"
MATERIAL_NAME = "Seabed_Flat_Shaded_Zone_Tint"


def math_node(nodes: bpy.types.Nodes, name: str, operation: str) -> bpy.types.Node:
    node = nodes.new("ShaderNodeMath")
    node.name = name
    node.label = name
    node.operation = operation
    return node


def build_caustic_nodes() -> tuple[bpy.types.Material, bpy.types.Node, bpy.types.Node]:
    material = bpy.data.materials.get(MATERIAL_NAME)
    if material is None or material.node_tree is None:
        raise RuntimeError(f"Missing node material: {MATERIAL_NAME}")
    nodes = material.node_tree.nodes
    links = material.node_tree.links
    shader = nodes.get("Principled BSDF")
    vertex_tint = next((node for node in nodes if node.bl_idname == "ShaderNodeVertexColor"), None)
    if shader is None or vertex_tint is None:
        raise RuntimeError("Seabed tint material is missing its shader or vertex color node")

    geometry = nodes.new("ShaderNodeNewGeometry")
    geometry.label = "Seabed position"
    noise = nodes.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 0.12
    noise.inputs["Detail"].default_value = 2.0
    noise.label = "Broad distortion"

    center_noise = nodes.new("ShaderNodeVectorMath")
    center_noise.operation = "SUBTRACT"
    center_noise.inputs[1].default_value = (0.5, 0.5, 0.5)
    warp_amount = nodes.new("ShaderNodeVectorMath")
    warp_amount.operation = "SCALE"
    warp_amount.inputs["Scale"].default_value = 0.42
    distorted_position = nodes.new("ShaderNodeVectorMath")
    distorted_position.operation = "ADD"
    links.new(geometry.outputs["Position"], noise.inputs["Vector"])
    links.new(noise.outputs["Color"], center_noise.inputs[0])
    links.new(center_noise.outputs["Vector"], warp_amount.inputs[0])
    links.new(geometry.outputs["Position"], distorted_position.inputs[0])
    links.new(warp_amount.outputs["Vector"], distorted_position.inputs[1])

    # Intersect two broad, distorted wave bands. This produces rounded,
    # flowing highlights instead of the Voronoi study's cracked-cell edges.
    wave_masks = []
    for direction in ("X", "DIAGONAL"):
        wave = nodes.new("ShaderNodeTexWave")
        wave.wave_type = "BANDS"
        wave.bands_direction = direction
        wave.inputs["Scale"].default_value = 1.4
        wave.inputs["Distortion"].default_value = 6.0
        wave.inputs["Detail"].default_value = 2.0
        wave.label = f"Distorted {direction} caustic bands"
        links.new(distorted_position.outputs["Vector"], wave.inputs["Vector"])
        band = nodes.new("ShaderNodeMapRange")
        band.clamp = True
        band.inputs["From Min"].default_value = 0.48
        band.inputs["From Max"].default_value = 0.61
        band.inputs["To Min"].default_value = 0.0
        band.inputs["To Max"].default_value = 1.0
        band.label = f"Soft {direction} band highlights"
        links.new(wave.outputs["Color"], band.inputs["Value"])
        wave_masks.append(band)
    intersections = math_node(nodes, "Intersect caustic bands", "MULTIPLY")
    links.new(wave_masks[0].outputs["Result"], intersections.inputs[0])
    links.new(wave_masks[1].outputs["Result"], intersections.inputs[1])

    separate = nodes.new("ShaderNodeSeparateColor")
    separate.mode = "RGB"
    links.new(vertex_tint.outputs["Color"], separate.inputs["Color"])
    sand_delta = math_node(nodes, "Sand color difference", "SUBTRACT")
    links.new(separate.outputs["Red"], sand_delta.inputs[0])
    links.new(separate.outputs["Blue"], sand_delta.inputs[1])
    sand_mask = nodes.new("ShaderNodeMapRange")
    sand_mask.clamp = True
    sand_mask.inputs["From Min"].default_value = 0.0
    sand_mask.inputs["From Max"].default_value = 0.28
    sand_mask.inputs["To Min"].default_value = 0.0
    sand_mask.inputs["To Max"].default_value = 1.0
    sand_mask.label = "Shallow sand mask"
    links.new(sand_delta.outputs["Value"], sand_mask.inputs["Value"])

    normal_split = nodes.new("ShaderNodeSeparateXYZ")
    links.new(geometry.outputs["Normal"], normal_split.inputs["Vector"])
    upward_mask = nodes.new("ShaderNodeMapRange")
    upward_mask.clamp = True
    upward_mask.inputs["From Min"].default_value = 0.15
    upward_mask.inputs["From Max"].default_value = 0.9
    upward_mask.inputs["To Min"].default_value = 0.0
    upward_mask.inputs["To Max"].default_value = 1.0
    upward_mask.label = "Only upward-facing seabed"
    links.new(normal_split.outputs["Z"], upward_mask.inputs["Value"])

    shallow_edges = math_node(nodes, "Caustics on sand only", "MULTIPLY")
    links.new(intersections.outputs["Value"], shallow_edges.inputs[0])
    links.new(sand_mask.outputs["Result"], shallow_edges.inputs[1])
    top_surface_mask = math_node(nodes, "Limit to seabed top faces", "MULTIPLY")
    links.new(shallow_edges.outputs["Value"], top_surface_mask.inputs[0])
    links.new(upward_mask.outputs["Result"], top_surface_mask.inputs[1])
    strength = math_node(nodes, "Caustic strength", "MULTIPLY")
    strength.inputs[1].default_value = 0.22
    links.new(top_surface_mask.outputs["Value"], strength.inputs[0])

    tint_mix = nodes.new("ShaderNodeMixRGB")
    tint_mix.blend_type = "MIX"
    tint_mix.inputs[2].default_value = (0.36, 0.78, 0.88, 1.0)
    tint_mix.label = "Subtle cool caustic tint"
    links.new(strength.outputs["Value"], tint_mix.inputs[0])
    links.new(vertex_tint.outputs["Color"], tint_mix.inputs[1])
    links.new(tint_mix.outputs["Color"], shader.inputs["Base Color"])

    emission_strength = math_node(nodes, "Caustic emission strength", "MULTIPLY")
    emission_strength.inputs[1].default_value = 0.30
    links.new(top_surface_mask.outputs["Value"], emission_strength.inputs[0])
    shader.inputs["Emission Color"].default_value = (0.22, 0.62, 0.76, 1.0)
    links.new(emission_strength.outputs["Value"], shader.inputs["Emission Strength"])
    return material, strength, emission_strength


def set_strength(node: bpy.types.Node, emission_node: bpy.types.Node, value: float) -> None:
    node.inputs[1].default_value = value
    emission_node.inputs[1].default_value = value * 0.30


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    _material, strength_node, emission_node = build_caustic_nodes()
    for name, strength_value in (("off", 0.0), ("subtle", 0.08), ("too_strong", 0.42)):
        set_strength(strength_node, emission_node, strength_value)
        scene.render.filepath = str(RENDER_DIR / f"caustic_study_{name}.png")
        bpy.ops.render.render(write_still=True)
        print(f"Rendered caustic mode {name}: {strength_value}")
