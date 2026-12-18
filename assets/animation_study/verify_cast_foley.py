"""Check video preservation, audio timing and levels in the sound pass."""
from pathlib import Path
import av
import numpy as np
import wave

here = Path(__file__).resolve().parent
base = here.parent / 'blender' / 'animation_study'
def frames(path):
    with av.open(str(path)) as f:
        return [frame.to_ndarray(format='rgb24') for frame in f.decode(video=0)]

original, mixed = frames(base/'cast_cinematic_sequence.mp4'), frames(base/'cast_cinematic_sound.mp4')
assert len(original) == len(mixed) == 96
assert all(np.array_equal(a,b) for a,b in zip(original,mixed)), 'Video changed in remux'
with wave.open(str(here/'cast_foley.wav'), 'rb') as f:
    assert (f.getnchannels(), f.getframerate(), f.getnframes()) == (2,48000,192000)
    reference = np.frombuffer(f.readframes(f.getnframes()), '<i2').reshape(-1,2).T / 32768
with av.open(str(base/'cast_cinematic_sound.mp4')) as f:
    stream = f.streams.audio[0]
    assert stream.codec_context.name == 'aac' and stream.rate == 48000
    decoded = list(f.decode(stream))
    assert decoded[0].pts == 0, decoded[0].pts
    audio = np.concatenate([frame.to_ndarray() for frame in decoded], axis=1)[:,:reference.shape[1]]
assert audio.shape == reference.shape
correlation = np.sum(audio*reference)/np.sqrt(np.sum(audio*audio)*np.sum(reference*reference))
assert correlation > .94, correlation
peak = np.max(np.abs(audio))
assert 0.5 < peak < 1, peak
for event in (1.75, 2.75):
    a,b = int((event-.025)*48000), int((event+.05)*48000)
    assert np.sqrt(np.mean(audio[:,a:b]**2)) > .015
print(f'96 identical video frames, stereo AAC correlation {correlation:.4f}, peak {peak:.3f}; event windows verified.')
