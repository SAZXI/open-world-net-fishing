"""Verify evaluated joint width for the saved corrective shape study."""
import bpy

plain = bpy.data.objects['Uncorrected mesh']
corrected = bpy.data.objects['Corrected mesh']
def width(obj):
    ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = ev.to_mesh()
    value = (mesh.vertices[16*16].co-mesh.vertices[16*16+8].co).length/2
    ev.to_mesh_clear()
    return value
errors = [[],[]]
for frame in range(1,50):
    bpy.context.scene.frame_set(frame)
    for i,obj in enumerate((plain,corrected)):
        errors[i].append(abs(width(obj)-.25))
assert max(errors[0])>.12 and max(errors[1])<.02, [max(e) for e in errors]
assert errors[1][24]<.001 and all(b<=a+1e-5 for a,b in zip(*errors))
print('CORRECTION VERIFIED', {'frames':49,'plain_max_error':max(errors[0]),'corrected_max_error':max(errors[1])})
