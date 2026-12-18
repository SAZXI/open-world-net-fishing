"""Build a labeled perspective comparison. Pass the Blender executable."""
import subprocess
import sys
from pathlib import Path
from tempfile import TemporaryDirectory
from PIL import Image, ImageDraw

out = Path(__file__).resolve().parent
with TemporaryDirectory(prefix="lens_review_", dir=out) as folder:
    subprocess.run([sys.argv[1], "--background", "--factory-startup", str(out / "fishing_cast_study.blend"),
        "--python-exit-code", "1", "--python", str(out / "render_lens_frames.py"), "--", folder], check=True)
    sheet = Image.new("RGB", (1280, 435), "#182936")
    draw = ImageDraw.Draw(sheet)
    for i, (focal, label) in enumerate(((30, "30 mm | 3.50 units"), (70, "70 mm | 8.17 units"))):
        with Image.open(Path(folder) / f"lens_{focal}.png") as image:
            sheet.paste(image.convert("RGB"), (i * 640, 0))
        draw.text((i * 640 + 12, 409), label, fill="white")
    sheet.save(out / "lens_comparison.png")
