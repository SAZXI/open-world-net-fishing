"""Rebuild only Rope in a copy of the approved collection."""
import json
import math
from pathlib import Path
from mathutils import Vector as V
import bpy

here = Path(__file__).resolve().parent
root = here.parent.parent.parent
bpy.ops.wm.open_mainfile(filepath=str(here.parent / "net_designs_color/net_designs.blend"))
old = bpy.data.objects["Rope"]
location = old.location.copy()
materials = {m.name.split(" | ")[1]: m for m in old.data.materials}
bpy.data.objects.remove(old, do_unlink=True)
radius = 3.75
paths = []
tau = math.tau

def add(points, width, role, closed=False):
    paths.append(dict(points=[tuple(p) for p in points], width=width, role=role, closed=closed))

def point(x, z, y):
    return V((x, y, z))

# Continuous blue perimeter. Six wooden spools sit along its tangent.
add([point(math.cos(tau*i/48), math.sin(tau*i/48), 0) for i in range(48)], .066, "rim", True)
for i in range(6):
    a = tau*i/6
    radial = V((math.cos(a), 0, math.sin(a)))
    tangent = V((-math.sin(a), 0, math.cos(a)))
    center = radial
    # Barrel, raised collars and narrow end lips, all joined to the rim.
    for lo, hi, width, role in (
        (-.084,.084,.103,"binding"),
        (-.105,-.078,.148,"accent"), (.078,.105,.148,"accent"),
        (-.112,-.105,.123,"binding"), (.105,.112,.123,"binding"),
    ):
        add([center+tangent*lo, center+tangent*hi], width, role)

# Paired strands make an open diamond braid. Alternate crossings in height.
for family in (-1, 1):
    angle = family*math.pi/4
    d = V((math.cos(angle), 0, math.sin(angle)))
    n = V((-math.sin(angle), 0, math.cos(angle)))
    for row in range(-2, 3):
        q = row*.32
        extent = math.sqrt(.97**2-q*q)
        for ply in (-1, 1):
            pts = []
            for j in range(25):
                t = j/24
                s = (2*t-1)*extent
                twist = tau*(2.5*t)+row*math.pi
                v = d*s+n*(q+ply*.011*math.cos(twist))
                r2 = v.x*v.x+v.z*v.z
                lift = .19*max(0,1-r2)
                crossing = .012*math.cos(math.pi*(s/.32+row))*math.sin(math.pi*t)
                v.y = lift+family*crossing+ply*.008*math.sin(twist)*math.sin(math.pi*t)
                pts.append(v)
            add(pts, .023, "thread" if ply == 1 else "threadShade")

# Construct a single editable mesh with separate closed cord and fitting shells.
verts, faces, roles = [], [], []
for path in paths:
    pts = [V(p) for p in path["points"]]
    count = len(pts)
    closed = path["closed"]
    start = len(verts)
    sides = 8 if len(pts)==2 or closed else 6
    for j,p in enumerate(pts):
        prev = pts[(j-1)%count] if closed else pts[max(0,j-1)]
        nxt = pts[(j+1)%count] if closed else pts[min(count-1,j+1)]
        tangent = (nxt-prev).normalized()
        ref = V((0,1,0)) if abs(tangent.y)<.98 else V((0,0,1))
        u = tangent.cross(ref).normalized()
        v = tangent.cross(u).normalized()
        for k in range(sides):
            p2 = (p+(u*math.cos(tau*k/sides)+v*math.sin(tau*k/sides))*path["width"]/2)*radius
            verts.append((p2.x,-p2.z,p2.y))
    for j in range(count if closed else count-1):
        for k in range(sides):
            faces.append(tuple(start+x for x in (j*sides+k,j*sides+(k+1)%sides,
                ((j+1)%count)*sides+(k+1)%sides,((j+1)%count)*sides+k)))
            roles.append(path["role"])
    if not closed:
        faces.extend([tuple(start+k for k in reversed(range(sides))),
                      tuple(start+(count-1)*sides+k for k in range(sides))])
        roles.extend([path["role"]]*2)
mesh = bpy.data.meshes.new("Rope braided mesh")
mesh.from_pydata(verts, [], faces)
mesh.update()
keys = list(materials)
for key in keys:
    mesh.materials.append(materials[key])
for poly, role in zip(mesh.polygons, roles):
    poly.material_index = keys.index(role)
obj = bpy.data.objects.new("Rope", mesh)
bpy.context.scene.collection.objects.link(obj)
obj.location = location
mesh.calc_loop_triangles()
assert len(mesh.loop_triangles)<20000, len(mesh.loop_triangles)
(here/"paths.json").write_text(json.dumps(paths,separators=(",",":")),encoding="utf-8")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(here/"net_designs.blend"))
print("ROPE TRIANGLES",len(mesh.loop_triangles),flush=True)

# Render the revised net alone for inspection, without altering the saved scene.
for item in bpy.context.scene.objects:
    if item != obj:
        item.hide_render = True
target = location + V((0,0,.20))
cam_data = bpy.data.cameras.new("Rope review camera")
cam = bpy.data.objects.new("Rope review camera",cam_data)
bpy.context.scene.collection.objects.link(cam)
cam.location = target+V((6,-8,9))
cam.rotation_euler = (target-cam.location).to_track_quat("-Z","Y").to_euler()
cam_data.type="ORTHO"
cam_data.ortho_scale=10
bpy.context.scene.camera=cam
light_data=bpy.data.lights.new("Review light","AREA")
light_data.energy=1800
light_data.shape="DISK"
light_data.size=8
light=bpy.data.objects.new("Review light",light_data)
bpy.context.scene.collection.objects.link(light)
light.location=target+V((1,-3,9))
light.rotation_euler=(target-light.location).to_track_quat("-Z","Y").to_euler()
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.cycles.samples=16
scene.cycles.use_denoising=True
scene.render.resolution_x=1000
scene.render.resolution_y=800
scene.render.resolution_percentage=100
scene.render.filepath=str(here/"rope_review.png")
bpy.ops.render.render(write_still=True)
