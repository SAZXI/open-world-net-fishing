"""Run with Steam Blender 5.3.1 --background --factory-startup --python-exit-code 1 --python generate_benchmark.py."""
import json
import runpy
import sys
from math import cos, sin, pi, radians
from pathlib import Path
from types import SimpleNamespace

import bpy
import bmesh
from bpy_extras import anim_utils
from mathutils import Vector, Matrix

ROOT = Path(__file__).resolve().parent
RENDERS = ROOT / "renders"
RENDERS.mkdir(exist_ok=True)
sys.dont_write_bytecode = True
assert bpy.app.version == (5, 3, 1) and bpy.app.background
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete()
scene = bpy.context.scene
scene.render.fps = 30
bpy.context.preferences.filepaths.file_preview_type = "NONE"
scene.frame_start, scene.frame_end = 1, 30
scene.frame_set(0)
scene.unit_settings.scale_length = 1
bpy.context.preferences.filepaths.save_version = 0


def pipeline(tier):
    path = ROOT.parent / f"{tier}_fish" / f"generate_{tier}_fish.py"
    return SimpleNamespace(**runpy.run_path(str(path)))


base = pipeline("common")
jobs = [(base, "Perch"), (pipeline("uncommon"), "LanternFish"), (pipeline("unusual"), "Grayling")]
atlas = base.PaletteAtlas()
roles = ("dorsal", "flank", "belly", "fin", "accent")
specs = {}
for module, name in jobs:
    spec = next(item for item in module.SPECIES_SPECS if item.species_id == name)
    specs[name] = spec
    for role in roles:
        atlas.register(name + role, getattr(spec, "hex_" + role))
atlas.register("ink", "#101529")
atlas.register("glint", "#FFF9E6")
atlas.register("lamp", "#7BF5FF")
atlas.register("coral", "#F29B7E")


def palette_material():
    # Write the exact sRGB bytes into a byte-backed atlas, then reload for sampling.
    image = bpy.data.images.new("Benchmark", width=512, height=256, alpha=False)
    pixels = [0.0] * (512 * 256 * 4)
    for key in atlas._key_to_idx:
        u, v = atlas.get_uv(key)
        row = list(atlas.get_srgb_rgba(key)) * 32
        for y in range(int(v * 256) - 16, int(v * 256) + 16):
            start = 4 * (512 * y + int(u * 512) - 16)
            pixels[start:start + 128] = row
    image.pixels.foreach_set(pixels)
    image.filepath_raw = str(ROOT / "benchmark_palette.png")
    image.file_format = "PNG"
    image.save()
    image.reload()
    image.pack()
    material = atlas.build_material(image)
    material.name = "Benchmark • Five roles"
    return material


material = palette_material()


class Fish:
    def __init__(self, spec):
        self.name = spec.species_id
        self.length = spec.length
        self.height = spec.max_height / spec.length / 2
        self.width = spec.max_width / spec.length / 2
        self.perch = self.name == "Perch"
        self.lantern = self.name == "LanternFish"
        self.points, self.faces, self.colors = [], [], []
        self.lock = {}
        self.rings = []
        self.ring_indices = []
        self.torso()
        for sign in (-1, 1):
            self.face_details(sign)
            self.paired_fins(sign)
        self.crests()
        self.tail()

    def point(self, xyz, rigid=False):
        index = len(self.points)
        self.points.append(tuple(self.length * value for value in xyz))
        if rigid:
            self.lock[index] = "Spine_Head"
        return index

    def face(self, indices, color):
        self.faces.append(indices)
        self.colors.append(self.name + color if color in roles else color)

    def bridge(self, first, second, colors):
        for i in range(len(first)):
            self.face([first[i-1], first[i], second[i], second[i-1]], colors[i])

    def torso(self):
        # Stations are in fractions of total length, measured from the rig pivot.
        self.profile = [
            (-.45,.105,.18,-.15),(-.432,.32,.41,-.12),(-.398,.54,.68,-.045),
            (-.344,.755,.865,.035),(-.277,.91,.98,.07),(-.239,.96,1,.07),
            (-.19,1,1,.085),(-.132,1,.98,.09),(-.076,.98,.95,.09),
            (-.02,.93,.9,.08),(.029,.875,.84,.065),(.085,.79,.75,.05),
            (.13,.68,.63,.04),(.17,.564,.53,.025),(.20,.47,.44,.02),
            (.238,.36,.34,.015),(.29,.252,.27,.01),(.348,.20,.216,0),
            (.38,.18,.18,0),(.407,.15,.135,0)]
        previous = None
        for i,(y,h,w,z) in enumerate(self.profile):
            self.ring_indices.append(not (self.lantern and i in (6,12)))
            if not self.ring_indices[-1]:
                continue
            ring = []
            for j in range(8):
                angle = j*pi/4
                level = cos(angle)
                shift = 0
                if i in (4,5):
                    shift = .025 * (1-abs(level)) - .009*level
                    if i == 5:
                        shift -= .021*(1-abs(level))
                elif 6 <= i <= 15:
                    shift = (.011 if i%2 == 0 else -.007) * (1-abs(level))
                ring.append(self.point((self.width*w*sin(angle), y+shift, self.height*(z+h*level) + shift*(-.38 if y>0 else .08))))
            self.rings.append(ring)
            shades = ["dorsal","dorsal","flank","flank","belly","belly","flank","flank"]
            if i == 5:
                shades[2] = shades[6] = "dorsal"
                shades[3] = shades[5] = "belly"
            if self.perch and i in (7,9,11,13,15):
                for j in (0,1,2,6,7):
                    shades[j] = "accent"
            if previous:
                self.bridge(previous,ring,shades)
            else:
                self.face(ring,"dorsal")
            previous = ring
        self.face(previous,"fin")

    def bead(self, center, radii, color, rigid=False):
        tips = []
        for axis in range(3):
            for sign in (-1,1):
                pt = list(center)
                pt[axis] += sign*radii[axis]
                tips.append(self.point(pt,rigid))
        for pole in tips[:2]:
            rim = [tips[i] for i in (2,4,3,5)]
            for i in range(4):
                self.face([pole,rim[i-1],rim[i]],color)

    def face_details(self, sign):
        radius = .033 if self.perch else (.034 if self.lantern else .027)
        origin = Vector((sign*self.width*.843,-.342,self.height*.145))
        normal = Vector((sign,-.25,.12)).normalized()
        tangent = Vector((sign*.25,1,0)).normalized()
        up = normal.cross(tangent)*sign

        def eye_point(a,b,d):
            return self.point(origin + radius*(a*tangent+b*up+d*normal),True)

        rim = [eye_point(cos(i*pi/4),sin(i*pi/4),-.035) for i in range(8)]
        iris = [eye_point(.805*cos(i*pi/4),.805*sin(i*pi/4),.222) for i in range(8)]
        self.face(rim,"ink")
        self.bridge(rim,iris,["accent" if self.lantern else "belly"]*8)
        pupil = eye_point(0,0,.363)
        for i in range(8):
            self.face([iris[i-1],iris[i],pupil],"ink")
        self.bead(origin+radius*(normal*.314-tangent*.29+up*.334),
                  (radius*.16,radius*.217,radius*.217),"glint",True)
        # A small upturned lip follows the cheek taper on each side.
        mouth = [self.point((sign*self.width*w,y,z*self.height),True) for w,y,z in (
            (.17,-.45,-.15),(.418,-.431,-.199),(.666,-.399,-.13),
            (.411,-.431,-.246),(.35,-.431,-.20))]
        for face in ((0,1,3),(1,2,3),(0,4,1),(1,4,2),(2,4,3),(3,4,0)):
            self.face([mouth[k] for k in face],"ink")
        if self.lantern:
            for k in (5,9,11,13,15):
                y,h,w,z = self.profile[k]
                size = .013
                self.bead((sign*self.width*w*.875,y,self.height*(z-.32*h)),
                          (size*.83,size,size),"lamp")

            if sign==1:
                self.bead((0,.355,0),(.033,.028,.025),"lamp")

    def blade(self, stations, color="fin", edge=None, side=0):
        # Lenticular cross sections taper toward both edges and the tip.
        previous = None
        for i,(y,low,high,depth) in enumerate(stations):
            mid = low + (high-low)*.61
            if side:
                x = side*(self.width*.73 + (.0,.056,.099,.115)[i])
                coords = [(x,y,low),(x+side*depth,y,mid),(x,y,high),(x-side*depth,y,mid)]
            else:
                coords = [(0,y,low),(depth,y,mid),(0,y,high),(-depth,y,mid)]
            ring = [self.point(pt) for pt in coords]
            if previous:
                outer = edge if edge and i%2 else color
                self.bridge(previous,ring,[color,color,outer,outer])
            else:
                self.face(ring,color)
            previous = ring
        self.face(previous,color)

    def paired_fins(self, sign):
        span = .155 if self.perch else .19
        self.blade([(-.218,-.047,-.011,.012),(-.176,-.085,-.024,.018),
                    (-.106,-.109,-.052,.014),(-.218+span,-.087,-.078,.004)],
                   "fin","dorsal",sign)
        if sign < 0:
            return
        self.blade([(-.067,-.79*self.height,-.56*self.height,.008),
                    (.01,-1.16*self.height,-.82*self.height,.01),
                    (.058,-1.2*self.height,-1.11*self.height,.004)],
                   "fin" if self.perch or self.lantern else "coral")

    def crests(self):
        if self.perch:
            self.blade([(-.267,.135,.157,.009),(-.221,.145,.26,.019),
                        (-.194,.15,.234,.018),(-.153,.15,.295,.018),
                        (-.117,.15,.244,.016),(-.068,.14,.282,.014),
                        (-.02,.13,.213,.012),(.016,.12,.16,.006)],"dorsal","fin")
            self.blade([(.031,.12,.138,.009),(.095,.094,.202,.017),
                        (.154,.074,.19,.015),(.225,.045,.088,.007)],"fin","dorsal")
        elif self.lantern:
            self.blade([(-.12,.109,.13,.01),(-.044,.096,.234,.015),
                        (.003,.09,.255,.01),(.047,.076,.173,.012),
                        (.122,.063,.092,.006)],"fin","accent")
        else:
            self.blade([(-.185,.093,.12,.01),(-.131,.099,.241,.017),
                        (-.066,.096,.295,.018),(.012,.08,.323,.017),
                        (.089,.067,.329,.015),(.163,.048,.317,.013),
                        (.192,.035,.284,.011),(.209,.032,.205,.009),
                        (.216,.034,.103,.005)],"fin","accent")
        if not self.perch:
            self.blade([(.227,.032,.04,.008),(.269,.023,.079,.01),
                        (.306,.016,.055,.006)],"fin","accent")
        self.blade([(.083,-.6*self.height,-.8*self.height,.009),
                    (.165,-.44*self.height,-1.015*self.height,.013),
                    (.247,-.27*self.height,-.77*self.height,.009),
                    (.273,-.21*self.height,-.37*self.height,.005)],"fin")

    def tail(self):
        # Independent swept lobes meet inside the weighted peduncle.
        tip = .143 if self.perch else (.177 if self.lantern else .153)
        for sign in (-1,1):
            notch = .47 if self.perch else .427
            self.blade([(.327,-.004*sign,.019*sign,.009),
                        (.38,-.002*sign,.054*sign,.014),
                        (notch,.025*tip*sign,.69*tip*sign,.012),
                        (.506,.56*tip*sign,.95*tip*sign,.009),
                        (.55,.935*tip*sign,tip*sign,.003)],
                       "fin","accent" if self.lantern else "dorsal")

    def build(self):
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.points,[],self.faces)
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges)
        assert all(v.is_manifold for v in bm.verts)
        assert all(f.calc_area()>1e-9 for f in bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new("Fish_"+self.name, mesh)
        scene.collection.objects.link(obj)
        mesh.materials.append(material)
        uv = mesh.uv_layers.new(name="UVMap")
        col = mesh.color_attributes.new(name="Col",type="BYTE_COLOR",domain="CORNER")
        for poly,key in zip(mesh.polygons,self.colors,strict=True):
            for loop in poly.loop_indices:
                uv.data[loop].uv = atlas.get_uv(key)
                col.data[loop].color_srgb = atlas.get_srgb_rgba(key)
        mesh.calc_loop_triangles()
        assert len(mesh.loop_triangles)<900
        return obj

    def validate(self, obj, rig):
        groups = [v.groups for v in obj.data.vertices]
        assert all(1<=len(g)<=4 and abs(sum(w.weight for w in g)-1)<1e-5 for g in groups)
        for vertex in obj.data.vertices:
            if vertex.index in self.lock or vertex.co.y < -.26*self.length:
                assert len(vertex.groups)==1 and vertex.groups[0].group==0 and vertex.groups[0].weight==1
        bones = rig.data.bones
        assert tuple(bones.keys()) == base.BONE_NAMES
        assert all(bones[i].parent == bones[i-1] for i in range(1,4))
        edges = {tuple(sorted(e.vertices)) for e in obj.data.edges}
        for ring in self.rings:
            assert all(tuple(sorted((ring[i-1],ring[i]))) in edges for i in range(8))
        loops = [sum(abs(row[0]-seam)<.061 for row,ring in zip(self.profile,self.ring_indices) if ring) for seam in (-.02,.2,.38)]
        assert min(loops)>=3
        clips = {}
        for track in rig.animation_data.nla_tracks:
            strip = track.strips[0]
            bag = anim_utils.action_get_channelbag_for_slot(strip.action,strip.action_slot)
            assert all(fc.data_path.endswith(".rotation_euler") for fc in bag.fcurves)
            assert len(bag.fcurves)==12
            clips[strip.action.name] = list(strip.action.frame_range)
        assert clips == {"Swim_Loop":[1,30],"Flop_Loop":[1,24]}
        return dict(tris=len(obj.data.loop_triangles),bones=list(bones.keys()),rig=rig.name,
                    manifold_edges=True,loops_per_seam=loops,normalized=True,max_weights=max(map(len,groups)),
                    rigid_face=True,rotation_only=clips)


def build_assets():
    report = {}
    models = []
    for module,name in jobs:
        fish = Fish(specs[name])
        obj = fish.build()
        rig = base.build_fish_armature("FishRig_"+name,fish.length,scene.collection)
        base.bind_spine_weights(obj,rig,fish.length,fish.lock)
        if module is base:
            base.create_rotation_only_actions(rig,"Disky")
        else:
            module.create_rotation_only_actions(rig,specs[name].archetype,name)
        scene.frame_set(0)
        metrics = fish.validate(obj,rig)
        print(name,metrics,flush=True)
        path = str(ROOT / (name+".fbx"))
        base.export_rigged_fbx(rig,obj,path,1.0)
        report[name] = metrics
        for track in rig.animation_data.nla_tracks:
            track.mute = track.name=="Flop_Loop"
        rig.location.z = 2.7*(1-len(models))
        models.append(obj)
    scene.frame_set(0)
    bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/"benchmark.blend"))
    # Reimports create temporary image and action datablocks. Keep them out of the master.
    for name, metrics in report.items():
        metrics["fbx"] = base.verify_fbx_roundtrip(str(ROOT / (name+".fbx")))
    (ROOT/"qa.json").write_text(json.dumps(report,indent=2))
    return models


def emission(name,color,strength=1):
    mat = bpy.data.materials.new(name)
    tree = mat.node_tree
    node = tree.nodes.new("ShaderNodeEmission")
    node.inputs[0].default_value = (*color,1)
    node.inputs[1].default_value = strength
    tree.links.new(node.outputs[0],tree.nodes.get("Material Output").inputs[0])
    return mat


def sheet(models):
    # Use separate presentation objects after saving the native rigged asset file.
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 16
    scene.cycles.use_denoising = True
    scene.cycles.max_bounces = 2
    scene.view_settings.view_transform = "Standard"
    scene.world = bpy.data.worlds.new("Soft fill")
    scene.world.color = (.73,.81,1.0)
    scene.render.resolution_x,scene.render.resolution_y = 1800,1140
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    camera = bpy.data.cameras.new("Board")
    cam = bpy.data.objects.new("Board",camera)
    scene.collection.objects.link(cam)
    scene.camera = cam
    camera.type = "ORTHO"
    camera.ortho_scale = 16
    cam.location = (20,0,0)
    cam.rotation_euler = Vector((-1,0,0)).to_track_quat("-Z","Y").to_euler()
    navy = emission("Blue graphite",(.022,.047,.088))
    ice = emission("Ice",(.8,.925,1))
    teal = emission("Seafoam",(.215,.76,.71))
    glow = emission("Light organs",(.17,.92,1),2.3)
    bpy.ops.mesh.primitive_plane_add(size=22,location=(-4,0,0),rotation=(0,pi/2,0))
    bpy.context.object.data.materials.append(navy)
    bpy.context.object.visible_diffuse = False

    def label(text,y,z,size,mat):
        font = bpy.data.curves.new(text,"FONT")
        font.body, font.size = text,size
        font.align_y = "CENTER"
        font.materials.append(mat)
        obj = bpy.data.objects.new(text,font)
        scene.collection.objects.link(obj)
        obj.rotation_euler = cam.rotation_euler
        obj.location = (4,y,z)

    label("DRIFT ISLES    /    FISH STUDIES",-7.5,4.61,.235,teal)
    label("PROFILE",-.99,4.61,.205,teal)
    label("DORSAL VIEW",4.34,4.61,.205,teal)
    eye = bpy.data.materials.new("Lacquer")
    shader = eye.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (.004,.006,.018,1)
    shader.inputs["Roughness"].default_value = .19
    for row,obj in enumerate(models):
        obj.hide_render = True
        name = obj.data.name
        center = 2.86-3.08*row
        label(name,-7.5,center+1.15,.32,ice)
        label(["COMMON","UNCOMMON","UNUSUAL"][row],-5.53,center+1.15,.16,teal)
        if name=="LanternFish":
            obj.data.materials.append(glow)
            for poly in obj.data.polygons:
                uv = obj.data.uv_layers.active.data[poly.loop_start].uv
                if tuple(uv)==atlas.get_uv("lamp"):
                    poly.material_index=1
        obj.data.materials.append(eye)
        for poly in obj.data.polygons:
            if tuple(obj.data.uv_layers.active.data[poly.loop_start].uv)==atlas.get_uv("ink"):
                poly.material_index = len(obj.data.materials)-1
        for column,(angle,tilt) in enumerate([(41,21),(0,0),(0,90)]):
            show = bpy.data.objects.new(name+" view",obj.data)
            scene.collection.objects.link(show)
            rotation = Matrix.Rotation(radians(tilt),3,"Y") @ Matrix.Rotation(radians(angle),3,"Z")
            show.rotation_euler = rotation.to_euler()
            points = [rotation @ v.co for v in obj.data.vertices]
            low,high = [Vector([op(p[i] for p in points) for i in range(3)]) for op in (min,max)]
            scale = min([4.6,4.42,4.15][column]/(high.y-low.y),2.32/(high.z-low.z))
            show.scale = (scale,)*3
            show.location = Vector((0,[-5.15,.13,5.24][column],center-.19))-(low+high)*scale/2

    for direction,power,color in [((5,-4,7),2.45,(1,.93,.81)),((-3,1,5),2.3,(.59,.8,1)),((4,2,-2),.94,(.72,.84,1))]:
        bpy.ops.object.light_add(type="SUN")
        light = bpy.context.object
        light.rotation_euler = (-Vector(direction)).to_track_quat("-Z","Y").to_euler()
        light.data.energy,light.data.color,light.data.angle = power,color,.42
    scene.render.filepath = str(RENDERS/"benchmark_contact_sheet.png")
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    sheet(build_assets())
