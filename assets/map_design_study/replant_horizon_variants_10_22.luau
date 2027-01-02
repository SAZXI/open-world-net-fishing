--!strict
-- Studio Edit only. Replant existing copies on the replacement terrain.
local C=game:GetService("CollectionService")
local S=game:GetService("ServerStorage")
local w=workspace.HorizonLandscape_10_18
assert(not S:FindFirstChild("HorizonReplantBackup22"),"Replant already run")
local hold=Instance.new("Folder");hold.Name="HorizonReplantBackup22";hold.Parent=S
local rng=Random.new(212121)
type Item={p:MeshPart,kind:string,offset:number}
local pools:{[string]:{Item}}={trees={},grass={},rocks={}}
local roots={w.GroundCover,w.VariantPlacement,w.GroveClusters}
local seen:{[Instance]:boolean}={}
local cover=S.HorizonCoverTemplates18
local pg=workspace.SunnyPineVariants_10_14
local rg=workspace.SunnyRockVariants_10_14
for _,root in roots do for _,p in root:GetDescendants() do
 if not p:IsA("MeshPart") or seen[p] then continue end
 if p.Position.Z < -2700 then continue end
 seen[p]=true
 local kind=if C:HasTag(p,"HorizonWindTree") then "trees" elseif C:HasTag(p,"HorizonWindGrass") then "grass" else "rocks"
 local base=p.Name:match("^(.-)_%d+$") or p.Name
 local src=if kind=="trees" then pg:FindFirstChild(base) elseif kind=="grass" then cover:FindFirstChild(base) else (cover:FindFirstChild(base) or rg:FindFirstChild(base))
 if not src or not src:IsA("MeshPart") then continue end
 local scale=p.Size.Y/src.Size.Y
 local offset=if kind=="trees" then 8*scale elseif kind=="grass" or base:match("^Stone") then p.Size.Y/2 else 4*scale
 table.insert(pools[kind],{p=p,kind=kind,offset=offset})
end end
local protected:{BasePart}={}
local function add(r:Instance)
 if r:IsA("BasePart") then table.insert(protected,r) end
 for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
end
for _,r in {workspace.SunnyIsland,workspace.LanternHarbor} do
 for _,n in {"Paths","Plots","Facilities","Docks","SpawnLocation","OldManBarnaby","RecordBoardPad","Trails","Landmarks","Arch","HarborKeeperMira","ArtDetails","HarborDetails","ApprovedCoastalPines","StyleRevision"} do
  local p=r:FindFirstChild(n);if p then add(p) end
 end
end
for _,p in workspace.OuterWaters.Driftshore:GetDescendants() do
 if p:IsA("BasePart") and (p.Name:find("Dock") or p.Name:find("Pad") or p.Name=="Floor" or p.Name=="Board" or p.Name=="Tree") then table.insert(protected,p) end
end
type Box={x:number,z:number,ex:number,ez:number}
local bins:{[string]:{Box}}={}
local function key(x:number,z:number):string return math.floor(x/32)..":"..math.floor(z/32) end
for _,p in protected do
 local cf,sz=p.CFrame,p.Size
 local e=cf.RightVector:Abs()*sz.X/2+cf.UpVector:Abs()*sz.Y/2+cf.LookVector:Abs()*sz.Z/2
 local b={x=p.Position.X,z=p.Position.Z,ex=e.X,ez=e.Z}
 for x=math.floor((b.x-b.ex-10)/32),math.floor((b.x+b.ex+10)/32) do
  for z=math.floor((b.z-b.ez-10)/32),math.floor((b.z+b.ez+10)/32) do
   local k=x..":"..z;bins[k]=bins[k] or {};table.insert(bins[k],b)
  end
 end
end
local function clear(x:number,z:number,r:number):boolean
 for _,b in bins[key(x,z)] or {} do
  local dx=math.max(0,math.abs(x-b.x)-b.ex);local dz=math.max(0,math.abs(z-b.z)-b.ez)
  if dx*dx+dz*dz<r*r then return false end
 end
 return true
end
type Site={x:number,z:number,r:number}
local occupied:{Site}={}
for _,p in C:GetTagged("HorizonWindTree") do
 if p:IsA("BasePart") and p:IsDescendantOf(workspace.SunnyIsland:FindFirstChild("ApprovedCoastalPines") :: Instance) then
  table.insert(occupied,{x=p.Position.X,z=p.Position.Z,r=5})
 end
end
local function spaced(x:number,z:number,r:number):boolean
 for _,s in occupied do if (x-s.x)^2+(z-s.z)^2<(r+s.r)^2 then return false end end
 return true
end
local cfg={
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,lo=Vector2.new(-220,-790),hi=Vector2.new(990,-185),groups=13},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,lo=Vector2.new(-1100,-1650),hi=Vector2.new(-600,-1160),groups=8},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore.RebuiltTerrain21,lo=Vector2.new(500,-2620),hi=Vector2.new(870,-2280),groups=5},
}
local function shuffle(a:{Item})
 for i=#a,2,-1 do local j=rng:NextInteger(1,i);a[i],a[j]=a[j],a[i] end
end
for _,a in pools do shuffle(a) end
local used={trees=0,grass=0,rocks=0}
local function put(item:Item,h:RaycastResult,r:number,occupy:boolean)
 local p=item.p
 local pos=h.Position
 local bury=if item.kind=="trees" then .18 elseif item.kind=="grass" then .08 else .4
 p.CFrame=CFrame.new(pos-Vector3.yAxis*bury)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*CFrame.new(0,item.offset,0)
 if item.kind~="rocks" then p:SetAttribute("WindPivot",pos-Vector3.yAxis*bury) end
 if occupy then table.insert(occupied,{x=pos.X,z=pos.Z,r=r}) end
 used[item.kind]+=1
end
for _,c in cfg do
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={c.root}
 local function sample(x:number,z:number,kind:string):RaycastResult?
  local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
  if not h then return nil end
  local n=h.Instance.Name
  if kind=="rocks" then
   if not (n:match("^Meadow_") or n:match("^Rock_") or n:match("^Sand_")) or h.Position.Y < -.7 or h.Normal.Y<.68 then return nil end
  else
   if not n:match("^Meadow_") or h.Position.Y<2 or h.Normal.Y<(if kind=="trees" then .8 else .74) then return nil end
  end
  local radius=if kind=="trees" then 4.5 elseif kind=="rocks" then 3 else .45
  if not clear(x,z,radius+1) or not spaced(x,z,radius) then return nil end
  return h
 end
 local anchors:{Vector3}={}
 for attempt=1,3500 do
  if #anchors>=c.groups then break end
  local x=rng:NextNumber(c.lo.X,c.hi.X);local z=rng:NextNumber(c.lo.Y,c.hi.Y)
  local h=sample(x,z,"grass")
  if h and h.Position.Y<28 then
   local far=true
   for _,a in anchors do if (Vector2.new(x,z)-Vector2.new(a.X,a.Z)).Magnitude<42 then far=false;break end end
   if far then table.insert(anchors,h.Position) end
  end
 end
 for _,a in anchors do
  if c.name~="Driftshore" then
   for k=1,4 do
    if #pools.trees==0 then break end
    for attempt=1,18 do
     local t=rng:NextNumber(0,math.pi*2);local d=if k==1 then 0 else rng:NextNumber(8,19)
     local h=sample(a.X+math.cos(t)*d,a.Z+math.sin(t)*d,"trees")
     if h then put(table.remove(pools.trees) :: Item,h,4.5,true);break end
    end
   end
  end
  for k=1,3 do
   if #pools.rocks==0 then break end
   for attempt=1,12 do
    local t=rng:NextNumber(0,math.pi*2);local d=rng:NextNumber(4,17)
    local h=sample(a.X+math.cos(t)*d,a.Z+math.sin(t)*d,"rocks")
    if h then put(table.remove(pools.rocks) :: Item,h,3,true);break end
   end
  end
  for k=1,24 do
   if #pools.grass==0 then break end
   for attempt=1,10 do
    local t=rng:NextNumber(0,math.pi*2);local d=rng:NextNumber(2,18)
    local h=sample(a.X+math.cos(t)*d,a.Z+math.sin(t)*d,"grass")
    if h then put(table.remove(pools.grass) :: Item,h,.45,false);break end
   end
  end
 end
 task.wait()
end
-- Distribute remaining copies in smaller patches across suitable terrain.
for _,kind in {"trees","rocks","grass"} do
 for _,c in cfg do
  if kind=="trees" and c.name=="Driftshore" then continue end
  local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={c.root}
  local tries=0
  while #pools[kind]>0 and tries<14000 do
   tries+=1
   local x=rng:NextNumber(c.lo.X,c.hi.X);local z=rng:NextNumber(c.lo.Y,c.hi.Y)
   local h=workspace:Raycast(Vector3.new(x,350,z),Vector3.new(0,-500,0),rp)
   local good=h and ((kind=="rocks" and (h.Instance.Name:match("^Meadow_") or h.Instance.Name:match("^Rock_") or h.Instance.Name:match("^Sand_"))) or (kind~="rocks" and h.Instance.Name:match("^Meadow_")))
   local r=if kind=="trees" then 4.5 elseif kind=="rocks" then 3 else .45
   if h and good and h.Position.Y>=-.7 and h.Normal.Y>=(if kind=="trees" then .8 elseif kind=="rocks" then .68 else .74) and clear(x,z,r+1) and spaced(x,z,r) then
    put(table.remove(pools[kind]) :: Item,h,r,kind~="grass")
   end
   if tries%1000==0 then task.wait() end
  end
 end
end
local unused=0
for _,a in pools do for _,item in a do
 C:RemoveTag(item.p,"HorizonWindGrass");C:RemoveTag(item.p,"HorizonWindTree")
 item.p.Parent=hold;unused+=1
end end
return {replanted=used,unused=unused,backup=hold:GetFullName()}

