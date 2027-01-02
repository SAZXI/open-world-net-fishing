--!strict
-- Studio Edit only. Enlarge the six custom landmark trees around their root pivots.
return function(apply: boolean): any
 local RunService=game:GetService("RunService")
 assert(not RunService:IsRunning(),"Studio Edit only")
 local regions={
  workspace:WaitForChild("SunnyIsland"),
  workspace:WaitForChild("LanternHarbor"),
  workspace:WaitForChild("OuterWaters"):WaitForChild("Driftshore"),
 }
 local results={}
 local targets={}
 for _,region in regions do
  local folder=region:FindFirstChild("LargeTreeVariants")
  assert(folder,"Missing landmark tree folder in "..region.Name)
  for _,tree in folder:GetChildren() do
   assert(tree:IsA("BasePart"),"Unexpected landmark tree")
   local pivot=tree:GetAttribute("WindPivot")
   assert(typeof(pivot)=="Vector3","Missing root pivot")
   local factor=if tree:GetAttribute("LandmarkScale") then 1 else 1.4
   table.insert(targets,{tree=tree,pivot=pivot,factor=factor})
  end
 end
 assert(#targets==6,"Expected six landmark trees")
 for _,target in targets do
  local tree,pivot,factor=target.tree,target.pivot,target.factor
  local size=tree.Size*factor
  local cf=tree.CFrame
  if apply and factor~=1 then
   tree.Size=size
   tree.CFrame=cf.Rotation+ (pivot+(cf.Position-pivot)*factor)
   tree:SetAttribute("LandmarkScale",1.4)
  end
  table.insert(results,{name=tree:GetFullName(),height=math.round(size.Y*10)/10})
 end
 return {applied=apply,trees=results}
end
