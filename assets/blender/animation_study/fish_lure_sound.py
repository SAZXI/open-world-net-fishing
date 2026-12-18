"""Design a stereo sound pass from the revised fish exposure sheet."""
import bpy
import json
import math
import wave
import numpy as np
from pathlib import Path

out=Path(__file__).resolve().parent
doc=json.loads((out/"fish_lure_revised_timing.json").read_text(encoding="utf-8"))
timing=doc["timing"]
assert doc["fps"]==24 and len(timing)==13 and min(timing)>0 and sum(timing)==48
starts=np.cumsum([0]+timing[:-1])
rate=48000
time=np.arange(rate*2)/rate
rng=np.random.default_rng(115)
mix=np.zeros((len(time),2),dtype=np.float64)

def noise(lo,hi):
    freq=np.fft.rfftfreq(len(time),1/rate)
    shape=(1-np.exp(-(freq/lo)**2))*np.exp(-(freq/hi)**2)
    raw=np.fft.irfft(np.fft.rfft(rng.normal(0,1,len(time)))*shape,n=len(time))
    return raw/max(1e-9,np.std(raw))

def add(signal,pan):
    mix[:,0]+=signal*math.sqrt((1-pan)/2)
    mix[:,1]+=signal*math.sqrt((1+pan)/2)

def age(index):
    return np.maximum(0,time-starts[index]/24)

fade=np.minimum(1,time/.12)*np.minimum(1,(2-time)/.12)
add(.009*noise(90,700)*fade,.0)

# A quiet tonal cue marks the fish's recognition of the lure.
t=age(5)
env=(1-np.exp(-t/.003))*np.exp(-t/.065)
add(.075*np.sin(math.tau*(720*t-160*t*t))*env,.55)
add(.025*np.sin(math.tau*1080*t)*env,.55)

# The turn begins on the foreshortened breakdown.
t=age(8)
env=(1-np.exp(-t/.008))*np.exp(-t/.065)
add(.075*noise(450,3200)*env,.15)
add(.035*np.sin(math.tau*(130*t-90*t*t))*env,.15)

# A short swish follows the dart, with a softer settling bubble.
t=age(10)
env=(1-np.exp(-t/.005))*np.exp(-t/.045)
add(.045*noise(700,4000)*env,-.55)
t=age(12)
env=(1-np.exp(-t/.006))*np.exp(-t/.045)
add(.045*np.sin(math.tau*(380*t+420*t*t))*env,-.65)
mix*=fade[:,None]
peak=float(np.max(np.abs(mix)))
assert peak<.85,peak
pcm=np.round(np.clip(mix,-1,1)*32767).astype("<i2")
wav=out/"fish_lure_revised_foley.wav"
with wave.open(str(wav),"wb") as f:
    f.setnchannels(2);f.setsampwidth(2);f.setframerate(rate);f.writeframes(pcm.tobytes())
events=[{"cue":name,"drawing":i+1,"frame":int(starts[i]+1),"seconds":float(starts[i]/24)}
        for name,i in [("recognize",5),("turn",8),("dart",10),("settle",12)]]
(out/"fish_lure_revised_cues.json").write_text(json.dumps({"sample_rate":rate,"peak":peak,"events":events},indent=2),encoding="utf-8")

bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.frame_start,scene.frame_end=1,48
scene.render.fps=24
scene.render.resolution_x,scene.render.resolution_y=640,360
scene.render.resolution_percentage=100
scene.render.engine="BLENDER_WORKBENCH"
scene.view_settings.view_transform="Standard"
editor=scene.sequence_editor_create()
editor.strips.new_movie("Picture",str(out/"fish_lure_revised.mp4"),channel=1,frame_start=1)
editor.strips.new_sound("Foley",str(wav),channel=2,frame_start=1)
scene.render.use_sequencer=True
scene.render.image_settings.media_type="VIDEO"
scene.render.ffmpeg.format="MPEG4"
scene.render.ffmpeg.codec="H264"
scene.render.ffmpeg.audio_codec="AAC"
scene.render.ffmpeg.audio_mixrate=rate
scene.render.filepath=str(out/"fish_lure_revised_sound.mp4")
scene.render.use_file_extension=False
bpy.ops.render.render(animation=True)
print("Fish sound pass",events,"peak",peak)
