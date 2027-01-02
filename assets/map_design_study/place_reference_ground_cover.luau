--!strict
-- Studio Edit only. Add clustered grass and low rock outcrops to existing ground.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local storage=game:GetService("ServerStorage")
assert(not RunService:IsRunning(),"Studio Edit only")
local refs=storage:WaitForChild("ExactCreatorShortlist")
local grasses={
 refs:WaitForChild("Low Poly Grass Mesh Prop"):WaitForChild("Low-Poly Grass"),
 refs:WaitForChild("Low-Poly Grass"):WaitForChild("Grass"),
}
local rock=refs:WaitForChild("Low Poly Rocks (ungroup)"):WaitForChild("Low Poly Rocks (ungroup)")
local rockSmall=refs:WaitForChild("Low Poly Rocks"):WaitForChild("lowpolyrocks")
assert(rock:IsA("Model") and rockSmall:IsA("Model"))
local outer=workspace:WaitForChild("OuterWaters")
local configs={
 {island=workspace:WaitForChild("SunnyIsland"),patches=24,rocks=8,outer=false},
 {island=workspace:WaitForChild("LanternHarbor"),patches=16,rocks=6,outer=false},
 {island=outer:WaitForChild("Driftshore"),patches=12,rocks=6,outer=true},
 {island=outer:WaitForChild("DeepReef"),patches=0,rocks=5,outer=true},
}
for _,cfg in configs do
 assert(not cfg.island:FindFirstChild("ReferenceGroundCover"),"Ground cover already exists")
end
local rng=Random.new(72819)
local result={}
for _,cfg in configs do
 local island=cfg.island
 local old=island:FindFirstChild("ShortlistLandscape")
 assert(old,"Missing existing landscape")
 local terrain=if cfg.outer then island else island:WaitForChild("Terrain")
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include
 params.FilterDescendantsInstances={terrain}
 local protected:{BasePart}={}
 local function collect(root:Instance)
  if root:IsA("BasePart") then table.insert(protected,root) end
  for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
 end
 for _,name in {"Paths","Plots","Facilities","Docks","ArtDetails","Trails","Landmarks","Arch","HarborDetails","SpawnLocation","OldManBarnaby","HarborKeeperMira","RecordBoardPad","DriftshoreDock","Driftshore_ShopPad","DeepRiftDock","DeepRift_ShopPad","LargeTreeVariants"} do
  local root=island:FindFirstChild(name)
  if root then collect(root) end
 end
 for _,name in {"IslandShops","BoatDocks"} do
  local root=workspace:FindFirstChild(name)
  if root and root~=island then collect(root) end
 end
 local trees:{Vector3}={}
 for _,tree in CollectionService:GetTagged("HorizonWindTree") do
  if tree:IsDescendantOf(workspace) then
   local pivot=tree:GetAttribute("WindPivot")
   if typeof(pivot)=="Vector3" then table.insert(trees,pivot) end
  end
 end
 local function ground(x:number,z:number,margin:number):Vector3?
  local hit=workspace:Raycast(Vector3.new(x,60,z),Vector3.new(0,-90,0),params)
  if not hit or not hit.Instance:IsA("BasePart") or hit.Position.Y<1 or hit.Normal.Y<0.86 then return nil end
  if cfg.outer and hit.Instance.Name~="GroundFacet" then return nil end
  local col=hit.Instance.Color
  if col.G<=col.R*1.04 then return nil end
  for _,p in protected do
   local q=p.CFrame:PointToObjectSpace(hit.Position)
   local s=p.Size/2
   if math.abs(q.X)<s.X+margin and math.abs(q.Y)<s.Y+8 and math.abs(q.Z)<s.Z+margin then return nil end
  end
  for _,p in trees do
   if Vector2.new(p.X-x,p.Z-z).Magnitude<margin+2 then return nil end
  end
  return hit.Position
 end
 local anchors:{Vector3}={}
 local rockAnchors:{Vector3}={}
 for _,item in old:GetChildren() do
  if item:IsA("BasePart") or item:IsA("Model") then
   local pos=item:GetPivot().Position
   if item.Name=="GrassMesh" or item.Name=="LowPolyGrass" or item.Name=="NatureGrassBed" then table.insert(anchors,pos) end
   if item.Name=="RockCluster" or item.Name=="UngroupedRocks" then table.insert(rockAnchors,pos) end
  end
 end
 local folder=Instance.new("Folder")
 folder.Name="ReferenceGroundCover"
 folder.Parent=island
 local grassCount,rockCount,patchCount=0,0,0
 local function prepare(p:BasePart)
  p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 end
 local used:{Vector3}={}
 for attempt=1,cfg.patches*8 do
  if patchCount>=cfg.patches or #anchors==0 then break end
  local anchor=anchors[rng:NextInteger(1,#anchors)]
  local cx=anchor.X+rng:NextNumber(-8,8)
  local cz=anchor.Z+rng:NextNumber(-8,8)
  local close=false
  for _,p in used do if Vector2.new(p.X-cx,p.Z-cz).Magnitude<18 then close=true;break end end
  if close then continue end
  local center=ground(cx,cz,5)
  if not center then continue end
  table.insert(used,center)
  patchCount+=1
  local radius=rng:NextNumber(6,10)
  for i=1,20 do
   local angle=i*2.399963+rng:NextNumber(-0.3,0.3)
   local distance=radius*math.sqrt((i-0.5)/20)
   local pos=ground(cx+math.cos(angle)*distance,cz+math.sin(angle)*distance,2)
   if not pos then continue end
   local src=grasses[rng:NextInteger(1,2)]
   assert(src:IsA("BasePart"))
   local tuft=src:Clone()
   for _,d in tuft:GetDescendants() do if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") then d:Destroy() end end
   local h=rng:NextNumber(1.3,2.2)
   local width=rng:NextNumber(2.5,4.1)
   tuft.Size=Vector3.new(width,h,width*rng:NextNumber(0.85,1.1))
   tuft.CFrame=CFrame.new(pos+Vector3.yAxis*(h/2-0.15))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
   prepare(tuft)
   tuft.CastShadow=false
   tuft.Color=Color3.fromRGB(rng:NextInteger(94,116),rng:NextInteger(132,153),rng:NextInteger(49,68))
   tuft.Name="ReferenceGrass"
   tuft:SetAttribute("CreatorAssetId",if src==grasses[1] then 82531384183890 else 6447246239)
   tuft:SetAttribute("WindPivot",pos-Vector3.yAxis*0.15)
   CollectionService:AddTag(tuft,"HorizonWindGrass")
   tuft.Parent=folder
   grassCount+=1
  end
  if patchCount%5==0 then task.wait() end
 end
 for i=1,cfg.rocks do
  if #rockAnchors==0 then break end
  local anchor=rockAnchors[(i-1)%#rockAnchors+1]
  local x=anchor.X+rng:NextNumber(10,18)*(if i%2==0 then -1 else 1)
  local z=anchor.Z+rng:NextNumber(-14,14)
  local pos=ground(x,z,12)
  if not pos then continue end
  local src=if i%2==0 then rock else rockSmall
  local clone=src:Clone()
  for _,d in clone:GetDescendants() do if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") then d:Destroy() end end
  local _,initial=clone:GetBoundingBox()
  local width=rng:NextNumber(10,17)
  clone:ScaleTo(clone:GetScale()*width/math.max(initial.X,initial.Z))
  local box,size=clone:GetBoundingBox()
  local burial=math.min(size.Y*0.3,1.5)
  clone:PivotTo(CFrame.new(pos+Vector3.yAxis*(size.Y/2-burial))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*box:Inverse()*clone:GetPivot())
  for _,p in clone:GetDescendants() do
   if p:IsA("BasePart") then
    prepare(p)
    p.Color=Color3.fromRGB(100,110,112)
   end
  end
  clone.Name="ReferenceOutcrop"
  clone:SetAttribute("CreatorAssetId",if src==rock then 5608424817 else 14603612772)
  clone.Parent=folder
  rockCount+=1
 end
 result[island.Name]={grass=grassCount,outcrops=rockCount,patches=patchCount}
 task.wait()
end
return result
