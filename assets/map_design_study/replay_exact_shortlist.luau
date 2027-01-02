--!strict
-- Returns a replay function. Run with the placement manifest in Studio Edit.
-- Apply only to regions without a ShortlistLandscape folder.
return function(manifest: {any}, apply: boolean): any
 local RunService=game:GetService("RunService")
 local CollectionService=game:GetService("CollectionService")
 assert(not RunService:IsRunning(),"Studio Edit only")
 local refs=game:GetService("ServerStorage"):WaitForChild("ExactCreatorShortlist")
 local templates: {[number]:Instance}={
  [8436650210]=refs:WaitForChild("Stylized Terrain Kit"):WaitForChild("Stylized Terrain Kit"):WaitForChild("B Stylized Tree v2"),
  [82531384183890]=refs:WaitForChild("Low Poly Grass Mesh Prop"):WaitForChild("Low-Poly Grass"),
  [14603612772]=refs:WaitForChild("Low Poly Rocks"):WaitForChild("lowpolyrocks"),
  [6447246239]=refs:WaitForChild("Low-Poly Grass"):WaitForChild("Grass"),
  [3194130810]=refs:WaitForChild("Poly Nature Pack"):WaitForChild("Model"):WaitForChild("Model"),
  [5608424817]=refs:WaitForChild("Low Poly Rocks (ungroup)"):WaitForChild("Low Poly Rocks (ungroup)"),
 }
 local outer=workspace:WaitForChild("OuterWaters")
 local regions: {[string]:Instance}={
  SunnyIsland=workspace:WaitForChild("SunnyIsland"),
  LanternHarbor=workspace:WaitForChild("LanternHarbor"),
  Driftshore=outer:WaitForChild("Driftshore"),
  DeepReef=outer:WaitForChild("DeepReef"),
 }
 local roots: {[string]:Folder}={}
 if apply then
  for _,region in regions do
   assert(not region:FindFirstChild("ShortlistLandscape"),"Existing placement folder in "..region.Name)
  end
 end
 local count=0
 for _,row in manifest do
  local template=templates[row.id]
  assert(template and regions[row.region],"Unknown asset or region")
  local clone=template:Clone()
  for _,p in clone:GetDescendants() do
   if p:IsA("LuaSourceContainer") or p:IsA("ParticleEmitter") then p:Destroy() end
  end
  local cf=CFrame.new(table.unpack(row.cf))
  if clone:IsA("Model") then
   clone:ScaleTo(row.scale)
   clone:PivotTo(cf)
  elseif clone:IsA("BasePart") then
   clone.Size=Vector3.new(table.unpack(row.size))
   clone.CFrame=cf
  else
   clone:Destroy()
   error("Unsupported template")
  end
  local function prepare(p:BasePart)
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   if row.tag=="HorizonWindGrass" or row.label=="NatureGrassBed" then p.CastShadow=false end
   if row.id==8436650210 and p.Name~="Trunk" then p.Color=Color3.fromRGB(111,149,75) end
   if apply and row.label=="NatureGrassBed" then
    p:SetAttribute("WindPivot",p.Position-Vector3.yAxis*(p.Size.Y/2))
    CollectionService:AddTag(p,"HorizonWindGrass")
   end
  end
  if clone:IsA("BasePart") then prepare(clone) end
  for _,p in clone:GetDescendants() do if p:IsA("BasePart") then prepare(p) end end
  clone.Name=row.label
  clone:SetAttribute("CreatorAssetId",row.id)
  if row.pivot then clone:SetAttribute("WindPivot",Vector3.new(table.unpack(row.pivot))) end
  if apply then
   if row.tag then CollectionService:AddTag(clone,row.tag) end
   local root=roots[row.region]
   if not root then
    root=Instance.new("Folder");root.Name="ShortlistLandscape";root.Parent=regions[row.region];roots[row.region]=root
   end
   clone.Parent=root
  else
   clone:Destroy()
  end
  count+=1
  if count%20==0 then task.wait() end
 end
 return {processed=count,applied=apply}
end
