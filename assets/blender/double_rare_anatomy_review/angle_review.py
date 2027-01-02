from pathlib import Path
from PIL import Image,ImageDraw,ImageFont,ImageOps
import re
home=Path(__file__).parent
ids='Marlin Sailfish MantaRay Hammerhead Oarfish StormEel PearlShark GiantGrouper Anglerfish'.split()
im=Image.new('RGB',(1620,1900),'#183232')
d=ImageDraw.Draw(im)
font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',20)
for i,s in enumerate(ids):
    n=re.sub(r'(?<=[a-z])(?=[A-Z])',' ',s)
    x=22+(i%3)*532;y=18+(i//3)*628
    for j,kind in enumerate(('Side','High','Mouth')):
        if kind=='High' and s=='Hammerhead':kind='Dorsal'
        paths=[home/s/(k+' - '+kind+' QA.png') for k in (s,n,'Tail_Fin')]
        img=next(t for t in paths if t.exists())
        pic=ImageOps.contain(Image.open(img).convert('RGB'),(507,174))
        d.text((x,y+j*204),n+' / '+kind,font=font,fill='#eff7e9')
        im.paste(pic,(x+(507-pic.width)//2,y+j*204+23))
im.save(home/'Fishnett - Double Rare Angle Review.png')
