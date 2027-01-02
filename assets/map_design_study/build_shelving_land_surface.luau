--!strict
-- Studio Edit. Build one replacement land surface in ServerStorage.
local target = "SunnyIsland" -- SunnyIsland, LanternHarbor, or Driftshore
local A = game:GetService("AssetService")
local S = game:GetService("ServerStorage")
local specs = {
 SunnyIsland = {root=workspace:FindFirstChild("ApprovedTerrainSampling") or workspace.SunnyIsland.Terrain, owner=workspace.SunnyIsland,
  x0=-500,x1=1250,z0=-1000,z1=85,step=10, ridge=3.5},
 LanternHarbor = {root=workspace.LanternHarbor.Terrain, owner=workspace.LanternHarbor,
  x0=-1580,x1=-180,z0=-2060,z1=-710,step=10, ridge=5},
 Driftshore = {root=workspace.OuterWaters.Driftshore.RebuiltTerrain21, owner=workspace.OuterWaters.Driftshore,
  x0=30,x1=1300,z0=-3040,z1=-1830,step=10, ridge=3.5},
}
local c = assert(specs[target], "Unknown island")

local stage=workspace:FindFirstChild("CoastLandCandidates") or Instance.new("Folder")
stage.Name="CoastLandCandidates";stage.Parent=workspace
assert(not stage:FindFirstChild(target),"Candidate already exists")
local folder=Instance.new("Folder");folder.Name=target;folder.Parent=stage
local rp=RaycastParams.new()
rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={c.root}
local floorParams=RaycastParams.new()
floorParams.FilterType=Enum.RaycastFilterType.Include;floorParams.FilterDescendantsInstances={workspace.Seabed}
local dockCuts:{BasePart}={}
local dockRoot=c.owner:FindFirstChild("Docks") or c.owner
for _,p in dockRoot:GetDescendants() do
 if p:IsA("BasePart") and p.Position.Y>1 and p.Position.Y<4
  and (p.Name:find("Deck") or p.Name:find("Gangway") or p.Name=="DriftshoreDock" or p.Name=="Quay_3" or p.Name=="BoatDock") then
  table.insert(dockCuts,p)
 end
end
local function dockGrade(x:number,z:number,y:number):number
 for _,p in dockCuts do
  local v=p.CFrame:PointToObjectSpace(Vector3.new(x,p.Position.Y,z))
  local dx=math.max(0,math.abs(v.X)-p.Size.X/2-1)
  local dz=math.max(0,math.abs(v.Z)-p.Size.Z/2-1)
  local t=math.clamp(math.sqrt(dx*dx+dz*dz)/14,0,1)
  local influence=1-t*t*(3-2*t)
  local level=p.Position.Y-p.Size.Y/2-.55
  y+=math.min(0,level-y)*influence
 end
 return y
end
local nx=math.ceil((c.x1-c.x0)/c.step)
local nz=math.ceil((c.z1-c.z0)/c.step)
local step=c.step
type Cell={land:boolean,dl:number,dw:number,d:number}
local cells:{[number]:{[number]:Cell}}={}
-- Original Sunny Island spatial proposal, translated to the live world frame.
local coastControls={
 {201.7,-691},{275,-636},{375,-619.5},{475,-636},{548.3,-691},{615,-658},
 {668.3,-603},{761.7,-564.5},{841.7,-520.5},{915,-465.5},{948.3,-405},
 {908.3,-273},{801.7,-234.5},{641.7,-229},{521.7,-240},{468.3,-251},
 {375,-212.5},{281.7,-251},{228.3,-240},{81.7,-229},{-51.7,-234.5},
 {-158.3,-273},{-198.3,-405},{-165,-465.5},{-51.7,-520.5},{81.7,-570},{135,-658},
}
local coast={}
for i=1,#coastControls do
 local a=coastControls[(i-2)%#coastControls+1]
 local b=coastControls[i]
 local d=coastControls[i%#coastControls+1]
 local e=coastControls[(i+1)%#coastControls+1]
 for k=0,5 do
  local t=k/6
  local function curve(j:number):number
   return .5*((2*b[j])+(-a[j]+d[j])*t+(2*a[j]-5*b[j]+4*d[j]-e[j])*t*t
    +(-a[j]+3*b[j]-3*d[j]+e[j])*t*t*t)
  end
  table.insert(coast,{curve(1),curve(2)})
 end
end
local function sunnyDistance(x:number,z:number):number
 local inside=false;local best=math.huge
 for i=1,#coast do
  local a,b=coast[i],coast[i%#coast+1]
  if (a[2]>z)~=(b[2]>z) and x<(b[1]-a[1])*(z-a[2])/(b[2]-a[2])+a[1] then inside=not inside end
  local dx,dz=b[1]-a[1],b[2]-a[2]
  local t=math.clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
  best=math.min(best,(x-a[1]-t*dx)^2+(z-a[2]-t*dz)^2)
 end
 return (if inside then 1 else -1)*math.sqrt(best)
  +math.noise(x*.035,z*.035,4)*2+math.noise(x*.09,z*.09,2)*.6
end
for i=0,nx do
 cells[i]={}
 for j=0,nz do
  local x,z=c.x0+i*step,c.z0+j*step
  local d=if target=="SunnyIsland" then sunnyDistance(x,z) else 0
  local hit=if target~="SunnyIsland" then workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-500,0),rp) else nil
  local land=if target=="SunnyIsland" then d>=0 else hit~=nil and hit.Position.Y>=0
  cells[i][j]={land=land,dl=if land then 0 else 1e6,dw=if land then 1e6 else 0,d=d}
 end
 if i%20==0 then task.wait() end
end
local function relax(i:number,j:number,di:number,dj:number,cost:number)
 local b=cells[i+di] and cells[i+di][j+dj]
 if not b then return end
 local a=cells[i][j]
 a.dl=math.min(a.dl,b.dl+cost);a.dw=math.min(a.dw,b.dw+cost)
end
for i=0,nx do
 for j=0,nz do
  relax(i,j,-1,0,step);relax(i,j,0,-1,step)
  relax(i,j,-1,-1,step*1.4142);relax(i,j,-1,1,step*1.4142)
 end
end
for i=nx,0,-1 do
 for j=nz,0,-1 do
  relax(i,j,1,0,step);relax(i,j,0,1,step)
  relax(i,j,1,1,step*1.4142);relax(i,j,1,-1,step*1.4142)
 end
end
if target~="SunnyIsland" then
for i=0,nx do for j=0,nz do
 local a=cells[i][j]
 a.d=if a.land then a.dw-step*.5 else -a.dl+step*.5
end end
end
for _=1,2 do
 local nextD:{[number]:{[number]:number}}={}
 for i=0,nx do
  nextD[i]={}
  for j=0,nz do
   local sum,weight=0,0
   for di=-1,1 do for dj=-1,1 do
    local b=cells[i+di] and cells[i+di][j+dj]
    if b then local w=if di==0 and dj==0 then 4 else 1;sum+=b.d*w;weight+=w end
   end end
   nextD[i][j]=sum/weight
  end
 end
 for i=0,nx do for j=0,nz do cells[i][j].d=nextD[i][j] end end
end
local function smooth(t:number):number
 t=math.clamp(t,0,1);return t*t*(3-2*t)
end
-- Keep the grade near existing paths, pads and buildings.
type Box={x:number,z:number,ex:number,ez:number}
local bins:{[string]:{Box}}={}
local function key(x:number,z:number):string return math.floor(x/32)..":"..math.floor(z/32) end
local function protect(p:BasePart)
 if p.Position.Y>8 or p.Position.Y<0 then return end
 local cf,s=p.CFrame,p.Size
 local e=cf.RightVector:Abs()*s.X/2+cf.UpVector:Abs()*s.Y/2+cf.LookVector:Abs()*s.Z/2
 local b={x=p.Position.X,z=p.Position.Z,ex=e.X,ez=e.Z}
 for i=math.floor((b.x-b.ex-32)/32),math.floor((b.x+b.ex+32)/32) do
  for j=math.floor((b.z-b.ez-32)/32),math.floor((b.z+b.ez+32)/32) do
   local k=i..":"..j;bins[k]=bins[k] or {};table.insert(bins[k],b)
  end
 end
end
for _,name in {"Paths","Plots","Facilities","Trails","OldManBarnaby","RecordBoardPad","HarborKeeperMira","Driftshore_ShopPad"} do
 local r=c.owner:FindFirstChild(name)
 if r then
  if r:IsA("BasePart") then protect(r) end
  for _,p in r:GetDescendants() do if p:IsA("BasePart") then protect(p) end end
 end
end
local function grade(x:number,z:number):number
 local f=1
 for _,b in bins[key(x,z)] or {} do
  local dx=math.max(0,math.abs(x-b.x)-b.ex)
  local dz=math.max(0,math.abs(z-b.z)-b.ez)
  f=math.min(f,smooth((math.sqrt(dx*dx+dz*dz)-5)/25))
 end
 return f
end
local wet=Color3.fromRGB(143,130,99)
local sand=Color3.fromRGB(200,180,138)
local grassA=Color3.fromRGB(102,130,72)
local grassB=Color3.fromRGB(143,157,89)
local shallow=Color3.fromRGB(64,142,144)
local function node(i:number,j:number)
 local x,z=c.x0+i*step,c.z0+j*step
 -- Shared deterministic offsets keep tile boundaries joined.
 x+=math.noise(i*.73,0,12)*step*.20
 z+=math.noise(0,j*.73,27)*step*.20
 local d=cells[i][j].d
 local inland=smooth((d-8)/22)
 local rolling=1.4+math.noise(x*.012,z*.012,7)*1.5+math.noise(x*.04,z*.04,11)*.55
 local ridge=if target=="SunnyIsland" then
  c.ridge*math.exp(-((x-400)/95)^2-((z+260)/55)^2)
  elseif target=="LanternHarbor" then
  c.ridge*math.exp(-((x+1080+math.sin(z*.014)*15)/65)^2)*(.7+.3*math.cos(z*.012))
  else c.ridge*math.exp(-((x-485+math.sin(z*.02)*10)/45)^2)
 local gradeWeight=grade(x,z)
 local y=-8*(1-smooth((d+52)/52))+2.7*smooth(d/30)
  +inland*((rolling-1.4)*.45+ridge)*gradeWeight
  y+=(2.55-y)*(1-gradeWeight)*smooth((d-10)/20)
 if d<0 then local u=-d;y=-.11*u-.001*u*u end
 y=dockGrade(x,z,y)
 if target=="LanternHarbor" then
  local channel=smooth((x+660)/25)*(1-smooth((x+590)/25))*(1-smooth((math.abs(z+1365)-10)/28))
  y+=math.min(0,-4-y)*channel
 end
 local floor=workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-200,0),floorParams)
 local floorY=if floor then floor.Position.Y else -95
 if d<0 then
  y=math.max(floorY-.6,y+(floorY-.6-y)*smooth((-d-140)/60))
 end
 local v=math.clamp(.45+math.noise(x*.026,z*.026,8)*.65+math.noise(x*.08,z*.08,3)*.12,0,1)
 local edge=math.noise(x*.035,z*.035,3)*3
 local col=wet:Lerp(sand,smooth((d+15)/30)):Lerp(grassA:Lerp(grassB,v),smooth((d-2+edge)/34))
 local bottom=Color3.fromRGB(157,145,109):Lerp(Color3.fromRGB(105,124,111),smooth((-floorY-12)/28))
 bottom=bottom:Lerp(shallow,(1-smooth((math.max(0,-d)-12)/30))*.65)
 col=col:Lerp(bottom,smooth((-d-30)/46))
 return {p=Vector3.new(x,y,z),col=col,d=d}
end
local nodes={}
for i=0,nx do
 nodes[i]={}
 for j=0,nz do nodes[i][j]=node(i,j) end
 if i%25==0 then task.wait() end
end

-- The visible surface is baked into native wedge parts so it survives a place reload.
local count=0
local thickness=.12
type Vertex={p:Vector3,col:Color3,d:number}
local function fullTriangle(a:Vertex,b:Vertex,c:Vertex)
 local normal=(c.p-a.p):Cross(b.p-a.p)
 if normal.Magnitude<.01 then return end
 normal=normal.Unit
 if normal.Y<0 then normal=-normal end
 local col=Color3.new((a.col.R+b.col.R+c.col.R)/3,(a.col.G+b.col.G+c.col.G)/3,(a.col.B+b.col.B+c.col.B)/3)
 local function quant(v:number):number return math.clamp(math.round(v*255/4)*4/255,0,1) end
 col=Color3.new(quant(col.R),quant(col.G),quant(col.B))
 local ap,bp,cp=a.p,b.p,c.p
 local ab,ac,bc=(bp-ap).Magnitude,(cp-ap).Magnitude,(cp-bp).Magnitude
 if ab>ac and ab>bc then cp,ap=ap,cp elseif ac>bc and ac>ab then ap,bp=bp,ap end
 local right=(cp-ap):Cross(bp-ap).Unit
 local back=(cp-bp).Unit
 local up=back:Cross(right).Unit
 local height=math.abs((ap-bp):Dot(up))
 if height<.05 then return end
 local function make(width:number,center:Vector3,r:Vector3,u:Vector3,bk:Vector3)
  if width<.05 then return end
  local p=Instance.new("WedgePart")
  p.Name="GroundFacet"
  p.Size=Vector3.new(thickness,height+.22,width+.22)
  p.CFrame=CFrame.fromMatrix(center-normal*thickness/2,r,u,bk)
  p.Color=col;p.Material=Enum.Material.Plastic;p.Anchored=true
  p.CanTouch=false;p.CastShadow=false;p.Parent=folder
  count+=1
 end
 make(math.abs((bp-ap):Dot(back)),(ap+bp)/2,right,up,back)
 make(math.abs((cp-ap):Dot(back)),(ap+cp)/2,-right,up,-back)
end

-- Use a single native wedge for nearly right triangles. Retain the exact
-- two-wedge construction wherever a slope would leave a visible seam.
local function triangle(a:Vertex,b:Vertex,c:Vertex)
 local vs={a,b,c}
 local corner=1;local error=math.huge
 for i=1,3 do
  local u=vs[i%3+1].p-vs[i].p
  local v=vs[(i+1)%3+1].p-vs[i].p
  if u.Magnitude<.05 or v.Magnitude<.05 then return end
  local e=math.abs(u.Unit:Dot(v.Unit))
  if e<error then corner=i;error=e end
 end
 if error>.006 then fullTriangle(a,b,c);return end
 local base=vs[corner].p
 local top=vs[corner%3+1].p
 local foot=vs[(corner+1)%3+1].p
 local up=(top-base).Unit
 local back=(base-foot)-up*((base-foot):Dot(up))
 if back.Magnitude<.05 then return end
 back=back.Unit
 local right=up:Cross(back).Unit
 if right.Y<0 then
  top,foot=foot,top
  up=(top-base).Unit
  back=((base-foot)-up*((base-foot):Dot(up))).Unit
  right=up:Cross(back).Unit
 end
 local h=(top-base).Magnitude
 local w=(base-foot):Dot(back)
 if h<.05 or w<.05 then return end
 local col=Color3.new((a.col.R+b.col.R+c.col.R)/3,(a.col.G+b.col.G+c.col.G)/3,(a.col.B+b.col.B+c.col.B)/3)
 local function q(v:number):number return math.clamp(math.round(v*255/4)*4/255,0,1) end
 local p=Instance.new("WedgePart")
 p.Name="GroundFacet"
 p.Size=Vector3.new(.12,h+.235,w+.235)
 p.CFrame=CFrame.fromMatrix(base+up*h/2-back*w/2-right*.06,right,up,back)
 p.Color=Color3.new(q(col.R),q(col.G),q(col.B));p.Material=Enum.Material.Plastic
 p.Anchored=true;p.CanTouch=false;p.CastShadow=false;p.Parent=folder
 count+=1
end

local stride=1
for i=0,nx-1,stride do
 for j=0,nz-1,stride do
  local ei,ej=math.min(i+stride,nx),math.min(j+stride,nz)
  if (nodes[i][j].d+nodes[ei][ej].d)*.5 < -205 then continue end
  local a,b,c,d=nodes[i][j],nodes[ei][j],nodes[ei][ej],nodes[i][ej]
  if (i/stride+j/stride)%2==0 then triangle(a,b,c);triangle(a,c,d)
  else triangle(a,b,d);triangle(b,c,d) end
 end
 if i%8==0 then task.wait() end
end
return {target=target,wedges=count,stage=folder:GetFullName()}



