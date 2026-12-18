from pathlib import Path
import bpy
from mathutils import Vector

here=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here/"net_designs.blend"))
scene=bpy.context.scene
for obj in scene.objects:
    obj.hide_render=True
net=bpy.data.objects["GoldenNet"]
net.hide_render=False
net.location=(0,0,0)
bpy.ops.object.camera_add()
camera=bpy.context.object
scene.camera=camera
camera.data.type="PERSP"
camera.data.lens=45
scene.render.resolution_x=1024
scene.render.resolution_y=768
scene.render.resolution_percentage=100
(here/"previews").mkdir(exist_ok=True)
for label,position in [("close",(9,-13,10)),("side",(0,-17,3)),("underside",(8,-12,-10)),("distance",(25,-40,27))]:
    camera.location=position
    camera.rotation_euler=(Vector((0,0,.6))-camera.location).to_track_quat("-Z","Y").to_euler()
    scene.render.filepath=str(here/"previews"/("review_"+label+".png"))
    bpy.ops.render.render(write_still=True)
