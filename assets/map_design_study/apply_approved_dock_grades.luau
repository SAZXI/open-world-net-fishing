--!strict
-- Studio Edit. Install the graded surfaces and keep their decorations rooted.
local s=game:GetService("ServerStorage")
assert(not s:FindFirstChild("ApprovedDockGradeBackup"))
local roots={SunnyIsland=workspace.SunnyIsland.Terrain,LanternHarbor=workspace.LanternHarbor.Terrain,
 Driftshore=workspace.OuterWaters.Driftshore.RebuiltTerrain21}
local qs={}
for n,r in roots do
 local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include;q.FilterDescendantsInstances={r};qs[n]=q
 assert(#s.ApprovedLandStage:FindFirstChild(n):GetChildren()>0)
end
local plants={};local seen={}
for _,r in {workspace.HorizonLandscape_10_18.GroundCover,workspace.HorizonLandscape_10_18.VariantPlacement,
 workspace.HorizonLandscape_10_18.GroveClusters,workspace.SunnyIsland.ApprovedCoastalPines,workspace.ApprovedLandscapeDetails} do
 for _,p in r:GetDescendants() do
  if not p:IsA("BasePart") or seen[p] then continue end
  seen[p]=true
  local z=p.Position.Z
  local n=if z> -900 then "SunnyIsland" elseif z> -1800 then "LanternHarbor" elseif z> -2800 then "Driftshore" else nil
  if n then
   local h=workspace:Raycast(Vector3.new(p.Position.X,400,p.Position.Z),Vector3.new(0,-500,0),qs[n])
   if h then table.insert(plants,{p=p,n=n,y=h.Position.Y}) end
  end
 end
end
local b=Instance.new("Folder");b.Name="ApprovedDockGradeBackup";b.Parent=s
for n,r in roots do
 local old=Instance.new("Folder");old.Name=n;old.Parent=b
 for _,p in r:GetChildren() do p.Parent=old end
 for _,p in s.ApprovedLandStage:FindFirstChild(n):GetChildren() do p.Parent=r end
end
local moved=0
for i,v in plants do
 local p=v.p
 local h=workspace:Raycast(Vector3.new(p.Position.X,400,p.Position.Z),Vector3.new(0,-500,0),qs[v.n])
 if h then
  local delta=Vector3.new(0,h.Position.Y-v.y,0)
  local pivot=p:GetAttribute("WindPivot")
  if typeof(pivot)=="Vector3" then p:SetAttribute("WindPivot",pivot+delta) end
  p.CFrame=p.CFrame+delta;moved+=1
 else p.Parent=b end
 if i%500==0 then task.wait() end
end
return {reseated=moved}
