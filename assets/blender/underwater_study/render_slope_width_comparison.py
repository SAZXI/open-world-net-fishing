"""Compare abrupt, medium, and broad seabed transitions at one profile view.

Only the width of the two shelf-to-channel transitions changes. Endpoint
heights, irregular contour, material, lighting, and camera remain fixed.
The v9 source scene is opened fresh and is never saved.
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


def profile_with_transition_width(width: float):
    def height(x: float, y: float) -> float:
        contour = y + 0.18 * x + 1.4 * math.sin(x * 0.13)
        first_drop = smoothstep(-9.0 - width * 0.5, -9.0 + width * 0.5, contour)
        second_drop = smoothstep(13.0 - width * 0.5, 13.0 + width * 0.5, contour)
        shoulder = 3.0 * math.exp(-((contour - 2.5) / 5.4) ** 2) * math.exp(-((x + 8.0) / 17.0) ** 2)
        side_ridge = 1.9 * math.exp(-((x - 22.0) / 6.0) ** 2) * math.exp(-((contour - 4.0) / 18.0) ** 2)
        trench = -3.4 * math.exp(-((x - 5.5 - 0.10 * y) / 3.4) ** 2) * smoothstep(6.0, 20.0, contour)
        broad_warp = 0.42 * math.sin(x * 0.19 + y * 0.11) + 0.28 * math.sin(y * 0.24 - x * 0.07)
        return -1.0 - 5.0 * first_drop - 12.0 * second_drop + shoulder + side_ridge + trench + broad_warp

    return height


def set_profile(obj: bpy.types.Object, height_function) -> None:
    for vertex in obj.data.vertices:
        x, y, z = vertex.co
        if z > -28.0:
            vertex.co.z = height_function(x, y)
    obj.data.update()


def camera_at(scene: bpy.types.Scene) -> bpy.types.Object:
    data = bpy.data.cameras.new("Slope_Width_Comparison_Camera_Data")
    camera = bpy.data.objects.new("Slope_Width_Comparison_Camera", data)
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

    comparison = bpy.data.collections.new("Slope_Width_Comparison")
    scene.collection.children.link(comparison)
    neutral = bpy.data.materials.new("Slope_Comparison_Neutral_Seabed")
    neutral.diffuse_color = (0.20, 0.32, 0.36, 1.0)
    neutral.use_nodes = True
    shader = neutral.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (0.20, 0.32, 0.36, 1.0)
    shader.inputs["Roughness"].default_value = 0.9

    for name in ("02_Reef_Pockets_and_Landmark", "04_Sparse_Motes_Study"):
        collection = bpy.data.collections.get(name)
        if collection is not None:
            collection.hide_render = True
    terrain.hide_render = True
    scene.camera = camera_at(scene)

    for label, width in (("08", 8.0), ("18", 18.0), ("30", 30.0)):
        obj = terrain.copy()
        obj.data = terrain.data.copy()
        obj.name = f"TransitionWidth_{label}_Studs"
        comparison.objects.link(obj)
        obj.data.materials.clear()
        obj.data.materials.append(neutral)
        obj.hide_render = False
        set_profile(obj, profile_with_transition_width(width))
        scene.render.filepath = str(RENDER_DIR / f"slope_width_{label}_studs.png")
        bpy.ops.render.render(write_still=True)
        print(f"Rendered transition width {width} studs")
        obj.hide_render = True
