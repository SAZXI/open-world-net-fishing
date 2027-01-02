--!strict
-- Studio Edit only. Add smaller exposed stones around the reference outcrops.
assert(not game:GetService("RunService"):IsRunning())
local rng=Random.new(38210)
local outer=workspace:WaitForChild("OuterWaters")
local result={}
for _,island in {workspace.SunnyIsland,workspace.LanternHarbor,outer.Driftshore,outer.DeepReef} do
 local folder=island:WaitForChild("ReferenceGroundCover")
 assert(not folder:FindFirstChild("OutcropCompanions"),"Companions already added")
 local terrain=island:FindFirstChild("Terrain") or island
 local rp=RaycastParams.new()
 rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={terrain}
 local protected:{BasePart}={}
 for _,n in {"Paths","Plots","Facilities","Docks","ArtDetails","Trails","Landmarks","Arch","HarborDetails","SpawnLocation","OldManBarnaby","HarborKeeperMira","RecordBoardPad","DriftshoreDock","Driftshore_ShopPad","DeepRiftDock","DeepRift_ShopPad"} do
  local root=island:FindFirstChild(n)
  if root then
   if root:IsA("BasePart") then table.insert(protected,root) end
   for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
  end
 end
 local out=Instance.new("Folder");out.Name="OutcropCompanions";out.Parent=folder
 local count=0
 for _,rock in folder:GetChildren() do
  if rock.Name~="ReferenceOutcrop" or not rock:IsA("Model") then continue end
  local box,sz=rock:GetBoundingBox()
  for j=1,2 do
   local angle=rng:NextNumber(0,math.pi*2)
   local radius=math.max(sz.X,sz.Z)*rng:NextNumber(0.42,0.65)
   local x=box.X+math.cos(angle)*radius
   local z=box.Z+math.sin(angle)*radius
   local hit=workspace:Raycast(Vector3.new(x,60,z),Vector3.new(0,-90,0),rp)
   if not hit or hit.Normal.Y<0.86 or hit.Position.Y<0 then continue end
   if not hit.Instance:IsA("BasePart") or (terrain==island and hit.Instance.Name~="GroundFacet") then continue end
   local blocked=false
   for _,p in protected do
    local q=p.CFrame:PointToObjectSpace(hit.Position)
    local s=p.Size/2
    if math.abs(q.X)<s.X+5 and math.abs(q.Y)<s.Y+6 and math.abs(q.Z)<s.Z+5 then blocked=true;break end
   end
   if blocked then continue end
   local clone=rock:Clone()
   for _,p in clone:GetDescendants() do
    if p:IsA("LuaSourceContainer") or p:IsA("ParticleEmitter") then p:Destroy()
    elseif p:IsA("BasePart") then
     p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
     p.Material=Enum.Material.Slate;p.Color=Color3.fromRGB(105,113,110)
    end
   end
   clone:ScaleTo(clone:GetScale()*rng:NextNumber(0.32,0.52))
   local cb,cs=clone:GetBoundingBox()
   clone:PivotTo(CFrame.new(hit.Position+Vector3.yAxis*(cs.Y/2-math.min(1,cs.Y*.4)))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*cb:Inverse()*clone:GetPivot())
   clone.Name="ReferenceOutcropCompanion";clone.Parent=out
   count+=1
  end
 end
 result[island.Name]=count
 task.wait()
end
return result
