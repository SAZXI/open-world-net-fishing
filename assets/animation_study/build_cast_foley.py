"""Synthesize a stereo sound pass for the four-second cast edit."""
from pathlib import Path
from fractions import Fraction
import wave
import numpy as np
import av

HERE = Path(__file__).resolve().parent
VIDEO = HERE.parent / 'blender' / 'animation_study' / 'cast_cinematic_sequence.mp4'
OUTPUT = VIDEO.with_name('cast_cinematic_sound.mp4')
WAV = HERE / 'cast_foley.wav'
RATE, DURATION = 48000, 4
RELEASE, IMPACT = (43-1)/24, (67-1)/24
rng = np.random.default_rng(20261217)
t = np.arange(RATE*DURATION)/RATE
mix = np.zeros((2, len(t)), dtype=np.float64)

def noise_band(low, high):
    noise = rng.standard_normal(len(t))
    freq = np.fft.rfftfreq(len(t), 1/RATE)
    shape = (1-np.exp(-(freq/low)**4))*np.exp(-(freq/high)**4)
    out = np.fft.irfft(np.fft.rfft(noise)*shape, n=len(t))
    return out / np.sqrt(np.mean(out*out))

def add(signal, pan=0):
    # Equal-power pan, with center unity per channel.
    mix[0] += signal*np.sqrt(1-pan)
    mix[1] += signal*np.sqrt(1+pan)

def bell(center, width):
    return np.exp(-0.5*((t-center)/width)**2)

def decay(start, attack, fall):
    age = np.maximum(0, t-start)
    return np.where(t >= start, (1-np.exp(-age/attack))*np.exp(-age/fall), 0)

# Low, slowly changing sea air with independent stereo texture.
sea = noise_band(100, 650)
wash = .012*(.65+.25*np.sin(2*np.pi*.32*t)+.1*np.sin(2*np.pi*.73*t))
add(sea*wash)
mix[0] += .003*noise_band(800, 2400)
mix[1] += .003*noise_band(800, 2400)

# Cloth during the windup and recovery.
add(.024*noise_band(450, 2600)*(bell(.65,.15)+.7*bell(3.35,.18)), -.15)
# Rope swish opens into a brighter release.
swish = (.035*noise_band(300,1200)*bell(RELEASE-.22,.17)
         + .055*noise_band(1200,6500)*bell(RELEASE,.085))
add(swish, .2)
add(.055*noise_band(1800,9000)*decay(RELEASE,.0015,.024), .25)
# Soft deck impact and several small rope contacts.
age = np.maximum(0, t-IMPACT)
thump = np.sin(2*np.pi*(95*age+35*(1-np.exp(-age*22))/22))*decay(IMPACT,.002,.09)
add(.24*thump + .12*noise_band(350,2200)*decay(IMPACT,.001,.055), .35)
for offset in sorted(rng.uniform(.025,.28,14)):
    add(.025*noise_band(1400,7000)*decay(IMPACT+offset,.001,.014)*np.exp(-offset*4), .4)
add(.022*noise_band(500,3200)*decay(IMPACT+.08,.015,.20), .35)

# Short edge fades prevent clicks at the edit boundaries.
fade = np.minimum(1, np.minimum(t/.025, (DURATION-t)/.06))
mix *= fade
mix *= .82 / np.max(np.abs(mix))
pcm = np.rint(np.clip(mix.T, -1, 1)*32767).astype('<i2')
with wave.open(str(WAV), 'wb') as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(RATE); f.writeframes(pcm.tobytes())

with av.open(str(VIDEO)) as source, av.open(str(OUTPUT), 'w') as dest:
    vin = source.streams.video[0]
    vout = dest.add_stream_from_template(vin)
    audio = dest.add_stream('aac', rate=RATE)
    audio.layout = 'stereo'; audio.bit_rate = 192000
    packets = []
    for packet in source.demux(vin):
        if packet.dts is not None:
            packet.stream = vout
            packets.append(packet)
    for start in range(0, len(t), 1024):
        frame = av.AudioFrame.from_ndarray(mix[:,start:start+1024].astype('float32'), format='fltp', layout='stereo')
        frame.sample_rate = RATE; frame.pts = start; frame.time_base = Fraction(1, RATE)
        packets.extend(audio.encode(frame))
    packets.extend(audio.encode(None))
    packets.sort(key=lambda p: float(p.dts*p.time_base))
    for packet in packets:
        dest.mux(packet)
print(f'Wrote {WAV.name} and {OUTPUT.name}. Release {RELEASE:.3f}s, impact {IMPACT:.3f}s, peak {np.max(np.abs(mix)):.3f}.')
