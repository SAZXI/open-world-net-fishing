"""Render and encode the three-shot study. Pass the Blender executable."""
import av
from PIL import Image, ImageDraw, ImageFont
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

out = Path(__file__).resolve().parent
font_path = Path("C:/Windows/Fonts/seguisb.ttf")
font = ImageFont.truetype(str(font_path), 16) if font_path.exists() else ImageFont.load_default()
with TemporaryDirectory(prefix="cinematic_review_", dir=out) as folder:
    subprocess.run([sys.argv[1], "--background", "--factory-startup", str(out / "cast_cinematography.blend"),
        "--python-exit-code", "1", "--python", str(out / "render_cinematic_frames.py"), "--", folder],
        check=True, stdout=subprocess.DEVNULL)
    with av.open(str(out / "cast_cinematic_sequence.mp4"), "w") as container:
        stream = container.add_stream("libx264", rate=24)
        stream.width, stream.height, stream.pix_fmt = 640, 432, "yuv420p"
        stream.options = {"crf": "20", "preset": "medium"}
        for frame in range(1, 97):
            with Image.open(Path(folder) / f"{frame:03}.png") as src:
                image = Image.new("RGB", (640, 432), "#203342")
                image.paste(src.convert("RGB"), (0, 32))
            draw = ImageDraw.Draw(image)
            shot = "01  Establish" if frame < 35 else "02  Release" if frame < 55 else "03  Landing"
            draw.text((12, 5), shot, font=font, fill="#e5f0f4")
            draw.text((530, 5), f"Frame {frame:02}", font=font, fill="#a8c6d3")
            video = av.VideoFrame.from_image(image)
            for packet in stream.encode(video):
                container.mux(packet)
        for packet in stream.encode():
            container.mux(packet)
print("Encoded 96 frames at 24 fps.")
