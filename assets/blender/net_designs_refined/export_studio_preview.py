from pathlib import Path
import bpy, json
d=Path(__file__).resolve().parent
bpy.ops.wm.open_mainfile(filepath=str(d/'net_designs.blend'))
out=d/'studio_preview_data'
out.mkdir(exist_ok=True)
profiles=json.loads((d/'net_designs.json').read_text())
def srgb(x):
 return round(255*max(0,min(1,12.92*x if x<.0031308 else 1.055*x**(1/2.4)-.055)))
for profile in profiles:
 obj=bpy.data.objects[profile['id']]
 mesh=obj.data
 mesh.calc_loop_triangles()
 vertices=[[round(v.co.x,4),round(v.co.z,4),round(-v.co.y,4)] for v in mesh.vertices]
 faces=[[ *t.vertices,mesh.polygons[t.polygon_index].material_index] for t in mesh.loop_triangles]
 colors=[[srgb(c) for c in m.diffuse_color[:3]] for m in mesh.materials]
 (out/(obj.name+'.json')).write_text(json.dumps(dict(vertices=vertices,faces=faces,colors=colors),separators=(',',':')))
 print(obj.name,len(vertices),len(faces),flush=True)
