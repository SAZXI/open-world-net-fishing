--!strict
-- Studio Edit only. Clear gameplay corridors and place reusable rock variants on Sunken Reach.
local S=game:GetService("ServerStorage")
local C=game:GetService("CollectionService")
local world=workspace.HorizonLandscape_10_18
assert(not S:FindFirstChild("HorizonPlacementBackup19") and not world:FindFirstChild("SunkenRockVariants"))
local hold=Instance.new("Folder");hold.Name="HorizonPlacementBackup19";hold.Parent=S
local roots: {Instance}={}
for _,r in {workspace.SunnyIsland,workspace.LanternHarbor} do
 for _,n in {"Paths","Plots","Facilities","Docks","SpawnLocation","OldManBarnaby","RecordBoardPad","Trails","Landmarks","Arch","HarborKeeperMira"} do
  local p=r:FindFirstChild(n);if p then table.insert(roots,p) end
 end
end
local protected: {BasePart}={}
for _,r in roots do
 if r:IsA("BasePart") then table.insert(protected,r) end
 for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
end
local function blocked(v:Vector3,pad:number):boolean
 for _,p in protected do
  local q=p.CFrame:PointToObjectSpace(Vector3.new(v.X,p.Position.Y,v.Z))
  local dx=math.max(0,math.abs(q.X)-p.Size.X/2)
  local dz=math.max(0,math.abs(q.Z)-p.Size.Z/2)
  if dx*dx+dz*dz<pad*pad then return true end
 end
 return false
end
local removed=0
for _,p in world.GroundCover:GetDescendants() do
 if p:IsA("BasePart") and blocked(p.Position,1.2) then
  if C:HasTag(p,"HorizonWindGrass") then C:RemoveTag(p,"HorizonWindGrass") end
  p.Parent=hold;removed+=1
 end
end
local f=Instance.new("Folder");f.Name="SunkenRockVariants";f.Parent=world
local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances={workspace.OuterWaters.SunkenReach}
local rng=Random.new(1919)
local gallery=workspace.SunnyRockVariants_10_14
local names={"Original","SandstoneShelf","SplitOutcrop","ShoreBoulders"}
local used: {Vector3}={}
local placed=0
for attempt=1,1600 do
 if placed>=8 then break end
 local x=rng:NextNumber(1040,1380);local z=rng:NextNumber(-5770,-5480)
 local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
 if not h or not (h.Instance.Name:match("^SunkenReach_Spur_") or h.Instance.Name:match("^SunkenReach_Column_")) or h.Position.Y<0 or h.Position.Y>100 then continue end
 local close=false
 for _,v in used do if (v-h.Position).Magnitude<13 then close=true end end
 if close then continue end
 local check=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0))
 if check and check.Position.Y>h.Position.Y+1 then continue end
 local source=gallery:FindFirstChild(names[(placed%4)+1]);assert(source and source:IsA("MeshPart"))
 local p=source:Clone();local scale=rng:NextNumber(.35,.75)
 p.Name=source.Name.."_"..(placed+1);p.Size=source.Size*scale
 p.Color=Color3.new(.72,.86,1)
 p.CFrame=CFrame.new(h.Position-Vector3.yAxis*.5)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*CFrame.new(0,4*scale,0)
 p.Parent=f;table.insert(used,h.Position);placed+=1
end
return {cleared=removed,sunkenRocks=placed}

