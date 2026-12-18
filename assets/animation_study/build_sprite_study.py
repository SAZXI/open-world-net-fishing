"""Create an editable SVG sprite sheet, timing metadata and local preview."""
from pathlib import Path
import json
import xml.etree.ElementTree as ET

out = Path(__file__).resolve().parent
ns = "http://www.w3.org/2000/svg"
ET.register_namespace("", ns)
def element(parent, tag, **attrs):
    return ET.SubElement(parent, f"{{{ns}}}{tag}", {k.replace("_", "-"): str(v) for k, v in attrs.items()})

poses = [
    (0, -5, 100), (-3, -8, 90), (-6, -4, 90), (-8, 2, 160),
    (-6, 8, 90), (-3, 5, 90), (0, 0, 100), (2, -3, 130),
]
sheet = ET.Element(f"{{{ns}}}svg", {"width": "1024", "height": "128", "viewBox": "0 0 1024 128"})
frames = []
for i, (bob, tilt, duration) in enumerate(poses):
    frame = element(sheet, "g", transform=f"translate({128*i} 0)")
    # Each frame has its own 128-by-128 clip boundary.
    defs = element(frame, "defs")
    clip = element(defs, "clipPath", id=f"frame{i}")
    element(clip, "rect", x=0, y=0, width=128, height=128)
    g = element(frame, "g", clip_path=f"url(#frame{i})")
    element(g, "ellipse", cx=64, cy=91, rx=30+i%3*2, ry=5, fill="none", stroke="#51a6b5", stroke_width=2)
    body = element(g, "g", transform=f"translate(64 {77+bob}) rotate({tilt})")
    element(body, "path", d="M -15 0 Q -17 -14 -8 -24 L 8 -24 Q 17 -14 15 0 L 9 9 Q 0 14 -9 9 Z", fill="#e86143", stroke="#843b30", stroke_width=2)
    element(body, "path", d="M -12 -12 Q 0 -17 12 -12 L 15 -3 Q 0 2 -15 -3 Z", fill="#ffdf91")
    element(body, "path", d="M -3 -24 L -3 -34 Q 0 -39 3 -34 L 3 -24 Z", fill="#f3c15d", stroke="#843b30", stroke_width=2)
    element(body, "path", d="M -8 -14 Q -6 -20 -2 -21", fill="none", stroke="#fff0c5", stroke_width=3, stroke_linecap="round")
    frames.append({"x": 128*i, "y": 0, "width": 128, "height": 128,
                   "pivot": [64, 85], "durationMs": duration})
metadata = {"image": "float_sprite.svg", "width": 1024, "height": 128, "frames": frames}
ET.ElementTree(sheet).write(out / "float_sprite.svg", encoding="utf-8", xml_declaration=True)
(out / "float_sprite.json").write_text(json.dumps(metadata, indent=2) + "\n", encoding="utf-8")
preview = """<!doctype html>
<html lang="en"><meta charset="utf-8"><title>Float sprite study</title>
<style>body{background:#172b3a;color:#e8f0f6;font:16px system-ui;margin:30px}
canvas{background:#d7edf0;border-radius:10px;image-rendering:auto}button,input{margin:8px;font:inherit}</style>
<h1>Float sprite study</h1><p>Scrub the exposure timeline or play the eight drawings.</p>
<canvas id="canvas" width="384" height="384"></canvas><p><button id="play">Play</button>
<label>Time <input id="time" type="range" min="0" step="1"></label><output id="frame"></output></p>
<script>
const data = METADATA;
const image=new Image(), canvas=document.querySelector('canvas'), ctx=canvas.getContext('2d');
const slider=document.querySelector('#time'), button=document.querySelector('#play');
const total=data.frames.reduce((s,f)=>s+f.durationMs,0);
slider.max=total-1;
let t=0,playing=false,last=null;
function draw(){
  let n=t,i=0;
  while(i<data.frames.length-1 && n>=data.frames[i].durationMs){n-=data.frames[i].durationMs;i++}
  const f=data.frames[i];ctx.clearRect(0,0,384,384);
  if(image.complete && image.naturalWidth)ctx.drawImage(image,f.x,f.y,f.width,f.height,0,0,384,384);
  slider.value=Math.floor(t);document.querySelector('#frame').textContent='Drawing '+(i+1);
}
image.onload=draw;image.src=data.image;
slider.oninput=()=>{t=+slider.value;draw()};
button.onclick=()=>{playing=!playing;last=null;button.textContent=playing?'Pause':'Play'};
function tick(now){if(playing){if(last!==null){t=(t+now-last)%total;draw()}last=now}requestAnimationFrame(tick)}
draw();requestAnimationFrame(tick);
</script></html>"""
(out / "float_sprite_preview.html").write_text(preview.replace("METADATA", json.dumps(metadata)), encoding="utf-8")
assert sum(f["durationMs"] for f in frames) == sum(p[2] for p in poses)
assert all(f["x"] + f["width"] <= 1024 for f in frames)
print(f"Created {len(frames)} drawings, {sum(f['durationMs'] for f in frames)} ms")
