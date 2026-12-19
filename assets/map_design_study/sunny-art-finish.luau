--!strict
-- Run after sunny-art-pass in Edit mode.
local art=game:GetService("ServerStorage").HorizonBlockout_Staging.SunnyIsland.Art_9_1
local palms=art.ArtDetails.CoastalPalms
assert(not art.ArtDetails:FindFirstChild("PalmFinishing"),"Already finished")
local finish=Instance.new("Folder");finish.Name="PalmFinishing";finish.Parent=art.ArtDetails
local collars=0;local blades=0
for _,tree in palms:GetChildren() do
 local trunks={}
 for _,p in tree:GetChildren() do
  if p:IsA("BasePart") and p.Name=="Trunk" then table.insert(trunks,p) end
 end
 table.sort(trunks,function(a,b) return a.Position.Y<b.Position.Y end)
 if #trunks==0 then continue end
 for i=1,#trunks-1 do
  local p=trunks[i]
  local band=Instance.new("Part");band.Name="TrunkRing";band.Anchored=true
  band.Size=Vector3.new(p.Size.X+.14,.25,p.Size.Z+.14)
  band.CFrame=p.CFrame*CFrame.new(0,p.Size.Y/2-.14,0)
  band.Color=Color3.fromRGB(126,83,49);band.Material=Enum.Material.Wood
  band.CanCollide=false;band.CanTouch=false;band.CanQuery=false;band.Parent=finish;collars+=1
 end
 local p=trunks[1]
 local base=p.CFrame:PointToWorldSpace(Vector3.new(0,-p.Size.Y/2,0))
 local seed=tonumber(string.match(tree.Name,"%d+")) or 1
 for cluster=1,3 do
  local a=seed*2.39996+cluster*2.0944
  local x=base.X+math.cos(a)*(2+cluster*.5)
  local z=base.Z+math.sin(a)*(2+cluster*.5)
  for blade=1,3 do
   local w=Instance.new("WedgePart");w.Name="GrassBlade";w.Anchored=true
   w.Size=Vector3.new(.25,.9+((seed+blade)%4)*.25,1.0)
   w.CFrame=CFrame.new(x,base.Y+.15,z)*CFrame.Angles(0,a+blade*2.0944,0)
   w.Color=Color3.fromRGB(94+blade*7,143+blade*5,68)
   w.Material=Enum.Material.Grass;w.CanCollide=false;w.CanTouch=false;w.CanQuery=false
   w.CastShadow=false;w.Parent=finish;blades+=1
  end
 end
end
return {collars=collars,blades=blades}
