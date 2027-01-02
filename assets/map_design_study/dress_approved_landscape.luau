--!strict
-- Studio Edit. Add clustered variations on the replacement surfaces.
local S=game:GetService("ServerStorage")
local C=game:GetService("CollectionService")
local kit=S.SunnyEnvironmentKit
assert(not workspace:FindFirstChild("ApprovedLandscapeDetails"))
local out=Instance.new("Folder");out.Name="ApprovedLandscapeDetails";out.Parent=workspace
local rng=Random.new(482619)
type Region={name:string,root:Instance,owner:Instance,x0:number,x1:number,z0:number,z1:number,groves:number,patches:number}
local regions:{Region}={
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,owner=workspace.SunnyIsland,x0=-200,x1=950,z0=-700,z1=-210,groves=13,patches=65},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,owner=workspace.LanternHarbor,x0=-1200,x1=-530,z0=-1720,z1=-1050,groves=5,patches=28},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore.RebuiltTerrain21,owner=workspace.OuterWaters.Driftshore,x0=430,x1=970,z0=-2710,z1=-2190,groves=4,patches=25},
}
type Box={x:number,z:number,ex:number,ez:number}
local boxes:{Box}={}
local function add(r:Instance)
 local function part(p:BasePart)
  local cf,s=p.CFrame,p.Size
  local e=cf.RightVector:Abs()*s.X/2+cf.UpVector:Abs()*s.Y/2+cf.LookVector:Abs()*s.Z/2
  table.insert(boxes,{x=p.Position.X,z=p.Position.Z,ex=e.X,ez=e.Z})
 end
 if r:IsA("BasePart") then part(r) end
 for _,p in r:GetDescendants() do if p:IsA("BasePart") then part(p) end end
end
for _,region in regions do
 for _,name in {"Paths","Plots","Facilities","Docks","Trails","OldManBarnaby","RecordBoardPad","HarborKeeperMira","ArtDetails","HarborDetails","Landmarks","Arch","StyleRevision"} do
  local r=region.owner:FindFirstChild(name);if r then add(r) end
 end
end
local shops=workspace:FindFirstChild("IslandShops");if shops then add(shops) end
local bins:{[string]:{Box}}={}
for _,b in boxes do
 for i=math.floor((b.x-b.ex-12)/32),math.floor((b.x+b.ex+12)/32) do
  for j=math.floor((b.z-b.ez-12)/32),math.floor((b.z+b.ez+12)/32) do
   local k=i..":"..j;bins[k]=bins[k] or {};table.insert(bins[k],b)
  end
 end
end
local function clear(x:number,z:number,r:number):boolean
 local k=math.floor(x/32)..":"..math.floor(z/32)
 for _,b in bins[k] or {} do
  local dx=math.max(0,math.abs(x-b.x)-b.ex);local dz=math.max(0,math.abs(z-b.z)-b.ez)
  if dx*dx+dz*dz<r*r then return false end
 end
 return true
end
type Site={x:number,z:number,r:number}
local sites:{Site}={}
for _,tag in {"HorizonWindTree"} do
 for _,p in C:GetTagged(tag) do
  if p:IsA("BasePart") and p:IsDescendantOf(workspace) then table.insert(sites,{x=p.Position.X,z=p.Position.Z,r=4}) end
 end
end
local function spaced(x:number,z:number,r:number):boolean
 for _,s in sites do if (x-s.x)^2+(z-s.z)^2<(r+s.r)^2 then return false end end
 return true
end
local trees={"Coastal Pine","Broad Pine","Wind Pine","Young Pine","Coastal Canopy"}
local grasses={"Meadow Grass","Coastal Grass","Wind Grass"}
local rocks={"Coastal Rock","Sandstone Shelf","Split Outcrop","Shore Boulders","Small Stone"}
local function put(names:{string},h:RaycastResult,parent:Instance,kind:string)
 local src=kit:FindFirstChild(names[rng:NextInteger(1,#names)])
 assert(src and src:IsA("BasePart"))
 local p=src:Clone()
 local scale=if kind=="tree" then rng:NextNumber(.67,1.12) elseif kind=="grass" then rng:NextNumber(.72,1.35) else rng:NextNumber(.45,1.05)
 p.Size=src.Size*scale;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 local bury=if kind=="tree" then .28 elseif kind=="grass" then .12 else p.Size.Y*.30
 local base=h.Position-Vector3.yAxis*bury
 p.CFrame=CFrame.new(base+Vector3.yAxis*p.Size.Y/2)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
 p.Name=src.Name:gsub(" ","")
 if kind~="rock" then
  p:SetAttribute("WindPivot",base)
  C:AddTag(p,if kind=="tree" then "HorizonWindTree" else "HorizonWindGrass")
 end
 p.Parent=parent
end
local counts={}
for _,r in regions do
 local f=Instance.new("Folder");f.Name=r.name;f.Parent=out
 local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include;q.FilterDescendantsInstances={r.root}
 local function sample(x:number,z:number,kind:string):RaycastResult?
  local h=workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-500,0),q)
  if not h or h.Position.Y<(if kind=="rock" then -1 else 2.9) or h.Normal.Y<(if kind=="tree" then .83 else .72) then return nil end
  local radius=if kind=="tree" then 5 elseif kind=="rock" then 3.5 else .6
  if not clear(x,z,radius+1) or not spaced(x,z,radius) then return nil end
  return h
 end
 local n={tree=0,grass=0,rock=0}
 local anchors:{Vector3}={}
 for attempt=1,5000 do
  if #anchors>=r.groves then break end
  local x,z=rng:NextNumber(r.x0,r.x1),rng:NextNumber(r.z0,r.z1)
  local h=sample(x,z,"tree")
  if h then
   local ok=true
   for _,a in anchors do if (Vector2.new(x,z)-Vector2.new(a.X,a.Z)).Magnitude<38 then ok=false;break end end
   if ok then table.insert(anchors,h.Position) end
  end
 end
 for _,a in anchors do
  for k=1,rng:NextInteger(3,5) do
   for attempt=1,16 do
    local t=rng:NextNumber(0,math.pi*2);local d=if k==1 then 0 else rng:NextNumber(6,17)
    local h=sample(a.X+math.cos(t)*d,a.Z+math.sin(t)*d,"tree")
    if h then put(trees,h,f,"tree");n.tree+=1;table.insert(sites,{x=h.Position.X,z=h.Position.Z,r=4});break end
   end
  end
  for k=1,3 do
   local h=sample(a.X+rng:NextNumber(-15,15),a.Z+rng:NextNumber(-15,15),"rock")
   if h then put(rocks,h,f,"rock");n.rock+=1;table.insert(sites,{x=h.Position.X,z=h.Position.Z,r=2.5}) end
  end
 end
 for patch=1,r.patches do
  for attempt=1,30 do
   local x,z=rng:NextNumber(r.x0,r.x1),rng:NextNumber(r.z0,r.z1)
   local center=sample(x,z,"grass")
   if not center then continue end
   for k=1,rng:NextInteger(4,8) do
    local h=sample(x+rng:NextNumber(-4.5,4.5),z+rng:NextNumber(-4.5,4.5),"grass")
    if h then put(grasses,h,f,"grass");n.grass+=1 end
   end
   break
  end
  if patch%20==0 then task.wait() end
 end
 counts[r.name]=n
 task.wait()
end
return counts
