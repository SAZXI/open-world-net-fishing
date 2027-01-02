--!strict
-- Studio Edit only. Replaces the three lowland islands with sculpted, continuous terrain.
-- Original terrain and prior study surfaces are retained in ServerStorage.
local Assets=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local V=Vector3.new
local world=workspace:FindFirstChild("HorizonLandscape_10_18")
assert(world and not Storage:FindFirstChild("HorizonRebuildBackup21") and not Storage:FindFirstChild("HorizonRebuildStage21"),"Missing map or rebuild already exists")
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local function folder(p:Instance,n:string):Folder local f=Instance.new("Folder");f.Name=n;f.Parent=p;return f end
type Lobe={number} -- x, z, radius X, radius Z
type Ridge={number} -- x, z, length, width, height, angle
type Island={name:string,root:Instance,lo:Vector2,hi:Vector2,lobes:{Lobe},ridges:{Ridge},grass:Color3,rock:Color3}
local specs:{Island}={
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,lo=Vector2.new(-280,-880),hi=Vector2.new(1040,-130),
  lobes={{350,-400,610,215},{-35,-555,170,175},{270,-585,200,215},{590,-565,205,185},{825,-490,150,155}},
  ridges={{-85,-560,105,68,24,-.28},{30,-620,135,80,37,.18},{170,-650,145,84,43,-.12},
   {310,-678,145,92,49,.16},{450,-650,145,85,39,-.21},{580,-640,145,88,46,.12},
   {715,-602,130,84,35,-.26},{845,-545,105,72,25,-.42},{-170,-410,70,70,12,.3},{925,-390,70,65,12,-.5}},
  grass=Color3.fromRGB(108,139,76),rock=Color3.fromRGB(119,123,103)},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,lo=Vector2.new(-1190,-1720),hi=Vector2.new(-510,-1080),
  lobes={{-850,-1390,235,205},{-920,-1510,155,165},{-750,-1290,155,145}},
  ridges={{-1000,-1460,110,65,29,.7},{-935,-1545,125,75,39,.25},{-825,-1550,100,65,32,-.3},
   {-705,-1440,100,65,24,-.7},{-1025,-1330,90,55,19,.9}},
  grass=Color3.fromRGB(94,123,82),rock=Color3.fromRGB(103,114,106)},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore,lo=Vector2.new(430,-2700),hi=Vector2.new(950,-2190),
  lobes={{690,-2450,190,185},{620,-2540,125,125},{790,-2390,120,135}},
  ridges={{570,-2510,95,58,17,.5},{660,-2550,100,62,21,.15},{765,-2495,100,65,16,-.4},
   {820,-2405,75,52,12,-.8},{585,-2375,80,52,8,.3}},
  grass=Color3.fromRGB(142,145,85),rock=Color3.fromRGB(146,132,105)},
}
local stage=folder(Storage,"HorizonRebuildStage21")
local protected:{BasePart}={}
local function addRoot(r:Instance)
 if r:IsA("BasePart") then table.insert(protected,r) end
 for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(protected,p) end end
end
for _,r in {workspace.SunnyIsland,workspace.LanternHarbor} do
 for _,n in {"Paths","Plots","Facilities","Docks","SpawnLocation","OldManBarnaby","RecordBoardPad","Trails","Landmarks","Arch","HarborKeeperMira"} do
  local p=r:FindFirstChild(n);if p then addRoot(p) end
 end
end
-- Keep the approved palms and pines rooted at their existing elevations.
local anchors:{{x:number,z:number,r:number}}={}
local palms=workspace.SunnyIsland.ArtDetails:FindFirstChild("CoastalPalms")
if palms then for _,g in palms:GetChildren() do
 local sum=Vector3.zero;local n=0
 for _,p in g:GetDescendants() do if p:IsA("BasePart") and p.Name=="Trunk" then sum+=p.Position;n+=1 end end
 if n>0 then table.insert(anchors,{x=sum.X/n,z=sum.Z/n,r=9}) end
end end
local pines=workspace.SunnyIsland:FindFirstChild("ApprovedCoastalPines")
if pines then for _,p in pines:GetChildren() do if p:IsA("BasePart") then table.insert(anchors,{x=p.Position.X,z=p.Position.Z,r=7}) end end end
local function lobeDistance(l:Lobe,x:number,z:number):number
 local dx=(x-l[1])/l[3];local dz=(z-l[2])/l[4]
 return (1-math.sqrt(dx*dx+dz*dz))*math.min(l[3],l[4])
end
local function coast(s:Island,x:number,z:number):number
 local d=-math.huge
 for _,l in s.lobes do d=math.max(d,lobeDistance(l,x,z)) end
 return d+math.noise(x*.018,z*.018,6)*8+math.noise(x*.047,z*.047,2)*2
end
local function ridgeHeight(s:Island,x:number,z:number):number
 local total=0
 local wx=x+math.noise(x*.014,z*.014,5)*9
 local wz=z+math.noise(x*.012,z*.012,9)*11
 for _,r in s.ridges do
  local dx,dz=wx-r[1],wz-r[2];local c,a=math.cos(r[6]),math.sin(r[6])
  local u=(dx*c+dz*a)/r[3];local v=(-dx*a+dz*c)/r[4]
  local h=r[5]*math.exp(-1.65*(u*u+v*v))
  total+=h^4
 end
 return total^.25
end
type Node={p:Vector3,col:Color3,n:Vector3,d:number,h:number,slope:number}
local function rebuild(s:Island)
 local original:{Instance}={}
 if s.name=="Driftshore" then
  for _,p in s.root:GetDescendants() do
   if p:IsA("BasePart") and (p.Name:match("^Driftshore_Land_") or p.Name:match("^Driftshore_Shore_")) then table.insert(original,p) end
  end
 else table.insert(original,s.root) end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=original
 -- Spatial bins keep clearance checks local to the gameplay footprints.
 local bins:{[string]:{BasePart}}={}
 local function key(x:number,z:number):string return math.floor(x/32)..":"..math.floor(z/32) end
 for _,p in protected do
  local cf,sz=p.CFrame,p.Size
  local e=cf.RightVector:Abs()*sz.X/2+cf.UpVector:Abs()*sz.Y/2+cf.LookVector:Abs()*sz.Z/2
  if p.Position.X+e.X+36>=s.lo.X and p.Position.X-e.X-36<=s.hi.X and p.Position.Z+e.Z+36>=s.lo.Y and p.Position.Z-e.Z-36<=s.hi.Y then
   for bx=math.floor((p.Position.X-e.X-36)/32),math.floor((p.Position.X+e.X+36)/32) do
    for bz=math.floor((p.Position.Z-e.Z-36)/32),math.floor((p.Position.Z+e.Z+36)/32) do
     local k=bx..":"..bz;bins[k]=bins[k] or {};table.insert(bins[k],p)
    end
   end
  end
 end
 local function clearance(x:number,z:number):number
  local d=50
  for _,p in bins[key(x,z)] or {} do
   local cf,sz=p.CFrame,p.Size
   local e=cf.RightVector:Abs()*sz.X/2+cf.UpVector:Abs()*sz.Y/2+cf.LookVector:Abs()*sz.Z/2
   local dx=math.max(0,math.abs(x-p.Position.X)-e.X)
   local dz=math.max(0,math.abs(z-p.Position.Z)-e.Z)
   d=math.min(d,math.sqrt(dx*dx+dz*dz))
  end
  if s.name=="SunnyIsland" then
   for _,a in anchors do d=math.min(d,math.max(0,Vector2.new(x-a.x,z-a.z).Magnitude-a.r)) end
  end
  return d
 end
 local step=6
 local x0=math.floor(s.lo.X/step)*step;local z0=math.floor(s.lo.Y/step)*step
 local nx=math.ceil((s.hi.X-x0)/step);local nz=math.ceil((s.hi.Y-z0)/step)
 local grid:{[number]:{[number]:Node}}={}
 for i=0,nx do
  grid[i]={}
  for j=0,nz do
   local x,z=x0+i*step,z0+j*step
   local d=coast(s,x,z)
   local clear=clearance(x,z)
   local keep=1-smooth((clear-2)/30)
   local hit=if keep>0 then workspace:Raycast(V(x,360,z),V(0,-520,0),rp) else nil
   if hit and hit.Position.Y>.5 then d=math.max(d,10*keep) end
   local shore=smooth((d+28)/38)
   local y=-18+20.8*shore
   local inland=smooth((d-9)/38)
   local relief=ridgeHeight(s,x,z)
   local rolling=(1.3+2.5*math.noise(x*.009,z*.009,3)+.55*math.noise(x*.031,z*.031,4))
   y+=(relief+math.max(0,rolling))*inland
   if hit then y=y*(1-keep)+hit.Position.Y*keep end
   local beach=Color3.fromRGB(198,177,134)
   local wet=Color3.fromRGB(151,137,105)
   local g=s.grass:Lerp(Color3.fromRGB(135,151,88),math.clamp(.15+math.noise(x*.022,z*.022,7)*.25,0,.4))
   local col=wet:Lerp(beach,smooth((y+3)/5)):Lerp(g,smooth((d-8)/17))
   grid[i][j]={p=V(x,y,z),col=col,n=Vector3.yAxis,d=d,h=y,slope=0}
  end
  if i%12==0 then task.wait() end
 end
 for i=0,nx do for j=0,nz do
  local l=grid[math.max(0,i-1)][j].p;local r=grid[math.min(nx,i+1)][j].p
  local b=grid[i][math.max(0,j-1)].p;local f=grid[i][math.min(nz,j+1)].p
  local dx=(r.Y-l.Y)/math.max(step,r.X-l.X);local dz=(f.Y-b.Y)/math.max(step,f.Z-b.Z)
  local n=V(-dx,1,-dz).Unit
  local node=grid[i][j];node.n=n;node.slope=math.sqrt(dx*dx+dz*dz)
  local rock=smooth((node.slope-.38)/.52)*smooth((node.h-6)/12)
  node.col=node.col:Lerp(s.rock,rock*.88)
 end end
 local dest=folder(stage,s.name)
 local count=0
 for ti=0,nx-1,12 do for tj=0,nz-1,12 do
  for kind=1,3 do
   local m=Assets:CreateEditableMesh();assert(m,"Editable mesh allocation failed")
   local ids:{[Node]:number}={};local cols:{[Node]:number}={};local norms:{[Node]:number}={}
   local origin=V(x0+ti*step,0,z0+tj*step)
   local faces=0
   local function vertex(n:Node):number
    if not ids[n] then
     ids[n]=m:AddVertex(n.p-origin);cols[n]=m:AddColor(n.col,1);norms[n]=m:AddNormal(n.n)
    end
    return ids[n]
   end
   local function tri(a:Node,b:Node,c:Node)
    local d=(a.d+b.d+c.d)/3;local y=(a.h+b.h+c.h)/3;local slope=(a.slope+b.slope+c.slope)/3
    if d< -37 then return end
    local which=if d<15 then 2 elseif slope>.63 and y>11 then 3 else 1
    if which~=kind then return end
    local va,vb,vc=vertex(a),vertex(b),vertex(c)
    local f=m:AddTriangle(va,vb,vc)
    m:SetFaceColors(f,{cols[a],cols[b],cols[c]})
    m:SetFaceNormals(f,{norms[a],norms[b],norms[c]})
    faces+=1
   end
   for i=ti,math.min(ti+11,nx-1) do for j=tj,math.min(tj+11,nz-1) do
    local a,b,c,d=grid[i][j],grid[i+1][j],grid[i+1][j+1],grid[i][j+1]
    if (i+j)%2==0 then tri(a,c,b);tri(a,d,c) else tri(a,d,b);tri(b,d,c) end
   end end
   if faces>0 then
    local result,content=Assets:CreateDataModelContentAsync(Content.fromObject(m))
    assert(result==Enum.CreateContentResult.Success,"Could not store terrain")
    local p=Assets:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Default})
    p.Name=({"Meadow","Sand","Rock"})[kind].."_"..ti.."_"..tj
    p.CFrame=CFrame.new(origin);p.Color=Color3.new(1,1,1)
    p.Material=({Enum.Material.Grass,Enum.Material.Sand,Enum.Material.Slate})[kind]
    p.Anchored=true;p.CanTouch=false;p.Parent=dest;count+=1
   end
   m:Destroy()
  end
  task.wait()
 end end
 return count
end
local counts={}
for _,s in specs do counts[s.name]=rebuild(s);task.wait() end
-- Swap only after all three islands have been generated successfully.
local backup=folder(Storage,"HorizonRebuildBackup21")
local prior=folder(backup,"PreviousSurfaces")
for _,s in specs do
 local hold=folder(backup,s.name)
 if s.name=="Driftshore" then
  for _,p in s.root:GetDescendants() do
   if p:IsA("BasePart") and (p.Name:match("^Driftshore_Land_") or p.Name:match("^Driftshore_Shore_")) then p.Parent=hold end
  end
 else
  for _,p in s.root:GetChildren() do p.Parent=hold end
 end
 local oldLayer=world:FindFirstChild(s.name)
 if oldLayer then
  local f=folder(prior,s.name)
  for _,p in oldLayer:GetChildren() do
   if p.Name:match("^Ground_") or p.Name:match("^Beach19_") or p.Name:match("^Beach18_") then p.Parent=f end
  end
 end
 local generated=stage:FindFirstChild(s.name) :: Folder
 local target=if s.name=="Driftshore" then folder(s.root,"RebuiltTerrain21") else s.root
 for _,p in generated:GetChildren() do p.Parent=target end
 task.wait()
end
stage:Destroy()
return {tiles=counts,backup=backup:GetFullName()}

