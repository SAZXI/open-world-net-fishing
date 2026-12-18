"""Compare flat and shelf-to-channel terrain from a swimming-height view.

The v9 study opens fresh and is never saved. Camera, materials, light, and
world stay fixed; only the seabed profile changes. Reef props are hidden so
the landform silhouette can be read without decoration.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    t = max(0.0, min(1.0, (value - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def profile_flat_basin(x: float, y: float) -> float:
    return -13.0 + 0.35 * math.sin(x * 0.10) * math.sin(y * 0.09)


def profile_shelf_channel(x: float, y: float) -> float:
    contour = y + 0.18 * x + 1.4 * math.sin(x * 0.13)
    first_drop = smoothstep(-16.0 + 0.10 * x, -2.0 + 0.10 * x, contour)
    second_drop = smoothstep(4.0 + 0.08 * x, 22.0 + 0.08 * x, contour)
    shoulder = 3.0 * math.exp(-((contour - 2.5) / 5.4) ** 2) * math.exp(-((x + 8.0) / 17.0) ** 2)
    side_ridge = 1.9 * math.exp(-((x - 22.0) / 6.0) ** 2) * math.exp(-((contour - 4.0) / 18.0) ** 2)
    trench = -3.4 * math.exp(-((x - 5.5 - 0.10 * y) / 3.4) ** 2) * smoothstep(6.0, 20.0, contour)
    broad_warp = 0.42 * math.sin(x * 0.19 + y * 0.11) + 0.28 * math.sin(y * 0.24 - x * 0.07)
    return -1.0 - 5.0 * first_drop - 12.0 * second_drop + shoulder + side_ridge + trench + broad_warp


def set_profile(obj: bpy.types.Object, height_function) -> None:
    for vertex in obj.data.vertices:
        x, y, z = vertex.co
        if z > -28.0:
            vertex.co.z = height_function(x, y)
    obj.data.update()


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    # Shape pass: remove the world volume so haze cannot hide the profile.
    if scene.world is not None and scene.world.node_tree is not None:
        output = next((node for node in scene.world.node_tree.nodes if node.bl_idname == "ShaderNodeOutputWorld"), None)
        if output is not None:
            for link in list(output.inputs["Volume"].links):
                scene.world.node_tree.links.remove(link)

    terrain = bpy.data.objects.get("Study_Seabed_Shelf_to_Channel")
    if terrain is None:
        raise RuntimeError("v9 study is missing its seabed object")
    terrain.hide_render = True

    for name in ("02_Reef_Pockets_and_Landmark", "04_Sparse_Motes_Study"):
        collection = bpy.data.collections.get(name)
        if collection is not None:
            collection.hide_render = True

    collection = bpy.data.collections.new("Terrain_Swim_Height_Comparison")
    scene.collection.children.link(collection)
    neutral = bpy.data.materials.new("Swim_Height_Neutral_Seabed")
    neutral.diffuse_color = (0.20, 0.32, 0.36, 1.0)
    neutral.use_nodes = True
    shader = neutral.node_tree.nodes.get("Principled BSDF")
    if shader is not None:
        shader.inputs["Base Color"].default_value = (0.20, 0.32, 0.36, 1.0)
        shader.inputs["Roughness"].default_value = 0.9

    camera_data = bpy.data.cameras.new("Swim_Height_Comparison_Camera_Data")
    camera = bpy.data.objects.new("Swim_Height_Comparison_Camera", camera_data)
    scene.collection.objects.link(camera)
    camera.location = Vector((0.0, -94.0, 8.0))
    target = Vector((0.0, 0.0, -15.0))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 82.0
    scene.camera = camera

    for label, height_function in (("flat", profile_flat_basin), ("shelf_channel", profile_shelf_channel)):
        comparison = terrain.copy()
        comparison.data = terrain.data.copy()
        comparison.name = f"Swim_Height_{label}"
        collection.objects.link(comparison)
        comparison.data.materials.clear()
        comparison.data.materials.append(neutral)
        comparison.hide_render = False
        set_profile(comparison, height_function)
        scene.render.filepath = str(RENDER_DIR / f"terrain_swim_height_{label}.png")
        bpy.ops.render.render(write_still=True)
        comparison.hide_render = True
        print(f"Rendered swimming-height terrain: {label}")
