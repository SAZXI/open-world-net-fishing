from pathlib import Path
p=Path('package.py')
s=p.read_text()
insert="""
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
"""
s=s.replace('with ZipFile(out/',insert+'\nwith ZipFile(out/',1)
s=s.replace('z.write(sheet,sheet.name)','z.write(sheet,sheet.name)\n    z.write(compare,compare.name)')
p.write_text(s)
