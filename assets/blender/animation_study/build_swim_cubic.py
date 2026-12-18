"""Replace linear morph weights with periodic cubic interpolation in a copy."""
import bpy
from pathlib import Path
from bpy_extras import anim_utils

out = Path(__file__).resolve().parent
for name in ("Eel-like", "Carangiform", "Thunniform"):
    keys = bpy.data.objects[name].data.shape_keys
    bag = anim_utils.animdata_get_channelbag_for_assigned_slot(keys.animation_data)
    for curve in bag.fcurves:
        index = int(curve.data_path.split('"')[1].split()[-1])
        keys.key_blocks["Phase %02d" % index].slider_min = -1
        points = curve.keyframe_points
        assert len(points) == 13
        for i, point in enumerate(points):
            phase = i % 12
            value = float(phase == index)
            slope = (float((phase+1)%12 == index)-float((phase-1)%12 == index))/4
            frame = 1+2*i
            point.interpolation = "BEZIER"
            point.handle_left_type = point.handle_right_type = "FREE"
            point.co = (frame, value)
            point.handle_left = (frame-2/3, value-slope*2/3)
            point.handle_right = (frame+2/3, value+slope*2/3)
        curve.update()
bpy.context.scene.frame_set(1)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(out/"swim_wave_cubic.blend"))
