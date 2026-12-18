"""Inspect the reopened liquid bake and its evaluated meshes."""
from pathlib import Path
import bpy
from mathutils import Vector

scene = bpy.context.scene
domain = bpy.data.objects["Liquid domain | baked surface"]
settings = domain.modifiers["Mantaflow liquid"].domain_settings
cache = Path(bpy.path.abspath(settings.cache_directory))
assert cache.is_dir(), cache
assert all((cache / name).is_dir() for name in ("config", "data", "mesh"))
assert settings.domain_type == "LIQUID" and settings.use_mesh
assert settings.has_cache_baked_data and settings.has_cache_baked_mesh
assert (scene.frame_start, scene.frame_end, scene.render.fps) == (1, 36, 24)
samples = []
for frame in range(1, 37):
    scene.frame_set(frame)
    evaluated = domain.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    points = [evaluated.matrix_world @ v.co for v in mesh.vertices]
    assert len(points) > 100, (frame, len(points))
    center = sum(points, Vector()) / len(points)
    if frame in (1, 5, 12, 22, 36):
        samples.append((frame, len(points), tuple(center), min(p.z for p in points), max(p.z for p in points)))
    evaluated.to_mesh_clear()
assert abs(samples[-1][2][0] - samples[0][2][0]) > .3, samples
assert len({s[1] for s in samples}) > 1, samples
print("LIQUID CACHE VERIFIED", samples)
