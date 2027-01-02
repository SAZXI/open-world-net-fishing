"""Blender 5.3.1 FBX round-trip visual QA for Option D (Refined Kit).
Re-imports the exported Refined Kit hero FBXs into a clean scene and renders:
1) goby_mutation_and_bend_qa.png: Side, 3/4, Dorsal, Swim_Loop peak bend + 8 FishVisualRigUtil mutation tints
2) flatfish_ocular_and_underside_qa.png: Flounder & Sole ocular top, underside, 3/4, and side views
"""
import bpy
import math
import sys
from pathlib import Path
from mathutils import Euler, Matrix, Vector

KIT_ROOT = Path(r"C:\Users\Felix\Documents\Fishnett Fish Asset Refinement\Refined Kit")
OUT_DIR = Path(__file__).resolve().parent / "review_refined"
OUT_DIR.mkdir(parents=True, exist_ok=True)


def srgb_to_linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def make_tinted_vertex_material(name: str, rgb_255: tuple[int, int, int], weight: float) -> bpy.types.Material:
    """Mirrors Roblox SmoothPlastic MeshPart with TextureID='' and Color=White:Lerp(mutColor, weight)."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.62
    bsdf.inputs["Specular IOR Level"].default_value = 0.25

    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"

    tr = 1.0 + (rgb_255[0] / 255.0 - 1.0) * weight
    tg = 1.0 + (rgb_255[1] / 255.0 - 1.0) * weight
    tb = 1.0 + (rgb_255[2] / 255.0 - 1.0) * weight
    tint_lin = (srgb_to_linear(tr), srgb_to_linear(tg), srgb_to_linear(tb), 1.0)

    mix_node = nt.nodes.new("ShaderNodeMix")
    mix_node.data_type = "RGBA"
    mix_node.blend_type = "MULTIPLY"
    mix_node.inputs["Factor"].default_value = 1.0
    mix_node.inputs[7].default_value = tint_lin
    nt.links.new(vc.outputs["Color"], mix_node.inputs[6])
    nt.links.new(mix_node.outputs[2], bsdf.inputs["Base Color"])
    return mat


def setup_neutral_scene(width: int = 1536, height: int = 768) -> bpy.types.Camera:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"

    world = bpy.data.worlds.new("QAWorld")
    world.use_nodes = True
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (0.045, 0.085, 0.115, 1.0)
    bg.inputs["Strength"].default_value = 1.0
    scene.world = world

    # Neutral key + soft fill daylight matching Roblox daytime SmoothPlastic
    def add_sun(name: str, energy: float, rot_deg: tuple[float, float, float]):
        ld = bpy.data.lights.new(name, "SUN")
        ld.energy = energy
        lo = bpy.data.objects.new(name, ld)
        lo.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
        scene.collection.objects.link(lo)

    add_sun("KeySun", 2.4, (48, 12, -32))
    add_sun("FillSun", 1.0, (25, -45, 145))
    add_sun("RimSun", 0.5, (-35, 20, 165))

    cam_data = bpy.data.cameras.new("QACam")
    cam_data.type = "ORTHO"
    cam_obj = bpy.data.objects.new("QACam", cam_data)
    scene.collection.objects.link(cam_obj)
    scene.camera = cam_obj
    return cam_obj


def import_fbx_fish(fbx_path: Path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(fbx_path))
    added = [o for o in bpy.data.objects if o not in before]
    arm = next((o for o in added if o.type == "ARMATURE"), None)
    mesh_obj = next((o for o in added if o.type == "MESH"), None)
    assert arm is not None and mesh_obj is not None, f"Missing rig/mesh in {fbx_path}"
    return arm, mesh_obj, added


def duplicate_rigged(arm, mesh_obj, loc: tuple[float, float, float], rot_deg: tuple[float, float, float], scale: float, mat):
    new_arm = arm.copy()
    new_arm.data = arm.data.copy()
    new_arm.animation_data_clear()
    new_mesh = mesh_obj.copy()
    new_mesh.data = mesh_obj.data.copy()
    new_mesh.parent = new_arm
    for mod in new_mesh.modifiers:
        if mod.type == "ARMATURE":
            mod.object = new_arm
    new_mesh.data.materials.clear()
    new_mesh.data.materials.append(mat)
    new_arm.location = Vector(loc)
    new_arm.rotation_euler = Euler([math.radians(a) for a in rot_deg], "XYZ")
    new_arm.scale = Vector((scale, scale, scale))
    new_arm.hide_render = False
    new_mesh.hide_render = False
    bpy.context.scene.collection.objects.link(new_arm)
    bpy.context.scene.collection.objects.link(new_mesh)
    return new_arm, new_mesh


def render_goby_sheet():
    cam = setup_neutral_scene(1536, 768)
    goby_fbx = KIT_ROOT / "common_fish" / "fbx" / "hero" / "Fish_Goby.fbx"
    arm, mesh_obj, _ = import_fbx_fish(goby_fbx)

    # Hide source prototype from render
    arm.hide_render = True
    mesh_obj.hide_render = True

    base_mat = make_tinted_vertex_material("Base", (255, 255, 255), 0.0)

    # Top row: Side Profile, 3/4, Dorsal, and Swim Peak Bend (dorsal view showing spine S-curve)
    duplicate_rigged(arm, mesh_obj, (-5.4, 0, 1.85), (0, 0, 90), 1.0, base_mat)
    duplicate_rigged(arm, mesh_obj, (-1.8, 0, 1.85), (-14, 0, 58), 1.0, base_mat)
    duplicate_rigged(arm, mesh_obj, (1.8, 0, 1.85), (78, 0, 0), 1.0, base_mat)
    bent_arm, _ = duplicate_rigged(arm, mesh_obj, (5.4, 0, 1.85), (72, 0, 0), 1.0, base_mat)

    # Apply realistic Swim_Loop / PreSimulation turn bend to Spine_Mid, Spine_Tail, Tail_Fin
    bpy.context.view_layer.update()
    for bname, deg in [("Spine_Mid", 12.0), ("Spine_Tail", 20.0), ("Tail_Fin", 18.0)]:
        pb = bent_arm.pose.bones.get(bname)
        if pb:
            pb.rotation_mode = "XYZ"
            pb.rotation_euler = Euler((0.0, 0.0, math.radians(deg)), "XYZ")

    # Bottom row: 8 FishVisualRigUtil Mutation Tints
    mutations = [
        ("Base", (255, 255, 255), 0.0),
        ("Gold", (255, 206, 52), 0.55),
        ("Bubble", (115, 224, 255), 0.55),
        ("Moss", (78, 198, 92), 0.55),
        ("Frost", (168, 228, 255), 0.55),
        ("Storm", (122, 162, 255), 0.55),
        ("Shadow", (98, 62, 152), 0.55),
        ("Rainbow", (255, 118, 212), 0.20),
    ]
    for idx, (mname, rgb, weight) in enumerate(mutations):
        mat = make_tinted_vertex_material("Mut_" + mname, rgb, weight)
        x = -6.3 + idx * 1.8
        duplicate_rigged(arm, mesh_obj, (x, 0, -1.65), (0, 0, 90), 0.58, mat)

    cam.location = Vector((0.0, -14.0, 0.1))
    cam.rotation_euler = Euler((math.radians(90), 0, 0), "XYZ")
    cam.data.ortho_scale = 15.8

    bpy.context.view_layer.update()
    out_path = OUT_DIR / "goby_mutation_and_bend_qa.png"
    bpy.context.scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    assert out_path.exists() and out_path.stat().st_size > 0
    print(f"RENDERED: {out_path} ({out_path.stat().st_size} bytes)", flush=True)


def render_flatfish_sheet():
    cam = setup_neutral_scene(1536, 768)
    base_mat = make_tinted_vertex_material("FlatBase", (255, 255, 255), 0.0)

    specs = [
        ("Fish_Flounder", KIT_ROOT / "unusual_fish" / "fbx" / "hero" / "Fish_Flounder.fbx", 1.75),
        ("Fish_Sole", KIT_ROOT / "unusual_fish" / "fbx" / "hero" / "Fish_Sole.fbx", -1.75),
    ]
    for name, fbx_path, row_z in specs:
        arm, mesh_obj, _ = import_fbx_fish(fbx_path)
        arm.hide_render = True
        mesh_obj.hide_render = True
        # Normalize scale so both flatfish frame nicely at ~2.8 units wide
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        em = mesh_obj.evaluated_get(dg).to_mesh()
        xs = [v.co.x for v in em.vertices]
        ys = [v.co.y for v in em.vertices]
        zs = [v.co.z for v in em.vertices]
        span = max(max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs), 1e-4)
        mesh_obj.evaluated_get(dg).to_mesh_clear()
        s = 2.85 / span

        # 4 views per flatfish: Ocular Top | Underside | 3/4 Dorsal | Side Profile
        duplicate_rigged(arm, mesh_obj, (-5.2, 0, row_z), (90, 0, 0), s, base_mat)
        duplicate_rigged(arm, mesh_obj, (-1.7, 0, row_z), (-90, 0, 0), s, base_mat)
        duplicate_rigged(arm, mesh_obj, (1.8, 0, row_z), (55, 0, -32), s, base_mat)
        duplicate_rigged(arm, mesh_obj, (5.3, 0, row_z), (0, 0, 90), s, base_mat)

    cam.location = Vector((0.0, -14.0, 0.0))
    cam.rotation_euler = Euler((math.radians(90), 0, 0), "XYZ")
    cam.data.ortho_scale = 15.2

    bpy.context.view_layer.update()
    out_path = OUT_DIR / "flatfish_ocular_and_underside_qa.png"
    bpy.context.scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    assert out_path.exists() and out_path.stat().st_size > 0
    print(f"RENDERED: {out_path} ({out_path.stat().st_size} bytes)", flush=True)


if __name__ == "__main__":
    render_goby_sheet()
    render_flatfish_sheet()
