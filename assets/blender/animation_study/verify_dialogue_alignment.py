"""Verify a custom dialogue scene against its exported timing."""
import bpy
import json
import sys
from pathlib import Path

take = json.loads(Path(sys.argv[sys.argv.index("--")+1]).read_text(encoding="utf-8-sig"))
shapes = json.loads((Path(__file__).resolve().parents[2]/"animation_study"/"viseme_shapes.json").read_text(encoding="utf-8"))
scene = bpy.context.scene
assert scene.sequence_editor.strips["Dialogue take"].sound.packed_file
keys = bpy.data.objects["Mouth shapes"].data.shape_keys.key_blocks
cue, following = take["cues"][1:3]
end = cue["timeMs"]+min(12,(following["timeMs"]-cue["timeMs"])*.2)
frame = 1+end*24/1000
scene.frame_set(int(frame),subframe=frame%1)
name = shapes["mapping"][cue["viseme"]]
assert name != "neutral" and keys[name].value > .999, (name,keys[name].value)
print("DIALOGUE_ALIGNMENT_VERIFIED",name,frame,keys[name].value)
