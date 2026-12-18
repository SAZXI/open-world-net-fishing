"""Render checkpoints for a restrained underwater caustic drift study.

The v9 blend is opened fresh and never saved. A subtle caustic pattern scrolls
over nearby sand while terrain, camera, lighting, palette, and effect strength
stay fixed. Three PNG checkpoints show how the pattern changes over time.
"""

from __future__ import annotations

import sys
from pathlib import Path

import bpy
from mathutils import Vector


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"
sys.path.insert(0, str(ROOT))
from render_caustic_comparison import build_caustic_nodes, set_strength  # noqa: E402


def animate_caustic_offset(material: bpy.types.Material) -> None:
    tree = material.node_tree
    nodes = tree.nodes
    links = tree.links
    wave_nodes = [node for node in nodes if node.bl_idname == "ShaderNodeTexWave"]
    if not wave_nodes:
        raise RuntimeError("Caustic setup has no wave bands")

    offset_nodes = []
    for index, wave in enumerate(wave_nodes):
        vector_links = list(wave.inputs["Vector"].links)
        if len(vector_links) != 1:
            raise RuntimeError(f"Expected one vector input link for {wave.name}")
        source = vector_links[0].from_socket
        links.remove(vector_links[0])

        offset = nodes.new("ShaderNodeVectorMath")
        offset.name = f"Animated_Caustic_Offset_{index}"
        offset.label = "Slow drifting caustics"
        offset.operation = "ADD"
        links.new(source, offset.inputs[0])
        links.new(offset.outputs["Vector"], wave.inputs["Vector"])
        offset_nodes.append(offset)

    tree.animation_data_create()
    for offset in offset_nodes:
        vector_socket = offset.inputs[1]
        for frame, value in ((1, (0.0, 0.0, 0.0)), (49, (2.8, 1.6, 0.0))):
            vector_socket.default_value = value
            vector_socket.keyframe_insert(data_path="default_value", frame=frame)

if __name__ == "__main__":
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(BLEND_PATH))
    scene = bpy.context.scene
    scene.render.resolution_x = 960
    scene.render.resolution_y = 600
    scene.render.resolution_percentage = 100
    scene.render.fps = 24
    scene.render.fps_base = 1.0
    scene.frame_start = 1
    scene.frame_end = 48

    material, strength_node, emission_node = build_caustic_nodes()
    set_strength(strength_node, emission_node, 0.22)
    wave_nodes = [node for node in material.node_tree.nodes if node.bl_idname == "ShaderNodeTexWave"]
    for wave, scale, distortion in zip(wave_nodes, (0.20, 0.27), (4.0, 6.5)):
        wave.inputs["Scale"].default_value = scale
        wave.inputs["Distortion"].default_value = distortion
        wave.inputs["Detail"].default_value = 2.0
    animate_caustic_offset(material)

    for name in ("02_Reef_Pockets_and_Landmark", "04_Sparse_Motes_Study"):
        collection = bpy.data.collections.get(name)
        if collection is not None:
            collection.hide_render = True

    camera_data = bpy.data.cameras.new("Caustic_Motion_Detail_Camera_Data")
    camera = bpy.data.objects.new("Caustic_Motion_Detail_Camera", camera_data)
    scene.collection.objects.link(camera)
    camera.location = (-18.0, -25.0, 10.0)
    target = Vector((-18.0, -25.0, -1.0))
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 30.0
    scene.camera = camera

    scene.render.image_settings.file_format = "PNG"
    for frame in (1, 24, 48):
        scene.frame_set(frame)
        scene.render.filepath = str(RENDER_DIR / f"caustic_motion_frame_{frame:02d}.png")
        bpy.ops.render.render(write_still=True)

    print("Rendered caustic motion checkpoints")
