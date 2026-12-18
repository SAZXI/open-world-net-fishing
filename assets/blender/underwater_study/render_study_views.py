"""Render top and side review views without changing the saved study scene."""

from __future__ import annotations

from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"


def camera_at(name: str, location: Vector, target: Vector, ortho_scale: float) -> bpy.types.Object:
    data = bpy.data.cameras.new(name + "_Data")
    camera = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(camera)
    camera.location = location
    camera.rotation_euler = (target - location).to_track_quat("-Z", "Y").to_euler()
    data.type = "ORTHO"
    data.ortho_scale = ortho_scale
    return camera


def render_view(name: str, location: Vector, target: Vector, ortho_scale: float) -> None:
    scene = bpy.context.scene
    camera = camera_at(name + "_Camera", location, target, ortho_scale)
    camera_data = camera.data
    scene.camera = camera
    scene.render.filepath = str(RENDER_DIR / (name + ".png"))
    bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(camera, do_unlink=True)
    bpy.data.cameras.remove(camera_data)


if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    render_view("underwater_study_top_view", Vector((0, 0, 90)), Vector((0, 0, -7)), 76.0)
    render_view("underwater_study_side_profile", Vector((120, 0, 12)), Vector((0, 0, -8)), 76.0)
