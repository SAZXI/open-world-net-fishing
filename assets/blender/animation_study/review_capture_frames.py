"""Make a local contact sheet from a video. Pass input and output after --."""
import bpy
import numpy as np
import sys
import tempfile
from pathlib import Path

args = sys.argv[sys.argv.index("--")+1:]
if len(args) != 2:
    raise ValueError("Expected video path and output PNG path")
source, destination = (Path(x).resolve() for x in args)
scene = bpy.context.scene
scene.render.engine = 'BLENDER_WORKBENCH'
scene.render.resolution_x, scene.render.resolution_y = 760, 376
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'Standard'
strip = scene.sequence_editor_create().strips.new_movie("Review", str(source), 1, 1)
if strip.fps <= 0:
    raise ValueError("Video frame rate unavailable")
scene.render.fps = max(1, round(strip.fps))
scene.render.fps_base = scene.render.fps / strip.fps
frames = [int(strip.left_handle) + round(i * (strip.duration-1) / 5) for i in range(6)]
width, height = 760, 376
sheet = np.zeros((height*2, width*3, 4), dtype=np.float32)
with tempfile.TemporaryDirectory(dir=destination.parent) as temp:
    for i, frame in enumerate(frames):
        scene.frame_set(frame)
        path = str(Path(temp) / ("frame_%d.png" % i))
        scene.render.image_settings.file_format = 'PNG'
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        image = bpy.data.images.load(path, check_existing=False)
        pixels = np.empty(width*height*4, dtype=np.float32)
        image.pixels.foreach_get(pixels)
        row, col = 1-i//3, i%3
        sheet[row*height:(row+1)*height, col*width:(col+1)*width] = pixels.reshape(height,width,4)
        bpy.data.images.remove(image)
out = bpy.data.images.new("Contact sheet", width*3, height*2, alpha=True)
out.pixels.foreach_set(sheet.ravel())
out.filepath_raw = str(destination)
out.file_format = 'PNG'
out.save()
