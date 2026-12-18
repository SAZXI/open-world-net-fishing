"""Create a padded swatch atlas and map buoy faces to its cell centers."""
import bpy
import math
import struct
import zlib
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent
scene = bpy.context.scene
objects = [o for o in scene.objects if o.type == 'MESH' and o.name.startswith('Buoy |')]
assert len(objects) == 4


def srgb(value):
    return 12.92*value if value < .0031308 else 1.055*value**(1/2.4)-.055


materials = {m.name[:2]: m for obj in objects for m in obj.data.materials}
swatches = {key: tuple(round(max(0,min(1,srgb(v)))*255) for v in mat.diffuse_color[:3])
            for key, mat in materials.items()}
swatches['04'] = (245, 210, 133)
# PNG rows run from the top. UV coordinates start at the bottom.
cells = [['03','04'], ['01','02']]
width = height = 256
raw = bytearray()
for y in range(height):
    raw.append(0)
    for x in range(width):
        raw.extend(swatches[cells[y//128][x//128]])


def chunk(kind, data):
    return struct.pack('!I', len(data)) + kind + data + struct.pack('!I', zlib.crc32(kind+data) & 0xffffffff)


png = (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('!2I5B', width,height,8,2,0,0,0)) +
       chunk(b'IDAT', zlib.compress(bytes(raw))) + chunk(b'IEND', b''))
atlas_path = OUT / 'buoy_palette.png'
atlas_path.write_bytes(png)
image = bpy.data.images.load(str(atlas_path), check_existing=False)
image.name = 'Buoy palette | 256'
image.pack()
centers = {key: ((col*128+64.5)/256, (height-1-(row*128+64)+.5)/256)
           for row, line in enumerate(cells) for col, key in enumerate(line)}

for obj in objects:
    mesh = obj.data
    while mesh.uv_layers:
        mesh.uv_layers.remove(mesh.uv_layers[0])
    uv = mesh.uv_layers.new(name='PaletteUV')
    for face in mesh.polygons:
        role = mesh.materials[face.material_index].name[:2]
        for loop in face.loop_indices:
            uv.data[loop].uv = centers[role]

bpy.ops.object.select_all(action='DESELECT')
for obj in objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = objects[0]
bpy.ops.object.join()
buoy = bpy.context.object
buoy.name = 'Buoy | palette mapped'
mat = bpy.data.materials.new('Buoy | palette texture')
mat.use_nodes = True
shader = mat.node_tree.nodes.get('Principled BSDF')
shader.inputs['Roughness'].default_value = .8
tex = mat.node_tree.nodes.new('ShaderNodeTexImage')
tex.image = image
tex.interpolation = 'Closest'
uv_node = mat.node_tree.nodes.new('ShaderNodeUVMap')
uv_node.uv_map = 'PaletteUV'
mat.node_tree.links.new(uv_node.outputs['UV'], tex.inputs['Vector'])
mat.node_tree.links.new(tex.outputs['Color'], shader.inputs['Base Color'])
buoy.data.materials.clear()
buoy.data.materials.append(mat)
for face in buoy.data.polygons:
    face.material_index = 0

used = {tuple(round(v, 6) for v in loop.uv) for loop in buoy.data.uv_layers['PaletteUV'].data}
assert len(used) == 3, used

scene.render.engine = 'CYCLES'
scene.cycles.device = 'CPU'
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 800, 720
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = 'AgX'
scene.world.use_nodes = True
scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value = .35
bpy.ops.object.light_add(type='SUN')
sun = bpy.context.object
sun.rotation_euler = tuple(math.radians(a) for a in (28,-28,-35))
sun.data.energy = 3
sun.data.angle = math.radians(8)
bpy.ops.object.light_add(type='AREA', location=(-3,-4,4))
fill = bpy.context.object
fill.rotation_euler = (Vector((0,0,.5))-fill.location).to_track_quat('-Z','Y').to_euler()
fill.data.energy, fill.data.size = 350, 4
scene.render.filepath = str(OUT / 'buoy_palette_render.png')
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'buoy_palette_lesson.blend'))
bpy.ops.render.render(write_still=True)
print('Palette mapping complete with three used swatches', flush=True)
