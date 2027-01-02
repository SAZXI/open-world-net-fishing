--!strict
-- Studio Edit. Smooth the broken ring while retaining the shop and landing.
local A=game:GetService("AssetService")
local S=game:GetService("ServerStorage")
assert(not S:FindFirstChild("ApprovedRiftFinal"))
local stage=Instance.new("Folder");stage.Name="ApprovedRiftFinal";stage.Parent=S
local controls={
 {-882.727,-4064},{-871.818,-4093.75},{-833.636,-4111.25},{-793.636,-4109.5},
 {-755.455,-4092},{-739.091,-4064},{-755.455,-4069.25},{-771.818,-4065.75},
 {-777.273,-4072.75},{-799.091,-4086.75},{-830,-4083.25},{-840.909,-4062.25},
 {-844.545,-4037.75},{-824.545,-4016.75},{-793.636,-4018.5},{-771.818,-4043},
 {-755.455,-4053.5},{-744.545,-4030.75},{-771.818,-4001},{-811.818,-3988.75},
 {-851.818,-3999.25},{-880.909,-4025.5},
}
local poly={}
for i=1,#controls do
 local a,b=controls[(i-2)%#controls+1],controls[i]
 local c,d=controls[i%#controls+1],controls[(i+1)%#controls+1]
 for k=0,3 do
  local t=k/4
  local function curve(j:number):number
   return .5*(2*b[j]+(-a[j]+c[j])*t+(2*a[j]-5*b[j]+4*c[j]-d[j])*t*t
    +(-a[j]+3*b[j]-3*c[j]+d[j])*t*t*t)
  end
  table.insert(poly,{curve(1),curve(2)})
 end
end
local function distance(x:number,z:number):number
 local inside=false;local best=1e9
 for i=1,#poly do
  local a,b=poly[i],poly[i%#poly+1]
  if (a[2]>z)~=(b[2]>z) and x<(b[1]-a[1])*(z-a[2])/(b[2]-a[2])+a[1] then inside=not inside end
  local dx,dz=b[1]-a[1],b[2]-a[2]
  local t=math.clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
  best=math.min(best,(x-a[1]-t*dx)^2+(z-a[2]-t*dz)^2)
 end
 return (if inside then 1 else -1)*math.sqrt(best)+math.noise(x*.12,z*.12,4)*.65
end
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local floor=RaycastParams.new();floor.FilterType=Enum.RaycastFilterType.Include;floor.FilterDescendantsInstances={workspace.Seabed}
local m=A:CreateEditableMesh();assert(m)
local nodes={}
local step=2
for i=0,125 do
 nodes[i]={}
 for j=0,130 do
  local x=-935+i*step+math.noise(i*.73,j*.73,12)*.35
  local z=-4180+j*step+math.noise(i*.73,j*.73,27)*.35
  local d=distance(x,z)
  local function hill(cx:number,cz:number,rx:number,rz:number):number
   return math.exp(-((x-cx)/rx)^2-((z-cz)/rz)^2)
  end
  local crest=1.3+4.2*hill(-824,-4100,30,15)+3.4*hill(-805,-4001,28,14)
   +2.4*hill(-869,-4053,13,27)+math.noise(x*.035,z*.035,8)*.85
  local y=-9+11.8*smooth((d+9)/13)+smooth((d-3)/7)*crest
  local shop=math.sqrt(math.max(0,math.abs(x+864)-13)^2+math.max(0,math.abs(z+4050)-13)^2)
  local dock=math.sqrt(math.max(0,math.abs(x+887.5)-23)^2+math.max(0,math.abs(z+4050)-5)^2)
  y+=(math.min(y,1.85)-y)*(1-smooth(dock/6))
  y+=(2.25-y)*(1-smooth(shop/6))
  local h=workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-200,0),floor)
  local bottom=if h then h.Position.Y else -35
  y+=(bottom-.6-y)*smooth((-d-9)/18)
  local v=math.clamp(.5+math.noise(x*.07,z*.07,6)*.6,0,1)
  local col=Color3.fromRGB(79,98,105):Lerp(Color3.fromRGB(123,137,129),v)
  col=col:Lerp(Color3.fromRGB(151,148,123),smooth((y-6)/8)*.5)
  col=Color3.fromRGB(110,119,109):Lerp(col,smooth((d+2)/7))
  col=col:Lerp(Color3.fromRGB(64,142,144),smooth((-d-8)/19)*.65)
  local pos=Vector3.new(x,y,z)
  nodes[i][j]={p=pos,d=d,id=m:AddVertex(pos),color=m:AddColor(col,1)}
 end
 if i%25==0 then task.wait() end
end
for i=0,125 do for j=0,130 do
 local dx=nodes[math.min(i+1,125)][j].p-nodes[math.max(i-1,0)][j].p
 local dz=nodes[i][math.min(j+1,130)].p-nodes[i][math.max(j-1,0)].p
 nodes[i][j].normal=dz:Cross(dx).Unit
end end
local function tri(a,b,c)
 local f=m:AddTriangle(a.id,b.id,c.id);m:SetFaceColors(f,{a.color,b.color,c.color})
 local face=(b.p-a.p):Cross(c.p-a.p).Unit
 local average=(a.normal+b.normal+c.normal).Unit
 local n=m:AddNormal((face*.45+average*.55).Unit);m:SetFaceNormals(f,{n,n,n})
end
for i=0,124 do for j=0,129 do
 local a,b,c,d=nodes[i][j],nodes[i+1][j],nodes[i+1][j+1],nodes[i][j+1]
 if (a.d+c.d)*.5< -28 then continue end
 if (i+j)%2==0 then tri(a,c,b);tri(a,d,c) else tri(a,d,b);tri(b,d,c) end
end end
local result,content=A:CreateDataModelContentAsync(Content.fromObject(m));assert(result==Enum.CreateContentResult.Success)
local p=A:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Default})
p.Name="ContinuousRiftShore";p.CFrame=CFrame.identity;p.Anchored=true;p.Color=Color3.new(1,1,1)
p.Material=Enum.Material.Plastic;p.CanTouch=false;p.Parent=stage
m:Destroy()
return {stage=stage:GetFullName()}
