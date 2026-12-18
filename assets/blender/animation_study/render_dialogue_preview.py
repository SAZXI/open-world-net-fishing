"""Render a labeled dialogue contact sheet. Pass the Blender executable."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parent
frames = (1, 5, 8, 12, 15, 17, 20, 24, 26, 28, 31, 36, 40, 44, 48, 51)
with TemporaryDirectory(prefix="dialogue_review_", dir=out) as folder:
    subprocess.run([sys.argv[1], "--background", "--factory-startup", str(out / "dialogue_study.blend"),
        "--python-exit-code", "1", "--python", str(out / "render_dialogue_frames.py"), "--", folder], check=True)
    sheet = Image.new("RGB", (1280, 4 * 344), "#182936")
    draw = ImageDraw.Draw(sheet)
    for i, frame in enumerate(frames):
        x, y = i % 4 * 320, i // 4 * 344
        with Image.open(Path(folder) / f"{frame:02}.png") as image:
            sheet.paste(image.convert("RGB"), (x, y))
        draw.text((x + 10, y + 325), f"Frame {frame:02}", fill="white")
    sheet.save(out / "dialogue_poses.png")
