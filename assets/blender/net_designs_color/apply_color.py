"""Create a color-only edition of the approved net scene in Blender 5.3."""
import json
from pathlib import Path

import bpy

here = Path(__file__).resolve().parent
source = here.parent / "net_designs_distinct" / "net_designs.blend"
palettes = json.loads((here / "net_palettes.json").read_text(encoding="utf-8"))
roles = ("rim", "binding", "thread", "accent", "dark")
mixes = (("seal", "dark", "rim", .18),
         ("threadShade", "thread", "dark", .13),
         ("spoke", "binding", "thread", .45),
         ("motif", "binding", "thread", .55),
         ("sideInlay", "dark", "rim", .38),
         ("sideBand", "binding", "rim", .55))


def rgba(hex_color):
    def linear(v):
        c = v / 255
        return c / 12.92 if c < .04045 else ((c + .055) / 1.055) ** 2.4
    return tuple(linear(int(hex_color[i:i+2], 16)) for i in (0, 2, 4)) + (1,)


def set_color(material, color):
    material.diffuse_color = color
    material.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = color


bpy.ops.wm.open_mainfile(filepath=str(source))
for name, palette in palettes.items():
    assert len(palette) == len(roles)
    colors = dict(zip(roles, map(rgba, palette)))
    for role, a, b, t in mixes:
        colors[role] = tuple((1-t)*x+t*y for x, y in zip(colors[a], colors[b]))
    obj = bpy.data.objects[name]
    for material in obj.data.materials:
        role = material.name.split(" | ", 1)[1]
        set_color(material, colors[role])

out = here / "exports"
out.mkdir(exist_ok=True)
(here / "previews").mkdir(exist_ok=True)
scene = bpy.context.scene
scene.render.filepath = str(here / "previews" / "net_designs_contact.png")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here / "net_designs.blend"))

for name in palettes:
    obj = bpy.data.objects[name]
    location = obj.location.copy()
    obj.location = (0, 0, 0)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.export_scene.fbx(filepath=str(out / (name + ".fbx")),
        use_selection=True, object_types={"MESH"}, axis_forward="-Z",
        axis_up="Y", apply_unit_scale=True, add_leaf_bones=False, bake_anim=False)
    obj.location = location

bpy.ops.render.render(write_still=True)
print("Color-only collection saved", flush=True)
