--!strict
-- Studio Edit. Align wind pivots with the final terrain surfaces.
local tags=game:GetService("CollectionService")
local terrain={
 {workspace.ApprovedLandscapeDetails.SunnyIsland,workspace.SunnyIsland.Terrain},
 {workspace.SunnyIsland.ApprovedCoastalPines,workspace.SunnyIsland.Terrain},
 {workspace.ApprovedLandscapeDetails.LanternHarbor,workspace.LanternHarbor.Terrain},
 {workspace.ApprovedLandscapeDetails.Driftshore,workspace.OuterWaters.Driftshore.RebuiltTerrain21},
 {workspace.ApprovedLandscapeDetails.DeepReef,workspace.OuterWaters.DeepReef.RiftTerrain},
 {workspace.ApprovedLandscapeDetails.RiftInterior,workspace.OuterWaters.DeepReef.RiftTerrain},
}
local moved,checked,unresolved=0,0,0
for _,pair in terrain do
 local query=RaycastParams.new()
 query.FilterType=Enum.RaycastFilterType.Include
 query.FilterDescendantsInstances={pair[2]}
 for _,p in pair[1]:GetChildren() do
  if not p:IsA("BasePart") then continue end
  local tree=tags:HasTag(p,"HorizonWindTree")
  local grass=tags:HasTag(p,"HorizonWindGrass")
  local pivot=p:GetAttribute("WindPivot")
  if not (tree or grass) or typeof(pivot)~="Vector3" then continue end
  checked+=1
  local hit=workspace:Raycast(Vector3.new(pivot.X,200,pivot.Z),Vector3.new(0,-400,0),query)
  if not hit or hit.Position.Y<0 then unresolved+=1;continue end
  local target=hit.Position.Y-(if tree then .3 else .12)
  local dy=target-pivot.Y
  if math.abs(dy)>.15 then
   p.CFrame+=Vector3.yAxis*dy
   p:SetAttribute("WindPivot",pivot+Vector3.yAxis*dy)
   moved+=1
  end
  if checked%100==0 then task.wait() end
 end
end
return {checked=checked,moved=moved,unresolved=unresolved}
