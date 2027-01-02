--!strict
-- Studio Edit. Add a small number of large, varied trees to stable land.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
assert(not RunService:IsRunning())
local kit=game:GetService("ServerStorage"):WaitForChild("ExactCreatorShortlist")
 :WaitForChild("Stylized Terrain Kit"):WaitForChild("Stylized Terrain Kit")
local variants={
 {name="B Stlyized Tree v1",min=27,max=33},
 {name="B Stylized Tree v3",min=29,max=36},
 {name="S Stylized Tree v2",min=25,max=31},
}
local palette={
 Color3.fromRGB(105,142,70),Color3.fromRGB(118,151,76),Color3.fromRGB(94,133,68),
}
local configs={
 {island=workspace:WaitForChild("SunnyIsland"),xmin=-210,xmax=960,zmin=-710,zmax=-190},
 {island=workspace:WaitForChild("LanternHarbor"),xmin=-1320,xmax=-470,zmin=-1760,zmax=-1020},
 {island=workspace:WaitForChild("OuterWaters"):WaitForChild("Driftshore"),xmin=190,xmax=1090,zmin=-2829,zmax=-2059,outer=true},
}
local rng=Random.new(318607)
local occupied: {Vector3}={}
for _,v in CollectionService:GetTagged("HorizonWindTree") do
 local p=v:GetAttribute("WindPivot")
 if typeof(p)=="Vector3" and v:IsDescendantOf(workspace) then table.insert(occupied,p) end
end
local result={}
for _,cfg in configs do
 local island=cfg.island
 assert(not island:FindFirstChild("LargeTreeVariants"),"Large trees already placed")
 local terrain=if cfg.outer then island else island:WaitForChild("Terrain")
 local params=RaycastParams.new()
 params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={terrain}
 local protected: {BasePart}={}
 for _,name in {"Paths","Plots","Facilities","Docks","ArtDetails","Trails","Landmarks","Arch","HarborDetails","SpawnLocation","OldManBarnaby","HarborKeeperMira","RecordBoardPad","DriftshoreDock","Driftshore_ShopPad"} do
  local root=island:FindFirstChild(name)
  if root then
   if root:IsA("BasePart") then table.insert(protected,root) end
   for _,p in root:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
  end
 end
 for _,root in {workspace:WaitForChild("IslandShops"),workspace:WaitForChild("BoatDocks")} do
  local p=root:FindFirstChild(island.Name)
  if p and p:IsA("BasePart") then table.insert(protected,p) end
 end
 local function ground(x:number,z:number,radius:number):Vector3?
  local h=workspace:Raycast(Vector3.new(x,45,z),Vector3.new(0,-65,0),params)
  if not h or h.Position.Y<2 or h.Normal.Y<0.94 or not h.Instance:IsA("BasePart") then return nil end
  if cfg.outer and h.Instance.Name~="GroundFacet" then return nil end
  if h.Instance.Color.G<=h.Instance.Color.R*1.04 then return nil end
  for _,p in occupied do
   if Vector2.new(x-p.X,z-p.Z).Magnitude<32 then return nil end
  end
  for _,p in protected do
   local q=p.CFrame:PointToObjectSpace(h.Position);local s=p.Size/2
   if math.abs(q.Y)<s.Y+20 and math.abs(q.X)<s.X+radius and math.abs(q.Z)<s.Z+radius then return nil end
  end
  return h.Position
 end
 local folder=Instance.new("Folder");folder.Name="LargeTreeVariants"
 local count=0
 for attempt=1,2500 do
  if count>=2 then break end
  if attempt%100==0 then task.wait() end
  local variant=variants[(count+1+(if island.Name=="LanternHarbor" then 1 elseif island.Name=="Driftshore" then 2 else 0)-1)%#variants+1]
  local src=kit:FindFirstChild(variant.name)
  assert(src and src:IsA("Model"),"Missing tree variant")
  local height=rng:NextNumber(variant.min,variant.max)
  local size=src:GetExtentsSize()
  local radius=math.max(size.X,size.Z)/size.Y*height/2+3
  local pos=ground(rng:NextNumber(cfg.xmin,cfg.xmax),rng:NextNumber(cfg.zmin,cfg.zmax),radius)
  if not pos then continue end
  local model=src:Clone()
  local leafColor=palette[rng:NextInteger(1,#palette)]
  for _,p in model:GetDescendants() do
   if p:IsA("LuaSourceContainer") or p:IsA("ParticleEmitter") then p:Destroy()
   elseif p:IsA("BasePart") then
    p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
    if p.Name~="Trunk" and p.Name~="Soil" then p.Color=leafColor end
   end
  end
  model:ScaleTo(model:GetScale()*height/model:GetExtentsSize().Y)
  local box,bounds=model:GetBoundingBox()
  local yaw=rng:NextNumber(0,math.pi*2)
  model:PivotTo(CFrame.new(pos+Vector3.yAxis*(bounds.Y/2-1.3))*CFrame.Angles(0,yaw,0)*box:Inverse()*model:GetPivot())
  model.Name="LargeTree_"..(count+1)
  model:SetAttribute("CreatorAssetId",8436650210)
  model:SetAttribute("SourceVariant",variant.name)
  model:SetAttribute("WindPivot",pos-Vector3.yAxis*1.3)
  CollectionService:AddTag(model,"HorizonWindTree")
  model.Parent=folder
  table.insert(occupied,pos);count+=1
 end
 folder.Parent=island
 result[island.Name]=count
 task.wait()
end
return result
