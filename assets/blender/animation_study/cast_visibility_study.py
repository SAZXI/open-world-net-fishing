"""Measure hand and net visibility in three views of the saved cast."""
import bpy
import json
import numpy as np
from pathlib import Path
from mathutils import Vector

out = Path(__file__).resolve().parent
images = out/"cast_visibility_samples"
images.mkdir(exist_ok=True)
scratch = images/"_scratch.png"
scene = bpy.context.scene
original = scene.camera
scene.render.engine = "BLENDER_WORKBENCH"
scene.render.resolution_x, scene.render.resolution_y = 480, 300
scene.render.resolution_percentage = 100
scene.display.render_aa = "OFF"
shading = scene.display.shading
shading.light = "FLAT"
shading.color_type = "OBJECT"
shading.background_type = "VIEWPORT"
shading.background_color = (0, 0, 0)
shading.show_shadows = False
scene.view_settings.view_transform = "Standard"
scene.render.image_settings.file_format = "PNG"

def camera(name, location):
    data = bpy.data.cameras.new(name)
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector((0,0,.85))-obj.location).to_track_quat("-Z","Y").to_euler()
    data.type, data.ortho_scale = "ORTHO", 6.8
    return obj

views = {"original": original, "side": camera("Side study", (0,-8,2.5)),
         "front": camera("Front study", (8,0,2.5))}
geometry = [o for o in scene.objects if o.type in {"MESH","CURVE"}]
def category(obj):
    if obj.name == "Hand":
        return "hand"
    if obj.name.startswith(("Net ring","Net spoke")):
        return "net"
    return "other"

def render(path):
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    image = bpy.data.images.load(str(path), check_existing=False)
    image.colorspace_settings.name = "Non-Color"
    pixels = np.empty(len(image.pixels), dtype=np.float32)
    image.pixels.foreach_get(pixels)
    rgba = pixels.reshape((-1,4))
    r,g,b = rgba[:,0],rgba[:,1],rgba[:,2]
    masks = {"hand": (r>.6)&(r>2*g)&(r>2*b),
             "net": (g>.6)&(g>2*r)&(g>2*b)}
    bpy.data.images.remove(image)
    return masks

rows = []
try:
    for frame in (16,22,27):
        scene.frame_set(frame)
        for view, cam in views.items():
            scene.camera = cam
            for obj in geometry:
                cat = category(obj)
                obj.hide_render = False
                obj.color = ((.05,.05,.05,1) if obj.name == "Deck" else
                             {"hand": (1,0,0,1), "net": (0,1,0,1),
                              "other": (.42,.42,.42,1)}[cat])
            visible = render(images/(view+"_"+str(frame)+".png"))
            row = {"frame": frame, "view": view}
            for target in ("hand","net"):
                for obj in geometry:
                    obj.hide_render = category(obj) != target
                isolated = render(scratch)[target]
                total = int(isolated.sum())
                seen = int((visible[target]&isolated).sum())
                row[target] = {"visible_pixels": seen, "isolated_pixels": total,
                               "visible_fraction": seen/total if total else None}
            rows.append(row)
finally:
    if scratch.exists():
        scratch.unlink()

assert len(rows) == 9
assert all(row["hand"]["isolated_pixels"] > 0 for row in rows)
assert all(row["net"]["isolated_pixels"] > 0 for row in rows)
report = {"resolution": [480,300], "frames": [16,22,27], "rows": rows,
          "limitations": "Counts are in-frame raster pixels with antialiasing disabled. The net includes all strands. Clipped portions are excluded from the isolated denominator. Visibility does not measure acting quality."}
(out/"cast_visibility_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("CAST_VISIBILITY_VERIFIED",json.dumps(rows))
