--!strict
-- Studio Edit. Match imported landscape materials to the map's faceted palette.
local root=workspace:WaitForChild("ApprovedLandscapeDetails")
local counts={leaves=0,bark=0,grass=0,rock=0}
local function tint(a:Color3,b:Color3,p:Vector3):Color3
 local v=math.clamp(.5+math.noise(p.X*.021,p.Z*.021,17)*.7,0,1)
 return a:Lerp(b,v)
end
for _,p in root:GetDescendants() do
 if not p:IsA("BasePart") then continue end
 local pos=p.Position
 local parent=p.Parent
 if parent and parent.Name=="ImportedPine" and p:IsA("MeshPart") then
  if p.Color.G>p.Color.R then
   p.Color=tint(Color3.fromRGB(83,133,69),Color3.fromRGB(119,166,83),pos)
   counts.leaves+=1
  else
   p.Color=Color3.fromRGB(118,80,52);counts.bark+=1
  end
  p.Material=Enum.Material.SmoothPlastic
 elseif p.Name=="ImportedGrass" and p:IsA("MeshPart") then
  p.Material=Enum.Material.SmoothPlastic
  p.Color=tint(Color3.fromRGB(94,135,62),Color3.fromRGB(127,157,79),pos)
  counts.grass+=1
 elseif p.Name=="ImportedCoastalRock" and p:IsA("MeshPart") then
  p.Material=Enum.Material.SmoothPlastic
  local wet=math.clamp((pos.Y-.5)/4,0,1)
  p.Color=Color3.fromRGB(124,132,123):Lerp(tint(Color3.fromRGB(143,146,128),Color3.fromRGB(169,162,140),pos),wet)
  counts.rock+=1
 end
end
return counts