from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import sys
root=Path(__file__).resolve().parent
old=root.parent/'double_rare_fish'/'Hammerhead'
new=root/'Hammerhead'
out=Path(sys.argv[1])
can=Image.new('RGB',(1560,944),'#eaf0ee')
d=ImageDraw.Draw(can)
def font(file,size):return ImageFont.truetype('C:/Windows/Fonts/'+file,size)
h=font('segoeuib.ttf',42); sub=font('segoeui.ttf',20); l=font('segoeuib.ttf',20)
d.rounded_rectangle((24,24,1536,152),radius=22,fill='#152f36')
d.text((50,39),'Fishnett / Hammerhead Refinement',font=h,fill='#f4eddb')
d.text((53,108),'DOUBLE RARE   /   BEFORE AND AFTER   /   ACTUAL BLENDER RENDERS',font=sub,fill='#accdd0')
for i,(pic,label) in enumerate([(old/'Hammerhead - Blender Preview.png','V1'),(new/'Hammerhead - Blender Preview.png','V2 · WIDER HEAD')]):
    y=172+i*344;x=24
    d.rounded_rectangle((x,y,x+858,y+322),radius=18,fill='#ffffff')
    pic=Image.open(pic).convert('RGB').crop((41,54,1059,627))
    thumb=ImageOps.contain(pic,(828,306),method=Image.Resampling.LANCZOS)
    can.paste(thumb,(x+(858-thumb.width)//2,y+8))
    d.rounded_rectangle((x+16,y+16,x+262,y+55),radius=7,fill='#27565e')
    d.text((x+28,y+22),label,font=l,fill='#ffffff')
x=905;y=172
d.rounded_rectangle((x,y,1536,838),radius=18,fill='#ffffff')
top=Image.open(new/'Hammerhead - Dorsal QA.png').convert('RGB')
thumb=ImageOps.contain(top,(606,626),method=Image.Resampling.LANCZOS)
can.paste(thumb,(x+(631-thumb.width)//2,y+25))
d.rounded_rectangle((x+16,y+16,x+271,y+55),radius=7,fill='#27565e')
d.text((x+27,y+22),'V2 · DORSAL VIEW',font=l,fill='white')
d.text((28,867),'Scalloped head edge, eyes at the tips, tucked closed mouth, and a swept dorsal fin.',font=sub,fill='#284f58')
d.text((28,900),'Smooth low-poly finish. These are Blender renders, not Studio previews.',font=sub,fill='#41676c')
can.save(out/'Fishnett - Hammerhead Before and After.png',optimize=True)
