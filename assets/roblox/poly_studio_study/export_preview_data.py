"""Export static, evaluated Blender study geometry for local Studio previews.

Run with Blender in background mode. Source .blend files are never saved.
"""
import bpy
import json
from pathlib import Path

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent.parent / "blender" / "poly_learning"


def srgb(v):
    v = max(0.0, min(1.0, v))
    return round(255 * (12.92*v if v < .0031308 else 1.055*v**(1/2.4)-.055))


def xyz(v):
    # Blender Z-up to Roblox Y-up, preserving handedness.
    return (v.x, v.z, -v.y)


def extract(frame=1):
    scene = bpy.context.scene
    scene.frame_set(frame)
    bpy.context.view_layer.update()
    deps = bpy.context.evaluated_depsgraph_get()
    vertices, faces, colors = [], [], []
    color_lookup = {}
    for inst in deps.object_instances:
        obj = inst.object
        if obj.type != "MESH" or not inst.show_self:
            continue
        if obj.name.startswith(("Presentation floor", "Study floor", "Sheet floor")):
            continue
        mesh = obj.to_mesh()
        if mesh is None:
            continue
        try:
            mesh.calc_loop_triangles()
            offset = len(vertices)
            matrix = inst.matrix_world.copy()
            for vertex in mesh.vertices:
                vertices.append(xyz(matrix @ vertex.co))
            uv = mesh.uv_layers.active
            for tri in mesh.loop_triangles:
                mat = mesh.materials[tri.material_index] if tri.material_index < len(mesh.materials) else None
                color = tuple(mat.diffuse_color[:3]) if mat else (.5, .5, .5)
                sampled_image = False
                if mat and mat.use_nodes and uv:
                    shader = next((n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
                    if shader and shader.inputs["Base Color"].is_linked:
                        node = shader.inputs["Base Color"].links[0].from_node
                        image = getattr(node, "image", None)
                        if image and image.size[0] and image.size[1]:
                            coords = [uv.data[i].uv for i in tri.loops]
                            u = sum(v.x for v in coords)/3 % 1
                            v = sum(v.y for v in coords)/3 % 1
                            w, h = image.size
                            index = 4*(min(h-1, int(v*h))*w + min(w-1, int(u*w)))
                            color = tuple(image.pixels[index:index+3])
                            sampled_image = True
                # Blender exposes byte-image pixels in their stored color space.
                rgb = (tuple(round(max(0, min(1, c))*255) for c in color)
                       if sampled_image else tuple(srgb(c) for c in color))
                if rgb not in color_lookup:
                    color_lookup[rgb] = len(colors)
                    colors.append(rgb)
                faces.append([offset+i for i in tri.vertices] + [color_lookup[rgb]])
        finally:
            obj.to_mesh_clear()
    return vertices, faces, colors


def normalize(vertices, width=None, factor=None):
    lo = [min(v[i] for v in vertices) for i in range(3)]
    hi = [max(v[i] for v in vertices) for i in range(3)]
    scale = factor if factor else width / max(hi[i]-lo[i] for i in range(3))
    origin = ((lo[0]+hi[0])/2, lo[1], (lo[2]+hi[2])/2)
    points = [[round((v[i]-origin[i])*scale, 4) for i in range(3)] for v in vertices]
    return points, [round((hi[i]-lo[i])*scale, 3) for i in range(3)]


studies = [
    ("Cove_Clear", "cove_composition.blend", None, 5),
    ("Cove_Crowded", "cove_composition.blend", None, 5),
    ("Rock_Forms", "rock_lesson.blend", 12, None),
    ("Crate", "crate_lesson.blend", 6, None),
    ("Buoy", "buoy_lesson.blend", 5, None),
    ("Palm", "palm_lesson.blend", 9, None),
    ("Dock_Kit", "dock_kit_lesson.blend", 14, None),
    ("Fish", "fish_lesson.blend", 8, None),
    ("Net_Comparison", "net_lesson.blend", 13, None),
    ("Rowboat", "rowboat_lesson.blend", 10, None),
    ("Palette_Buoy", "buoy_palette_lesson.blend", 5, None),
    ("Lighting_Buoy", "lighting_lesson.blend", 5, None),
    ("Plank_Bake_Shape", "plank_bake_lesson.blend", 8, None),
    ("Fish_Swim_Poses", "fish_swim_lesson.blend", 8, None),
]
output = []
for name, filename, width, factor in studies:
    bpy.ops.wm.open_mainfile(filepath=str(SOURCE / filename))
    if name == "Cove_Crowded":
        bpy.data.collections["A | clear route"].hide_viewport = True
        bpy.data.collections["B | crowded route"].hide_viewport = False
    if name == "Fish_Swim_Poses":
        verts, faces, colors = [], [], []
        for frame, (x, z) in zip((1, 9, 17, 25), ((-2, -2), (2, -2), (-2, 2), (2, 2))):
            v, f, c = extract(frame)
            center_x = (min(p[0] for p in v)+max(p[0] for p in v))/2
            center_z = (min(p[2] for p in v)+max(p[2] for p in v))/2
            vo, co = len(verts), len(colors)
            verts.extend((p[0]-center_x+x, p[1], p[2]-center_z+z) for p in v)
            faces.extend([t[0]+vo, t[1]+vo, t[2]+vo, t[3]+co] for t in f)
            colors.extend(c)
    else:
        verts, faces, colors = extract()
    points, size = normalize(verts, width, factor)
    assert len(faces) < 20000, (name, len(faces))
    output.append(dict(name=name, vertices=points, faces=faces, colors=colors, size=size))
    print("PREVIEW", name, len(points), len(faces), size, len(colors), flush=True)
(HERE / "preview_data.json").write_text(json.dumps(output, separators=(",", ":")), encoding="utf-8")
