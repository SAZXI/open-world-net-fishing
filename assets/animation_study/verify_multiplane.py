"""Verify camera projection, compositing and the delivered multiplane movie."""
from pathlib import Path
import av
import numpy as np
from PIL import Image, ImageDraw
from multiplane_math import W,H,PAD,F,camera,inverse_map,composite

out=Path(__file__).resolve().parent.parent/'blender'/'animation_study'
for t in np.linspace(0,4,41):
    cam=camera(t)
    for depth in (4,7,12):
        a,b,c,d,e,f=inverse_map(depth,cam)
        for sx,sy in ((0,0),(W,H),(W/2,H/2)):
            px,py=a*sx+b*sy+c,d*sx+e*sy+f
            assert 0<=px<W+2*PAD and 0<=py<H+2*PAD, (depth,t,px,py)
            # Reproject the sampled plate point into the output view.
            x=W/2+(px-PAD-W/2-F*cam[0]/depth)*depth/(depth-cam[2])
            y=H/2+(py-PAD-H/2-F*cam[1]/depth)*depth/(depth-cam[2])
            assert abs(x-sx)<1e-9 and abs(y-sy)<1e-9
near_shift=abs(inverse_map(4,(1,0,0))[2]-inverse_map(4,(0,0,0))[2])
far_shift=abs(inverse_map(12,(1,0,0))[2]-inverse_map(12,(0,0,0))[2])
assert abs(near_shift/far_shift-3)<1e-10
black=Image.new('RGB',(1,1),(0,0,0)); white=Image.new('RGBA',(1,1),(255,255,255,128))
assert composite(black,white).getpixel((0,0))==(188,188,188)
with av.open(str(out/'multiplane_underwater.mp4')) as movie:
    stream=movie.streams.video[0]; frames=list(movie.decode(stream))
    assert (stream.width,stream.height,stream.average_rate,len(frames))==(W,H,24,96)
    assert all(a.pts<b.pts for a,b in zip(frames,frames[1:]))
    rendered=frames[47].to_ndarray(format='rgb24').astype(float)
reference=np.array(Image.open(out/'multiplane_underwater_frame.png').convert('RGB'),dtype=float)
error=np.abs(rendered-reference).mean()
assert error<8,error
sheet=Image.new('RGB',(640,400),'#203342'); draw=ImageDraw.Draw(sheet)
for i,frame in enumerate((0,31,63,95)):
    x,y=(i%2)*320,(i//2)*200
    sheet.paste(frames[frame].to_image().resize((320,180)),(x,y+20))
    draw.text((x+8,y+3),f'Frame {frame+1}',fill='white')
sheet.save(out/'multiplane_review.png')
print(f'Projection and linear alpha checks passed. Near/far shift ratio {near_shift/far_shift:.1f}, 96 frames, encoded frame RGB error {error:.3f}.')
