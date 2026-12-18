"""Replace only Rope's generated runtime paths after running build_rope.py."""
import json
import re
from pathlib import Path

here = Path(__file__).resolve().parent
root = here.parent.parent.parent
target = root / "src/StarterPlayer/StarterPlayerScripts/NetCasting/NetVisualGeometry.luau"
paths = json.loads((here / "paths.json").read_text(encoding="utf-8"))
source = target.read_text(encoding="utf-8")
match = re.search(r'(\["Rope"\] = \{ colors = \{.*?\}, rods = \{).*?(?=\n\["Reed"\] =)', source, re.S)
assert match, "Rope block not found"

def vector(v):
    return "{" + ",".join(f"{n:.5f}".rstrip("0").rstrip(".") or "0" for n in v) + "}"

lines = [match.group(1)]
for path in paths:
    pts = path["points"]
    ends = pts[1:] + ([pts[0]] if path["closed"] else [])
    for a, b in zip(pts, ends):
        lines.append('{role="%s",width=%s,a=%s,b=%s},' %
                     (path["role"], path["width"], vector(a), vector(b)))
lines.append("}, hubs = {}} ,")
target.write_text(source[:match.start()] + "\n".join(lines) + source[match.end():], encoding="utf-8")
print("Updated Rope runtime:", len(lines)-2, "segments")
