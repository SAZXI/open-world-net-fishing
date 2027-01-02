--!strict
-- Studio Edit only. Connect the dry-land rock groups to nearby grass.
assert(not game:GetService("RunService"):IsRunning())
local tags=game:GetService("CollectionService")
local rng=Random.new(61723)
local outer=workspace:WaitForChild("OuterWaters")
local result={}
for _,island in {workspace.SunnyIsland,workspace.LanternHarbor,outer.Driftshore} do
 local folder=island:WaitForChild("ReferenceGroundCover")
 assert(not folder:FindFirstChild("OutcropGrass"))
 local source=folder:WaitForChild("FineGrass"):FindFirstChildWhichIsA("BasePart")
 assert(source and source:IsA("BasePart"))
 local terrain=island:FindFirstChild("Terrain") or island
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={terrain}
 local protected:{BasePart}={}
 for _,n in {"Paths","Plots","Facilities","Docks","ArtDetails","Trails","Landmarks","Arch","HarborDetails","SpawnLocation","OldManBarnaby","HarborKeeperMira","RecordBoardPad","DriftshoreDock","Driftshore_ShopPad"} do
  local root=island:FindFirstChild(n)
  if root then
   if root:IsA("BasePart") then table.insert(protected,root) end
   for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
  end
 end
 local out=Instance.new("Folder");out.Name="OutcropGrass";out.Parent=folder
 local count=0
 for _,rock in folder:GetChildren() do
  if rock.Name~="ReferenceOutcrop" or not rock:IsA("Model") then continue end
  local box,sz=rock:GetBoundingBox()
  for j=1,6 do
   local a=j*math.pi/3+rng:NextNumber(-0.3,0.3)
   local r=math.max(sz.X,sz.Z)*rng:NextNumber(0.45,0.8)
   local x,z=box.X+math.cos(a)*r,box.Z+math.sin(a)*r
   local hit=workspace:Raycast(Vector3.new(x,60,z),Vector3.new(0,-90,0),rp)
   if not hit or not hit.Instance:IsA("BasePart") or hit.Normal.Y<0.9 or hit.Position.Y<1 then continue end
   if terrain==island and hit.Instance.Name~="GroundFacet" then continue end
   if hit.Instance.Color.G<=hit.Instance.Color.R*1.04 then continue end
   local blocked=false
   for _,p in protected do
    local q=p.CFrame:PointToObjectSpace(hit.Position);local s=p.Size/2
    if math.abs(q.X)<s.X+4 and math.abs(q.Y)<s.Y+6 and math.abs(q.Z)<s.Z+4 then blocked=true;break end
   end
   if blocked then continue end
   local p=source:Clone()
   p.Size=Vector3.new(rng:NextNumber(4.5,6.8),rng:NextNumber(0.75,1.2),rng:NextNumber(4.5,6.8))
   p.CFrame=CFrame.new(hit.Position+Vector3.yAxis*(p.Size.Y/2-0.12))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
   p:SetAttribute("ReferenceGrassPatch",true)
   p:SetAttribute("WindPivot",hit.Position-Vector3.yAxis*0.12)
   tags:AddTag(p,"HorizonWindGrass")
   p.Parent=out
   count+=1
  end
 end
 result[island.Name]=count
 task.wait()
end
return result
