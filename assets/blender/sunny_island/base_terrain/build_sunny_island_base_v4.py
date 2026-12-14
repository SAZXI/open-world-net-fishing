"""Sunny Island | run in a fresh Steam Blender 5.3 scene. -- --check skips save."""
import bpy, bmesh, sys, random
from pathlib import Path
from mathutils import Vector, Quaternion
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().with_name("sunny_island_base_v4.blend")
CHECK = "--check" in sys.argv
PLOTS = [(-115,-110,14),(-130,-70,15),(-125,-25,16),(-110,15,18),(-85,50,24),
         (65,45,28),(95,15,24),(115,-15,18),(110,-45,16),(85,-75,14)]
TURF, LIP, BEVEL = 1.25, .5, .45
rng = random.Random(1029)
scene = bpy.context.scene
assert bpy.context.mode == 'OBJECT'
assert CHECK or not OUT.exists(), "Preserve the previous review file"
LIVE = globals().get('UPDATE_FIRST_PASS',False)
if LIVE:
    col = bpy.data.collections['COL-Terrain_Base']
    original = {o.name:o for o in col.objects if o.name.startswith('GEO-Terrain_')}
    assert len(original)==3
else:
    assert not set(bpy.data.objects.keys()) - {'Cube','Camera','Light'}, "Use an empty scene"
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    scene.unit_settings.system = 'NONE'
    scene.cursor.location = (0,0,0)
    col = bpy.data.collections.new('COL-Terrain_Base')
    scene.collection.children.link(col)

def swatch(name, code):
    if LIVE:
        return bpy.data.materials["MAT-"+name]
    rgb = [v/255 for v in bytes.fromhex(code)]
    rgba = [((v+.055)/1.055)**2.4 if v>.04045 else v/12.92 for v in rgb]+[1]
    m = bpy.data.materials.new('MAT-'+name)
    m.diffuse_color = rgba
    m.roughness = .85
    shader = m.node_tree.nodes.get('Principled BSDF')
    for key,val in [('Base Color',rgba),('Roughness',.85),('Specular IOR Level',.1)]:
        shader.inputs[key].default_value = val
    return m

sand = swatch('Sand_Warm','E2C799')
rock = [swatch('Cliff_Tan','C6A47E'),swatch('Cliff_Tan_Dark','B18D66')]
grass = swatch('Grass_Lime','7FA84B')
red = swatch('ScaleRef','E04F3E')
aqua = swatch('WaterRef','55B5C6')

def mesh(name, verts, faces, mats, index=0):
    d = bpy.data.meshes.new(name)
    d.from_pydata(verts,[],faces)
    for m in mats:
        d.materials.append(m)
    for p in d.polygons:
        p.material_index = index
    d.update()
    o = bpy.data.objects.new(name,d)
    col.objects.link(o)
    return o

def loft(name, rows, mats, index=0):
    n = len(rows[0])
    k = n*(len(rows)-1)
    faces = [list(reversed(range(n))),list(range(k,k+n))]
    for base in range(0,k,n):
        for i in range(n):
            a,b = base+i,base+(i+1)%n
            if name=='Stratum':
                faces.extend([(a,b,b+n),(a,b+n,a+n)])
            else:
                faces.append((a,b,b+n,a+n))
    return mesh(name,[v for row in rows for v in row],faces,mats,index)

def ccw(poly):
    p = [Vector(v) for v in poly]
    return p if sum(a.cross(b) for a,b in zip(p,p[1:]+p[:1]))>0 else p[::-1]

def inset_vectors(p):
    edges = [(b-a).normalized() for a,b in zip(p,p[1:]+p[:1])]
    out = [Vector((e.y,-e.x)) for e in edges]
    return [(a+b)/(1+a.dot(b)) for a,b in zip(out[-1:]+out[:-1],out)]

def row(p,z):
    return [(v.x,v.y,z) for v in p]

slabs, caps = [],[]
# Pixel space of the 1752 x 2336 reference. Each station pairs a turf
# corner with a waterline corner. The outer rock border is variable width.
def xy(x,y):
    return Vector(((x-876)/4.555,(1127-y)/4.61))

def path(s):
    return [xy(*map(float,p.split(','))) for p in s.split()]

def trace(h,top,base,green=True,dark=False):
    p,q = path(top),path(base)
    assert len(p)==len(q),(h,len(p),len(q))
    if sum(a.cross(b) for a,b in zip(p,p[1:]+p[:1]))<0:
        p.reverse()
        q.reverse()
    n = inset_vectors(p)
    z = h-TURF if green else h
    # Paired fracture planes carry through from submerged toe to crown.
    rows = [row(q,-4),row([a.lerp(b,.008) for a,b in zip(q,p)],-.08)]
    for t in (.31,.62,.91):
        line = []
        for a,b,v in zip(q,p,n):
            f = t+rng.uniform(-.035,.035)
            c = a.lerp(b,f)+v*rng.uniform(-.21,.21)
            # Undercut the taller escarpments under the turf lip.
            if green and h>=27 and len(slabs)>=20:
                c -= v*({.31:.32,.62:1.25,.91:.84}[t])
            line.append((*c,-4+(z+4)*(t+rng.uniform(-.035,.035))))
        rows.append(line)
    # Recess the dry stream in a shallow rock
    # bowl between banks. Perimeter stays fixed for a clean seam.
    rows.append(row(p,z))
    wall = loft('Stratum',rows,rock)
    if dark:
        bm = bmesh.new()
        bm.from_mesh(wall.data)
        bm.faces.ensure_lookup_table()
        bed = bm.faces[1]
        bed.material_index = 1
        bmesh.ops.inset_region(bm,faces=[bed],thickness=1.35,depth=0,use_even_offset=True)
        for v in bed.verts:
            v.co.z -= 1.35 if h>10 else 1.75
        bm.to_mesh(wall.data)
        bm.free()
        wall.data.update()
    # Broad alternate facets, with a few darker joints on the return faces.
    for i in range(len(p)):
        k = int((i+len(slabs)*3)%4==1)
        for level in range(len(rows)-1):
            start = 2+2*(level*len(p)+i)
            wall.data.polygons[start].material_index = k
            wall.data.polygons[start+1].material_index = k
    wall.data.polygons[1].material_index = int(dark)
    slabs.append(wall)
    if green:
        def lip(w,h):
            return row([a+v*w for a,v in zip(p,n)],h)
        caps.append(loft('Turf',[lip(LIP,z),lip(LIP,h-BEVEL),lip(LIP-BEVEL,h)],[grass]))

def build_wings():
    # West. The first two footprints reach farther west to fit grid coordinates.
    trace(14,
    '287,1559 343,1566 413,1553 461,1536 514,1566 537,1615 567,1654 564,1698 530,1735 450,1749 388,1716 309,1704 281,1655',
    '254,1552 338,1540 407,1526 470,1504 559,1543 580,1603 611,1646 609,1706 558,1762 458,1778 377,1741 290,1720 258,1662')
    trace(15,
    '255,1322 307,1349 379,1349 414,1328 449,1319 445,1350 464,1390 462,1426 476,1466 455,1516 395,1545 318,1541 263,1520 227,1500 218,1439 237,1397',
    '220,1299 294,1321 368,1329 415,1300 475,1292 469,1339 487,1387 489,1432 507,1474 489,1533 399,1578 300,1573 247,1548 200,1519 186,1436 210,1392')
    trace(16,
    '245,1175 295,1100 352,1139 404,1137 439,1149 474,1138 451,1190 456,1233 434,1289 370,1322 305,1321 268,1310 231,1252',
    '215,1163 259,1078 356,1098 406,1095 438,1104 506,1104 492,1198 500,1273 466,1338 388,1354 299,1351 237,1332 194,1273')
    trace(18,
    '295,1009 316,956 362,933 407,868 424,898 464,927 490,963 528,981 563,973 539,1012 504,1050 475,1099 422,1120 393,1115 341,1122 308,1097',
    '258,996 287,939 335,910 383,837 422,866 475,902 507,924 557,941 594,957 573,1035 538,1077 511,1137 421,1156 393,1149 338,1150 280,1100')
    trace(24,
    '409,801 460,733 528,711 565,682 578,749 608,776 625,821 672,835 700,853 750,865 719,883 651,880 559,950 536,962 480,959 439,944 424,890',
    '375,781 427,708 512,676 584,644 610,724 636,753 657,799 698,807 727,830 781,861 730,910 654,909 564,981 518,990 461,980 416,966 372,859')
    # East. Preserve the zigzag return ledges between the five pads.
    trace(28,
    '1127,715 1149,680 1158,651 1183,643 1257,672 1286,715 1347,765 1353,851 1310,856 1281,899 1232,952 1217,982 1162,985 1123,977 1103,925 1108,879 1103,852 1126,817 1120,773',
    '1107,695 1137,655 1141,634 1202,600 1298,647 1321,681 1378,749 1397,836 1344,881 1303,926 1254,983 1224,1005 1156,1008 1092,993 1075,928 1075,857 1103,816 1094,775 1110,735')
    trace(24,
    '1193,1003 1233,996 1259,950 1295,909 1325,876 1361,861 1414,892 1434,929 1428,1010 1402,1046 1360,1065 1354,1118 1297,1123 1259,1117 1240,1060',
    '1166,992 1213,962 1244,926 1278,876 1317,844 1395,835 1450,876 1474,912 1478,1015 1431,1078 1389,1091 1375,1146 1292,1149 1237,1132 1211,1061')
    trace(18,
    '1369,1081 1409,1061 1440,1019 1457,1056 1499,1103 1519,1175 1484,1228 1443,1255 1409,1261 1364,1258 1319,1246 1295,1216 1292,1160 1270,1136 1359,1135',
    '1350,1052 1397,1036 1466,999 1485,1033 1530,1093 1555,1196 1500,1303 1454,1292 1409,1290 1352,1283 1304,1271 1264,1239 1261,1177 1239,1119 1337,1101')
    trace(16,
    '1280,1233 1314,1258 1363,1270 1410,1274 1460,1261 1492,1243 1470,1282 1479,1355 1452,1406 1416,1424 1374,1430 1342,1403 1300,1400 1275,1379 1270,1336 1287,1298',
    '1249,1205 1318,1227 1365,1239 1413,1245 1471,1227 1521,1219 1500,1303 1506,1367 1479,1435 1435,1465 1373,1453 1337,1434 1281,1429 1251,1390 1241,1337 1262,1298')
    trace(14,
    '1164,1456 1196,1398 1234,1374 1257,1353 1264,1387 1295,1412 1338,1416 1369,1443 1415,1439 1374,1478 1350,1547 1277,1588 1240,1567 1193,1556 1165,1504',
    '1138,1458 1170,1399 1212,1370 1270,1319 1286,1364 1311,1390 1344,1394 1377,1415 1451,1421 1394,1502 1369,1569 1275,1617 1231,1591 1177,1578 1141,1513')

def highlands():
    # Outer escarpment, broad saddle, inset arch table and small coastal steps.
    trace(62,
    '578,650 613,578 705,553 739,515 837,500 916,558 1003,557 1036,598 1043,635 1027,658 1036,697 1011,749 1015,783 967,844 913,850 873,832 898,815 855,795 793,821 740,794 707,798 652,777 619,721 619,675 655,635',
    '512,676 589,555 680,511 724,481 841,473 927,521 1018,531 1068,590 1060,620 1061,647 1045,672 1035,761 1031,799 1009,833 1002,932 926,933 891,918 827,944 767,927 717,890 694,852 625,822 607,776 565,747 562,676')
    trace(98,
    '674,662 705,615 735,606 762,580 827,573 855,599 884,619 902,665 886,696 879,726 853,744 831,731 797,764 722,766 704,736 677,710',
    '645,673 648,584 708,569 749,550 837,537 888,577 929,601 953,686 919,716 917,735 893,768 842,767 799,789 714,786 686,754 653,730')
    trace(34,
    '588,961 655,910 695,907 656,949',
    '550,991 638,886 727,887 672,981')
    trace(10,
    '509,1154 555,1040 592,1010 650,987 705,939 776,930 829,946 860,929 917,945 954,967 919,971 852,975 761,979 686,1015 625,1036 581,1082 535,1164 496,1212',
    '481,1134 540,1022 588,991 636,965 700,903 784,905 824,919 866,910 927,925 976,976 924,990 854,992 767,997 697,1031 640,1058 601,1096 555,1172 483,1244')
    trace(11,'1221,1129 1234,1102 1238,1142 1264,1177 1262,1213 1222,1169',
          '1202,1118 1250,1076 1257,1135 1290,1161 1279,1245 1200,1183')
    # Flood bed contours follow the kink at the bridge, then fan into the pool.
    trace(51,'1041,637 1066,591 1114,601 1157,615 1133,667 1109,699 1094,742 1069,748 1021,733',
          '1017,632 1067,591 1114,601 1159,615 1150,679 1126,709 1106,760 1061,762 997,744',False,True)
    trace(29,'1017,728 1074,717 1112,729 1092,773 1101,813 1075,858 1059,865 1011,861 1019,820 1033,796',
          '996,704 1076,694 1136,710 1119,775 1124,822 1091,874 1069,886 992,879 993,817 1005,791',False,True)
    trace(7,'1005,848 1076,845 1080,933 1107,966 1111,1009 1081,1052 1073,1087 1014,1090 991,1053 955,1010 965,973 1001,944',
          '974,828 1098,822 1104,920 1125,954 1130,1019 1101,1064 1083,1101 1001,1103 974,1066 937,1014 946,957 981,932',False,True)
    # Cut banks and the stone fin separating the two falls.
    trace(39,'1097,763 1124,710 1149,693 1139,773 1146,806 1110,867 1104,908 1079,857 1107,817',
          '1087,761 1110,695 1166,675 1159,769 1164,814 1134,880 1100,937 1069,854 1093,810',False)
    trace(37,'1035,853 1046,846 1053,862 1043,883 1033,870',
          '1027,849 1049,836 1059,862 1041,916 1028,879',False)

def headlands():
    # Layered windward crown. Two broad shelves cradle the summit,
    # leaving the arch table and its south-facing entrance clear.
    trace(79,'619,671 663,601 726,565 771,553 853,547 921,596 956,653 935,714 883,773 838,755 804,790 713,789 661,753',
          '577,683 628,585 713,539 761,530 868,527 952,574 980,662 970,740 899,795 843,777 815,814 683,808 632,774')
    trace(71,'561,679 590,628 638,604 660,634 639,690 652,733 615,754 583,729',
          '533,677 582,582 658,574 704,631 685,696 686,769 614,791 556,742')
    trace(47,'688,792 723,762 790,797 841,786 872,811 831,854 776,863 742,833 706,839',
          '650,811 719,731 797,755 851,761 910,819 831,914 754,906 718,864 683,878')
    trace(27,'743,846 790,840 824,866 872,846 910,874 889,910 829,921 788,900 760,912',
          '713,830 797,817 825,831 883,812 938,867 919,937 820,953 777,933 732,938')
    # Raised shoulder east of the falls, hooking back toward the summit.
    trace(57,'1127,686 1156,634 1205,622 1256,646 1298,694 1280,733 1236,710 1197,713 1160,752 1134,736',
          '1102,677 1148,623 1206,601 1278,641 1339,715 1305,780 1233,754 1200,769 1144,789 1110,744')
    trace(42,'1242,674 1293,692 1325,753 1341,813 1306,840 1275,786 1218,769 1176,783 1185,742',
          '1238,648 1322,689 1365,752 1374,837 1291,880 1254,824 1223,801 1140,805 1161,718')
    # Above the recess the west lip carries a pointed lookout.
    trace(73,'941,572 988,573 1025,605 1020,649 992,696 973,740 950,707 964,648',
          '907,542 1014,544 1054,604 1046,663 1016,721 955,766 920,713 931,637')
    trace(44,'915,827 967,815 997,784 992,854 975,896 939,915 910,886',
          '878,787 945,782 1013,760 1013,862 1000,918 940,941 883,913')
    # Splayed fins mark the pool entrance, deliberately uneven in height.
    trace(19,'938,933 958,916 981,927 989,947 966,964 944,956',
          '919,915 959,892 997,911 1006,959 973,984 933,973',False)
    trace(14,'1093,957 1111,940 1132,950 1142,979 1128,992 1105,982',
          '1077,942 1109,923 1148,933 1160,984 1128,1015 1090,1000',False)
    # Short scalloped benches lead from sand to the outer plot terraces.
    trace(15,'545,1059 578,988 632,950 659,958 637,987 600,1003 580,1044',
          '510,1084 556,967 629,920 687,966 647,1009 616,1032 595,1073')
    trace(8,'467,1223 489,1173 516,1153 527,1186 501,1240 508,1275 486,1292',
          '429,1213 456,1168 521,1132 544,1194 523,1245 527,1284 470,1316')
    trace(12,'1146,998 1184,988 1223,1031 1224,1072 1204,1093 1181,1048 1142,1028',
          '1128,976 1198,962 1245,1015 1250,1086 1191,1117 1163,1063 1126,1039')

def combine(parts,name,union=False):
    obj = parts[0]
    if union:
        group = bpy.data.collections.new('Construction')
        scene.collection.children.link(group)
        for part in parts[1:]:
            group.objects.link(part)
        mod = obj.modifiers.new('Fuse','BOOLEAN')
        mod.operation = 'UNION'
        mod.operand_type = 'COLLECTION'
        mod.collection = group
        mod.solver = 'MANIFOLD'
        bpy.context.view_layer.update()
        dg = bpy.context.evaluated_depsgraph_get()
        data = bpy.data.meshes.new_from_object(obj.evaluated_get(dg))
        obj.modifiers.clear()
        bpy.data.collections.remove(group)
    else:
        data = bpy.data.meshes.new(name)
        bm = bmesh.new()
        for item in parts:
            bm.from_mesh(item.data)
        bm.to_mesh(data)
        bm.free()
        data.materials.append(grass)
    old = [p.data for p in parts]
    obj.data = data
    for p in parts[1:]:
        bpy.data.objects.remove(p,do_unlink=True)
    for d in old:
        bpy.data.meshes.remove(d)
    if union:
        bm = bmesh.new()
        bm.from_mesh(data)
        bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.001)
        bm.to_mesh(data)
        bm.free()
        data.update()
    obj.name = data.name = 'GEO-Terrain_'+name
    return obj

def build_cove():
    # Cross-sections from submerged toe to upper beach. Keep both berths
    # entirely outside even the underwater footprint.
    profiles = [
    (-81,-74,-97,-74),(-80,-60,-99,-60),(-76,-49,-98,-45),
    (-74,-36,-95,-32),(-69,-29,-94,-20),(-56,-23,-90,-7),
    (-46,-15,-79,11),(-37,-10,-63,49),(-26,-9,-49,54),
    (-15,-7,-32,54),(-5,-6,-12,53),(7,-8,7,52),
    (16,-7,16,52),(22,-4,21,52),(28,0,28,48),(32,5,33,36),
    (42,4,43,38),(45,-3,55,31),(49.5,-7,69,25),(51,-16,82,14),
    (58,-23,89,-5),(62,-34,91,-21),(62,-46,88,-37),(64,-60,84,-52),(68,-68,79,-64)]
    rows = []
    for x,y,X,Y in profiles:
        a,b = Vector((x,y)),Vector((X,Y))
        rows.append([(*a,-4),(*a.lerp(b,.032),.5),(*a.lerp(b,.33),1.75),
                     (*a.lerp(b,.62),2.65),(*b,3.2)])
    def ribbon(rows):
        n = len(rows[0])
        verts = [v for r in rows for v in r]
        faces = []
        for j in range(len(rows)-1):
            for i in range(n-1):
                a = j*n+i
                faces.extend([(a,a+n,a+n+1),(a,a+n+1,a+1)])
        rim = list(range(0,len(verts),n))+list(range(len(verts)-n+1,len(verts)))+list(range(len(verts)-n-1,0,-n))+list(range(n-2,0,-1))
        lower = []
        for k in rim:
            if verts[k][2]==-4:
                lower.append(k)
            else:
                lower.append(len(verts))
                verts.append((*verts[k][:2],-4))
        for j,b in enumerate(rim):
            f = list(dict.fromkeys([b,rim[j-1],lower[j-1],lower[j]]))
            if len(f)>2:
                faces.append(f)
        faces.append(lower[::-1])
        return mesh('Beach',verts,faces,[sand])
    beach = ribbon(rows)
    spit = ccw([(12.005,-31.5),(15,-35),(19,-34),(23,-26),(24,-16),
                (27,-7),(26,7),(15,8),(12.005,-12)])
    top = ccw([(12.015,-31),(15,-32),(18,-31),(20,-25),(21,-16),
               (23,-7),(22,6),(16,7),(12.015,-12)])
    point = loft('Sandbar',[row(spit,-4),row([a.lerp(b,.64) for a,b in zip(spit,top)],.5),row(top,2.2)],[sand])
    return combine([beach,point],'SandyCove',True)

def helpers():
    square = ccw([(-.85,-.85),(.85,-.85),(.85,.85),(-.85,.85)])
    r = loft('GEO-ScaleRef_R15',[row(square,0),row(square,5.8)],[red])
    r.location = (12,-30,2.2)
    water = mesh('GEO-WaterRef_Z0',[(-220,-200,0),(220,-200,0),(220,200,0),(-220,200,0)],[(0,1,2,3)],[aqua])
    r.hide_render = water.hide_render = True
    water.hide_select = True
    return r,water

def inspect(o):
    ev = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    d = ev.to_mesh()
    coords = [ev.matrix_world@v.co for v in d.vertices]
    bounds = [[round(f(axis),4) for axis in zip(*coords)] for f in (min,max)]
    bm = bmesh.new()
    bm.from_mesh(d)
    bad = sum(not e.is_manifold or not e.is_contiguous for e in bm.edges)
    loose = sum(not v.link_faces for v in bm.verts)
    tiny = sum(f.calc_area()<1e-8 for f in bm.faces)
    remaining = set(bm.faces)
    volumes = []
    while remaining:
        stack = [remaining.pop()]
        volume = 0
        while stack:
            f = stack.pop()
            volume += f.calc_area()*f.normal.dot(f.verts[0].co)/3
            for e in f.edges:
                for adj in e.link_faces:
                    if adj in remaining:
                        stack.append(adj)
                        remaining.remove(adj)
        volumes.append(volume)
    d.calc_loop_triangles()
    if o.type == "MESH":
        tris = [set(t.vertices) for t in d.loop_triangles]
        tree = BVHTree.FromPolygons(coords,[list(t.vertices) for t in d.loop_triangles],all_triangles=True)
        crossed = [(i,j) for i,j in tree.overlap(tree) if i<j and not tris[i]&tris[j]]
        print(o.name,'intersections',len(crossed),[str(coords[next(iter(tris[i]))]) for i,j in crossed[:4]],flush=True)
        assert not crossed
    info = dict(bounds=bounds,triangles=len(d.loop_triangles),bad=bad,tiny=tiny,loose=loose,
                shells=len(volumes),minimumVolume=round(min(volumes),3))
    print(o.name,info,flush=True)
    bm.free()
    ev.to_mesh_clear()
    return info

def clear_berths(o):
    d = o.data
    d.calc_loop_triangles()
    for x0,x1,y0,y1 in [(-12,12,-70,-20),(29,49,-46,-9)]:
        box = [(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
        for t in d.loop_triangles:
            pts = [d.vertices[i].co.xy for i in t.vertices]
            if max(p.x for p in pts)<x0 or min(p.x for p in pts)>x1 or max(p.y for p in pts)<y0 or min(p.y for p in pts)>y1:
                continue
            for a,b in zip(pts,pts[1:]+pts[:1]):
                axis = (b-a).orthogonal()
                P = [axis.dot(v) for v in pts]
                Q = [axis.dot(Vector(v)) for v in box]
                if max(P)<min(Q) or max(Q)<min(P):
                    break
            else:
                raise ValueError((o.name,box,pts))

def build():
    build_wings()
    highlands()
    headlands()
    count = len(slabs)
    dark = sum(s.data.polygons[2+2*i].material_index for s in slabs for i in range(len(s.data.polygons[0].vertices)))
    facets = sum(len(s.data.polygons[0].vertices) for s in slabs)
    cliffs = combine(slabs,'Cliffs',True)
    turf = combine(caps,'GrassCaps')
    cove = build_cove()
    cut = cove.modifiers.new('Seat beach','BOOLEAN')
    cut.operation = 'DIFFERENCE'
    cut.solver = 'MANIFOLD'
    cut.object = cliffs
    bpy.context.view_layer.update()
    dg = bpy.context.evaluated_depsgraph_get()
    old = cove.data
    data = bpy.data.meshes.new_from_object(cove.evaluated_get(dg))
    cove.modifiers.clear()
    cove.data = data
    bpy.data.meshes.remove(old)
    # Discard buried offcuts left behind the inside cliff walls.
    bm = bmesh.new()
    bm.from_mesh(data)
    unvisited = set(bm.faces)
    discard = []
    while unvisited:
        queue = [unvisited.pop()]
        patch = []
        while queue:
            face = queue.pop()
            patch.append(face)
            for edge in face.edges:
                for other in edge.link_faces:
                    if other in unvisited:
                        queue.append(other)
                        unvisited.remove(other)
        if sum(f.calc_area() for f in patch)<5:
            discard.extend(patch)
    if discard:
        bmesh.ops.delete(bm,geom=discard,context='FACES')
    bm.to_mesh(data)
    bm.free()
    data.update()
    data.name = cove.name
    for o in [cove,cliffs,turf]:
        clear_berths(o)
        for p in o.data.polygons:
            p.use_smooth = False
    assert {p.material_index for p in cliffs.data.polygons} == {0,1}
    assert {p.material_index for p in cove.data.polygons} == {0}
    if LIVE:
        ref,plane = col.objects['GEO-ScaleRef_R15'],col.objects['GEO-WaterRef_Z0']
    else:
        ref,plane = helpers()
    bpy.context.view_layer.update()
    assert abs(cove.ray_cast((12.4,-30,10),(0,0,-1))[1].z-2.2)<.001
    objs = [cove,cliffs,turf,ref,plane]
    report = {o.name:inspect(o) for o in objs}
    faults = []
    for o in (cliffs,turf):
        tree = BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get())
        for i,(x,y,z) in enumerate(PLOTS,1):
            target = z-(TURF if o==cliffs else 0)
            hits = [tree.ray_cast((x+a,y+b,130),(0,0,-1))[0] for a in range(-9,10) for b in range(-11,12)]
            off = [v for v in hits if v is None or abs(v.z-target)>.001]
            if off:
                faults.append((o.name,i,len(off),str(off[0])))
    # Compare vertical coverage against traced outer edge and beach waterline.
    outline = path('194,1273 215,1163 260,1104 258,996 287,939 335,910 372,853 375,781 427,708 512,676 548,636 589,555 724,481 841,473 927,521 1018,531 1068,590 1114,601 1157,615 1202,600 1298,647 1378,749 1397,836 1450,876 1474,912 1478,1015 1530,1093 1555,1196 1500,1303 1506,1367 1479,1435 1394,1502 1369,1569 1275,1617 1177,1578 1141,1513 1138,1458 1170,1399 1163,1315 1151,1259 1100,1196 1080,1118 1001,1118 958,1150 907,1161 840,1150 677,1171 630,1223 550,1269 516,1367 490,1440 508,1494 519,1519 563,1543 580,1603 611,1646 609,1706 558,1762 458,1778 367,1700 352,1618 326,1579 291,1562 242,1476 256,1394 229,1334')

    trees=[BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get()) for o in objs[:3]]
    hits=miss=extra=0
    blank=set()

    for y in range(-145,146):
        cuts = [a.x+(b.x-a.x)*(y-a.y)/(b.y-a.y) for a,b in zip(outline,outline[1:]+outline[:1]) if (a.y>y)!=(b.y>y)]
        for x in range(-155,156):
            inside = sum(x<c for c in cuts)%2==1
            land = any(t.ray_cast((x,y,120),(0,0,-1),120)[0] is not None for t in trees)
            if not land: blank.add((x,y))
            hits+=inside and land
            miss+=inside and not land
            extra+=land and not inside

    while blank:
        todo=[blank.pop()]
        region=[]
        while todo:
            x,y=todo.pop()
            region.append((x,y))
            for k in [(x+1,y),(x-1,y),(x,y+1),(x,y-1)]:
                if k in blank:
                    blank.remove(k)
                    todo.append(k)
        if 1<=len(region)<10000:
            print("hole",len(region),region[:2],flush=True)
    print("Grid coverage: overlap, missing, extra",hits,miss,extra,flush=True)
    for x,y,z in [(-22,80,98),(48,106,49.65),(39,70,27.65),(35,37,5.25)]:
        assert abs(max(v.z for t in trees if (v:=t.ray_cast((x,y,120),(0,0,-1))[0]))-z)<.001
    print('Plot errors',faults,'slabs',count,dark,flush=True)
    total = sum(r['triangles'] for r in report.values())
    print('Total',total,flush=True)
    assert not faults and 5500<=total<=8500
    for o in objs[:-1]:
        r = report[o.name]
        assert not (r['bad'] or r['tiny'] or r['loose']) and r['minimumVolume']>0
    if LIVE:
        for part,key in zip(objs[:3],('SandyCove','Cliffs','GrassCaps')):
            name = 'GEO-Terrain_'+key
            dest = original[name]
            old_data = dest.data
            dest.data = part.data
            bpy.data.objects.remove(part,do_unlink=True)
            if not old_data.users:
                bpy.data.meshes.remove(old_data)
            dest.data.name = name
        bpy.context.view_layer.update()
        report = {o.name:inspect(o) for o in col.objects}
        assert sum(i['triangles'] for i in report.values())==total
    if not CHECK:
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                space = area.spaces.active
                space.shading.type = 'MATERIAL'
                space.shading.use_scene_world = False
                space.shading.use_scene_lights = False
                space.shading.studio_light = 'forest.exr'
                space.shading.studiolight_rotate_z = 0
                space.shading.studiolight_intensity = 1
                space.shading.show_cavity = True
                space.shading.curvature_ridge_factor = 1
                space.shading.curvature_valley_factor = 1
                space.overlay.show_cursor = False
                space.overlay.show_text = False
                space.shading.cavity_type = 'BOTH'
                space.overlay.show_floor = False
                space.overlay.show_axis_x = space.overlay.show_axis_y = False
                view = space.region_3d
                view.view_rotation = Quaternion((0,0,1),.165) @ Quaternion((1,0,0),.83)
                region = next(r for r in area.regions if r.type=='WINDOW')
                left = sum(r.width for r in area.regions if r.type=='TOOLS')
                width = max(340*region.width/max(1,region.width-left),320*region.width/region.height)
                view.view_location = (-3-.5*width*left/region.width,0,36)
                view.view_distance = width*space.lens/72*max(1,region.height/region.width)
                view.view_perspective = 'ORTHO'
    if not CHECK:
        assert 'FINISHED' in bpy.ops.wm.save_as_mainfile(filepath=str(OUT),check_existing=False)
    return dict(objects=report,total=total,slabs=count,darkPanels=dark,panels=facets,coverage=[hits,miss,extra])

result = build()

