import bpy
from pathlib import Path
root = Path(__file__).resolve().parent.parent.parent / "blender" / "poly_learning"
bpy.ops.wm.open_mainfile(filepath=str(root / "cove_composition.blend"))
deps = bpy.context.evaluated_depsgraph_get()
for inst in deps.object_instances:
    o = inst.object
    if o.type == "MESH" and inst.show_self:
        p = inst.matrix_world.translation
        if not o.name.startswith("Presentation floor"):
            bounds = [inst.matrix_world @ v.co for v in o.data.vertices]
            print("BOUND", o.name, inst.parent.name if inst.parent else "-",
                  tuple(round(min(v[i] for v in bounds), 2) for i in range(3)),
                  tuple(round(max(v[i] for v in bounds), 2) for i in range(3)))
