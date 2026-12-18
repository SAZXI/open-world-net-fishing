"""Verify generated Luau profiles. Pass --write to update the source modules."""
import argparse
import difflib
import json
import sys
from pathlib import Path
sys.dont_write_bytecode = True

here = Path(__file__).resolve().parent
target = here.parent.parent.parent / "src/StarterPlayer/StarterPlayerScripts/NetCasting"
profiles = json.loads((here / "net_designs.json").read_text(encoding="utf-8"))
motifs = json.loads((here / "net_motifs.json").read_text(encoding="utf-8"))
finishes = json.loads((here / "net_finish.json").read_text(encoding="utf-8"))

styles = " | ".join('"' + p["style"] + '"' for p in profiles)
designs = f"""--!strict
-- Generated from assets/blender/net_designs/net_designs.json.
export type Style = {styles}
export type Design = {{
 style: Style,
 rim: Color3,
 binding: Color3,
 thread: Color3,
 accent: Color3,
 dark: Color3,
 lines: number,
 angle: number,
 depth: number,
 threadWidth: number,
 spokes: number,
 floats: number,
 material: Enum.Material,
 braid: boolean,
 scallop: number,
 lift: number,
 crest: number,
 fin: number,
}}

local Designs: {{ [string]: Design }} = {{
"""
for p in profiles:
    finish = finishes[p["style"]]
    designs += f' ["{p["id"]}"] = table.freeze({{\n  style = "{p["style"]}",\n'
    for name, color in zip(("rim","binding","thread","accent","dark"), p["colors"]):
        rgb = ", ".join(str(int(color[i:i+2], 16)) for i in (0,2,4))
        designs += f"  {name} = Color3.fromRGB({rgb}),\n"
    designs += (f'  lines = {p["lines"]}, angle = {p["angle"]}, depth = {p["depth"]}, threadWidth = {p["thread"]},\n'
                f'  spokes = {p["spokes"]}, floats = {p["floats"]}, material = Enum.Material.{p["material"]}, '
                f'braid = {str(p["braid"]).lower()},\n'
                f'  scallop = {finish["scallop"]}, lift = {finish["lift"]}, crest = {finish["crest"]}, fin = {finish["fin"]},\n }}),\n')
designs += "}\n\nreturn table.freeze(Designs)\n"

motif_code = """--!strict
-- Generated from assets/blender/net_designs/net_motifs.json.
local motifs: { [string]: {{Vector2}} } = {
"""
for name, paths in motifs.items():
    motif_code += f"\t{name} = {{\n"
    for path in paths:
        points = ", ".join(f"Vector2.new({x}, {y})" for x,y in path)
        motif_code += f"\t\t{{{points}}},\n"
    motif_code += "\t},\n"
motif_code += "}\nreturn motifs\n"

parser = argparse.ArgumentParser()
parser.add_argument("--write", action="store_true")
args = parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else sys.argv[1:])
for name, content in (("NetVisualDesigns.luau", designs), ("NetVisualMotifs.luau", motif_code)):
    path = target / name
    if args.write:
        path.write_text(content, encoding="utf-8")
    else:
        existing = path.read_text(encoding="utf-8")
        if existing.rstrip("\n") != content.rstrip("\n"):
            print("".join(list(difflib.unified_diff(existing.splitlines(True), content.splitlines(True)))[:50]))
            raise ValueError(f"{name} differs from source data")
    print(name, "written" if args.write else "verified")
