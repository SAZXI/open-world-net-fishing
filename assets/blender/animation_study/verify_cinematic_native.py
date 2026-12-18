"""Check the cinematic movie using Blender's native decoder and sequencer."""
import bpy
import json
import numpy as np
import tempfile
from pathlib import Path

out = Path(__file__).resolve().parent
video = out / "cast_cinematic_sequence.mp4"
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24
scene.render.resolution_x, scene.render.resolution_y = 640,432
scene.render.resolution_percentage = 100
scene.render.use_sequencer = True
strip = scene.sequence_editor_create().strips.new_movie("Cinematic review",str(video),channel=1,frame_start=1)
assert strip.frame_final_duration == 96, strip.frame_final_duration
assert abs(strip.fps-24) < .01, strip.fps
samples = {}
with tempfile.TemporaryDirectory(dir=out) as tmp:
    for frame in [1,34,35,43,54,55,75,96]:
        scene.frame_set(frame)
        scene.render.image_settings.file_format = "PNG"
        scene.render.filepath = str(Path(tmp) / "sample.png")
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(scene.render.filepath,check_existing=False)
        pixels = np.empty(640*432*4,dtype=np.float32)
        image.pixels.foreach_get(pixels)
        rgb = pixels.reshape(-1,4)[:,:3].copy()
        bpy.data.images.remove(image)
        assert np.isfinite(rgb).all() and rgb.std() > .01, frame
        samples[frame] = rgb
differences = {f"{a}-{b}":float(np.mean(np.abs(samples[a]-samples[b])))
               for a,b in [(1,34),(34,35),(35,54),(54,55),(55,75),(75,96)]}
assert all(v > 1e-4 for v in differences.values()), differences
report = {"frames":strip.frame_final_duration,"fps":strip.fps,"size":[640,432],
          "sample_frames":list(samples),"mean_absolute_rgb_differences":differences}
(out / "cinematic_native_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Native cinematic video checks passed",report)
