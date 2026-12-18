"""Build a Studio Command Bar file from the exported Blender study data."""
import json
from pathlib import Path

here = Path(__file__).resolve().parent
read = lambda name: (here / name).read_text(encoding="utf-8")
data = json.loads(read("preview_data.json"))
locations = {
    "Cove_Clear": (110, 1344.75, -15), "Cove_Crowded": (172, 1344.75, -15),
    "Rock_Forms": (85, 1350.5, 30), "Crate": (110, 1350.5, 30),
    "Buoy": (135, 1350.5, 30), "Palm": (160, 1350.5, 30),
    "Dock_Kit": (85, 1350.5, 53), "Fish": (110, 1350.5, 53),
    "Net_Comparison": (135, 1350.5, 53), "Rowboat": (160, 1350.5, 53),
    "Palette_Buoy": (85, 1350.5, 76), "Lighting_Buoy": (105, 1350.5, 72),
    "Fish_Swim_Poses": (160, 1350.5, 76),
}


def block(code):
    return "do\n" + code + "\nend\n"


def literal(value):
    return "[==[" + json.dumps(value, separators=(",", ":")) + "]==]"


def mesh_block(item, position):
    return block(
        'local d=game:GetService("HttpService"):JSONDecode(' + literal(item) + ')\n'
        + "local location={" + ",".join(map(str, position)) + "}\n" + read("mesh_builder.txt")
    )


parts = ["""local root=workspace:FindFirstChild("PolyDesign_StudioStudy")
assert(root and root:GetAttribute("StudyOwner")=="Codex temporary poly study")
assert(not root:FindFirstChild("07_Blender_Practice"),"Blender practice already exists")
local f=Instance.new("Folder"); f.Name="07_Blender_Practice"; f:SetAttribute("Temporary",true); f.Parent=root
"""]
for item in data:
    if item["name"] != "Plank_Bake_Shape":
        parts.append(mesh_block(item, locations[item["name"]]))

base = next(item for item in data if item["name"] == "Lighting_Buoy")


def linear(c):
    c /= 255
    return c/12.92 if c < .04045 else ((c+.055)/1.055)**2.4


def srgb(c):
    return round(255*(12.92*c if c < .0031308 else 1.055*c**(1/2.4)-.055))


gray = []
for color in base["colors"]:
    value = srgb(sum(a*b for a, b in zip(map(linear, color), (.2126, .7152, .0722))))
    gray.append([value]*3)
variants = [
    ("Lighting_Low_Contrast", (115, 1350.5, 72),
     [[srgb(c) for c in rgb] for rgb in ((.34,.29,.22),(.38,.32,.24),(.30,.26,.20))]),
    ("Lighting_Grayscale", (105, 1350.5, 80), gray),
    ("Lighting_Warm_Side", (115, 1350.5, 80), base["colors"]),
]
for name, position, colors in variants:
    parts.append(mesh_block(dict(base, name=name, colors=colors), position))

parts.append(block('local d=game:GetService("HttpService"):JSONDecode('
                   + literal(json.loads(read("bake_preview.json"))) + ')\n'
                   + read("bake_builder.txt")))
parts.append(block(read("stands_builder.txt")))
parts.append(block("""local root=workspace.PolyDesign_StudioStudy
local src=root["07_Blender_Practice"].Palm
local dest=root["02_Palm_and_Vegetation"]
assert(not dest:FindFirstChild("Blender_Palm"))
local p=src:Clone(); p.Name="Blender_Palm"; p.Size=src.Size*0.8
p.CFrame=CFrame.new(-7.004,1355.925,-11.7465); p.Parent=dest
for _,v in dest:GetChildren() do
 if v.Name=="TrunkSegment" or v.Name=="FrondInner" or v.Name=="FrondTip" or v.Name=="Coconut" then v:Destroy() end
end
"""))
parts.append(block("""local stand=workspace.PolyDesign_StudioStudy["07_Blender_Practice"].Display_Stands.Lighting_Buoy
for _,v in {{"Balanced",105,72},{"Low contrast",115,72},{"Grayscale",105,80},{"Warm side",115,80}} do
 local p=Instance.new("Part"); p.Name=v[1].." label"; p.Size=Vector3.new(.2,.2,.2)
 p.Anchored=true; p.Transparency=1; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
 p.Position=Vector3.new(v[2],1351.1,v[3]+2); p.Parent=stand
 local gui=Instance.new("BillboardGui"); gui.Size=UDim2.fromOffset(100,20); gui.AlwaysOnTop=true; gui.MaxDistance=45; gui.Parent=p
 local t=Instance.new("TextLabel"); t.Size=UDim2.fromScale(1,1); t.BackgroundColor3=Color3.fromRGB(29,48,58)
 t.TextColor3=Color3.fromRGB(245,232,202); t.Text=v[1]; t.TextSize=12; t.Font=Enum.Font.GothamMedium; t.Parent=gui
end
local lamp=Instance.new("Part"); lamp.Name="Warm side light"; lamp.Size=Vector3.new(.2,.2,.2)
lamp.Anchored=true; lamp.Transparency=1; lamp.CanCollide=false; lamp.CanTouch=false; lamp.CanQuery=false
lamp.Position=Vector3.new(117,1354.5,80); lamp.Parent=stand
local light=Instance.new("PointLight"); light.Color=Color3.fromRGB(255,174,96); light.Brightness=2; light.Range=6; light.Parent=lamp
game:GetService("ChangeHistoryService"):SetWaypoint("Build Blender practice previews")
"""))
(here / "BuildBlenderPractice.commandbar.txt").write_text("\n".join(parts), encoding="utf-8")
print("Wrote BuildBlenderPractice.commandbar.txt")
