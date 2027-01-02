--!strict
-- Studio Edit only. Replaces the three lowland islands with sculpted, continuous terrain.
-- Original terrain and prior study surfaces are retained in ServerStorage.
local Assets=game:GetService("AssetService")
local Storage=game:GetService("ServerStorage")
local V=Vector3.new
local world=workspace:FindFirstChild("HorizonLandscape_10_18")
assert(world and not Storage:FindFirstChild("HorizonRebuildBackup22") and not Storage:FindFirstChild("HorizonRebuildStage22"),"Missing map or rebuild already exists")
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local function folder(p:Instance,n:string):Folder local f=Instance.new("Folder");f.Name=n;f.Parent=p;return f end
type Lobe={number} -- x, z, radius X, radius Z
type Ridge={number} -- x, z, length, width, height, angle
type Island={name:string,root:Instance,lo:Vector2,hi:Vector2,lobes:{Lobe},ridges:{Ridge},grass:Color3,rock:Color3}
local specs:{Island}={
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,lo=Vector2.new(-340,-820),hi=Vector2.new(1080,220),
  lobes={{350,-465,670,285},{320,-125,620,310}},ridges={},
  grass=Color3.fromRGB(107,136,75),rock=Color3.fromRGB(118,122,107)},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,lo=Vector2.new(-1250,-1740),hi=Vector2.new(-500,-1030),
  lobes={{-850,-1390,245,220},{-1030,-1410,145,195}},ridges={},
  grass=Color3.fromRGB(95,120,81),rock=Color3.fromRGB(100,111,105)},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore.RebuiltTerrain21,lo=Vector2.new(350,-2720),hi=Vector2.new(980,-2150),
  lobes={{690,-2450,205,185},{520,-2460,130,150}},ridges={},
  grass=Color3.fromRGB(143,143,88),rock=Color3.fromRGB(144,133,108)},
}
local stage=folder(Storage,"HorizonRebuildStage22")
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
-- Gameplay remains level around its existing footprints. Vegetation is reseated later.
for _,p in workspace.OuterWaters.Driftshore:GetDescendants() do
 if p:IsA("BasePart") and (p.Name:find("Dock") or p.Name:find("Pad") or p.Name=="Floor" or p.Name=="Board") then table.insert(protected,p) end
end
local function lobeDistance(l:Lobe,x:number,z:number):number
 local dx=(x-l[1])/l[3];local dz=(z-l[2])/l[4]
 return (1-math.sqrt(dx*dx+dz*dz))*math.min(l[3],l[4])
end
local function coast(s:Island,x:number,z:number):number
 local d=-math.huge
 for _,l in s.lobes do
  local v=lobeDistance(l,x,z)
  if d==-math.huge then d=v else
   local blend=math.max(0,32-math.abs(d-v))/32
   d=math.max(d,v)+blend*blend*8
  end
 end
 return d+math.noise(x*.009,z*.009,6)*5+math.noise(x*.027,z*.027,2)*1.4
end
-- Control points describe a continuous crest and its valleys.
local sunnyCrest={{-300,-125,18},{-205,-75,65},{-105,-35,104},{-15,-20,76},
 {90,5,132},{205,10,91},{310,30,150},{415,22,104},{520,10,133},
 {630,-5,88},{735,-25,119},{840,-55,82},{940,-115,37},{1020,-160,10}}
local function crestAt(points:{{number}},u:number):(number,number)
 if u<=points[1][1] then return points[1][2],points[1][3] end
 for i=1,#points-1 do
  local a,b=points[i],points[i+1]
  if u<=b[1] then
   local t=smooth((u-a[1])/(b[1]-a[1]))
   return a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t
  end
 end
 local q=points[#points];return q[2],q[3]
end
local harborCrest={{-1660,-1010,10},{-1570,-1080,55},{-1480,-1100,76},{-1390,-1080,55},
 {-1290,-1055,83},{-1190,-1000,48},{-1110,-960,10}}
local driftCrest={{-2680,510,9},{-2600,460,27},{-2510,445,42},{-2420,455,31},{-2320,490,23},{-2230,550,7}}
local function ridgeHeight(s:Island,x:number,z:number):number
 if s.name=="SunnyIsland" then
  local crest,h=crestAt(sunnyCrest,x)
  local dz=z-crest-math.noise(x*.018,z*.012,5)*7
  local width=if dz<0 then 125 else 100
  local main=h*math.exp(-1.35*(dz/width)^2)
  -- Lower spurs run down the back slope toward the plots.
  local spur=0
  for _,r in {{-100,-205,15},{90,-175,23},{310,-160,25},{520,-180,20},{740,-200,22},{890,-225,12}} do
   local u=(x-r[1]-(z-r[2])*.35)/55;local v=(z-r[2])/90
   spur=math.max(spur,r[3]*math.exp(-1.5*(u*u+v*v)))
  end
  local erosion=1+math.noise(x*.018+z*.007,z*.014,11)*.10+math.noise(x*.042,z*.03,7)*.025
  return (main+spur)*erosion*smooth((z+390)/125)
 end
 local crest,h=crestAt(if s.name=="LanternHarbor" then harborCrest else driftCrest,z)
 local dx=x-crest-math.noise(x*.016,z*.018,4)*5
 local v=h*math.exp(-1.4*(dx/(if s.name=="LanternHarbor" then 92 else 72))^2)
 local gate=if s.name=="LanternHarbor" then smooth((-x-885)/105) else smooth((650-x)/100)
 return v*gate*(1+math.noise(x*.025,z*.019,5)*.08)
end
type Node={p:Vector3,col:Color3,n:Vector3,d:number,h:number,slope:number}
local function rebuild(s:Island)
 local prior=Storage.HorizonRebuildBackup21:FindFirstChild(s.name)
 assert(prior,"Original ground missing")
 local original:{Instance}={prior}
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
  return d
 end
 local step=4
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
   local rolling=math.max(0,.35+.35*math.noise(x*.018,z*.018,3))
   y+=(relief+rolling)*inland
   local level=if s.name=="SunnyIsland" then 2.8 else (if hit then hit.Position.Y else 2.8)
   y=y*(1-keep)+level*keep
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
 for ti=0,nx-1,18 do for tj=0,nz-1,18 do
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
   for i=ti,math.min(ti+17,nx-1) do for j=tj,math.min(tj+17,nz-1) do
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
-- Replace current surfaces only after all new terrain has been generated.
local backup=folder(Storage,"HorizonRebuildBackup22")
for _,s in specs do
 local hold=folder(backup,s.name)
 for _,p in s.root:GetChildren() do p.Parent=hold end
 local generated=stage:FindFirstChild(s.name) :: Folder
 for _,p in generated:GetChildren() do p.Parent=s.root end
 task.wait()
end
stage:Destroy()
return {tiles=counts,backup=backup:GetFullName()}

