from pathlib import Path
import json, re, struct, hashlib, zipfile, math
from PIL import Image, ImageDraw, ImageFont, ImageOps
home=Path(__file__).resolve().parent
ids='Marlin Sailfish MantaRay Hammerhead Oarfish StormEel PearlShark GiantGrouper Anglerfish'.split()
names={s:re.sub(r'(?<=[a-z])(?=[A-Z])',' ',s) for s in ids}
descs=['Fuller shoulder / curved dorsal','Cambered sail / long filaments','Curved wing roots / turned tips','V4 / rounded eye lobes','Slim ribbon / five crest filaments','Fuller cheek / mint marks','Rounded snout / swept dorsal','Heavy cheeks / rounded tail','Deep jaw / amber lure']
bones=['Spine_Head','Spine_Mid','Spine_Tail','Tail_Fin']
batch=[]
for s in ids:
    src=home/s
    report=json.loads((src/(names[s]+' - Validation.json')).read_text(encoding='utf-8'))
    assert report['roundtrip_bones']==bones and all(report[k]==0 for k in ('nonmanifold_edges','loose_vertices','degenerate_faces'))
    assert 0<report['triangles']<2400 and report['roundtrip_triangles']==report['triangles']
    assert report['palette_counts_match'] and report['roundtrip_color_count']>=7 and report['posed_vertices_finite'] and report['max_weight_error']<1e-5
    assert report['studio_import_tested'] is False
    glb=(src/('Fish_'+s+'.glb')).read_bytes()
    magic,ver,length=struct.unpack_from('<4sII',glb); assert (magic,ver,length)==(b'glTF',2,len(glb))
    jlen,typ=struct.unpack_from('<I4s',glb,12);assert typ==b'JSON'
    g=json.loads(glb[20:20+jlen]); assert len(g['skins'])==1 and len(g['meshes'])==1
    assert [g['nodes'][j]['name'] for j in g['skins'][0]['joints']]==bones
    primitives=g['meshes'][0]['primitives']
    assert len(primitives)==1
    assert {'COLOR_0','JOINTS_0','WEIGHTS_0'} <= set(primitives[0]['attributes'])
    assert not g.get('animations')
    files={}
    for ext in ('fbx','blend','glb'):
        p=src/('Fish_'+s+'.'+ext); assert p.stat().st_size>1024
        files[ext]={'bytes':p.stat().st_size,'sha256':hashlib.sha256(p.read_bytes()).hexdigest()}
    batch.append({'id':s,**report,'GLB_has_color_skin_and_four_bones':True,'files':files})
(home/'Double Rare - Validation.json').write_text(json.dumps({'models':batch},indent=2)+'\n',encoding='utf-8')
fontdir=Path('C:/Windows/Fonts')
def font(name,size):
    return ImageFont.truetype(str(fontdir/name),size)
heading=font('segoeuib.ttf',44); subtitle=font('segoeui.ttf',21); title=font('segoeuib.ttf',25); detail=font('segoeui.ttf',17)
w,h=1830,1410
canvas=Image.new('RGB',(w,h),'#eef3ef')
d=ImageDraw.Draw(canvas)
d.rounded_rectangle((32,26,w-32,152),radius=22,fill='#142d32')
d.text((58,41),'Fishnett / Double Rare',font=heading,fill='#f4eddb')
d.text((60,104),'ANATOMY PASS   /   NINE 3D MODELS   /   BLENDER RENDERS',font=subtitle,fill='#a5d4c6')
for i,s in enumerate(ids):
    src=home/s; x=32+(i%3)*594; y=174+(i//3)*406
    d.rounded_rectangle((x,y,x+578,y+392),radius=16,fill='#ffffff')
    p=src/(names[s]+' - Blender Preview.png'); im=Image.open(p).convert('RGB')
    thumb=ImageOps.contain(im,(562,326),method=Image.Resampling.LANCZOS)
    canvas.paste(thumb,(x+(578-thumb.width)//2,y+(326-thumb.height)//2+8))
    d.text((x+20,y+342),names[s],font=title,fill='#142d32')
    d.text((x+20,y+373),descs[i],font=detail,fill='#47706b')
    d.text((x+550,y+348),f"{batch[i]['triangles']} tris",font=detail,fill='#47706b',anchor='ra')
sheet=home/'Fishnett - Double Rare Anatomy Preview.png'
canvas.save(sheet,optimize=True)
print(', '.join(f"{m['id']} {m['triangles']}" for m in batch))
import sys, shutil
output=Path(sys.argv[1])
output.mkdir(exist_ok=True)
zip_path=output/'Fishnett - Double Rare Anatomy Kit.zip'
entries={}
for s in ids:
    src=home/s
    for ext,folder in [('fbx','FBX'),('blend','Blender'),('glb','GLB')]:
        p=src/('Fish_'+s+'.'+ext); entries[folder+'/'+p.name]=p
    p=src/('Fish_'+s+'_Palette.png'); entries['Palette/'+p.name]=p
    p=src/(names[s]+' - Mouth QA.png'); entries['Mouth QA/'+p.name]=p
for x in ('Double Rare - Validation.json','Double Rare - FBX Readback.json','README.md','Fishnett - Double Rare Anatomy Preview.png'):
    entries[x]=home/x
for x in ('build_double_rare.py','hammerhead_geometry.py','species_profiles.py','blender_export_template.py','rare_geometry_helpers.py','validate_fbx.py','mouth_profiles.py','smooth_finish.py','package_double_rare.py'):
    entries['Generator/'+x]=home/x
for s in ids:
    for pic in (home/s).glob('*QA.png'):
        entries['Angle Reviews/'+s+'/'+pic.name]=pic
entries['Fishnett - Double Rare Angle Review.png']=home/'Fishnett - Double Rare Angle Review.png'
assert len(json.loads((home/'Double Rare - FBX Readback.json').read_text()))==9

with zipfile.ZipFile(zip_path,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=7) as archive:
    for name,p in entries.items():archive.write(p,name)
with zipfile.ZipFile(zip_path) as archive:
    assert archive.testzip() is None and set(archive.namelist())==set(entries)
    for name in archive.namelist():
        if name.startswith('FBX/'):
            assert archive.read(name)==entries[name].read_bytes()
shutil.copy2(sheet,output/sheet.name)
print(f'{len(entries)} ZIP entries verified, {zip_path.stat().st_size} bytes')


