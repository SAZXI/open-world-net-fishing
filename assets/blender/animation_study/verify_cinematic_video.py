"""Decode the rendered edit and create a shot-review contact sheet."""
import av
from PIL import Image, ImageDraw
from pathlib import Path

out = Path(__file__).resolve().parent
selected = (1, 34, 35, 43, 54, 55, 75, 96)
sheet = Image.new("RGB", (4 * 320, 2 * 236), "#182936")
draw = ImageDraw.Draw(sheet)
count, last = 0, -1
with av.open(str(out / "cast_cinematic_sequence.mp4")) as video:
    stream = video.streams.video[0]
    assert (stream.width, stream.height) == (640, 432)
    for frame in video.decode(stream):
        count += 1
        assert frame.pts > last
        last = frame.pts
        if count in selected:
            i = selected.index(count)
            x, y = i % 4 * 320, i // 4 * 236
            sheet.paste(frame.to_image().resize((320, 216)), (x, y))
            draw.text((x + 8, y + 218), f"Frame {count}", fill="white")
assert count == 96, count
sheet.save(out / "cast_cinematic_review.png")
print("Decoded 96 ordered frames at 640 × 432.")
