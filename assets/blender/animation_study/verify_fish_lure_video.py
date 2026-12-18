"""Decode the delivered fish performance and inspect its exposure boundaries."""
import bpy
import json
import numpy as np
import sys
import shutil
from pathlib import Path
from tempfile import TemporaryDirectory

out=Path(__file__).resolve().parent
stem=sys.argv[sys.argv.index("--")+1] if "--" in sys.argv else "fish_lure_revised"
assert stem in ("fish_lure_revised","fish_lure_custom")
doc=json.loads((out/(stem+"_timing.json")).read_text(encoding="utf-8"))
assert doc["version"]==1 and doc["fps"]==24
timing=doc["timing"]
assert len(timing)==13 and all(isinstance(v,int) and v>0 for v in timing) and sum(timing)==48
drawing=[i for i,n in enumerate(timing) for _ in range(n)]
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.fps=24
scene.render.resolution_x,scene.render.resolution_y=640,360
scene.render.resolution_percentage=100
scene.render.engine="BLENDER_WORKBENCH"
scene.view_settings.view_transform="Standard"
strip=scene.sequence_editor_create().strips.new_movie("Delivery",str(out/(stem+".mp4")),1,1)
assert strip.frame_final_duration==48 and abs(strip.fps-24)<.01,(strip.frame_final_duration,strip.fps)
same=[];changes=[];previous=None
with TemporaryDirectory(prefix="fish-video-review-",dir=out) as tmp:
    scene.render.image_settings.file_format="PNG"
    scene.render.filepath=str(Path(tmp)/"frame.png")
    for frame in range(1,49):
        scene.frame_set(frame)
        bpy.ops.render.render(write_still=True)
        if frame==29:
            shutil.copyfile(scene.render.filepath,out/(stem+"_review.png"))
        image=bpy.data.images.load(scene.render.filepath,check_existing=False)
        pixels=np.empty(640*360*4,dtype=np.float32)
        image.pixels.foreach_get(pixels)
        rgb=pixels.reshape(-1,4)[:,:3].copy()
        bpy.data.images.remove(image)
        assert np.isfinite(rgb).all() and rgb.std()>.01,frame
        if previous is not None:
            diff=float(np.mean(np.abs(rgb-previous)))
            (same if drawing[frame-1]==drawing[frame-2] else changes).append(diff)
        previous=rgb
assert len(changes)==12 and len(same)==35
assert max(same)<.02 and min(changes)>.0001,(max(same),min(changes))
report={"frames":48,"fps":strip.fps,"size":[640,360],"drawings":13,
        "max_hold_difference":max(same),"min_drawing_change":min(changes)}
(out/(stem+"_video_report.json")).write_text(json.dumps(report,indent=2),encoding="utf-8")
print("Fish video verified",report)
