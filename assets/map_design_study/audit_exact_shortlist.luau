--!strict
-- Read-only Studio Edit audit for the placed Creator Store shortlist.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
assert(not RunService:IsRunning())
local expected: {[number]:boolean}={
 [8436650210]=true,[82531384183890]=true,[14603612772]=true,
 [6447246239]=true,[3194130810]=true,[5608424817]=true,
}
local islands={workspace:FindFirstChild("SunnyIsland"),workspace:FindFirstChild("LanternHarbor")}
local outer=workspace:FindFirstChild("OuterWaters")
if outer then
 table.insert(islands,outer:FindFirstChild("Driftshore"))
 table.insert(islands,outer:FindFirstChild("DeepReef"))
end
local result={}
for _,island in islands do
 if not island then continue end
 local root=island:FindFirstChild("ShortlistLandscape")
 local terrain=island:FindFirstChild("Terrain") or island
 local report={counts={},parts=0,invalidIds=0,physicsErrors=0,missingGround=0,elevated=0,untaggedGrass=0}
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={terrain}
 if root then
  for _,item in root:GetChildren() do
   local id=item:GetAttribute("CreatorAssetId")
   if typeof(id)~="number" or not expected[id] then report.invalidIds+=1 end
   local key=tostring(id)
   report.counts[key]=(report.counts[key] or 0)+1
   local parts=item:GetDescendants()
   if item:IsA("BasePart") then table.insert(parts,item) end
   for _,part in parts do
    if part:IsA("BasePart") then
     report.parts+=1
     if not part.Anchored or part.CanCollide or part.CanTouch or part.CanQuery then report.physicsErrors+=1 end
     if item.Name=="NatureGrassBed" and not CollectionService:HasTag(part,"HorizonWindGrass") then report.untaggedGrass+=1 end
    end
   end
   local cf: CFrame?
   local size: Vector3?
   if item:IsA("Model") then cf,size=item:GetBoundingBox()
   elseif item:IsA("BasePart") then cf,size=item.CFrame,item.Size end
   if cf and size then
    local hit=workspace:Raycast(Vector3.new(cf.X,45,cf.Z),Vector3.new(0,-100,0),params)
    if not hit then report.missingGround+=1
    elseif cf.Y-size.Y/2-hit.Position.Y>1.2 then report.elevated+=1 end
   end
  end
 end
 result[island.Name]=report
 task.wait()
end
return result
