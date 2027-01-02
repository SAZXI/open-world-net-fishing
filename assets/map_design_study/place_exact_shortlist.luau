--!strict
-- Run in Studio Edit. Decorate existing islands without changing their terrain.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local storage=game:GetService("ServerStorage")
assert(not RunService:IsRunning())
local refs=storage:WaitForChild("ExactCreatorShortlist")
local kit=refs:WaitForChild("Stylized Terrain Kit"):WaitForChild("Stylized Terrain Kit")
local tree=kit:WaitForChild("B Stylized Tree v2")
local grass1=refs:WaitForChild("Low Poly Grass Mesh Prop"):WaitForChild("Low-Poly Grass")
local grass2=refs:WaitForChild("Low-Poly Grass"):WaitForChild("Grass")
local rock1=refs:WaitForChild("Low Poly Rocks"):WaitForChild("lowpolyrocks")
local rock2=refs:WaitForChild("Low Poly Rocks (ungroup)"):WaitForChild("Low Poly Rocks (ungroup)")
local nature=refs:WaitForChild("Poly Nature Pack"):WaitForChild("Model"):WaitForChild("Model")
assert(tree:IsA("Model") and rock1:IsA("Model") and rock2:IsA("Model") and nature:IsA("Model"))
assert(grass1:IsA("BasePart") and grass2:IsA("BasePart"))
local rng=Random.new(91683)
local result={}
for _,config in {
 {name="SunnyIsland",xmin=-210,xmax=960,zmin=-710,zmax=-190,trees=6,rocks=12,grass=70,patches=5},
 {name="LanternHarbor",xmin=-1320,xmax=-470,zmin=-1760,zmax=-1020,trees=4,rocks=8,grass=45,patches=4},
 {name="Driftshore",xmin=190,xmax=1090,zmin=-2829,zmax=-2059,trees=3,rocks=10,grass=30,patches=3,outer=true},
 {name="DeepReef",xmin=-1300,xmax=-50,zmin=-4750,zmax=-3429,trees=0,rocks=8,grass=0,patches=0,outer=true},
} do
 local island=if config.outer then workspace.OuterWaters:FindFirstChild(config.name) else workspace:FindFirstChild(config.name)
 if not island then continue end
 if island:FindFirstChild("ShortlistLandscape") then continue end
 local terrain=if config.outer then island else island:FindFirstChild("Terrain")
 assert(terrain)
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={terrain}
 local protected: {BasePart}={}
 for _,name in {"Paths","Plots","Facilities","Docks","ArtDetails","Trails","Landmarks","Arch","HarborDetails","SpawnLocation","OldManBarnaby","HarborKeeperMira","RecordBoardPad","DriftshoreDock","Driftshore_ShopPad","DeepRiftDock","DeepRift_ShopPad"} do
  local root=island:FindFirstChild(name)
  if root then
   if root:IsA("BasePart") then table.insert(protected,root) end
   for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
  end
 end
 local function ground(x:number,z:number,margin:number):Vector3?
  local hit=workspace:Raycast(Vector3.new(x,45,z),Vector3.new(0,-65,0),params)
  if not hit or hit.Position.Y<2 or hit.Normal.Y<0.88 or not hit.Instance:IsA("BasePart") then return nil end
  if config.outer and hit.Instance.Name~="GroundFacet" then return nil end
  local col=hit.Instance.Color
  if col.G<=col.R*1.04 then return nil end
  for _,p in protected do
   local q=p.CFrame:PointToObjectSpace(hit.Position);local s=p.Size/2
   if math.abs(q.X)<s.X+margin and math.abs(q.Y)<s.Y+9 and math.abs(q.Z)<s.Z+margin then return nil end
  end
  return hit.Position
 end
 local root=Instance.new("Folder");root.Name="ShortlistLandscape";root.Parent=island
 local occupied: {Vector3}={}
 for _,v in CollectionService:GetTagged("HorizonWindTree") do
  if v:IsDescendantOf(island) then
   if v:IsA("Model") then table.insert(occupied,v:GetPivot().Position)
   elseif v:IsA("BasePart") then table.insert(occupied,v.Position) end
  end
 end
 local counts: {[string]:number}={}
 local function place(src:Instance,id:number,label:string,pos:Vector3,height:number,wind:string?)
  local clone=src:Clone()
  for _,p in clone:GetDescendants() do
   if p:IsA("LuaSourceContainer") or p:IsA("ParticleEmitter") then p:Destroy() end
  end
  local angle=rng:NextNumber(0,math.pi*2)
  if clone:IsA("Model") then
   clone:ScaleTo(clone:GetScale()*height/clone:GetExtentsSize().Y)
   local box,size=clone:GetBoundingBox()
   local burial=if wind=="HorizonWindTree" then 1.3 else 0.3
   clone:PivotTo(CFrame.new(pos+Vector3.yAxis*(size.Y/2-burial))*CFrame.Angles(0,angle,0)*box:Inverse()*clone:GetPivot())
  elseif clone:IsA("BasePart") then
   clone.Size=clone.Size*(height/clone.Size.Y)
   clone.CFrame=CFrame.new(pos+Vector3.yAxis*(clone.Size.Y/2-0.12))*CFrame.Angles(0,angle,0)
  end
  local function prepare(p:BasePart)
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   if wind=="HorizonWindGrass" then p.CastShadow=false end
   if id==8436650210 and p.Name~="Trunk" then p.Color=Color3.fromRGB(111,149,75) end
  end
  if clone:IsA("BasePart") then prepare(clone) end
  for _,p in clone:GetDescendants() do if p:IsA("BasePart") then prepare(p) end end
  clone.Name=label;clone:SetAttribute("CreatorAssetId",id)
  if label=="NatureGrassBed" then
   for _,p in clone:GetDescendants() do
    if p:IsA("BasePart") then
     p.CastShadow=false
     p:SetAttribute("WindPivot",p.Position-Vector3.yAxis*(p.Size.Y/2))
     CollectionService:AddTag(p,"HorizonWindGrass")
    end
   end
  end
  if wind then clone:SetAttribute("WindPivot",pos-Vector3.yAxis*(if wind=="HorizonWindTree" then 1.3 else 0.12));CollectionService:AddTag(clone,wind) end
  clone.Parent=root
  counts[label]=(counts[label] or 0)+1
 end
 for _,kind in {"tree","rock","grass","patch"} do
  local target=if kind=="tree" then config.trees elseif kind=="rock" then config.rocks elseif kind=="grass" then config.grass else config.patches
  local done=0
  for attempt=1,2500 do
   if attempt%100==0 then task.wait() end
   if done>=target then break end
   local pos=ground(rng:NextNumber(config.xmin,config.xmax),rng:NextNumber(config.zmin,config.zmax),if kind=="tree" then 9 else 3)
   if not pos then continue end
   if kind=="tree" then
    local close=false
    for _,p in occupied do if Vector2.new(p.X-pos.X,p.Z-pos.Z).Magnitude<17 then close=true;break end end
    if close then continue end
    place(tree,8436650210,"KitTree",pos,rng:NextNumber(15,21),"HorizonWindTree")
    table.insert(occupied,pos)
   elseif kind=="rock" then
    if done%2==0 then place(rock1,14603612772,"RockCluster",pos,rng:NextNumber(1.7,3.2),nil)
    else place(rock2,5608424817,"UngroupedRocks",pos,rng:NextNumber(2.5,4.2),nil) end
   elseif kind=="grass" then
    if done%2==0 then place(grass1,82531384183890,"GrassMesh",pos,rng:NextNumber(0.7,1.4),"HorizonWindGrass")
    else place(grass2,6447246239,"LowPolyGrass",pos,rng:NextNumber(0.7,1.4),"HorizonWindGrass") end
   else
    place(nature,3194130810,"NatureGrassBed",pos,rng:NextNumber(0.8,1.3),nil)
   end
   done+=1
   if done%20==0 then task.wait() end
  end
 end
 result[config.name]=counts
 task.wait()
end
return result
