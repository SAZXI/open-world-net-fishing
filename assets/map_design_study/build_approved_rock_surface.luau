--!strict
-- Studio Edit. Build the two rocky islands' shore surfaces without changing the cave or pillars.
local target="DeepRift"
local A=game:GetService("AssetService")
local S=game:GetService("ServerStorage")
local roots=workspace.OuterWaters
local cfg={
 DeepRift={root=roots.DeepReef,x0=-950,x1=-700,z0=-4150,z1=-3950,step=2.5},
 SunkenReach={root=roots.SunkenReach,x0=990,x1=1420,z0=-5840,z1=-5430,step=4},
}
local c=assert(cfg[target])
local source:{Instance}={}
for _,p in c.root:GetDescendants() do
 if not p:IsA("BasePart") then continue end
 local n=p.Name
 if (target=="DeepRift" and (n:match("^DeepRift_Land_") or n:match("^DeepRift_Shore_")))
  or (target=="SunkenReach" and (n:match("^SunkenReach_Apron_") or n:match("^SunkenReach_Landing_"))) then
  table.insert(source,p)
 end
end
assert(#source>30,"Missing original shore")
local stage=S:FindFirstChild("ApprovedRockStage") or Instance.new("Folder")
stage.Name="ApprovedRockStage";stage.Parent=S
assert(not stage:FindFirstChild(target))
local out=Instance.new("Folder");out.Name=target;out.Parent=stage
local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=source
local nx=math.ceil((c.x1-c.x0)/c.step)
local nz=math.ceil((c.z1-c.z0)/c.step)
type Cell={y:number,land:boolean,dl:number,dw:number,d:number}
local g:{[number]:{[number]:Cell}}={}
for i=0,nx do
 g[i]={}
 for j=0,nz do
  local h=workspace:Raycast(Vector3.new(c.x0+i*c.step,380,c.z0+j*c.step),Vector3.new(0,-450,0),rp)
  local y=if h then h.Position.Y else -22
  local land=y>=0
  g[i][j]={y=y,land=land,dl=if land then 0 else 1e6,dw=if land then 1e6 else 0,d=0}
 end
 if i%30==0 then task.wait() end
end
local function relax(i:number,j:number,di:number,dj:number,k:number)
 local b=g[i+di] and g[i+di][j+dj]
 if b then local a=g[i][j];a.dl=math.min(a.dl,b.dl+k);a.dw=math.min(a.dw,b.dw+k) end
end
local s=c.step
for i=0,nx do for j=0,nz do
 relax(i,j,-1,0,s);relax(i,j,0,-1,s);relax(i,j,-1,-1,s*1.4142);relax(i,j,-1,1,s*1.4142)
end end
for i=nx,0,-1 do for j=nz,0,-1 do
 relax(i,j,1,0,s);relax(i,j,0,1,s);relax(i,j,1,1,s*1.4142);relax(i,j,1,-1,s*1.4142)
end end
for i=0,nx do for j=0,nz do
 local a=g[i][j];a.d=if a.land then a.dw-s*.5 else -a.dl+s*.5
end end
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local dark=Color3.fromRGB(74,94,98)
local rock=Color3.fromRGB(117,130,122)
local light=Color3.fromRGB(156,151,125)
local wet=Color3.fromRGB(108,120,109)
local shallow=Color3.fromRGB(64,142,144)
local nodes={}
for i=0,nx do
 nodes[i]={}
 for j=0,nz do
  local x,z=c.x0+i*s,c.z0+j*s
  local a=g[i][j];local d=a.d
  local sum,w=0,0
  for u=-1,1 do for v=-1,1 do
   local b=g[i+u] and g[i+u][j+v]
   if b then local k=if u==0 and v==0 then 4 else 1;sum+=math.max(0,b.y-3)*k;w+=k end
  end end
  local y=-10+12.8*smooth((d+18)/29)+smooth((d-8)/16)*sum/w*.8
  local v=math.clamp(.5+math.noise(x*.035,z*.035,5)*.55,0,1)
  local col=dark:Lerp(rock,v):Lerp(light,smooth((y-7)/12)*.55)
  col=wet:Lerp(col,smooth((d+1)/13)):Lerp(shallow,smooth((-d-5)/16))
  nodes[i][j]={p=Vector3.new(x,y,z),col=col,d=d}
 end
end
local count=0
for ti=0,nx-1,24 do for tj=0,nz-1,24 do
 local m=A:CreateEditableMesh();assert(m)
 local origin=Vector3.new(c.x0+ti*s,0,c.z0+tj*s)
 local cache={}
 local function get(i:number,j:number)
  local k=i..":"..j
  if cache[k] then return cache[k] end
  local n=nodes[i][j];local v={id=m:AddVertex(n.p-origin),col=m:AddColor(n.col,1),p=n.p}
  cache[k]=v;return v
 end
 local function tri(a,b,d)
  local f=m:AddTriangle(a.id,b.id,d.id)
  m:SetFaceColors(f,{a.col,b.col,d.col})
  local n=m:AddNormal((b.p-a.p):Cross(d.p-a.p).Unit);m:SetFaceNormals(f,{n,n,n})
 end
 for i=ti,math.min(ti+23,nx-1) do for j=tj,math.min(tj+23,nz-1) do
  if (g[i][j].d+g[i+1][j+1].d)*.5 < -20 then continue end
  local a,b,d,e=get(i,j),get(i+1,j),get(i+1,j+1),get(i,j+1)
  if (i+j)%2==0 then tri(a,d,b);tri(a,e,d) else tri(a,e,b);tri(b,e,d) end
 end end
 if next(cache) then
  local result,content=A:CreateDataModelContentAsync(Content.fromObject(m));assert(result==Enum.CreateContentResult.Success)
  local p=A:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Default})
  p.Name="RockShore_"..ti.."_"..tj;p.CFrame=CFrame.new(origin);p.Anchored=true
  p.Color=Color3.new(1,1,1);p.Material=Enum.Material.Plastic;p.CanTouch=false;p.Parent=out;count+=1
 end
 m:Destroy();task.wait()
end end
return {stage=out:GetFullName(),tiles=count,originals=#source}
