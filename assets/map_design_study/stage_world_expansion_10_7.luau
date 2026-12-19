--!strict
-- Run in Studio Edit. Builds an isolated copy of the current islands.
local RunService=game:GetService("RunService")
local storage=game:GetService("ServerStorage")
local collection=game:GetService("CollectionService")
local http=game:GetService("HttpService")
assert(not RunService:IsRunning(),"Use Edit mode")
assert(not storage:FindFirstChild("HorizonExpansion_10_7"),"Expansion stage already exists")
local centers:{[string]:Vector2}={
 SunnyIsland=Vector2.new(250,-270),LanternHarbor=Vector2.new(-560,-930),
 Driftshore=Vector2.new(450,-1620),DeepReef=Vector2.new(-540,-2700),
 SunkenReach=Vector2.new(800,-3750),DriftshoreRift=Vector2.new(450,-1620),
}
local function delta(id:string):Vector3
 local c=assert(centers[id],"Unknown island "..id)
 return Vector3.new(c.X*.5,0,c.Y*.5)
end
local stage=Instance.new("Folder")
stage.Name="HorizonExpansion_10_7"
stage.Parent=storage
local moved=0
local function move(root:Instance,shift:Vector3)
 if root:IsA("Model") then
  root:PivotTo(CFrame.new(shift)*root:GetPivot())
 elseif root:IsA("BasePart") then
  root.CFrame=CFrame.new(shift)*root.CFrame
  for _,child in root:GetChildren() do
   if child:IsA("BasePart") or child:IsA("Model") or child:IsA("Folder") then move(child,shift) end
  end
 else
  for _,child in root:GetChildren() do move(child,shift) end
 end
 moved+=1
 if moved%500==0 then task.wait() end
end
local function clone(source:Instance,parent:Instance):Instance
 local copy=assert(source:Clone(),"Cannot clone "..source:GetFullName())
 local all={copy}
 for _,inst in copy:GetDescendants() do table.insert(all,inst) end
 for i,inst in all do
  local tags=collection:GetTags(inst)
  if #tags>0 then
   inst:SetAttribute("ExpansionTags_10_7",http:JSONEncode(tags))
   for _,tag in tags do collection:RemoveTag(inst,tag) end
  end
  if i%500==0 then task.wait() end
 end
 copy.Parent=parent
 return copy
end
local ok,err=pcall(function()
 for _,id in {"SunnyIsland","LanternHarbor"} do
  local copy=clone(assert(workspace:FindFirstChild(id)),stage)
  move(copy,delta(id))
 end
 local outer=clone(assert(workspace:FindFirstChild("OuterWaters")),stage)
 for _,child in outer:GetChildren() do move(child,delta(child.Name)) end
 for _,name in {"IslandShops","BoatDocks"} do
  local folder=clone(assert(workspace:FindFirstChild(name)),stage)
  for _,child in folder:GetChildren() do move(child,delta(child.Name)) end
 end
 local seabed=Instance.new("Folder")
 seabed.Name="Seabed"
 seabed.Parent=stage
end)
if not ok then stage:Destroy();error(tostring(err)) end
return {stage=stage:GetFullName(),moved=moved}
