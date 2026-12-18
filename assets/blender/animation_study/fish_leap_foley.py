"""Synthesize a stereo water cue and mux it with the rendered leap in Blender."""
import bpy
import math
import wave
import numpy as np
from pathlib import Path

out = Path(__file__).resolve().parent
rate, duration = 48000, 3
count = rate*duration
time = np.arange(count)/rate
rng = np.random.default_rng(47)
mix = np.zeros((count,2),dtype=np.float64)

def noise(lo,hi):
    raw = rng.normal(0,1,count)
    freq = np.fft.rfftfreq(count,1/rate)
    shape = (1-np.exp(-(freq/lo)**2))*np.exp(-(freq/hi)**2)
    filtered = np.fft.irfft(np.fft.rfft(raw)*shape,n=count)
    return filtered/max(1e-9,np.std(filtered))

def add(signal,pan=0):
    mix[:,0] += signal*math.sqrt((1-pan)/2)
    mix[:,1] += signal*math.sqrt((1+pan)/2)

fade = np.minimum(1,time/.15)*np.minimum(1,(duration-time)/.2)
add(.012*noise(80,650)*fade*(.8+.2*np.sin(math.tau*.7*time)))

# The air cue follows the flight interval, from frame 17 to frame 47.
flight = np.clip((time-(17-1)/24)/(30/24),0,1)
envelope = np.sin(math.pi*flight)**2
add(.025*noise(600,2800)*envelope,.15)

impact = (47-1)/24
age = np.maximum(0,time-impact)
active = time>=impact
attack = (1-np.exp(-age/.002))*active
add(.42*noise(180,2400)*attack*np.exp(-age/.085),.35)
add(.18*np.sin(math.tau*(95*age-25*age**2))*attack*np.exp(-age/.12),.35)
add(.09*noise(900,6500)*attack*np.exp(-age/.24),.35)
for i in range(28):
    onset = impact+rng.uniform(.025,.48)
    t = np.maximum(0,time-onset)
    env = (time>=onset)*(1-np.exp(-t/.0015))*np.exp(-t/rng.uniform(.012,.035))
    frequency = rng.uniform(450,1600)
    chirp = np.sin(math.tau*(frequency*t+frequency*3*t*t))
    add(rng.uniform(.018,.055)*chirp*env,rng.uniform(-.2,.8))

mix *= fade[:,None]
peak = np.max(np.abs(mix))
if peak > .85: mix *= .85/peak
pcm = np.round(np.clip(mix,-1,1)*32767).astype('<i2')
wav = out/'fish_leap_foley.wav'
with wave.open(str(wav),'wb') as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(rate); f.writeframes(pcm.tobytes())
print('FOLEY', {'impact_seconds':impact,'peak':float(np.max(np.abs(mix))),'samples':count})

# A separate sequencer scene keeps the source animation and silent render intact.
scene = bpy.context.scene
editor = scene.sequence_editor_create()
movie = editor.strips.new_movie('Leap picture',str(out/'fish_leap_0001-0072.mp4'),channel=1,frame_start=1)
sound = editor.strips.new_sound('Water foley',str(wav),channel=2,frame_start=1)
scene.frame_start,scene.frame_end,scene.render.fps = 1,72,24
scene.render.resolution_x,scene.render.resolution_y,scene.render.resolution_percentage = 640,360,100
scene.render.use_sequencer = True
scene.view_settings.view_transform = 'Standard'
scene.render.image_settings.media_type = 'VIDEO'
scene.render.ffmpeg.format = 'MPEG4'
scene.render.ffmpeg.codec = 'H264'
scene.render.ffmpeg.audio_codec = 'AAC'
scene.render.ffmpeg.audio_mixrate = rate
scene.render.filepath = str(out/'fish_leap_sound_')
bpy.ops.render.render(animation=True)
