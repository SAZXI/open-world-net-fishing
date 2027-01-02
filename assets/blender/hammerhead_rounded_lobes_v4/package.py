from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps
from zipfile import ZipFile,ZIP_DEFLATED
import sys,json,struct
root=Path(__file__).parent
model=root/'Hammerhead'
out=Path(sys.argv[1]);out.mkdir(parents=True,exist_ok=True)
qa=json.loads((model/'Hammerhead - Validation.json').read_text())
assert qa['triangles']==qa['roundtrip_triangles'] and qa['posed_vertices_finite'] and qa['palette_counts_match']
assert qa['roundtrip_faces_with_blended_normals']/qa['source_smooth_faces'] > .99
b=(model/'Fish_Hammerhead.glb').read_bytes()
length,ctype=struct.unpack_from('<I4s',b,12)
assert ctype==b'JSON'
g=json.loads(b[20:20+length])
assert len(g['skins'][0]['joints'])==4 and {'COLOR_0','JOINTS_0','WEIGHTS_0','NORMAL'}<=set(g['meshes'][0]['primitives'][0]['attributes'])
assert (root/'Hammerhead - FBX Readback.json').exists()
im=Image.new('RGB',(1700,1100),'#122323');d=ImageDraw.Draw(im)
def font(n,b=False):return ImageFont.truetype('C:/Windows/Fonts/'+('segoeuib.ttf' if b else 'segoeui.ttf'),n)
def txt(x,y,t,n=22,c='#e9efea',b=False):d.text((x,y),t,font=font(n,b),fill=c)
def frame(x,y,w,h,title,name):
    d.rounded_rectangle((x,y,x+w,y+h),18,fill='#203332')
    txt(x+22,y+14,title,20,'#9fd6c5',True)
    p=Image.open(model/('Hammerhead - '+name+'.png')).convert('RGB')
    q=ImageOps.contain(p,(w-28,h-57),method=Image.Resampling.LANCZOS)
    im.paste(q,(x+(w-q.width)//2,y+46+(h-52-q.height)//2))
txt(40,29,'FISHNETT  /  DOUBLE RARE',20,'#9fd6c5',True)
txt(38,57,'Scalloped Hammerhead',52,b=True)
txt(1180,83,f'BLENDER V4  /  {qa["triangles"]:,} TRIANGLES',22,'#9fd6c5',True)
frame(34,142,795,550,'01   THREE-QUARTER','Blender Preview')
frame(34,708,795,329,'02   ROUNDED EYE LOBES / CLOSE-UP','Rounded Lobe QA')
frame(850,142,816,286,'03   TOP / HEAD OUTLINE','Dorsal QA')
frame(850,445,816,286,'04   SIDE / THIN HEAD PROFILE','Side QA')
frame(850,748,816,289,'05   UNDERSIDE','Underside QA')
txt(38,1054,'Model renders only. No Roblox Studio changes.',19,'#b1c8be')
sheet=out/'Fishnett - Hammerhead v4 Preview.png';im.save(sheet,optimize=True)

comparison=Image.new('RGB',(1320,584),'#142524')
cd=ImageDraw.Draw(comparison)
cd.text((34,22),'Hammerhead / Outer Lobe Revision',font=font(41,True),fill='#eef3eb')
cd.text((37,77),'Matched side views from Blender. Only the head shape was touched.',font=font(20),fill='#aed2c8')
old=root.parent/'hammerhead_anatomy_v3'/'Hammerhead'
for x,label,base in ((34,'V3  /  FLATTER EDGE',old),(672,'V4  /  ROUNDED EYE LOBE',model)):
    cd.rounded_rectangle((x,123,x+614,548),14,fill='#203733')
    cd.text((x+22,138),label,font=font(21,True),fill='#9fd6c5')
    pix=Image.open(base/'Hammerhead - Side QA.png').convert('RGB').crop((28,216,291,340))
    pix=pix.resize((566,267),Image.Resampling.LANCZOS)
    comparison.paste(pix,(x+24,193))
    cd.text((x+24,487),'Near eye and front of head',font=font(18),fill='#d5e3d9')
compare=out/'Fishnett - Hammerhead v3 vs v4.png'
comparison.save(compare,optimize=True)

with ZipFile(out/'Fishnett - Hammerhead v4.zip','w',ZIP_DEFLATED,compresslevel=7) as z:
    for p in sorted(model.iterdir()):
        if p.suffix in {'.blend','.fbx','.glb','.png','.json'}:z.write(p,p.name)
    z.write(sheet,sheet.name)
    z.write(compare,compare.name)
    z.write(root/'Hammerhead - FBX Readback.json','Hammerhead - FBX Readback.json')
with ZipFile(out/'Fishnett - Hammerhead v4.zip') as z:assert z.testzip() is None
print(out)

