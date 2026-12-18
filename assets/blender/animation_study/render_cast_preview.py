"""Create a labeled contact sheet. Pass the Blender executable as the first argument."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parent
frames = (1, 9, 16, 19, 22, 27, 35, 43, 49)
with TemporaryDirectory(prefix="cast_review_", dir=out) as folder:
    subprocess.run([sys.argv[1], "--background", "--factory-startup", str(out / "fishing_cast_study.blend"),
                    "--python-exit-code", "1", "--python", str(out / "render_cast_frames.py"), "--", folder],
                   check=True)
    sheet = Image.new("RGB", (3 * 560, 3 * 380), "#182936")
    draw = ImageDraw.Draw(sheet)
    for i, frame in enumerate(frames):
        x, y = (i % 3) * 560, (i // 3) * 380
        with Image.open(Path(folder) / f"{frame:02}.png") as image:
            sheet.paste(image.convert("RGB"), (x, y))
        draw.text((x + 12, y + 357), f"Frame {frame:02}", fill="white")
    sheet.save(out / "fishing_cast_poses.png")
