"""Build a layered underwater shot with a perspective multiplane camera."""
from pathlib import Path
from fractions import Fraction
import json, math
import av
import numpy as np
from PIL import Image, ImageDraw
from multiplane_math import camera, project, composite

OUT = Path(__file__).resolve().parent.parent/'blender'/'animation_study'
PLATES = OUT/'multiplane'
PLATES.mkdir(exist_ok=True)
W,H,PAD,SS,F = 640,360,128,2,500
PW,PH = W+2*PAD,H+2*PAD
S = SS
def xy(p): return ((p[0]+PAD)*S,(p[1]+PAD)*S)
def polygon(draw, points, color): draw.polygon([xy(p) for p in points],fill=color)
def line(draw, points, color, width): draw.line([xy(p) for p in points],fill=color,width=round(width*S),joint='curve')
def ellipse(draw, x,y,rx,ry,color): draw.ellipse([xy((x-rx,y-ry)),xy((x+rx,y+ry))],fill=color)
def curve(points, steps=14):
    result=[];n=len(points)
    for i in range(n):
        a,b,c,d=[points[j%n] for j in (i-1,i,i+1,i+2)]
        for k in range(steps):
            t=k/steps
            result.append(tuple(.5*((2*b[q])+(-a[q]+c[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(-a[q]+3*b[q]-3*c[q]+d[q])*t**3) for q in (0,1)))
    return result
def blank(): return Image.new('RGBA',(PW*S,PH*S),(0,0,0,0))
def finish(im): return im.resize((PW,PH),Image.Resampling.LANCZOS)

def background():
    yy,xx=np.mgrid[-PAD:H+PAD:complex(PH*S),-PAD:W+PAD:complex(PW*S)]
    depth=np.clip((yy+PAD)/(H+2*PAD),0,1)
    glow=np.exp(-((xx-280)/260)**2-((yy+80)/190)**2)
    top=np.array([35,126,151]); bottom=np.array([8,39,72])
    rgb=top*(1-depth[...,None])+bottom*depth[...,None]+glow[...,None]*np.array([30,48,38])
    im=Image.fromarray(np.clip(rgb,0,255).astype('uint8'),'RGB').convert('RGBA')
    light=blank();d=ImageDraw.Draw(light)
    for x,width in [(-65,30),(55,16),(140,37),(260,22),(350,44),(520,25),(650,36)]:
        polygon(d,[(x,-128),(x+width,-128),(x-105+width*3,310),(x-130,310)],(155,231,217,22))
    im=Image.alpha_composite(im,light)
    d=ImageDraw.Draw(im)
    for base,col,phase in [(298,(20,81,99,255),0),(330,(19,71,87,255),1),(367,(17,61,74,255),2)]:
        edge=[(x,base+12*math.sin(x*.017+phase)+5*math.cos(x*.031)) for x in range(-PAD,W+PAD+4,4)]
        polygon(d,edge+[(W+PAD,H+PAD),(-PAD,H+PAD)],col)
    rng=np.random.default_rng(9)
    for _ in range(110):
        x,y=rng.uniform(-PAD,W+PAD),rng.uniform(-PAD,310);r=rng.uniform(.35,1.2)
        ellipse(d,x,y,r,r,(91,171,180,255))
    return finish(im)

def foreground():
    im=blank();d=ImageDraw.Draw(im)
    for x,height,bend in [(-45,135,24),(5,190,30),(48,112,-18),(575,125,24),(620,200,-24),(685,160,-35),(750,190,-30)]:
        base=H+32
        stem=[(x+bend*math.sin(t*2.2),base-height*t) for t in np.linspace(0,1,40)]
        line(d,stem,(12,53,61,255),5)
        for j in range(2,8):
            t=j/9;cx=x+bend*math.sin(t*2.2);cy=base-height*t;side=1 if j%2 else -1
            leaf=[(cx,cy),(cx+side*13,cy-17),(cx+side*27,cy-26),(cx+side*18,cy-7)]
            polygon(d,curve(leaf),(16,72,73,255))
            line(d,[(cx,cy),(cx+side*21,cy-20)],(27,90,83,255),1)
    return finish(im)

def fish(time):
    im=blank();d=ImageDraw.Draw(im)
    cx=50+time*140;cy=173+19*math.sin(time*2.2)
    xs=[0,-15,-39,-68,-94,-109]; widths=[0,12,19,17,9,3]
    pts=[(cx+x,cy+(i/5)**1.5*20*math.sin(time*7-i*.8)) for i,x in enumerate(xs)]
    upper=[(p[0],p[1]-r) for p,r in zip(pts,widths)]
    lower=[(p[0],p[1]+r) for p,r in zip(pts,widths)]
    tail=pts[-1]; tx,ty=tail
    polygon(d,curve([(tx+3,ty-3),(tx-15,ty-15),(tx-25,ty-18),(tx-17,ty),(tx-25,ty+18),(tx-11,ty+12),(tx+3,ty+3)]),(230,153,66,255))
    polygon(d,curve(upper+lower[:0:-1]),(239,173,76,255))
    polygon(d,curve([(cx-25,cy+2),(cx-39,cy+4),(cx-52,cy+17),(cx-34,cy+14)]),(191,106,50,255))
    ellipse(d,cx-12,cy-4,3.4,3.4,(19,40,53,255));ellipse(d,cx-13,cy-5,1,1,(255,239,188,255))
    line(d,[(cx-20,cy-9),(cx-24,cy),(cx-20,cy+10)],(168,96,46,255),1.3)
    return finish(im)

back,front=background(),foreground()
back.save(PLATES/'background.png');front.save(PLATES/'foreground.png');fish(0).save(PLATES/'fish_reference.png')
manifest={'frameRate':24,'frames':96,'focalPixels':F,'planes':{'background':12,'fish':7,'foreground':4},'overscan':PAD}
(PLATES/'scene.json').write_text(json.dumps(manifest,indent=2),encoding='utf-8')
with av.open(str(OUT/'multiplane_underwater.mp4'),'w') as dest:
    stream=dest.add_stream('libx264',rate=24);stream.width=W;stream.height=H;stream.pix_fmt='yuv420p'
    stream.options={'crf':'18','preset':'medium'}
    for frame in range(96):
        t=frame/24;cam=camera(t)
        image=project(back,12,cam)
        image=composite(image,project(fish(t),7,cam))
        image=composite(image,project(front,4,cam))
        if frame==47:image.save(OUT/'multiplane_underwater_frame.png')
        for packet in stream.encode(av.VideoFrame.from_image(image)):dest.mux(packet)
    for packet in stream.encode():dest.mux(packet)
print('Rendered 96 multiplane frames at 24 fps.')
