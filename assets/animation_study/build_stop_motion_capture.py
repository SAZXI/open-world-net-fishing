"""Simulate a registered stop-motion capture and correction pass from a shot."""
from pathlib import Path
from fractions import Fraction
import json
import av
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / 'blender' / 'animation_study'
PLATES = OUT / 'stop_motion_capture'
PLATES.mkdir(exist_ok=True)
W, H, BORDER = 688, 448, 24
MARKS = [(12,12),(675,12),(12,435)]
COLORS = [(240,20,240),(20,240,240),(240,240,20)]
rng = np.random.default_rng(971)

def linear(rgb):
    x = rgb.astype(np.float64)/255
    return np.where(x <= .04045, x/12.92, ((x+.055)/1.055)**2.4)

def srgb(x):
    x = np.clip(x,0,1)
    return np.rint(255*np.where(x <= .0031308, 12.92*x, 1.055*x**(1/2.4)-.055)).astype(np.uint8)

def plate(image):
    p = np.full((H,W,3), 48, np.uint8)
    p[BORDER:BORDER+400,BORDER:BORDER+640] = image
    for (x,y), color in zip(MARKS,COLORS): p[y-4:y+5,x-4:x+5] = color
    p[430:442,330:350] = 128
    return p

def register(raw):
    offsets = []
    for (cx,cy),color in zip(MARKS,COLORS):
        region = raw[max(0,cy-8):cy+9,max(0,cx-8):cx+9].astype(int)
        dominant = np.array(color)>100
        match = np.all(np.where(dominant,region>130,region<90),axis=2)
        yy,xx = np.where(match)
        if len(xx)<40: raise ValueError('Missing capture fiducial')
        offsets.append((round(float(xx.mean()+max(0,cx-8)-cx)),round(float(yy.mean()+max(0,cy-8)-cy))))
    dx,dy = np.rint(np.mean(offsets,axis=0)).astype(int)
    aligned = np.roll(raw,(-dy,-dx),axis=(0,1))
    measured = linear(aligned[430:442,330:350]).mean()
    gain = measured / float(linear(np.array(128)))
    return srgb(linear(aligned)/gain), int(dx), int(dy), float(gain)

with av.open(str(OUT/'cast_cinematic_sequence.mp4')) as source:
    images = [f.to_ndarray(format='rgb24')[32:432] for f in source.decode(video=0)]
assert len(images)==96
records, pairs = [], []
for index, frame in enumerate(range(0,34,2)):
    clean = plate(images[frame])
    dx,dy = (int(v) for v in rng.integers(-3,4,size=2))
    gain = float(rng.uniform(.82,1.16))
    raw = np.roll(srgb(linear(clean)*gain),(dy,dx),axis=(0,1))
    raw_path = PLATES/f'capture_{index+1:02}.png'
    Image.fromarray(raw).save(raw_path)
    raw = np.array(Image.open(raw_path).convert('RGB'))
    fixed,rx,ry,measured = register(raw)
    assert (rx,ry)==(dx,dy), ((rx,ry),(dx,dy))
    error = float(np.abs(fixed.astype(float)-clean).mean())
    assert error<2, error
    Image.fromarray(fixed).save(PLATES/f'corrected_{index+1:02}.png')
    records.append(dict(capture=index+1,sourceFrame=frame+1,exposureFrames=2,
        shift=[dx,dy],gain=gain,estimatedGain=measured,meanAbsoluteError=error))
    pairs.append((raw,fixed))

(PLATES/'capture_manifest.json').write_text(json.dumps(records,indent=2),encoding='utf-8')
font_path = Path('C:/Windows/Fonts/seguisb.ttf')
font = ImageFont.truetype(str(font_path),16) if font_path.exists() else ImageFont.load_default()
with av.open(str(OUT/'stop_motion_capture_comparison.mp4'),'w') as dest:
    stream = dest.add_stream('libx264',rate=24)
    stream.width,stream.height,stream.pix_fmt = 1376,480,'yuv420p'
    stream.options = {'crf':'18','preset':'medium'}
    for i,(raw,fixed) in enumerate(pairs):
        canvas = Image.new('RGB',(1376,480),'#203342')
        canvas.paste(Image.fromarray(raw),(0,32)); canvas.paste(Image.fromarray(fixed),(688,32))
        draw = ImageDraw.Draw(canvas)
        draw.text((12,5),f'Raw capture {i+1:02}',font=font,fill='white')
        draw.text((700,5),'Registered and exposure corrected',font=font,fill='white')
        frame = av.VideoFrame.from_image(canvas)
        for _ in range(2):
            for packet in stream.encode(frame): dest.mux(packet)
            frame = av.VideoFrame.from_image(canvas)
    for packet in stream.encode(): dest.mux(packet)
print(f'{len(records)} simulated captures corrected. Max mean absolute RGB error {max(r["meanAbsoluteError"] for r in records):.3f}.')
