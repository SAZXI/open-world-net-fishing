"""Check the muxed picture and decoded audio against the source assets."""
import bpy
import aud
import numpy as np
import tempfile
from pathlib import Path

out = Path(__file__).resolve().parent
video = out/'fish_leap_sound_0001-0072.mp4'
clip = bpy.data.movieclips.load(str(video))
assert clip.frame_duration == 72 and tuple(clip.size) == (640,360)
source = aud.Sound.file(str(out/'fish_leap_foley.wav')).data()
decoded = aud.Sound.file(str(video)).data()[:len(source)]
assert decoded.shape == source.shape
a,b = source.mean(axis=1),decoded.mean(axis=1)
n = 1 << (2*len(a)-1).bit_length()
corr = np.fft.irfft(np.fft.rfft(b,n)*np.conj(np.fft.rfft(a,n)),n)
lags = np.arange(-2048,2049)
lag = int(lags[np.argmax(corr[lags % n])])
if lag>0: a,b = a[:-lag],b[lag:]
if lag<0: a,b = a[-lag:],b[:lag]
similarity = float(np.dot(a,b)/(np.linalg.norm(a)*np.linalg.norm(b)))
assert abs(lag)<512 and similarity>.85,(lag,similarity)

scene = bpy.context.scene
editor = scene.sequence_editor_create()
editor.strips.new_movie('Muxed picture',str(video),channel=1,frame_start=1)
scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 640,360,100
scene.render.use_sequencer = True
scene.view_settings.view_transform = 'Standard'
scene.render.image_settings.media_type = 'IMAGE'
scene.render.image_settings.file_format = 'PNG'
with tempfile.TemporaryDirectory(prefix='leap_verify_',dir=out) as folder:
    scene.frame_set(32)
    path = Path(folder)/'decoded.png'
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    def pixels(path):
        im = bpy.data.images.load(str(path),check_existing=False)
        values = np.empty(640*360*4,dtype=np.float32)
        im.pixels.foreach_get(values)
        bpy.data.images.remove(im)
        return values.reshape(-1,4)[:,:3]
    difference = float(np.mean(np.abs(pixels(path)-pixels(out/'fish_leap_frame.png'))))
assert difference<.08,difference
print('FOLEY VERIFIED', {'frames':clip.frame_duration,'audio_lag_samples':lag,
    'audio_correlation':similarity,'picture_mean_absolute_error':difference})
