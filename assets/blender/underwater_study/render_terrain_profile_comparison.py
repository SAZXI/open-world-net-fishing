"""Render three terrain profiles with the v9 study camera and lighting.

The original study file is opened read-only and is never saved. The comparison
uses only the seabed, neutral material, and shared lighting so composition is
the variable being studied rather than props, palette, or weather.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"


def profile_flat_basin(x: float, y: float) -> float:
    return -13.0 + 0.35 * math.sin(x * 0.10) * math.sin(y * 0.09)


def profile_repeated_terraces(x: float, y: float) -> float:
    contour = y + 0.18 * x + 1.4 * math.sin(x * 0.13)
    if contour < -13.0:
        return -4.5
    if contour < 0.0:
        return -10.0
    if contour < 14.0:
        return -16.0
    return -21.0


def profile_asymmetric_shelf(x: float, y: float) -> float:
    contour = y + 0.18 * x + 1.4 * math.sin(x * 0.13)
    first_drop = smoothstep(-16.0 + 0.10 * x, -2.0 + 0.10 * x, contour)
    second_drop = smoothstep(4.0 + 0.08 * x, 22.0 + 0.08 * x, contour)
    shoulder = 3.0 * math.exp(-((contour - 2.5) / 5.4) ** 2) * math.exp(-((x + 8.0) / 17.0) ** 2)
    side_ridge = 1.9 * math.exp(-((x - 22.0) / 6.0) ** 2) * math.exp(-((contour - 4.0) / 18.0) ** 2)
    trench = -3.4 * math.exp(-((x - 5.5 - 0.10 * y) / 3.4) ** 2) * smoothstep(6.0, 20.0, contour)
    broad_warp = 0.42 * math.sin(x * 0.19 + y * 0.11) + 0.28 * math.sin(y * 0.24 - x * 0.07)
    return -1.0 - 5.0 * first_drop - 12.0 * second_drop + shoulder + side_ridge + trench + broad_warp


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    t = max(0.0, min(1.0, (value - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def set_profile(obj: bpy.types.Object, height_function) -> None:
    mesh = obj.data
    for vertex in mesh.vertices:
        x, y, z = vertex.co
        if z > -28.0:
            vertex.co.z = height_function(x, y)
    mesh.update()


def camera_at(scene: bpy.types.Scene) -> bpy.types.Object:
    data = bpy.data.cameras.new("Terrain_Profile_Comparison_Camera_Data")
    camera = bpy.data.objects.new("Terrain_Profile_Comparison_Camera", data)
    scene.collection.objects.link(camera)
    camera.location = Vector((120.0, 0.0, 12.0))
    target = Vector((0.0, 0.0, -8.0))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    data.type = "ORTHO"
    data.ortho_scale = 79.0
    return camera


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1000
    scene.render.resolution_y = 750
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    terrain = bpy.data.objects.get("Study_Seabed_Shelf_to_Channel")
    if terrain is None:
        raise RuntimeError("v9 study is missing its seabed object")

    terrain_collection = bpy.data.collections.new("Terrain_Profile_Comparison")
    scene.collection.children.link(terrain_collection)
    neutral = bpy.data.materials.new("Comparison_Neutral_Seabed")
    neutral.diffuse_color = (0.20, 0.32, 0.36, 1.0)
    neutral.use_nodes = True
    neutral_bsdf = neutral.node_tree.nodes.get("Principled BSDF")
    neutral_bsdf.inputs["Base Color"].default_value = (0.20, 0.32, 0.36, 1.0)
    neutral_bsdf.inputs["Roughness"].default_value = 0.9

    for collection_name in ("02_Reef_Pockets_and_Landmark", "04_Sparse_Motes_Study"):
        collection = bpy.data.collections.get(collection_name)
        if collection is not None:
            collection.hide_render = True
    terrain.hide_render = True
    camera = camera_at(scene)
    scene.camera = camera

    profiles = (
        ("flat_basin", profile_flat_basin),
        ("repeated_terraces", profile_repeated_terraces),
        ("asymmetric_shelf_channel", profile_asymmetric_shelf),
    )
    for name, height_function in profiles:
        comparison = terrain.copy()
        comparison.data = terrain.data.copy()
        comparison.name = f"Comparison_{name}"
        terrain_collection.objects.link(comparison)
        comparison.data.materials.clear()
        comparison.data.materials.append(neutral)
        comparison.hide_render = False
        set_profile(comparison, height_function)
        scene.render.filepath = str(RENDER_DIR / f"terrain_profile_{name}.png")
        bpy.ops.render.render(write_still=True)
        comparison.hide_render = True
        print(f"Rendered terrain profile: {name}")
