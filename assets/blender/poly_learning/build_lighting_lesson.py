"""Compare palette value and lighting on the same buoy geometry and camera."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.render.resolution_x = 800
scene.render.resolution_y = 720
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'AgX'

materials = {m.name: m for m in bpy.data.materials if m.name.startswith(('01 |', '02 |', '03 |', 'Study floor'))}
assert len(materials) == 4, list(materials)
original = {name: tuple(mat.diffuse_color[:3]) for name, mat in materials.items()}


def set_colors(colors):
    for name, rgb in colors.items():
        mat = materials[name]
        mat.diffuse_color = (*rgb, 1)
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value = (*rgb, 1)
        shader.inputs['Roughness'].default_value = 0.8


world = bpy.data.worlds.new('Study ambient light')
scene.world = world
world.use_nodes = True
world.node_tree.nodes.get('Background').inputs['Color'].default_value = (0.65, 0.78, 1, 1)
world.node_tree.nodes.get('Background').inputs['Strength'].default_value = 0.35

bpy.ops.object.light_add(type='SUN')
sun = bpy.context.object
sun.name = 'Key | sun'
sun.data.energy = 3
sun.data.angle = math.radians(8)
sun.rotation_euler = tuple(math.radians(a) for a in (28, -28, -35))
bpy.ops.object.light_add(type='AREA', location=(-3, -4, 4))
fill = bpy.context.object
fill.name = 'Fill | broad'
fill.rotation_euler = (Vector((0,0,0.5))-fill.location).to_track_quat('-Z','Y').to_euler()
fill.data.energy = 350
fill.data.shape = 'DISK'
fill.data.size = 4


def render(name):
    scene.render.filepath = str(OUT / name)
    bpy.ops.render.render(write_still=True)
    print(f'Rendered {name}', flush=True)


set_colors(original)
scene.render.filepath = str(OUT / 'lighting_balanced.png')
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'lighting_lesson.blend'))
render('lighting_balanced.png')

muted = {name: (0.34, 0.29, 0.22) for name in materials}
muted[next(n for n in materials if n.startswith('02 |'))] = (0.38, 0.32, 0.24)
muted[next(n for n in materials if n.startswith('03 |'))] = (0.30, 0.26, 0.20)
muted[next(n for n in materials if n.startswith('Study floor'))] = (0.32, 0.28, 0.23)
set_colors(muted)
render('lighting_low_contrast.png')

gray = {}
for name, rgb in original.items():
    value = sum(a*b for a,b in zip(rgb, (0.2126, 0.7152, 0.0722)))
    gray[name] = (value,)*3
set_colors(gray)
render('lighting_grayscale.png')

set_colors(original)
sun.rotation_euler = tuple(math.radians(a) for a in (70, 20, 110))
sun.data.color = (1, 0.64, 0.34)
sun.data.energy = 4
render('lighting_warm_side.png')
