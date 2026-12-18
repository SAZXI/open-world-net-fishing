"""Render a six-pose review sheet and check the authored leap timing."""
import bpy
import math
import numpy as np
import tempfile
import shutil
from pathlib import Path

out = Path(__file__).resolve().parent
scene = bpy.context.scene
root = bpy.data.objects['Fish body motion']
frames = (8,17,32,47,52,65)
positions = {}
for frame in range(1,73):
    scene.frame_set(frame)
    positions[frame] = root.location.copy()
assert abs(positions[32].z-1.55)<1e-5
assert abs(positions[17].z)<1e-5 and abs(positions[47].z)<1e-5
assert positions[8].z<0 and positions[65].z<0
with tempfile.TemporaryDirectory(prefix='leap_review_',dir=out) as folder:
    tiles = []
    for frame in frames:
        scene.frame_set(frame)
        path = Path(folder)/f'{frame}.png'
        scene.render.image_settings.media_type = 'IMAGE'
        scene.render.image_settings.file_format = 'PNG'
        scene.render.filepath = str(path)
        bpy.ops.render.render(write_still=True)
        if frame == 32:
            shutil.copyfile(path,out/'fish_leap_frame.png')
        image = bpy.data.images.load(str(path),check_existing=False)
        w,h = image.size
        pixels = np.empty(w*h*4,dtype=np.float32)
        image.pixels.foreach_get(pixels)
        tiles.append(pixels.reshape(h,w,4))
        bpy.data.images.remove(image)
    sheet = np.concatenate((np.concatenate(tiles[3:6],axis=1),np.concatenate(tiles[0:3],axis=1)),axis=0)
    image = bpy.data.images.new('Leap review',width=w*3,height=h*2,alpha=True)
    image.pixels.foreach_set(sheet.ravel())
    image.filepath_raw = str(out/'fish_leap_review.png')
    image.file_format = 'PNG'
    image.save()
print('LEAP REVIEW', {'frames':frames,'apex_height':positions[32].z,'fps':scene.render.fps})
