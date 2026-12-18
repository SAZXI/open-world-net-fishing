"""Run with --factory-startup <lesson.blend> --python-exit-code 1 --python this_file."""
import bpy
import bmesh

depsgraph = bpy.context.evaluated_depsgraph_get()
bpy.context.view_layer.update()
total = 0
for obj in bpy.context.scene.objects:
    if obj.type != 'MESH' or obj.name == 'Presentation floor':
        continue
    evaluated = obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    bm = bmesh.new()
    try:
        bm.from_mesh(mesh)
        non_manifold = sum(not edge.is_manifold for edge in bm.edges)
        loose = sum(not vertex.link_edges for vertex in bm.verts)
        degenerate = sum(face.calc_area() < 1e-9 for face in bm.faces)
        volume = bm.calc_volume(signed=True)
        mesh.calc_loop_triangles()
        total += len(mesh.loop_triangles)
        assert non_manifold == 0 and loose == 0 and degenerate == 0 and volume > 0, (
            obj.name, non_manifold, loose, degenerate, volume)
    finally:
        bm.free()
        evaluated.to_mesh_clear()
print(f'Closed mesh checks passed. Evaluated triangles: {total}', flush=True)
