--!strict
-- Replay recorded custom trees in Studio Edit. Templates must already exist.
return function(manifest: {any}, apply: boolean): any
 local RunService=game:GetService("RunService")
 local CollectionService=game:GetService("CollectionService")
 local storage=game:GetService("ServerStorage")
 assert(not RunService:IsRunning(),"Studio Edit only")
 local templates=storage:FindFirstChild("LargeTreeMeshTemplates")
 assert(templates,"Missing LargeTreeMeshTemplates")
 local outer=workspace:FindFirstChild("OuterWaters")
 assert(outer,"Missing OuterWaters")
 local regions:{[string]:Instance}={
  SunnyIsland=workspace:WaitForChild("SunnyIsland"),
  LanternHarbor=workspace:WaitForChild("LanternHarbor"),
  Driftshore=outer:WaitForChild("Driftshore"),
 }
 if apply then
  for _,region in regions do
   assert(not region:FindFirstChild("LargeTreeVariants"),"Existing large trees in "..region.Name)
  end
 end
 local folders:{[string]:Folder}={}
 local count=0
 for _,row in manifest do
  local region=regions[row.region]
  local template=templates:FindFirstChild(row.form)
  assert(region and template and template:IsA("BasePart"),"Unknown region or tree form")
  local tree=template:Clone()
  tree.Size=Vector3.new(table.unpack(row.size))
  tree.CFrame=CFrame.new(table.unpack(row.cf))
  tree.Name=row.name
  tree.Anchored=true
  tree.CanCollide=false
  tree.CanTouch=false
  tree.CanQuery=false
  tree:SetAttribute("SourceVariant",row.form)
  tree:SetAttribute("WindPivot",Vector3.new(table.unpack(row.pivot)))
  if apply then
   local folder=folders[row.region]
   if not folder then
    folder=Instance.new("Folder")
    folder.Name="LargeTreeVariants"
    folder.Parent=region
    folders[row.region]=folder
   end
   CollectionService:AddTag(tree,"HorizonWindTree")
   tree.Parent=folder
  else
   tree:Destroy()
  end
  count+=1
 end
 return {processed=count,applied=apply}
end
