"""Verify saved capture plates and the comparison movie without rebuilding."""
from pathlib import Path
import json
import av
import numpy as np
from PIL import Image

out = Path(__file__).resolve().parent.parent/'blender'/'animation_study'
plates = out/'stop_motion_capture'
manifest = json.loads((plates/'capture_manifest.json').read_text(encoding='utf-8'))
with av.open(str(out/'cast_cinematic_sequence.mp4')) as source:
    reference = [f.to_ndarray(format='rgb24')[32:432].astype(float) for f in source.decode(video=0)]
raw_errors, fixed_errors = [], []
for record in manifest:
    n, frame = record['capture'], record['sourceFrame']
    raw = np.array(Image.open(plates/f'capture_{n:02}.png').convert('RGB'),dtype=float)[24:424,24:664]
    fixed = np.array(Image.open(plates/f'corrected_{n:02}.png').convert('RGB'),dtype=float)[24:424,24:664]
    raw_errors.append(np.abs(raw-reference[frame-1]).mean())
    fixed_errors.append(np.abs(fixed-reference[frame-1]).mean())
    assert record['exposureFrames']==2 and frame==2*n-1
assert len(manifest)==17 and max(fixed_errors)<2
assert np.mean(fixed_errors)<np.mean(raw_errors)/5
with av.open(str(out/'stop_motion_capture_comparison.mp4')) as movie:
    frames = list(movie.decode(video=0))
    assert len(frames)==34 and movie.streams.video[0].average_rate==24
    assert all(a.pts < b.pts for a,b in zip(frames,frames[1:]))
print(f'17 captures, 34 playback frames. Mean RGB error raw {np.mean(raw_errors):.3f}, corrected {np.mean(fixed_errors):.3f}.')
