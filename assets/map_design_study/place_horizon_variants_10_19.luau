--!strict
-- Studio Edit only. Place existing variants with seeded transforms.
local C=game:GetService("CollectionService")
local world=workspace:FindFirstChild("HorizonLandscape_10_18")
assert(world and not world:FindFirstChild("VariantPlacement"),"Missing landscape or placement already exists")
local pineGallery=workspace:FindFirstChild("SunnyPineVariants_10_14")
local rockGallery=workspace:FindFirstChild("SunnyRockVariants_10_14")
assert(pineGallery and rockGallery,"Missing variant galleries")
local pines: {MeshPart}={}
local rocks: {MeshPart}={}
for _,n in {"Original","BroadCoastal","WindBent","YoungPine"} do
 local p=pineGallery:FindFirstChild(n);assert(p and p:IsA("MeshPart"));table.insert(pines,p)
end
for _,n in {"Original","SandstoneShelf","SplitOutcrop","ShoreBoulders"} do
 local p=rockGallery:FindFirstChild(n);assert(p and p:IsA("MeshPart"));table.insert(rocks,p)
end
local rng=Random.new(181819)
local folder=Instance.new("Folder");folder.Name="VariantPlacement";folder.Parent=world
local configs={
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,lo=Vector2.new(-190,-710),hi=Vector2.new(920,-210),trees=8,rocks=8},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,lo=Vector2.new(-1050,-1590),hi=Vector2.new(-630,-1200),trees=12,rocks=8},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore,lo=Vector2.new(500,-2600),hi=Vector2.new(850,-2290),trees=0,rocks=8},
 {name="DeepRift",root=workspace.OuterWaters.DeepReef,lo=Vector2.new(-900,-4125),hi=Vector2.new(-735,-3980),trees=0,rocks=5},
 {name="SunkenReach",root=workspace.OuterWaters.SunkenReach,lo=Vector2.new(1040,-5770),hi=Vector2.new(1380,-5480),trees=0,rocks=5},
}
local occupied: {{p:Vector3,r:number}}={}
for _,p in C:GetTagged("HorizonWindTree") do if p:IsA("BasePart") then table.insert(occupied,{p=p.Position,r=6}) end end
local protected: {BasePart}={}
local roots: {Instance}={}
for _,r in {workspace.SunnyIsland,workspace.LanternHarbor} do
 for _,n in {"Paths","Plots","Facilities","Docks","SpawnLocation","OldManBarnaby","RecordBoardPad","Trails","Landmarks","Arch","HarborKeeperMira"} do
  local p=r:FindFirstChild(n)
  if p then table.insert(roots,p) end
 end
end
for _,r in {workspace.OuterWaters.Driftshore,workspace.OuterWaters.DeepReef,workspace.OuterWaters.SunkenReach} do
 for _,p in r:GetDescendants() do
  if p:IsA("BasePart") and (p.Name:find("Dock") or p.Name:find("Pad") or p.Name=="Floor" or p.Name=="Board") then table.insert(protected,p) end
 end
end
for _,r in roots do
 if r:IsA("BasePart") then table.insert(protected,r) end
 for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
end
local function blocked(p:Vector3,r:number):boolean
 for _,v in occupied do
  if (Vector2.new(p.X,p.Z)-Vector2.new(v.p.X,v.p.Z)).Magnitude<r+v.r then return true end
 end
 for _,v in protected do
  local q=v.CFrame:PointToObjectSpace(Vector3.new(p.X,v.Position.Y,p.Z))
  local dx=math.max(0,math.abs(q.X)-v.Size.X/2)
  local dz=math.max(0,math.abs(q.Z)-v.Size.Z/2)
  if dx*dx+dz*dz<r*r then return true end
 end
 return false
end
local summary={}
for _,cfg in configs do
 local f=Instance.new("Folder");f.Name=cfg.name;f.Parent=folder
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include
 local layer=world:FindFirstChild(cfg.name)
 rp.FilterDescendantsInstances=if layer then {cfg.root,layer} else {cfg.root}
 local counts={trees=0,rocks=0}
 for _,kind in {"trees","rocks"} do
  local target=if kind=="trees" then cfg.trees else cfg.rocks
  for i=1,target do
   for attempt=1,90 do
    local x=rng:NextNumber(cfg.lo.X,cfg.hi.X);local z=rng:NextNumber(cfg.lo.Y,cfg.hi.Y)
    local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
    if not h then continue end
    local n=h.Instance.Name
    local land=n:match("^Grass_") or n:match("^Ground_") or n:match("^Hill_") or n:match("^Driftshore_Land_") or n:match("^DeepRift_Land_") or n:match("^SunkenReach_Apron_")
    if not land or h.Position.Y<.5 then continue end
    if kind=="trees" and (n:match("^Deep") or n:match("^Sunken")) then continue end
    local scale=rng:NextNumber(if kind=="trees" then .72 else .48,if kind=="trees" then 1.15 else 1.05)
    local radius=if kind=="trees" then 5*scale else 7*scale
    if blocked(h.Position,radius+2) then continue end
    local check=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0))
    if check and check.Position.Y>h.Position.Y+1 then continue end
    local variants=if kind=="trees" then pines else rocks
    local source=variants[(i-1)%#variants+1]
    local p=source:Clone()
    p.Name=source.Name.."_"..i
    p.Size=source.Size*scale
    local base=h.Position-Vector3.yAxis*(if kind=="trees" then .18 else .4)
    p.CFrame=CFrame.new(base)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*CFrame.new(0,(if kind=="trees" then 8 else 4)*scale,0)
    p.Parent=f
    if kind=="trees" then p:SetAttribute("WindPivot",base);C:AddTag(p,"HorizonWindTree") end
    table.insert(occupied,{p=base,r=radius})
    counts[kind]+=1
    break
   end
  end
 end
 summary[cfg.name]=counts
 task.wait()
end
return summary

