"""Export the study fish and compare its sampled Blender FBX reimport."""
import bpy
from pathlib import Path
from mathutils.kdtree import KDTree

out = Path(__file__).resolve().parent
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 49
rig = bpy.data.objects["03 | Fish rig"]
fish = bpy.data.objects["03 | Skinned fish"]
frames = (1, 4, 8, 13, 20, 25, 36, 48, 49)

def points(obj, frame):
    bpy.context.scene.frame_set(frame)
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    result = [evaluated.matrix_world @ v.co for v in mesh.vertices]
    evaluated.to_mesh_clear()
    return result

source = {f: points(fish, f) for f in frames}
bpy.ops.object.select_all(action="DESELECT")
rig.select_set(True)
fish.select_set(True)
bpy.context.view_layer.objects.active = rig
file = out / "fish_roundtrip.fbx"
bpy.ops.export_scene.fbx(filepath=str(file), use_selection=True, add_leaf_bones=False,
    bake_anim=True, bake_anim_use_all_actions=False, bake_anim_use_nla_strips=False,
    bake_anim_simplify_factor=0, axis_forward="-Z", axis_up="Y")

# The original .blend on disk remains untouched.
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24
bpy.ops.import_scene.fbx(filepath=str(file), use_anim=True, anim_offset=0,
    automatic_bone_orientation=False)
meshes = [obj for obj in scene.objects if obj.type == "MESH"]
assert len(meshes) == 1, [obj.name for obj in meshes]
target = meshes[0]
assert any(mod.type == "ARMATURE" for mod in target.modifiers)

def directed_error(a, b):
    tree = KDTree(len(b))
    for i, p in enumerate(b):
        tree.insert(p, i)
    tree.balance()
    return max(tree.find(p)[2] for p in a)

errors = {}
print("Imported actions:", [(a.name, tuple(a.frame_range)) for a in bpy.data.actions])
for frame in frames:
    result = points(target, frame)
    errors[frame] = max(directed_error(source[frame], result), directed_error(result, source[frame]))
print("Sampled symmetric vertex distances:", {f: round(e, 7) for f,e in errors.items()})
assert max(errors.values()) < 1e-3, max(errors.values())
print(f"FBX round trip verified. Maximum sampled distance {max(errors.values()):.8f}")
