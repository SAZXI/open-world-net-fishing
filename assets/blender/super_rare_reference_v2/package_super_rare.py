from pathlib import Path
import json, re, struct, hashlib, zipfile, sys, shutil, io
from PIL import Image, ImageDraw, ImageFont, ImageOps
home=Path(__file__).resolve().parent
dest=Path(sys.argv[1]);dest.mkdir(exist_ok=False)
ids='GreatWhite WhaleShark TigerShark MakoShark ThresherShark BluefinTuna MolaMola Sawfish Coelacanth'.split()
names={s:re.sub(r'(?<=[a-z])(?=[A-Z])',' ',s) for s in ids}
desc=dict(zip(ids,['Heavy shoulder / sharp dorsal','Broad head / spots on skin','Blunt snout / vertical bars','Fast profile / long snout','Long upper tail lobe','Crescent tail / golden finlets','Tall fins / scalloped rear','Flattened rostrum / paired dorsals','Lobed fins / three-lobed tail']))
bones=['Spine_Head','Spine_Mid','Spine_Tail','Tail_Fin']
batch=[]
entries={}
readback=json.loads((home/'Super Rare - FBX Readback.json').read_text())
assert {x['id'] for x in readback}==set(ids)
for s in ids:
    src=home/s;n=names[s]
    report=json.loads((src/(n+' - Validation.json')).read_text())
    assert report['roundtrip_bones']==bones and all(report[k]==0 for k in ('nonmanifold_edges','loose_vertices','degenerate_faces'))
    assert 0<report['triangles']<4500 and report['roundtrip_triangles']==report['triangles']
    assert report['palette_counts_match'] and report['roundtrip_color_count']>=7 and report['posed_vertices_finite'] and report['max_weight_error']<1e-5
    glb=(src/('Fish_'+s+'.glb')).read_bytes()
    magic,ver,length=struct.unpack_from('<4sII',glb); assert (magic,ver,length)==(b'glTF',2,len(glb))
    jlen,typ=struct.unpack_from('<I4s',glb,12);assert typ==b'JSON'
    g=json.loads(glb[20:20+jlen]); assert len(g['skins'])==1 and len(g['meshes'])==1
    assert [g['nodes'][j]['name'] for j in g['skins'][0]['joints']]==bones
    prim,=g['meshes'][0]['primitives']
    assert {'COLOR_0','NORMAL','JOINTS_0','WEIGHTS_0'} <= set(prim['attributes']) and not g.get('animations')
    artifacts={}
    for ext,folder in [('fbx','FBX'),('blend','Blender'),('glb','GLB')]:
        p=src/('Fish_'+s+'.'+ext);h=hashlib.sha256(p.read_bytes()).hexdigest()
        if ext=='fbx':
            old=home.parent/'super_rare_fish'/s/p.name
            assert hashlib.sha256(old.read_bytes()).hexdigest()!=h,s
        artifacts[ext]={'sha256':h,'bytes':p.stat().st_size}
        entries[folder+'/'+p.name]=p
        if ext=='fbx':
            shutil.copy2(p,dest/p.name);assert hashlib.sha256((dest/p.name).read_bytes()).hexdigest()==h
    p=src/f'Fish_{s}_Palette.png';entries['Palettes/'+p.name]=p
    for angle in ('Side QA','Top QA','Mouth QA'):
        p=src/f'{n} - {angle}.png'
        assert p.is_file(),p
        buff=io.BytesIO();Image.open(p).convert('RGB').save(buff,'JPEG',quality=87,optimize=True)
        entries[f'Angle Reviews/{n} - {angle}.jpg']=buff.getvalue()
    batch.append({'id':s,**report,'files':artifacts})
qa=home/'Super Rare - Validation.json';qa.write_text(json.dumps({'models':batch},indent=2)+'\n',encoding='utf-8')
entries[qa.name]=qa
for f in ('README.md','Super Rare - FBX Readback.json','build_super_rare.py','species_data.py','reference_v2.py','blender_export_template.py','rare_geometry_helpers.py','smooth_finish.py','validate_fbx.py','package_super_rare.py'):
    entries[f if f.endswith(('.md','.json')) else 'Generator/'+f]=home/f
canvas=Image.new('RGB',(1830,1420),'#eef3f1');d=ImageDraw.Draw(canvas)
def font(size,bold=False):
    return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if bold else 'segoeui.ttf'),size)
d.rounded_rectangle((32,25,1798,146),20,fill='#14292f')
d.text((57,39),'Fishnett / Super Rare',font=font(46,True),fill='#f0eddb')
d.text((60,103),'NINE HERO MODELS  /  REFERENCE PASS V2  /  BLENDER RENDERS',font=font(21),fill='#b2dbcf')
for i,s in enumerate(ids):
    x=32+(i%3)*594;y=167+(i//3)*412;n=names[s]
    d.rounded_rectangle((x,y,x+578,y+395),17,fill='white')
    im=Image.open(home/s/f'{n} - Blender Preview.png').convert('RGB')
    im=ImageOps.contain(im,(560,318))
    canvas.paste(im,(x+(578-im.width)//2,y+11))
    d.text((x+20,y+332),n,font=font(27,True),fill='#14292f')
    d.text((x+20,y+368),desc[s],font=font(18),fill='#456c69')
    d.text((x+551,y+343),f'{batch[i]["triangles"]:,} tris',font=font(18),fill='#456c69',anchor='ra')
sheet=dest/'Fishnett - Super Rare Reference v2 Preview.png';canvas.save(sheet,optimize=True);entries[sheet.name]=sheet
compare=Image.new('RGB',(1610,1320),'#132c32')
dc=ImageDraw.Draw(compare)
dc.text((42,24),'Fishnett / Reference-led changes',font=font(42,True),fill='#f1efe0')
dc.text((45,82),'BEFORE AND AFTER   /   MATCHED BLENDER SIDE VIEWS',font=font(21),fill='#a8d4c8')
oldroot=home.parent/'super_rare_fish'
for i,ss in enumerate(('WhaleShark','ThresherShark','MolaMola')):
    nm=names[ss]; yy=129+i*390
    for side,base in enumerate((oldroot,home)):
        x=40+side*790
        dc.rounded_rectangle((x,yy,x+738,yy+362),15,fill='#203c40')
        dc.text((x+21,yy+14),nm+(' / V1' if side==0 else ' / REFERENCE V2'),font=font(24,True),fill='#e7eee0')
        q=ImageOps.contain(Image.open(base/ss/f'{nm} - Side QA.png').convert('RGB'),(696,296))
        compare.paste(q,(x+(738-q.width)//2,yy+48))
cp=dest/'Fishnett - Super Rare V1 vs V2.png';compare.save(cp,optimize=True);entries[cp.name]=cp
zip_path=dest/'Fishnett - Super Rare Reference v2 Kit.zip'
with zipfile.ZipFile(zip_path,'w',zipfile.ZIP_DEFLATED,compresslevel=7) as z:
    for f,p in entries.items():
        if isinstance(p,bytes):z.writestr(f,p)
        else:z.write(p,f)
with zipfile.ZipFile(zip_path) as z:
    assert z.testzip() is None and len(z.namelist())==len(entries)
    for s in ids:assert z.read(f'FBX/Fish_{s}.fbx')==(dest/f'Fish_{s}.fbx').read_bytes()
print([(m['id'],m['triangles']) for m in batch])
print(len(entries),zip_path.stat().st_size)
