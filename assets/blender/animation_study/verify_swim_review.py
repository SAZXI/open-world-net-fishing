"""Decode the revised review video and compare adjacent frames."""
import bpy
import json
import numpy as np
from pathlib import Path
from tempfile import TemporaryDirectory

out = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 12
scene.render.resolution_x, scene.render.resolution_y = 720, 540
scene.render.resolution_percentage = 100
scene.render.engine = "BLENDER_WORKBENCH"
scene.view_settings.view_transform = "Standard"
strip = scene.sequence_editor_create().strips.new_movie(
    "Swim review",str(out/"swim_wave_cubic_review0001-0024.mp4"),1,1)
assert strip.frame_final_duration == 24 and abs(strip.fps-12)<.01
frames = []
with TemporaryDirectory(prefix="swim-review-",dir=out) as tmp:
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(Path(tmp)/"frame.png")
    for frame in range(1,25):
        scene.frame_set(frame)
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath,check_existing=False)
        pixels = np.empty(len(image.pixels),dtype=np.float32)
        image.pixels.foreach_get(pixels)
        bpy.data.images.remove(image)
        rgb = pixels.reshape(-1,4)[:,:3].copy()
        assert np.isfinite(rgb).all() and rgb.std()>.01
        frames.append(rgb)
changes = [float(np.mean(np.abs(a-b))) for a,b in zip(frames,frames[1:])]
wrap = float(np.mean(np.abs(frames[-1]-frames[0])))
assert min(changes)>0 and wrap>0
report = {"frames":24,"fps":strip.fps,"size":[720,540],
          "adjacent_mean_absolute_difference":changes,"wrap_difference":wrap,
          "scope":"Decoded picture differences, including the last-to-first transition."}
(out/"swim_cubic_video_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("SWIM_VIDEO_VERIFIED",len(frames),strip.fps,wrap)
