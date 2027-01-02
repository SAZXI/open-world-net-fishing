--!strict
-- Studio Edit only. Replace the placed CoastalCanopy unions with shared meshes.
return function(apply: boolean): any
 local RunService=game:GetService("RunService")
 local storage=game:GetService("ServerStorage")
 local tags=game:GetService("CollectionService")
 assert(not RunService:IsRunning(),"Studio Edit only")
 local root=workspace:WaitForChild("ApprovedLandscapeDetails")
 local templates=storage:WaitForChild("NaturalCoastalTreeTemplates")
 local names={"CoastalSpreading","CoastalWindBent","CoastalUpright"}
 local targets:{BasePart}={}
 for _,p in root:GetDescendants() do
  if p.Name=="CoastalCanopy" and p:IsA("UnionOperation") then
   table.insert(targets,p)
  end
 end
 assert(#targets==44,"Unexpected CoastalCanopy count")
 for _,name in names do
  assert(templates:FindFirstChild(name) and templates[name]:IsA("MeshPart"),"Missing template")
 end
 assert(not storage:FindFirstChild("CoastalCanopyReplacementBackup"),"Backup already exists")
 if not apply then return {count=#targets,applied=false} end
 local backup=Instance.new("Folder")
 backup.Name="CoastalCanopyReplacementBackup"
 backup.Parent=storage
 for i,old in targets do
  local position=old.Position
  local index=math.abs(math.floor(position.X*13+position.Z*7))%#names+1
  local template=templates:FindFirstChild(names[index]) :: MeshPart
  local new=template:Clone()
  new.Name=names[index]
  new.Size=old.Size
  new.CFrame=old.CFrame
  new.Anchored=true
  new.CanCollide=false;new.CanTouch=false;new.CanQuery=false
  new.CastShadow=old.CastShadow
  local pivot=old:GetAttribute("WindPivot")
  if typeof(pivot)=="Vector3" then
   new:SetAttribute("WindPivot",pivot)
   tags:AddTag(new,"HorizonWindTree")
  end
  local record=Instance.new("Folder")
  record.Name=tostring(i)
  record.Parent=backup
  local parentRef=Instance.new("ObjectValue")
  parentRef.Name="OriginalParent";parentRef.Value=old.Parent;parentRef.Parent=record
  new.Parent=old.Parent
  local replacement=Instance.new("ObjectValue")
  replacement.Name="Replacement";replacement.Value=new;replacement.Parent=record
  old.Parent=record
  if i%12==0 then task.wait() end
 end
 return {count=#targets,applied=true}
end
