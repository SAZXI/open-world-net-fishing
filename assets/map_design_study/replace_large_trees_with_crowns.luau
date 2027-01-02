--!strict
-- Studio Edit. Keep the previous large trees as a reversible backup.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local storage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local templates=storage:WaitForChild("LargeTreeMeshTemplates")
assert(not storage:FindFirstChild("LargeTreeVariantBackup"))
local backup=Instance.new("Folder");backup.Name="LargeTreeVariantBackup"
local rng=Random.new(60591)
local names={"SpreadingCrown","WindBentCrown","UprightCrown"}
local count=0
for regionIndex,island in {workspace:WaitForChild("SunnyIsland"),workspace:WaitForChild("LanternHarbor"),workspace:WaitForChild("OuterWaters"):WaitForChild("Driftshore")} do
 local folder=island:WaitForChild("LargeTreeVariants")
 local originals=folder:GetChildren()
 table.sort(originals,function(a,b) return a.Name<b.Name end)
 for i,old in originals do
  assert(old:IsA("Model"))
  local pivot=old:GetAttribute("WindPivot")
  assert(typeof(pivot)=="Vector3")
  local ground=pivot+Vector3.yAxis*1.3
  local _,bounds=old:GetBoundingBox()
  local form=names[((regionIndex-1)*2+i-1)%#names+1]
  local src=templates:WaitForChild(form)
  assert(src:IsA("BasePart"))
  local tree=src:Clone()
  local scale=bounds.Y/tree.Size.Y
  local width=math.min(scale,math.max(bounds.X,bounds.Z)*1.05/math.max(tree.Size.X,tree.Size.Z))
  tree.Size=Vector3.new(tree.Size.X*width,tree.Size.Y*scale,tree.Size.Z*width)
  local yaw=rng:NextNumber(0,math.pi*2)
  tree.CFrame=CFrame.new(ground+Vector3.yAxis*(tree.Size.Y/2-0.4))*CFrame.Angles(0,yaw,0)
  tree.Name="LargeTree_"..i
  tree:SetAttribute("SourceVariant",form)
  tree:SetAttribute("WindPivot",ground-Vector3.yAxis*0.4)
  CollectionService:AddTag(tree,"HorizonWindTree")
  tree.Parent=folder
  local regionBackup=backup:FindFirstChild(island.Name)
  if not regionBackup then regionBackup=Instance.new("Folder");regionBackup.Name=island.Name;regionBackup.Parent=backup end
  CollectionService:RemoveTag(old,"HorizonWindTree")
  old.Parent=regionBackup
  count+=1
 end
end
backup.Parent=storage
return {replaced=count}
