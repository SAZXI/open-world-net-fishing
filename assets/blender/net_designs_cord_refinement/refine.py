"""Refine the approved net surfaces in a separate Blender scene.

Run with Blender 5.3 in background mode. The source scene is never overwritten.
"""
import math
from collections import defaultdict
from pathlib import Path

import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
SOURCE = HERE.parent / "net_designs_color/net_designs.blend"
bpy.ops.wm.open_mainfile(filepath=str(SOURCE))
scene = bpy.context.scene
# Rope has a separately approved, symbol-free braid revision.
old_rope = bpy.data.objects["Rope"]
rope_location = old_rope.location.copy()
rope_materials = {m.name.split(" | ")[-1]: m for m in old_rope.data.materials}
bpy.data.objects.remove(old_rope, do_unlink=True)
with bpy.data.libraries.load(str(HERE.parent / "net_designs_rope_rework/net_designs.blend")) as (src, dst):
    dst.objects = ["Rope"]
rope = dst.objects[0]
scene.collection.objects.link(rope)
rope.name = "Rope"
rope.location = rope_location
for i, mat in enumerate(rope.data.materials):
    role = mat.name.split(" | ")[-1].split(".")[0]
    rope.data.materials[i] = rope_materials[role]
names = ("Twine", "Rope", "Reed", "Bamboo", "Iron", "Steel", "Silver",
         "LanternNet", "NightNet", "TideNet", "BubbleNet", "MagnetNet",
         "StormNet", "ChainNet", "GoldenNet")
hard = {"Iron", "Steel", "Silver", "ChainNet"}
laid_cord = {"Twine", "Rope", "Reed", "Bamboo", "NightNet", "TideNet", "BubbleNet", "StormNet"}


def add_laid_rim(obj, centers, offsets, fs, sides):
    """Embed three laid plies in the exposed rim, stopping at each fitting."""
    mesh = obj.data
    count = len(centers)
    roles = [mesh.materials[fs[i*sides].material_index].name.split(" | ")[-1]
             for i in range(count)]
    active = [r == "rim" for r in roles]
    if not any(active):
        return
    lengths = [0.0]
    for i in range(count):
        lengths.append(lengths[-1] + (centers[(i+1) % count]-centers[i]).length)
    radius = sum(v.length for v in offsets[0]) / sides
    turns = max(1, round(lengths[-1] / (radius*6.5)))
    vertices, polygons = [], []
    starts = [i for i in range(count) if active[i] and not active[(i-1) % count]]
    if not starts:
        starts = [0]
    for start in starts:
        run = []
        i = start
        while active[i % count] and len(run) < count:
            run.append(i % count)
            i += 1
        samples = []
        for i in run:
            for sub in range(5):
                t = sub/5
                p = centers[i].lerp(centers[(i+1) % count], t)
                arc = lengths[i] + t*(lengths[i+1]-lengths[i])
                samples.append((p, arc))
        end = (run[-1]+1) % count
        samples.append((centers[end], lengths[run[-1]+1]))
        for ply in range(3):
            path = []
            for j, (p, arc) in enumerate(samples):
                before = samples[max(0, j-1)][0]
                after = samples[min(len(samples)-1, j+1)][0]
                side = (after-before).cross(Vector((0, 0, 1))).normalized()
                angle = math.tau*turns*arc/lengths[-1] + math.tau*ply/3
                path.append(p + side*(radius*.52*math.cos(angle)) +
                            Vector((0, 0, radius*.52*.72*math.sin(angle))))
            base = len(vertices)
            for j, p in enumerate(path):
                tangent = (path[min(j+1, len(path)-1)]-path[max(j-1, 0)]).normalized()
                side = tangent.cross(Vector((0, 0, 1))).normalized()
                up = side.cross(tangent).normalized()
                for k in range(5):
                    a = math.tau*k/5
                    vertices.append(p + side*(radius*.49*math.cos(a)) +
                                    up*(radius*.49*.72*math.sin(a)))
            for j in range(len(path)-1):
                for k in range(5):
                    polygons.append((base+j*5+k, base+j*5+(k+1)%5,
                                     base+(j+1)*5+(k+1)%5, base+(j+1)*5+k))
            polygons += [tuple(base+k for k in reversed(range(5))),
                         tuple(base+(len(path)-1)*5+k for k in range(5))]
    data = bpy.data.meshes.new(obj.name+" laid rim")
    data.from_pydata(vertices, [], polygons)
    data.update()
    data.materials.append(next(m for m in mesh.materials if m.name.split(" | ")[-1] == "rim"))
    detail = bpy.data.objects.new(obj.name+" | laid rim plies", data)
    scene.collection.objects.link(detail)
    detail.parent = obj
    detail.location = (0, 0, 0)


def refine_sections(obj):
    mesh = obj.data
    parent = list(range(len(mesh.vertices)))

    def find(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i

    for edge in mesh.edges:
        a, b = map(find, edge.vertices)
        parent[a] = b
    groups, faces = defaultdict(list), defaultdict(list)
    for i in range(len(parent)):
        groups[find(i)].append(i)
    for face in mesh.polygons:
        faces[find(face.vertices[0])].append(face)

    changed = 0
    for key, indices in groups.items():
        fs = faces[key]
        first = list(fs[0].vertices)
        start = indices[0]
        if len(first) != 4 or first[0] != start or first[1] != start + 1:
            continue  # Solid hubs and fittings retain their hard sections.
        sides = first[3] - start
        if not 5 <= sides <= 12 or len(indices) % sides:
            continue
        if indices[-1] != start + len(indices) - 1:
            continue
        rings = len(indices) // sides
        if rings < 3:
            continue
        closed = len(fs) == rings * sides
        centers, offsets = [], []
        for i in range(rings):
            coords = [mesh.vertices[start+i*sides+j].co.copy() for j in range(sides)]
            center = sum(coords, Vector()) / sides
            centers.append(center)
            offsets.append([v-center for v in coords])
        distance = [0.0]
        for a, b in zip(centers, centers[1:]):
            distance.append(distance[-1] + (b-a).length)
        length = distance[-1] + ((centers[0]-centers[-1]).length if closed else 0)
        is_rim = closed and (start == 0 or rings >= 64)
        width = sum(v.length for v in offsets[0]) * 2 / sides
        turns = max(1, round(length / max(width*4.8, .001)))
        for i, center in enumerate(centers):
            before = centers[(i-1) % rings] if closed else centers[max(0, i-1)]
            after = centers[(i+1) % rings] if closed else centers[min(rings-1, i+1)]
            tangent = (after-before).normalized()
            side = tangent.cross(Vector((0, 0, 1)))
            if side.length < .01:
                side = Vector((1, 0, 0))
            else:
                side.normalize()
            phase = math.tau * turns * distance[i] / max(length, .001)
            core_scale = 1
            if is_rim and obj.name in laid_cord and closed and len(fs) == rings*sides:
                current = mesh.materials[fs[i*sides].material_index].name.split(" | ")[-1]
                previous = mesh.materials[fs[((i-1) % rings)*sides].material_index].name.split(" | ")[-1]
                core_scale = .56 if current == previous == "rim" else .82 if "rim" in (current, previous) else 1
            for j, offset in enumerate(offsets[i]):
                angle = math.atan2(offset.z, offset.dot(side))
                # A shallow three-ply relief breaks up the smooth rim highlight.
                relief = 1 + (.14 if is_rim and obj.name not in hard else 0) * math.cos(3*angle-phase)
                lateral = offset.dot(side)
                along = offset - side*lateral
                vertical = .78 if obj.name in hard else (.72 if is_rim else .67)
                along.z *= vertical
                mesh.vertices[start+i*sides+j].co = center + (side*lateral + along)*relief*core_scale
        if is_rim and obj.name in laid_cord and len(fs) == rings*sides:
            add_laid_rim(obj, centers, offsets, fs, sides)
        changed += 1
    for face in mesh.polygons:
        face.use_smooth = False
    mesh.update()
    return changed


for name in names:
    obj = bpy.data.objects[name]
    count = refine_sections(obj)
    for mat in obj.data.materials:
        role = mat.name.split(" | ")[-1]
        mat.use_nodes = True
        nodes, links = mat.node_tree.nodes, mat.node_tree.links
        shader = nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = mat.diffuse_color
        metal = name in hard or (name in {"GoldenNet", "LanternNet", "MagnetNet"}
                                  and role in {"binding", "accent", "seal"})
        shader.inputs["Metallic"].default_value = .42 if metal else 0
        shader.inputs["Roughness"].default_value = .54 if metal else .84
        shader.inputs["Specular IOR Level"].default_value = .26 if metal else .16
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 95 if metal else 70
        noise.inputs["Detail"].default_value = 2
        coord = nodes.new("ShaderNodeTexCoord")
        links.new(coord.outputs["Object"], noise.inputs["Vector"])
        bump = nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = .12 if metal else .22
        bump.inputs["Distance"].default_value = .004 if metal else .009
        links.new(noise.outputs["Fac"], bump.inputs["Height"])
        links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    print("REFINED", name, count, flush=True)

# The source gallery used Workbench display colors. Cycles needs shader colors.
for name in ("Display slate", "Label ivory"):
    mat = bpy.data.materials[name]
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = .9
    shader.inputs["Specular IOR Level"].default_value = .12

# Use broad lights to reveal facets without narrow plastic highlights.
for obj in list(scene.objects):
    if obj.type == "LIGHT":
        obj.hide_render = True


def area(name, location, target, power, size, color):
    data = bpy.data.lights.new(name, "AREA")
    data.energy, data.shape, data.size, data.color = power, "DISK", size, color
    obj = bpy.data.objects.new(name, data)
    scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector(target)-obj.location).to_track_quat("-Z", "Y").to_euler()


area("Broad warm key", (-30, -35, 65), (0, 0, 0), 47000, 45, (1, .89, .73))
area("Soft cool fill", (35, 12, 48), (0, 0, 0), 26000, 38, (.72, .86, 1))
scene.world.use_nodes = True
scene.world.node_tree.nodes.get("Background").inputs["Color"].default_value = (.38, .43, .48, 1)
scene.world.node_tree.nodes.get("Background").inputs["Strength"].default_value = .45
scene.render.engine = "CYCLES"
scene.cycles.samples = 16
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 2000, 1266
scene.render.resolution_percentage = 100
scene.view_settings.view_transform = "Standard"
scene.view_settings.exposure = -.35
camera = scene.camera
camera.location = (0, -48, 116)
camera.rotation_euler = (-camera.location).to_track_quat("-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 103
detail_data = bpy.data.cameras.new("Cord detail camera")
detail = bpy.data.objects.new("Cord detail camera", detail_data)
scene.collection.objects.link(detail)
target = bpy.data.objects["Rope"].location + Vector((0, 0, .25))
detail.location = target + Vector((7, -10, 9))
detail.rotation_euler = (target-detail.location).to_track_quat("-Z", "Y").to_euler()
detail_data.type, detail_data.ortho_scale = "ORTHO", 11
scene.render.image_settings.file_format = "PNG"
(HERE / "previews").mkdir(exist_ok=True)
scene.render.filepath = str(HERE / "previews/net_designs_refined.png")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / "net_designs_refined.blend"))
bpy.ops.render.render(write_still=True)
scene.camera = detail
scene.render.resolution_x, scene.render.resolution_y = 1200, 900
scene.cycles.samples = 32
scene.render.filepath = str(HERE / "previews/rope_cord_detail.png")
bpy.ops.render.render(write_still=True)
print("Refined collection saved and rendered", flush=True)
