"""Render the edited sequence into the temporary folder passed after --."""
import bpy
import sys
from pathlib import Path

folder = Path(sys.argv[sys.argv.index("--") + 1])
scene = bpy.context.scene
scene.render.resolution_x, scene.render.resolution_y = 640, 400
for frame in range(1, 97):
    scene.frame_set(frame)
    name = "Shot 01 | Establish" if frame < 35 else "Shot 02 | Release" if frame < 55 else "Shot 03 | Landing"
    scene.camera = bpy.data.objects[name]
    scene.render.filepath = str(folder / f"{frame:03}.png")
    bpy.ops.render.render(write_still=True)
