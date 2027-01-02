--!strict
-- Studio Edit only. Build small groups from the existing reusable variants.
local C=game:GetService("CollectionService")
local world=workspace.HorizonLandscape_10_18
assert(not world:FindFirstChild("GroveClusters"))
local root=Instance.new("Folder");root.Name="GroveClusters";root.Parent=world
local rng=Random.new(1920)
local pine=workspace.SunnyPineVariants_10_14
local rock=workspace.SunnyRockVariants_10_14
local cover=game:GetService("ServerStorage").HorizonCoverTemplates18
local protected: {BasePart}={}
for _,r in {workspace.SunnyIsland,workspace.LanternHarbor} do
 for _,n in {"Paths","Plots","Facilities","Docks","SpawnLocation","OldManBarnaby","RecordBoardPad","Trails","Landmarks","Arch","HarborKeeperMira"} do
  local obj=r:FindFirstChild(n)
  if obj then
   if obj:IsA("BasePart") then table.insert(protected,obj) end
   for _,p in obj:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
  end
 end
end
local occupied: {{p:Vector3,r:number}}={}
for _,p in C:GetTagged("HorizonWindTree") do if p:IsA("BasePart") then table.insert(occupied,{p=p.Position,r=4.5}) end end
for _,p in world.VariantPlacement:GetDescendants() do if p:IsA("BasePart") and not C:HasTag(p,"HorizonWindTree") then table.insert(occupied,{p=p.Position,r=5}) end end
local function clear(p:Vector3,r:number):boolean
 for _,v in occupied do
  if (Vector2.new(p.X,p.Z)-Vector2.new(v.p.X,v.p.Z)).Magnitude<r+v.r then return false end
 end
 for _,v in protected do
  local q=v.CFrame:PointToObjectSpace(Vector3.new(p.X,v.Position.Y,p.Z))
  local a=math.max(0,math.abs(q.X)-v.Size.X/2)
  local b=math.max(0,math.abs(q.Z)-v.Size.Z/2)
  if a*a+b*b<r*r then return false end
 end
 return true
end
local counts={}
for _,name in {"SunnyIsland","LanternHarbor"} do
 local folder=Instance.new("Folder");folder.Name=name;folder.Parent=root
 local terrain=if name=="SunnyIsland" then workspace.SunnyIsland.Terrain else workspace.LanternHarbor.Terrain
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
 rp.FilterDescendantsInstances={terrain,world:FindFirstChild(name) :: Instance}
 local anchors: {Vector3}={}
 for _,p in C:GetTagged("HorizonWindTree") do
  if p:IsA("BasePart") and p:IsDescendantOf(world.VariantPlacement:FindFirstChild(name) :: Instance) then
   local pivot=p:GetAttribute("WindPivot")
   if typeof(pivot)=="Vector3" then table.insert(anchors,pivot) end
  end
 end
 table.sort(anchors,function(a,b) return a.X<b.X end)
 local n={trees=0,rocks=0,grass=0}
 local function place(source:MeshPart,pos:Vector3,scale:number,offset:number,tag:string?):MeshPart
  local p=source:Clone()
  p.Size=source.Size*scale
  p.CFrame=CFrame.new(pos)*CFrame.Angles(0,rng:NextNumber(0,2*math.pi),0)*CFrame.new(0,offset*scale,0)
  p.Parent=folder
  if tag then p:SetAttribute("WindPivot",pos);C:AddTag(p,tag) end
  return p
 end
 for index,anchor in anchors do
  local function site(radius:number,r:number):Vector3?
   for _=1,18 do
    local a=rng:NextNumber(0,math.pi*2)
    local dist=rng:NextNumber(radius,radius+7)
    local x=anchor.X+math.cos(a)*dist;local z=anchor.Z+math.sin(a)*dist
    local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
    if h and (h.Instance.Name:match("^Grass_") or h.Instance.Name:match("^Ground_") or h.Instance.Name:match("^Hill_")) and h.Normal.Y>.82 and clear(h.Position,r) then
     return h.Position
    end
   end
   return nil
  end
  for k=1,2 do
   local p=site(7,3.8)
   if p then
    local source=pine:FindFirstChild(if k==1 then "YoungPine" else "WindBent") :: MeshPart
    place(source,p-Vector3.yAxis*.2,rng:NextNumber(.46,.76),8,"HorizonWindTree")
    table.insert(occupied,{p=p,r=3.5});n.trees+=1
   end
  end
  local r=site(5,2.5)
  if r then
   local source=rock:FindFirstChild(if index%2==0 then "SandstoneShelf" else "ShoreBoulders") :: MeshPart
   place(source,r-Vector3.yAxis*.4,rng:NextNumber(.28,.48),4,nil)
   table.insert(occupied,{p=r,r=2.5});n.rocks+=1
  end
  for k=1,8 do
   local a=rng:NextNumber(0,math.pi*2);local d=rng:NextNumber(3,12)
   local x=anchor.X+math.cos(a)*d;local z=anchor.Z+math.sin(a)*d
   local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
   if h and (h.Instance.Name:match("^Grass_") or h.Instance.Name:match("^Ground_")) and h.Normal.Y>.82 and clear(h.Position,.7) then
    local source=cover:GetChildren()[rng:NextInteger(1,3)]
    if source:IsA("MeshPart") and source.Name:match("^Grass") then
     local scale=rng:NextNumber(.8,1.45)
     local p=h.Position-Vector3.yAxis*.08
     place(source,p,scale,source.Size.Y/2,"HorizonWindGrass")
     n.grass+=1
    end
   end
  end
 end
 counts[name]=n
 task.wait()
end
return counts

