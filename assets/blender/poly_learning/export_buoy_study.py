"""Export and re-import the study buoy in a fresh Blender process.

Run against buoy_lesson.blend. This does not upload or modify the source file.
"""
import bpy
from pathlib import Path
from mathutils import Vector

OUT = Path(__file__).resolve().parent / 'buoy_export_study.fbx'


def linear_to_srgb(value):
    return 12.92*value if value < 0.0031308 else 1.055*value**(1/2.4)-0.055


def bounds(objects):
    points = [obj.matrix_world @ v.co for obj in objects for v in obj.data.vertices]
    return [min(p[i] for p in points) for i in range(3)], [max(p[i] for p in points) for i in range(3)]


objects = [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.name.startswith('Buoy |')]
assert len(objects) == 4
before = bounds(objects)
expected_colors = {tuple(mat.diffuse_color[:3]) for obj in objects for mat in obj.data.materials}
before_triangles = 0
for obj in objects:
    mesh = obj.data
    mesh.calc_loop_triangles()
    before_triangles += len(mesh.loop_triangles)
    colors = mesh.color_attributes.new(name='Col', type='BYTE_COLOR', domain='CORNER')
    for poly in mesh.polygons:
        rgb = mesh.materials[poly.material_index].diffuse_color[:3]
        rgba = tuple(linear_to_srgb(c) for c in rgb) + (1.0,)
        for loop in poly.loop_indices:
            colors.data[loop].color_srgb = rgba
    mesh.color_attributes.active_color = colors

bpy.ops.object.select_all(action='DESELECT')
for obj in objects:
    obj.select_set(True)
bpy.context.view_layer.objects.active = objects[0]
bpy.ops.object.join()
buoy = bpy.context.object
buoy.name = 'Buoy study export'
buoy.data.color_attributes.active_color = buoy.data.color_attributes['Col']
# A single neutral material lets the corner colors carry the palette.
white = bpy.data.materials.new('Vertex palette')
white.diffuse_color = (1, 1, 1, 1)
white.use_nodes = True
nodes = white.node_tree.nodes
vertex = nodes.new('ShaderNodeVertexColor')
vertex.layer_name = 'Col'
white.node_tree.links.new(vertex.outputs['Color'], nodes.get('Principled BSDF').inputs['Base Color'])
buoy.data.materials.clear()
buoy.data.materials.append(white)
for poly in buoy.data.polygons:
    poly.material_index = 0
bpy.ops.export_scene.fbx(filepath=str(OUT), use_selection=True, object_types={'MESH'},
    axis_forward='-Z', axis_up='Y', global_scale=1.0, apply_unit_scale=True,
    use_mesh_modifiers=True, mesh_smooth_type='FACE', colors_type='SRGB',
    add_leaf_bones=False, bake_anim=False)
assert OUT.is_file() and OUT.stat().st_size > 0

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=str(OUT))
imported = [o for o in bpy.context.scene.objects if o.type == 'MESH']
bpy.context.view_layer.update()
after = bounds(imported)
error = max(abs(a-b) for old, new in zip(before, after) for a,b in zip(old, new))
assert error < 0.001, (before, after, error)
attributes = [a for obj in imported for a in obj.data.color_attributes]
assert attributes and any(len(a.data) > 0 for a in attributes), 'No imported vertex colors'
unique = {tuple(item.color[:3]) for a in attributes for item in a.data}
assert len(unique) >= 3, unique
for expected in expected_colors:
    assert min(max(abs(a-b) for a,b in zip(expected, actual)) for actual in unique) < 0.015, (expected, unique)
for obj in imported:
    obj.data.calc_loop_triangles()
after_triangles = sum(len(obj.data.loop_triangles) for obj in imported)
assert after_triangles == before_triangles, (before_triangles, after_triangles)
print(f'FBX round trip passed. Bounds error {error:.6f}; {len(unique)} colors; '
      f'{after_triangles} triangles; {OUT.stat().st_size} bytes.', flush=True)
