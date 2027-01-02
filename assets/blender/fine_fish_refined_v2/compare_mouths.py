from pathlib import Path
import sys
from PIL import Image, ImageDraw, ImageFont, ImageOps
root=Path(__file__).resolve().parent
old=root.parent/'fine_fish_pilot'
dest=Path(sys.argv[1])
fonts=Path('C:/Windows/Fonts')
def font(file,sz):return ImageFont.truetype(str(fonts/file),sz)
h1=font('segoeuib.ttf',44); sub=font('segoeui.ttf',20); tag=font('segoeuib.ttf',25); foot=font('segoeui.ttf',19)
c=Image.new('RGB',(1550,870),'#eaf1ee')
d=ImageDraw.Draw(c)
d.rounded_rectangle((28,25,1522,139),radius=20,fill='#132d33')
d.text((52,35),'Fine Fish / Mouth Refinement',font=h1,fill='#fff2da')
d.text((54,100),'ACTUAL BLENDER CLOSE-UPS   /   ORIGINAL ABOVE, REFINED BELOW',font=sub,fill='#b0ded2')
items=[
('Clownfish',(235,140,775,530),'Small, nearly closed mouth'),
('Pufferfish',(245,180,785,570),'Short, rounded muzzle'),
('Barracuda',(100,210,640,600),'Narrow seam and defined lower jaw')]
for i,(name,crop,label) in enumerate(items):
    x=28+i*501
    d.rounded_rectangle((x,157,x+490,842),radius=15,fill='white')
    d.text((x+18,169),name,font=tag,fill='#15333a')
    for j,(folder,stage) in enumerate([(old,'BEFORE'),(root,'REFINED')]):
        y=213+298*j
        pic=(folder/name/f'{name} - Mouth QA.png')
        im=Image.open(pic).convert('RGB').crop(crop)
        im=ImageOps.fit(im,(458,255),method=Image.Resampling.LANCZOS,centering=(.44,.52))
        c.paste(im,(x+16,y))
        d.rounded_rectangle((x+26,y+10,x+129,y+39),radius=5,fill=('#715d52' if j==0 else '#25574f'))
        d.text((x+34,y+12),stage,font=foot,fill='white')
    d.text((x+19,812),label,font=foot,fill='#315b58')
out=dest/'Fishnett - Mouth Refinement Before and After.png'
c.save(out,optimize=True)
print(out)
