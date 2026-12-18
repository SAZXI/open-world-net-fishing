"""Verify the saved IK skin variants over the animation."""
import bpy

smooth = bpy.data.objects['Limb - smooth weights']
rigid = bpy.data.objects['Limb - rigid weights']
rigid.hide_set(False)
for obj in (smooth, rigid):
    for vertex in obj.data.vertices:
        assert abs(sum(group.weight for group in vertex.groups)-1) < 1e-6

def strain(obj):
    evaluated = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = evaluated.to_mesh()
    values = []
    for edge in obj.data.edges:
        a,b = edge.vertices
        if abs(obj.data.vertices[a].co.z-obj.data.vertices[b].co.z) < 1e-6:
            continue
        rest = (obj.data.vertices[a].co-obj.data.vertices[b].co).length
        length = (mesh.vertices[a].co-mesh.vertices[b].co).length
        values.append(abs(length/rest-1))
    evaluated.to_mesh_clear()
    return max(values)

results = []
for frame in range(1,50):
    bpy.context.scene.frame_set(frame)
    results.append((strain(smooth),strain(rigid)))
sm, rg = max(x[0] for x in results), max(x[1] for x in results)
assert sm < rg, (sm,rg)
print('SKIN VERIFIED', {'frames':len(results),'smooth_max_strain':sm,'rigid_max_strain':rg})
