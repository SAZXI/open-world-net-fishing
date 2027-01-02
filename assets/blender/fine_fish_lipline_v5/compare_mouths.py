from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont, ImageOps
root=Path(__file__).resolve().parent; old=root.parent/'fine_fish_smooth_v4'; dest=Path(sys.argv[1])
fontdir=Path('C:/Windows/Fonts')
def font(name,size):return ImageFont.truetype(str(fontdir/name),size)
head=font('segoeuib.ttf',43); sub=font('segoeui.ttf',20); name=font('segoeuib.ttf',25); badge=font('segoeuib.ttf',16)
c=Image.new('RGB',(1550,870),'#eaf1ee');d=ImageDraw.Draw(c)
d.rounded_rectangle((28,25,1522,139),radius=20,fill='#132d33')
d.text((49,37),'Fine Fish / Closed Lip Lines',font=head,fill='#fff2da')
d.text((52,100),'BLENDER CLOSE-UPS   /   V4 ABOVE, V5 BELOW   /   MOUTHS STAY CLOSED',font=sub,fill='#b0ded2')
items=[('Clownfish',(265,163,765,524),'Short lip line on a rounded snout'),
       ('Pufferfish',(250,182,750,530),'Soft, closed mouth without a tip cap'),
       ('Barracuda',(99,209,610,581),'Longer lip line follows the jaw')]
for i,(n,crop,label) in enumerate(items):
    x=28+i*501
    d.rounded_rectangle((x,157,x+490,842),radius=15,fill='white')
    d.text((x+18,167),n,font=name,fill='#15333a')
    for j,(folder,stage) in enumerate([(old,'V4'),(root,'V5')]):
        y=210+299*j
        src=folder/n/f'{n} - Mouth QA.png'
        pic=Image.open(src).convert('RGB').crop(crop)
        pic=ImageOps.fit(pic,(458,256),method=Image.Resampling.LANCZOS,centering=(.43,.55))
        c.paste(pic,(x+16,y))
        d.rounded_rectangle((x+25,y+10,x+74,y+38),radius=6,fill='#23554f' if j else '#6d5e53')
        d.text((x+36,y+13),stage,font=badge,fill='white')
    d.text((x+18,811),label,font=sub,fill='#315b58')
out=dest/'Fishnett - Closed Lip Lines v5.png'
c.save(out,optimize=True)
print(out)
