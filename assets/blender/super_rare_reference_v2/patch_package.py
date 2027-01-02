from pathlib import Path
p=Path('package_super_rare.py')
s=p.read_text(encoding='utf-8')
s=s.replace("report['triangles']<3600","report['triangles']<4500")
s=s.replace("'ANATOMY PASS","'REFERENCE PASS").replace("MODELS  /  ANATOMY PASS","MODELS  /  REFERENCE PASS V2")
s=s.replace('Fishnett - Super Rare Preview.png','Fishnett - Super Rare Reference v2 Preview.png').replace('Fishnett - Super Rare Kit.zip','Fishnett - Super Rare Reference v2 Kit.zip')
s=s.replace("'species_data.py','blender_export_template.py'","'species_data.py','reference_v2.py','blender_export_template.py'")
s=s.replace("p=src/('Fish_'+s+'.'+ext);h=hashlib.sha256(p.read_bytes()).hexdigest()","""p=src/('Fish_'+s+'.'+ext);h=hashlib.sha256(p.read_bytes()).hexdigest()
        if ext=='fbx':
            old=home.parent/'super_rare_fish'/s/p.name
            assert hashlib.sha256(old.read_bytes()).hexdigest()!=h,s""")
anchor="zip_path=dest/'Fishnett - Super Rare Reference v2 Kit.zip'"
a=s.index(anchor)
s=s[:a]+"""compare=Image.new('RGB',(1610,1320),'#132c32')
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
"""+s[a:]
p.write_text(s)
