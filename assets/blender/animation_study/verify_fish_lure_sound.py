"""Check the muxed sound pass against the timing sheet and source picture."""
import bpy
import aud
import json
import numpy as np
from pathlib import Path
from tempfile import TemporaryDirectory

out=Path(__file__).resolve().parent
video=out/"fish_lure_revised_sound.mp4"
source_video=out/"fish_lure_revised.mp4"
timing=json.loads((out/"fish_lure_revised_timing.json").read_text(encoding="utf-8"))["timing"]
cues=json.loads((out/"fish_lure_revised_cues.json").read_text(encoding="utf-8"))
starts=np.cumsum([0]+timing[:-1])
for cue in cues["events"]:
    assert cue["frame"]==int(starts[cue["drawing"]-1]+1)
    assert abs(cue["seconds"]-starts[cue["drawing"]-1]/24)<1e-9
clip=bpy.data.movieclips.load(str(video))
assert clip.frame_duration==48 and tuple(clip.size)==(640,360)
source=aud.Sound.file(str(out/"fish_lure_revised_foley.wav")).data()
decoded=aud.Sound.file(str(video)).data()[:len(source)]
assert decoded.shape==source.shape,(decoded.shape,source.shape)
a,b=source.mean(axis=1),decoded.mean(axis=1)
n=1<<(2*len(a)-1).bit_length()
corr=np.fft.irfft(np.fft.rfft(b,n)*np.conj(np.fft.rfft(a,n)),n)
lags=np.arange(-2048,2049)
lag=int(lags[np.argmax(corr[lags%n])])
assert abs(lag)<512,lag
if lag>0:a,b=a[:-lag],b[lag:]
if lag<0:a,b=a[-lag:],b[:lag]
def similarity(x,y):
    return float(np.dot(x,y)/(np.linalg.norm(x)*np.linalg.norm(y)))
overall=similarity(a,b)
assert overall>.85,overall
local={}
for cue in cues["events"]:
    i=max(0,int(cue["seconds"]*48000)-max(0,-lag))
    j=min(len(a),i+int(.045*48000))
    local[cue["cue"]]=similarity(a[i:j],b[i:j])
assert min(local.values())>.65,local

bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
scene.render.resolution_x,scene.render.resolution_y=640,360
scene.render.resolution_percentage=100
scene.render.engine="BLENDER_WORKBENCH"
scene.view_settings.view_transform="Standard"
scene.render.image_settings.file_format="PNG"
frames=[1]+[c["frame"] for c in cues["events"]]+[48]
images={}
with TemporaryDirectory(prefix="fish-sound-review-",dir=out) as tmp:
    scene.render.filepath=str(Path(tmp)/"frame.png")
    for label,path in (("source",source_video),("muxed",video)):
        editor=scene.sequence_editor_create()
        editor.strips.new_movie(label,str(path),1,1)
        images[label]=[]
        for frame in frames:
            scene.frame_set(frame)
            bpy.ops.render.render(write_still=True)
            im=bpy.data.images.load(scene.render.filepath,check_existing=False)
            pixels=np.empty(640*360*4,dtype=np.float32)
            im.pixels.foreach_get(pixels)
            images[label].append(pixels.reshape(-1,4)[:,:3].copy())
            bpy.data.images.remove(im)
        scene.sequence_editor_clear()
picture=[float(np.mean(np.abs(a-b))) for a,b in zip(images["source"],images["muxed"])]
assert max(picture)<.08,picture
report={"frames":48,"fps":24,"audio_lag_samples":lag,"audio_correlation":overall,
        "cue_correlations":local,"picture_frames":frames,"picture_mean_errors":picture}
(out/"fish_lure_revised_sound_report.json").write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Fish sound verified",report)
