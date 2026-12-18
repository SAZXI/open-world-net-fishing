import bpy
from pathlib import Path

root = Path(r"C:\Users\Felix\Desktop\ROBLOX GAME DEV\assets\blender\poly_learning")
for path in sorted(root.glob("*.blend")):
    bpy.ops.wm.open_mainfile(filepath=str(path))
    scene = bpy.context.scene
    print("STUDY", path.name, "scene", scene.name, "objects", len(scene.objects))
    for coll in bpy.data.collections:
        names = [o.name for o in coll.objects]
        print(" COLLECTION", coll.name, "hidden", coll.hide_viewport, "objects", len(names), names[:8])
    print(" ROOT", [(o.name, o.type) for o in scene.collection.objects][:30])
