--!strict
-- Studio Edit. Replace the changed coast groups when CSG is unavailable.
-- The unchanged native patches stay in place. SOURCE is a 10 stud facet stage.
local storage=game:GetService("ServerStorage")
local status=storage.NativeBakeStatus
local root=workspace.OuterWaters.DeepReef.RiftTerrain
local backup=Instance.new("Folder")
backup.Name="RiftCoastBeforeBayChange";backup.Parent=storage.ApprovedEphemeralTerrainBackup
local function changed(x:number,z:number):boolean
 return x>=math.floor(-850/48) and x<=math.floor(-180/48)
  and z>=math.floor(-4350/48) and z<=math.floor(-3850/48)
end
local function key(p:BasePart):(number,number)
 local x,z=p.Name:match("^TerrainPatch_(-?%d+):(-?%d+)")
 if x and z then return tonumber(x) :: number,tonumber(z) :: number end
 return math.floor(p.Position.X/48),math.floor(p.Position.Z/48)
end
local stage=storage.NativeRiftCoarseStage.DeepReef
local replacement=Instance.new("Folder")
replacement.Name="RiftBayFacets";replacement.Parent=storage
local added=0
for i,p in stage:GetChildren() do
 if p:IsA("BasePart") then
  local x,z=key(p)
  if changed(x,z) then p.Parent=replacement;added+=1 else p:Destroy() end
 end
 if i%500==0 then task.wait() end
end
assert(added>1000,"Missing replacement facets")
for _,p in root:GetChildren() do
 if p:IsA("BasePart") then
  local x,z=key(p)
  if changed(x,z) then p.Parent=backup end
 end
end
for i,p in replacement:GetChildren() do
 p.Parent=root
 if i%500==0 then task.wait() end
end
replacement:Destroy();storage.NativeRiftCoarseStage:Destroy()
status:SetAttribute("RiftFallbackInstalled",added)
return added
