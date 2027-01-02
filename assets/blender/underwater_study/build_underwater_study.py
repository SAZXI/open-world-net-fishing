"""Build a small, editable underwater terrain study for visual learning.

This is concept geometry, not a production asset or a Roblox scene export.
Run with Blender 5.3.1 in background mode from the project root.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector


ROOT = Path(__file__).resolve().parent
RENDER_DIR = ROOT / "renders"
BLEND_PATH = ROOT / "underwater_terrain_study_v9.blend"
PREVIEW_PATH = RENDER_DIR / "underwater_terrain_study_v9_preview.png"


def make_collection(name: str) -> bpy.types.Collection:
    collection = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(collection)
    return collection


def move_to_collection(obj: bpy.types.Object, collection: bpy.types.Collection) -> None:
    for current in list(obj.users_collection):
        current.objects.unlink(obj)
    collection.objects.link(obj)


def make_material(name: str, color: tuple[float, float, float], roughness: float = 0.88,
                  emission: float = 0.0) -> bpy.types.Material:
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1.0)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1.0)
    shader.inputs["Roughness"].default_value = roughness
    if emission > 0.0:
        shader.inputs["Emission Color"].default_value = (*color, 1.0)
        shader.inputs["Emission Strength"].default_value = emission
    return material


def make_vertex_color_material(name: str) -> bpy.types.Material:
    """Read a smooth terrain tint while leaving mesh facets flat shaded."""
    material = bpy.data.materials.new(name)
    material.diffuse_color = (0.12, 0.24, 0.28, 1.0)
    material.use_nodes = True
    nodes = material.node_tree.nodes
    shader = nodes.get("Principled BSDF")
    tint = nodes.new("ShaderNodeVertexColor")
    tint.layer_name = "SeabedTint"
    material.node_tree.links.new(tint.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.88
    return material


def smoothstep(edge0: float, edge1: float, value: float) -> float:
    t = max(0.0, min(1.0, (value - edge0) / (edge1 - edge0)))
    return t * t * (3.0 - 2.0 * t)


def seabed_height(x: float, y: float) -> float:
    """Broad shelf-to-channel profile with a few deliberately irregular forms."""
    contour_y = y + 0.18 * x + 1.4 * math.sin(x * 0.13)
    first_drop = smoothstep(-16.0 + 0.10 * x, -2.0 + 0.10 * x, contour_y)
    second_drop = smoothstep(4.0 + 0.08 * x, 22.0 + 0.08 * x, contour_y)
    shoulder = 3.0 * math.exp(-((contour_y - 2.5) / 5.4) ** 2) * math.exp(-((x + 8.0) / 17.0) ** 2)
    side_ridge = 1.9 * math.exp(-((x - 22.0) / 6.0) ** 2) * math.exp(-((contour_y - 4.0) / 18.0) ** 2)
    trench = -3.4 * math.exp(-((x - 5.5 - 0.10 * y) / 3.4) ** 2) * smoothstep(6.0, 20.0, contour_y)
    broad_warp = 0.42 * math.sin(x * 0.19 + y * 0.11) + 0.28 * math.sin(y * 0.24 - x * 0.07)
    return -1.0 - 5.0 * first_drop - 12.0 * second_drop + shoulder + side_ridge + trench + broad_warp


def build_closed_seabed(collection: bpy.types.Collection,
                        seabed_material: bpy.types.Material) -> bpy.types.Object:
    """Create a flat-shaded terrain tile with smooth, landform-following color transitions."""
    cells = 48
    half_size = 32.0
    bottom_z = -28.0
    top_vertices: list[tuple[float, float, float]] = []
    for j in range(cells + 1):
        y = -half_size + 2.0 * half_size * j / cells
        for i in range(cells + 1):
            x = -half_size + 2.0 * half_size * i / cells
            top_vertices.append((x, y, seabed_height(x, y)))

    count = len(top_vertices)
    vertices = top_vertices + [(x, y, bottom_z) for x, y, _ in top_vertices]
    faces: list[tuple[int, ...]] = []

    def index(i: int, j: int) -> int:
        return j * (cells + 1) + i

    # Keep a consistent diagonal direction so the facets read as a surface,
    # rather than a field of unrelated triangles.
    for j in range(cells):
        for i in range(cells):
            a, b, c, d = index(i, j), index(i + 1, j), index(i + 1, j + 1), index(i, j + 1)
            faces.extend(((a, b, c), (a, c, d)))

    # Bottom cap; reverse winding and let bmesh recalculate final normals.
    for j in range(cells):
        for i in range(cells):
            a, b, c, d = index(i, j), index(i + 1, j), index(i + 1, j + 1), index(i, j + 1)
            faces.extend(((count + a, count + c, count + b), (count + a, count + d, count + c)))

    boundary: list[int] = []
    boundary.extend(index(i, 0) for i in range(cells + 1))
    boundary.extend(index(cells, j) for j in range(1, cells + 1))
    boundary.extend(index(i, cells) for i in range(cells - 1, -1, -1))
    boundary.extend(index(0, j) for j in range(cells - 1, 0, -1))
    for k, top_a in enumerate(boundary):
        top_b = boundary[(k + 1) % len(boundary)]
        faces.append((top_a, top_b, count + top_b, count + top_a))
    mesh = bpy.data.meshes.new("SeabedStudy_FlatFacets_SmoothTint")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(seabed_material)
    tint = mesh.color_attributes.new(name="SeabedTint", type="FLOAT_COLOR", domain="POINT")
    sand_color = Vector((0.48, 0.37, 0.20))
    reef_color = Vector((0.09, 0.24, 0.28))
    deep_color = Vector((0.035, 0.09, 0.15))
    for vertex_index, (x, y, _z) in enumerate(vertices):
        front = -13.0 + 4.2 * math.sin(x * 0.12) + 1.8 * math.sin(x * 0.25 + y * 0.08)
        side = 6.0 + 4.0 * math.sin(y * 0.13) + 1.6 * math.sin(x * 0.17 - y * 0.09)
        boundary_warp = 0.55 * math.sin(x * 0.24 + y * 0.16) + 0.35 * math.sin(y * 0.28 - x * 0.19)
        sand_score = min(front - y, side - x) + boundary_warp
        deep_front = 19.0 + 5.0 * math.sin(x * 0.12) + 2.0 * math.sin(x * 0.22 + y * 0.07)
        deep_side = 24.0 + 4.0 * math.sin(y * 0.13) + 1.8 * math.sin(y * 0.24 - x * 0.10)
        deep_score = max(y - deep_front, x - deep_side) + boundary_warp
        sand_weight = smoothstep(-3.2, 3.2, sand_score)
        deep_weight = (1.0 - sand_weight) * smoothstep(-3.2, 3.2, deep_score)
        reef_weight = max(0.0, 1.0 - sand_weight - deep_weight)
        color = sand_color * sand_weight + reef_color * reef_weight + deep_color * deep_weight
        if vertex_index >= count:
            color = deep_color
        tint.data[vertex_index].color = (*color, 1.0)
    for polygon in mesh.polygons:
        polygon.use_smooth = False

    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()

    obj = bpy.data.objects.new("Study_Seabed_Shelf_to_Channel", mesh)
    collection.objects.link(obj)
    obj["Study Note"] = "One broad shelf rolls over an uneven shoulder into a deeper channel; vertex tint softens color transitions while flat shading preserves terrain facets."
    obj["Dimensions"] = "64 x 64 study units; use consistent stud scale when importing."
    return obj


def make_rock(name: str, location: tuple[float, float, float],
              scale: tuple[float, float, float], material: bpy.types.Material,
              collection: bpy.types.Collection) -> bpy.types.Object:
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
    for vertex in bm.verts:
        vertex.co.x *= scale[0]
        vertex.co.y *= scale[1]
        vertex.co.z *= scale[2]
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj.location = location
    return obj


def make_branch_cluster(name: str, origin: Vector, branches: list[tuple[Vector, Vector, float, float]],
                        material: bpy.types.Material, collection: bpy.types.Collection) -> bpy.types.Object:
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    sides = 6
    for start_local, end_local, radius_start, radius_end in branches:
        start = origin + start_local
        end = origin + end_local
        direction = (end - start).normalized()
        reference = Vector((0.0, 1.0, 0.0))
        if abs(direction.dot(reference)) > 0.92:
            reference = Vector((1.0, 0.0, 0.0))
        side = direction.cross(reference).normalized()
        other = direction.cross(side).normalized()
        base = len(vertices)
        for center, radius in ((start, radius_start), (end, radius_end)):
            for ring_i in range(sides):
                angle = 2.0 * math.pi * ring_i / sides
                point = center + radius * (math.cos(angle) * side + math.sin(angle) * other)
                vertices.append(tuple(point))
        faces.append(tuple(base + i for i in range(sides - 1, -1, -1)))
        faces.append(tuple(base + sides + i for i in range(sides)))
        for ring_i in range(sides):
            nxt = (ring_i + 1) % sides
            faces.append((base + ring_i, base + nxt, base + sides + nxt, base + sides + ring_i))

    mesh = bpy.data.meshes.new(name + "_Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)
    obj["Study Note"] = "One combined low-poly mesh made from tapered branches."
    return obj


def make_coral_cluster(name: str, x: float, y: float, material: bpy.types.Material,
                       rock_material: bpy.types.Material, collection: bpy.types.Collection) -> None:
    ground = seabed_height(x, y)
    make_rock(name + "_AnchorRock", (x, y, ground + 0.8), (3.8, 2.6, 1.5), rock_material, collection)
    branches = [
        (Vector((0.0, 0.0, 0.0)), Vector((-1.1, 0.0, 2.4)), 0.65, 0.36),
        (Vector((-1.1, 0.0, 2.2)), Vector((-2.2, 0.0, 3.7)), 0.38, 0.12),
        (Vector((-1.1, 0.0, 2.2)), Vector((-0.1, -0.2, 3.5)), 0.32, 0.11),
        (Vector((0.2, 0.0, 0.4)), Vector((0.9, 0.0, 2.2)), 0.50, 0.27),
        (Vector((0.9, 0.0, 2.1)), Vector((2.0, 0.0, 3.2)), 0.28, 0.10),
        (Vector((0.9, 0.0, 2.1)), Vector((0.4, 0.2, 3.7)), 0.26, 0.09),
    ]
    make_branch_cluster(name + "_Coral", Vector((x, y, ground + 0.7)), branches, material, collection)
    make_rock(name + "_SmallRock", (x + 3.1, y - 1.0, seabed_height(x + 3.1, y - 1.0) + 0.45),
              (1.5, 1.0, 0.85), rock_material, collection)


def make_kelp_blade(name: str, base: Vector, side_sign: float, length: float,
                    material: bpy.types.Material, collection: bpy.types.Collection) -> None:
    """Create a thin, curved, flat-shaded blade with a readable edge silhouette."""
    width = length * 0.19
    centers = [
        base,
        base + Vector((side_sign * length * 0.38, 0.0, length * 0.45)),
        base + Vector((side_sign * length * 0.86, 0.12, length * 0.88)),
    ]
    widths = (0.12, width, 0.0)
    vertices: list[tuple[float, float, float]] = []
    for center, half_width in zip(centers, widths):
        vertices.append(tuple(center + Vector((-half_width, 0.0, 0.0))))
        if half_width > 0:
            vertices.append(tuple(center + Vector((half_width, 0.0, 0.0))))
    # The tip is a single vertex, avoiding a collapsed final triangle.
    faces = [(0, 1, 3), (0, 3, 2), (2, 3, 4)]
    mesh = bpy.data.meshes.new(name + "_Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    obj = bpy.data.objects.new(name, mesh)
    collection.objects.link(obj)


def make_kelp_cluster(name: str, x: float, y: float, material: bpy.types.Material,
                      collection: bpy.types.Collection, height_scale: float = 1.0) -> None:
    """Build a sparse group of tapered stalks and broad leaves for scene framing."""
    offsets = (-1.6, 0.0, 1.8)
    heights = (7.0, 9.2, 6.1)
    for stalk_index, (offset, base_height) in enumerate(zip(offsets, heights)):
        stalk_x = x + offset
        stalk_y = y + (stalk_index % 2) * 1.1
        ground = seabed_height(stalk_x, stalk_y)
        height = base_height * height_scale
        make_branch_cluster(
            f"{name}_Stalk_{stalk_index + 1}",
            Vector((stalk_x, stalk_y, ground)),
            [(Vector((0, 0, 0)), Vector((0.35 * (stalk_index - 1), 0, height)), 0.24, 0.11)],
            material,
            collection,
        )
        for leaf_index, fraction in enumerate((0.18, 0.38, 0.59, 0.78)):
            leaf_length = height * (0.40 - 0.09 * leaf_index)
            side_sign = -1.0 if (leaf_index + stalk_index) % 2 else 1.0
            base = Vector((stalk_x + 0.25 * fraction, stalk_y - 0.05, ground + height * fraction))
            make_kelp_blade(
                f"{name}_Stalk_{stalk_index + 1}_Blade_{leaf_index + 1}",
                base, side_sign, leaf_length, material, collection,
            )


def make_arch(collection: bpy.types.Collection, material: bpy.types.Material) -> bpy.types.Object:
    center_x, center_y = 0.0, 15.0
    radius, rise, thickness = 7.0, 8.2, 1.35
    samples, ring_sides = 24, 8
    ground = seabed_height(center_x, center_y)
    centers: list[Vector] = []
    for i in range(samples + 1):
        angle = math.pi - math.pi * i / samples
        x = center_x + radius * math.cos(angle)
        z = ground + 0.5 + rise * math.sin(angle)
        centers.append(Vector((x, center_y, z)))

    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    for i, center in enumerate(centers):
        tangent = (centers[min(i + 1, samples)] - centers[max(i - 1, 0)]).normalized()
        normal_xz = Vector((tangent.z, 0.0, -tangent.x)).normalized()
        depth_axis = Vector((0.0, 1.0, 0.0))
        for ring_i in range(ring_sides):
            angle = 2.0 * math.pi * ring_i / ring_sides
            point = center + thickness * (math.cos(angle) * normal_xz + 0.82 * math.sin(angle) * depth_axis)
            vertices.append(tuple(point))
    for i in range(samples):
        for ring_i in range(ring_sides):
            a = i * ring_sides + ring_i
            b = i * ring_sides + (ring_i + 1) % ring_sides
            c = (i + 1) * ring_sides + (ring_i + 1) % ring_sides
            d = (i + 1) * ring_sides + ring_i
            faces.append((a, b, c, d))
    faces.append(tuple(range(ring_sides - 1, -1, -1)))
    faces.append(tuple(samples * ring_sides + i for i in range(ring_sides)))

    mesh = bpy.data.meshes.new("Hero_Arch_Faceted_Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    for polygon in mesh.polygons:
        polygon.use_smooth = False
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new("Hero_Landmark_Stone_Arch", mesh)
    collection.objects.link(obj)
    obj["Study Note"] = "A single distant landmark anchors the open swimming lane."
    return obj


def make_motes(collection: bpy.types.Collection, material: bpy.types.Material) -> None:
    vertices: list[tuple[float, float, float]] = []
    faces: list[tuple[int, ...]] = []
    for location, scale in [
        ((-10, -10, 3), 0.16), ((7, -6, 4.5), 0.12), ((16, 2, 2.5), 0.14),
        ((-18, 8, 5), 0.15), ((9, 22, 1.8), 0.12), ((-6, 25, 6), 0.18),
        ((20, -18, 3.2), 0.13), ((-23, -1, 4), 0.12), ((2, 7, 8), 0.12),
    ]:
        x, y, z = location
        base = len(vertices)
        vertices.extend((
            (x, y, z + scale), (x, y, z - scale),
            (x + scale, y, z), (x - scale, y, z),
            (x, y + scale, z), (x, y - scale, z),
        ))
        faces.extend(tuple(base + index for index in face) for face in (
            (0, 2, 4), (0, 4, 3), (0, 3, 5), (0, 5, 2),
            (1, 4, 2), (1, 3, 4), (1, 5, 3), (1, 2, 5),
        ))
    mesh = bpy.data.meshes.new("Sparse_Plankton_Motes_Mesh")
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    obj = bpy.data.objects.new("Sparse_Plankton_Motes", mesh)
    collection.objects.link(obj)
    obj["Study Note"] = "Sparse motes add scale; they should not compete with fish or landmarks."


def aim_at(obj: bpy.types.Object, target: Vector) -> None:
    direction = target - obj.location
    obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def add_area_light(name: str, location: tuple[float, float, float], target: Vector,
                   color: tuple[float, float, float], energy: float, size: float,
                   collection: bpy.types.Collection) -> None:
    light_data = bpy.data.lights.new(name, "AREA")
    light_data.energy = energy
    light_data.color = color
    light_data.shape = "DISK"
    light_data.size = size
    light_obj = bpy.data.objects.new(name, light_data)
    collection.objects.link(light_obj)
    light_obj.location = location
    aim_at(light_obj, target)


def add_light_shaft(name: str, location: tuple[float, float, float], target: Vector,
                    color: tuple[float, float, float], energy: float,
                    collection: bpy.types.Collection) -> None:
    """Add a broad, soft spotlight whose cone becomes visible in the water volume."""
    light_data = bpy.data.lights.new(name, "SPOT")
    light_data.energy = energy
    light_data.color = color
    light_data.spot_size = math.radians(34.0)
    light_data.spot_blend = 0.84
    light_data.volume_factor = 0.8
    light_data.use_shadow = True
    light_obj = bpy.data.objects.new(name, light_data)
    collection.objects.link(light_obj)
    light_obj.location = location
    aim_at(light_obj, target)


def setup_world_and_camera(lighting: bpy.types.Collection) -> None:
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 48
    scene.eevee.volumetric_samples = 48
    scene.eevee.volumetric_start = 0.1
    scene.eevee.volumetric_end = 120.0
    scene.eevee.use_volumetric_shadows = True
    scene.view_settings.exposure = 0.7

    world = bpy.data.worlds.new("Study_Underwater_World")
    world.use_nodes = True
    world_nodes = world.node_tree.nodes
    world_nodes.clear()
    output = world_nodes.new("ShaderNodeOutputWorld")
    background = world_nodes.new("ShaderNodeBackground")
    background.inputs["Color"].default_value = (0.012, 0.075, 0.12, 1.0)
    background.inputs["Strength"].default_value = 0.45
    volume = world_nodes.new("ShaderNodeVolumePrincipled")
    volume.inputs["Color"].default_value = (0.18, 0.46, 0.58, 1.0)
    volume.inputs["Density"].default_value = 0.004
    volume.inputs["Anisotropy"].default_value = 0.25
    world.node_tree.links.new(background.outputs["Background"], output.inputs["Surface"])
    world.node_tree.links.new(volume.outputs["Volume"], output.inputs["Volume"])
    scene.world = world

    sun_data = bpy.data.lights.new("Shallow_Directional_Sun", "SUN")
    sun_data.energy = 2.4
    sun_data.color = (0.64, 0.89, 1.0)
    sun_data.angle = math.radians(9.0)
    sun_obj = bpy.data.objects.new("Shallow_Directional_Sun", sun_data)
    lighting.objects.link(sun_obj)
    sun_obj.location = (-12.0, -30.0, 34.0)
    aim_at(sun_obj, Vector((0.0, 4.0, -7.0)))

    add_area_light("Soft_Shallow_Fill", (-4, -22, 16), Vector((0, 1, -5)),
                   (0.54, 0.84, 1.0), 8200.0, 30.0, lighting)
    add_area_light("Cool_Deep_Fill", (10, 25, 8), Vector((3, 12, -8)),
                   (0.20, 0.52, 0.78), 5200.0, 34.0, lighting)
    add_light_shaft("Shallow_Soft_Shaft_Left", (-22, -18, 28), Vector((-11, -2, -6)),
                    (0.38, 0.77, 1.0), 16000.0, lighting)
    add_light_shaft("Shallow_Soft_Shaft_Right", (5, -2, 30), Vector((7, 8, -7)),
                    (0.54, 0.84, 1.0), 12000.0, lighting)

    camera_data = bpy.data.cameras.new("Study_Camera")
    camera = bpy.data.objects.new("Study_Camera", camera_data)
    lighting.objects.link(camera)
    camera.location = (38.0, -112.0, 58.0)
    aim_at(camera, Vector((0.0, 1.0, -6.0)))
    camera_data.type = "ORTHO"
    camera_data.ortho_scale = 91.0
    scene.camera = camera


def build_scene() -> None:
    RENDER_DIR.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.resolution_x = 1280
    scene.render.resolution_y = 800
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(PREVIEW_PATH)
    scene.render.film_transparent = False

    seafloor_collection = make_collection("01_Seabed_Large_Forms")
    reef_collection = make_collection("02_Reef_Pockets_and_Landmark")
    lighting_collection = make_collection("03_Atmosphere_and_Lighting")
    vfx_collection = make_collection("04_Sparse_Motes_Study")

    seabed_tint = make_vertex_color_material("Seabed_Flat_Shaded_Zone_Tint")
    reef = make_material("Rock_Coastal_Teal", (0.09, 0.24, 0.28))
    deep_rock = make_material("Rock_Deep_Slate", (0.035, 0.09, 0.15))
    coral_pink = make_material("Coral_Soft_Coral", (0.72, 0.16, 0.31))
    coral_gold = make_material("Coral_Warm_Accent", (0.92, 0.42, 0.11))
    kelp_green = make_material("Kelp_Muted_Sea_Green", (0.075, 0.30, 0.24))
    plankton = make_material("Plankton_Faint_Cyan", (0.16, 0.66, 0.78), emission=0.18)

    build_closed_seabed(seafloor_collection, seabed_tint)
    make_coral_cluster("Reef_Pocket_Left_Foreground", -23.0, -12.0, coral_pink, reef, reef_collection)
    make_coral_cluster("Reef_Pocket_Left_Back", -23.0, 9.0, coral_gold, deep_rock, reef_collection)
    make_coral_cluster("Reef_Pocket_Right_Back", 23.0, 20.0, coral_pink, deep_rock, reef_collection)
    make_kelp_cluster("Kelp_Frame_Left", -26.0, -8.0, kelp_green, reef_collection, 1.0)
    make_kelp_cluster("Kelp_Frame_Right", 26.0, 5.0, kelp_green, reef_collection, 0.82)
    make_arch(reef_collection, deep_rock)
    make_motes(vfx_collection, plankton)
    setup_world_and_camera(lighting_collection)

    scene.render.image_settings.color_mode = "RGBA"
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_PATH))


if __name__ == "__main__":
    build_scene()
