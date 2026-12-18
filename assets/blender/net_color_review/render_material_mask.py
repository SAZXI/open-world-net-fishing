"""Render material IDs using the contact sheet camera. Never save the source scene."""
import json
from pathlib import Path
import bpy

here = Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(here.parent / "net_designs_color/net_designs.blend"))
scene = bpy.context.scene
names = json.loads((here.parent / "net_designs_color/net_palettes.json").read_text(encoding="utf-8"))
def linear(n):
    x = n / 255
    return x / 12.92 if x < .04045 else ((x + .055) / 1.055) ** 2.4

keys = []
for name in names:
    obj = bpy.data.objects[name]
    for mat in obj.data.materials:
        key = name + "/" + mat.name.split(" | ", 1)[1]
        index = len(keys)
        keys.append(key)
        rgb = [32 + (index % 6)*36, 32 + ((index//6) % 6)*36, 32 + (index//36)*36]
        mat.diffuse_color = (*map(linear, rgb), 1)
for obj in scene.objects:
    if obj.name not in names and obj.type != "CAMERA":
        obj.hide_render = True
scene.render.engine = "BLENDER_WORKBENCH"
shading = scene.display.shading
shading.light = "FLAT"
shading.color_type = "MATERIAL"
shading.show_shadows = False
shading.show_cavity = False
shading.show_specular_highlight = False
shading.background_type = "VIEWPORT"
shading.background_color = (0, 0, 0)
scene.view_settings.view_transform = "Standard"
scene.render.resolution_x = 1200
scene.render.resolution_y = 760
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(here / "material_mask.png")
(here / "material_keys.json").write_text(json.dumps(keys), encoding="utf-8")
bpy.ops.render.render(write_still=True)
