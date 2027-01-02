--!strict
-- Studio Edit. Reseat landscape assets after rebuilding the coast.
local CollectionService=game:GetService("CollectionService")
local root=workspace.ApprovedLandscapeDetails
local terrains={SunnyIsland=workspace.SunnyIsland.Terrain,LanternHarbor=workspace.LanternHarbor.Terrain,
 Driftshore=workspace.OuterWaters.Driftshore.RebuiltTerrain21,DeepReef=workspace.OuterWaters.DeepReef.RiftTerrain,
 RiftInterior=workspace.OuterWaters.DeepReef.RiftTerrain}
local out={}
for name,terrain in terrains do
 local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include;q.FilterDescendantsInstances={terrain}
 local folders={root:FindFirstChild(name)}
 local grass=root.GrassClusters:FindFirstChild(name);if grass then table.insert(folders,grass) end
 local moved,missing=0,0
 for _,f in folders do if f then
  for _,p in f:GetChildren() do
   local cf:CFrame;local sz:Vector3
   if p:IsA("Model") then cf,sz=p:GetBoundingBox() elseif p:IsA("BasePart") then cf,sz=p.CFrame,p.Size else continue end
   local v=cf.Position;local h=workspace:Raycast(Vector3.new(v.X,35,v.Z),Vector3.new(0,-150,0),q)
   if not h then missing+=1;continue end
   local pivot=p:GetAttribute("WindPivot")
   local tree=CollectionService:HasTag(p,"HorizonWindTree")
   local grassTag=CollectionService:HasTag(p,"HorizonWindGrass")
   local extent=(cf.RightVector:Abs()*sz.X+cf.UpVector:Abs()*sz.Y+cf.LookVector:Abs()*sz.Z).Y*.5
   local anchor=if typeof(pivot)=="Vector3" then pivot.Y else v.Y-extent+math.min(extent*.4,1.5)
   local target=h.Position.Y-(if tree then .24 elseif grassTag then .12 else 0)
   local dy=target-anchor
   if math.abs(dy)>.35 then
    local offset=Vector3.new(0,dy,0)
    if p:IsA("Model") then p:PivotTo(p:GetPivot()+offset) else (p :: BasePart).CFrame=(p :: BasePart).CFrame+offset end
    if typeof(pivot)=="Vector3" then p:SetAttribute("WindPivot",pivot+offset) end
    moved+=1
   end
  end
 end end
 out[name]={moved=moved,missing=missing}
 task.wait()
end
return out