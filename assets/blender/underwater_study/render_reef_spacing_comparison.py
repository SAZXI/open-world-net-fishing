"""Compare sparse, balanced, and crowded reef framing at one camera and mood.

The v9 study is opened fresh and never saved. Only its reef objects are hidden
or duplicated; terrain, lighting, atmosphere, and camera stay fixed.
"""

from __future__ import annotations

from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"
REEF_COLLECTION = "02_Reef_Pockets_and_Landmark"


def set_prefix_visibility(collection: bpy.types.Collection, prefixes: tuple[str, ...]) -> None:
    for obj in collection.objects:
        obj.hide_render = not any(obj.name.startswith(prefix) for prefix in prefixes)


def duplicate_cluster(collection: bpy.types.Collection, prefix: str, offset: Vector) -> None:
    originals = [obj for obj in collection.objects if obj.name.startswith(prefix)]
    if not originals:
        raise RuntimeError(f"No reef objects found for prefix {prefix}")
    for original in originals:
        duplicate = original.copy()
        if original.data is not None:
            duplicate.data = original.data.copy()
        duplicate.name = f"Crowded_{original.name}"
        duplicate.location = original.location + offset
        duplicate.hide_render = False
        collection.objects.link(duplicate)


def render(scene: bpy.types.Scene, name: str) -> None:
    scene.render.filepath = str(RENDER_DIR / f"reef_spacing_{name}.png")
    bpy.ops.render.render(write_still=True)
    print(f"Rendered reef spacing: {name}")


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    reef = bpy.data.collections.get(REEF_COLLECTION)
    if reef is None:
        raise RuntimeError(f"Missing reef collection: {REEF_COLLECTION}")

    # Sparse: one reef pocket, one edge frame, and the distant landmark.
    set_prefix_visibility(reef, (
        "Reef_Pocket_Left_Foreground",
        "Kelp_Frame_Left",
        "Hero_Landmark_Stone_Arch",
    ))
    render(scene, "sparse")

    # Balanced: the original v9 arrangement, including the open center lane.
    for obj in reef.objects:
        obj.hide_render = False
    render(scene, "balanced")

    # Crowded: repeat existing cluster silhouettes into the central swim lane.
    duplicate_cluster(reef, "Reef_Pocket_Left_Foreground", Vector((12.0, -5.0, 0.0)))
    duplicate_cluster(reef, "Reef_Pocket_Left_Back", Vector((12.0, -12.0, 0.0)))
    duplicate_cluster(reef, "Reef_Pocket_Right_Back", Vector((-12.0, -12.0, 0.0)))
    duplicate_cluster(reef, "Kelp_Frame_Left", Vector((10.0, -14.0, 0.0)))
    duplicate_cluster(reef, "Kelp_Frame_Right", Vector((-13.0, -9.0, 0.0)))
    render(scene, "crowded")
