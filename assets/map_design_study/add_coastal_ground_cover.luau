--!strict
-- Studio Edit. Add clustered vegetation and stones to the rebuilt island surfaces.
local CollectionService=game:GetService("CollectionService")
local root=workspace.ApprovedLandscapeDetails
assert(not root:FindFirstChild("CoastalGroundCover"))
local output=Instance.new("Folder");output.Name="CoastalGroundCover";output.Parent=root
local rng=Random.new(829311)
type Spot={x:number,z:number,r:number}
local bins:{[string]:{Spot}}={}
local function key(x:number,z:number):string return math.floor(x/16)..":"..math.floor(z/16) end
local function reserve(x:number,z:number,r:number)
 local k=key(x,z);bins[k]=bins[k] or {};table.insert(bins[k],{x=x,z=z,r=r})
end
local function occupied(x:number,z:number,r:number):boolean
 local ix,iz=math.floor(x/16),math.floor(z/16)
 for i=ix-3,ix+3 do for j=iz-3,iz+3 do
  for _,s in bins[i..":"..j] or {} do
   if (x-s.x)^2+(z-s.z)^2<(r+s.r)^2 then return true end
  end
 end end
 return false
end
type Box={x:number,z:number,ex:number,ez:number}
local protected:{[string]:{Box}}={}
local function protect(p:BasePart)
 local cf,s=p.CFrame,p.Size
 local e=(cf.RightVector:Abs()*s.X+cf.UpVector:Abs()*s.Y+cf.LookVector:Abs()*s.Z)*.5
 local b={x=p.Position.X,z=p.Position.Z,ex=e.X,ez=e.Z}
 for i=math.floor((b.x-b.ex-8)/32),math.floor((b.x+b.ex+8)/32) do
  for j=math.floor((b.z-b.ez-8)/32),math.floor((b.z+b.ez+8)/32) do
   local k=i..":"..j;protected[k]=protected[k] or {};table.insert(protected[k],b)
  end
 end
end
local function clear(x:number,z:number,r:number):boolean
 local k=math.floor(x/32)..":"..math.floor(z/32)
 for _,b in protected[k] or {} do
  local dx=math.max(0,math.abs(x-b.x)-b.ex)
  local dz=math.max(0,math.abs(z-b.z)-b.ez)
  if dx*dx+dz*dz<(r+2)^2 then return false end
 end
 return true
end
local specs={
 {name="SunnyIsland",owner=workspace.SunnyIsland,terrain=workspace.SunnyIsland.Terrain,grass=430,trees=12,rocks=18,guard={"Paths","Plots","Facilities","Docks","OldManBarnaby","RecordBoardPad"}},
 {name="LanternHarbor",owner=workspace.LanternHarbor,terrain=workspace.LanternHarbor.Terrain,grass=190,trees=6,rocks=10,guard={"Trails","Facilities","Docks","Landmarks","Arch","HarborKeeperMira","RecordBoardPad"}},
 {name="Driftshore",owner=workspace.OuterWaters.Driftshore,terrain=workspace.OuterWaters.Driftshore.RebuiltTerrain21,grass=170,trees=5,rocks=10,guard={"DriftshoreDock","DriftshoreDock_Gangway","Driftshore_ShopPad"}},
 {name="DeepReef",owner=workspace.OuterWaters.DeepReef,terrain=workspace.OuterWaters.DeepReef.RiftTerrain,grass=420,trees=12,rocks=22,guard={"DeepRiftDock","DeepRiftDock_Gangway","DeepRift_ShopPad"}},
}
for _,s in specs do
 for _,name in s.guard do
  local f=s.owner:FindFirstChild(name)
  if f then
   if f:IsA("BasePart") then protect(f) end
   for _,p in f:GetDescendants() do if p:IsA("BasePart") then protect(p) end end
  end
 end
end
local function bounds(p:Instance):(CFrame?,Vector3?)
 if p:IsA("Model") then return p:GetBoundingBox() end
 if p:IsA("BasePart") then return p.CFrame,p.Size end
 return nil,nil
end
local treeTag="HorizonWindTree"
local grassTag="HorizonWindGrass"
local rockNames={CoastalRock=true,ImportedCoastalRock=true,ShoreBoulders=true,SplitOutcrop=true,SmallStone=true,SandstoneShelf=true}
local sources:{[string]:{BasePart}}={grass={},trees={},rocks={}}
local anchors:{[string]:{{pos:Vector3,kind:string}}}={}
for _,s in specs do
 anchors[s.name]={}
 local folders={root:FindFirstChild(s.name)}
 if s.name=="DeepReef" then table.insert(folders,root:FindFirstChild("RiftInterior")) end
 local gc=root.GrassClusters:FindFirstChild(s.name)
 if gc then table.insert(folders,gc) end
 for _,f in folders do if f then for _,p in f:GetChildren() do
  local cf,sz=bounds(p)
  if not cf or not sz then continue end
  local kind=if CollectionService:HasTag(p,grassTag) then "grass" elseif CollectionService:HasTag(p,treeTag) then "trees" elseif rockNames[p.Name] then "rocks" else nil
  if not kind then continue end
  local radius=if kind=="grass" then math.max(.7,math.min(sz.X,sz.Z)*.32) else math.max(sz.X,sz.Z)*.42
  reserve(cf.Position.X,cf.Position.Z,radius)
  table.insert(anchors[s.name],{pos=cf.Position,kind=kind})
  if p:IsA("BasePart") then
   if kind=="grass" and (p.Name=="ImportedGrass" or p.Name=="WindGrass" or p.Name=="CoastalGrass") then table.insert(sources.grass,p)
   elseif kind=="trees" and p.Name=="CoastalCanopy" then table.insert(sources.trees,p)
   elseif kind=="rocks" and (p.Name=="ImportedCoastalRock" or p.Name=="CoastalRock") then table.insert(sources.rocks,p) end
  end
 end end end
end
assert(#sources.grass>0 and #sources.trees>0 and #sources.rocks>0)
local function shuffle<T>(a:{T})
 for i=#a,2,-1 do local j=rng:NextInteger(1,i);a[i],a[j]=a[j],a[i] end
end
local counts={}
for _,s in specs do
 local folder=Instance.new("Folder");folder.Name=s.name;folder.Parent=output
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={s.terrain}
 local list=anchors[s.name];shuffle(list)
 local n={grass=0,trees=0,rocks=0}
 local function place(kind:string,x:number,z:number,scale:number):boolean
  local pool=sources[kind]
  local src=pool[rng:NextInteger(1,#pool)]
  local size=src.Size*scale
  local rad=if kind=="grass" then math.max(.7,math.min(size.X,size.Z)*.32) else math.max(size.X,size.Z)*.44
  if not clear(x,z,rad) or occupied(x,z,rad) then return false end
  local h=workspace:Raycast(Vector3.new(x,35,z),Vector3.new(0,-100,0),rp)
  if not h or h.Position.Y<1.65 or h.Normal.Y<.80 then return false end
  local pivot=src:GetAttribute("WindPivot")
  local origin=if typeof(pivot)=="Vector3" then pivot else src.Position-Vector3.yAxis*(src.Size.Y*.32)
  local base=h.Position-Vector3.yAxis*(if kind=="trees" then .24 elseif kind=="grass" then .10 else size.Y*.17)
  local q=src:Clone()
  q.Size=size
  q.CFrame=CFrame.new(base)*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*CFrame.new((src.Position-origin)*scale)*src.CFrame.Rotation
  q.Anchored=true;q.CanCollide=false;q.CanTouch=false;q.CanQuery=false;q.CastShadow=kind=="trees"
  if kind~="rocks" then
   q:SetAttribute("WindPivot",base)
   CollectionService:AddTag(q,if kind=="trees" then treeTag else grassTag)
  end
  q.Parent=folder
  reserve(x,z,rad);n[kind]+=1
  return true
 end
 -- Trees and boulders establish the larger clusters first.
 for _,kind in {"trees","rocks"} do
  local goal=if kind=="trees" then s.trees else s.rocks
  for _,a in list do
   if n[kind]>=goal then break end
   if a.kind~=kind then continue end
   for _=1,4 do
    if n[kind]>=goal then break end
    local angle=rng:NextNumber(0,math.pi*2)
    local d=if kind=="trees" then rng:NextNumber(9,19) else rng:NextNumber(4,12)
    place(kind,a.pos.X+math.cos(angle)*d,a.pos.Z+math.sin(angle)*d,
     if kind=="trees" then rng:NextNumber(.55,.9) else rng:NextNumber(.4,.85))
   end
  end
 end
 -- Tufts gather around existing vegetation and outcrops, with open ground between.
 for _,a in list do
  if n.grass>=s.grass then break end
  for _=1,rng:NextInteger(3,6) do
   if n.grass>=s.grass then break end
   local angle=rng:NextNumber(0,math.pi*2)
   local d=rng:NextNumber(if a.kind=="grass" then 2 else 5,if a.kind=="grass" then 8 else 15)
   place("grass",a.pos.X+math.cos(angle)*d,a.pos.Z+math.sin(angle)*d,rng:NextNumber(.75,1.35))
  end
 end
 counts[s.name]=n;task.wait()
end
return counts