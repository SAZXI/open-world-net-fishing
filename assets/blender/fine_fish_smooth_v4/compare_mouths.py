from pathlib import Path
import sys
from PIL import Image,ImageOps,ImageDraw,ImageFont
root=Path(__file__).resolve().parent; dpath=Path(sys.argv[1]); old=root.parent/'fine_fish_closed_v3'
im=Image.new('RGB',(1578,846),'#ebf0ee'); d=ImageDraw.Draw(im)
base=Path('C:/Windows/Fonts')
def f(name,sz):return ImageFont.truetype(str(base/name),sz)
h=f('segoeuib.ttf',43); sub=f('segoeui.ttf',21); name=f('segoeuib.ttf',25); badge=f('segoeuib.ttf',15)
d.rounded_rectangle((24,24,1554,148),radius=20,fill='#142e31')
d.text((48,37),'Fishnett / Smooth Finish',font=h,fill='#f4eddb')
d.text((50,101),'V3 FACETED ABOVE   /   V4 SMOOTHER SHADING BELOW   /   SAME GEOMETRY',font=sub,fill='#acdbc9')
for i,s in enumerate(['Clownfish','Pufferfish','Salmon']):
    x=24+516*i
    d.rounded_rectangle((x,165,x+498,822),radius=16,fill='white')
    d.text((x+16,173),s,font=name,fill='#143538')
    for j,(folder,label) in enumerate([(old,'V3  FACETED'),(root,'V4  SMOOTH')]):
       y=215+j*299
       pic=Image.open(folder/s/f'{s} - Blender Preview.png').convert('RGB').crop((51,115,1049,602))
       thumb=ImageOps.contain(pic,(466,270),method=Image.Resampling.LANCZOS)
       im.paste(thumb,(x+16,y+8))
       d.rounded_rectangle((x+27,y+16,x+145,y+43),radius=6,fill='#25554e' if j else '#61594e')
       d.text((x+35,y+19),label,font=badge,fill='white')
    d.text((x+17,786),'Closed mouth. Same colors and mesh.',font=sub,fill='#345f5b')
out=dpath/'Fishnett - Smooth Finish v4.png'; im.save(out,optimize=True); print(out)
