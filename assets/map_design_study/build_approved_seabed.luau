--!strict
-- Studio Edit. Preserve the existing depth field while blending sediment and shore shelves.
local A=game:GetService("AssetService")
local S=game:GetService("ServerStorage")
assert(not S:FindFirstChild("ApprovedSeabedStage"))
local stage=Instance.new("Folder");stage.Name="ApprovedSeabedStage";stage.Parent=S
local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include;q.FilterDescendantsInstances={workspace.Seabed}
local shores={
 {{201.7,-691},{275,-636},{375,-619.5},{475,-636},{548.3,-691},{615,-658},{668.3,-603},{761.7,-564.5},{841.7,-520.5},{915,-465.5},{948.3,-405},{908.3,-273},{801.7,-234.5},{641.7,-229},{521.7,-240},{468.3,-251},{375,-212.5},{281.7,-251},{228.3,-240},{81.7,-229},{-51.7,-234.5},{-158.3,-273},{-198.3,-405},{-165,-465.5},{-51.7,-520.5},{81.7,-570},{135,-658}},
 {{-1030,-1405},{-1002,-1495},{-930,-1555},{-840,-1575},{-745,-1535},{-680,-1495},{-630,-1465},{-610,-1440},{-680,-1435},{-750,-1425},{-770,-1395},{-750,-1370},{-725,-1365},{-700,-1345},{-630,-1340},{-670,-1290},{-760,-1230},{-880,-1215},{-980,-1255},{-1030,-1330}},
 {{515,-2465},{565,-2540},{660,-2575},{755,-2545},{830,-2490},{845,-2410},{795,-2340},{695,-2290},{605,-2325},{550,-2370}},
 {{-883,-4064},{-872,-4094},{-834,-4111},{-794,-4110},{-755,-4092},{-739,-4064},{-756,-4069},{-772,-4066},{-777,-4073},{-799,-4087},{-830,-4083},{-841,-4062},{-845,-4038},{-825,-4017},{-794,-4019},{-772,-4043},{-755,-4054},{-745,-4031},{-772,-4001},{-812,-3989},{-852,-3999},{-881,-4026}},
 {{1010,-5655},{1055,-5750},{1135,-5810},{1185,-5745},{1235,-5795},{1325,-5740},{1390,-5645},{1340,-5570},{1295,-5500},{1205,-5465},{1115,-5500},{1040,-5560}},
}
local bounds={{-200,950,-692,-212},{-1030,-610,-1575,-1215},{515,845,-2575,-2290},{-883,-739,-4111,-3989},{1010,1390,-5810,-5465}}
local function shoreDistance(x:number,z:number):number
 local best=100
 for n,poly in shores do
  local b=bounds[n]
  if x<b[1]-90 or x>b[2]+90 or z<b[3]-90 or z>b[4]+90 then continue end
  local inside=false;local dist=1e8
  for i=1,#poly do
   local a,c=poly[i],poly[i%#poly+1]
   if (a[2]>z)~=(c[2]>z) and x<(c[1]-a[1])*(z-a[2])/(c[2]-a[2])+a[1] then inside=not inside end
   local dx,dz=c[1]-a[1],c[2]-a[2]
   local t=math.clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
   dist=math.min(dist,(x-a[1]-t*dx)^2+(z-a[2]-t*dz)^2)
  end
  best=math.min(best,if inside then 0 else math.sqrt(dist))
 end
 return best
end
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local sand=Color3.fromRGB(157,145,109)
local silt=Color3.fromRGB(105,124,111)
local deep=Color3.fromRGB(71,98,106)
local shallow=Color3.fromRGB(64,142,144)
local step=37.5
local nx,nz=160,192
local nodes={}
for i=0,nx do
 nodes[i]={}
 for j=0,nz do
  local x,z=-1950+i*step,-6780+j*step
  local h=workspace:Raycast(Vector3.new(math.clamp(x,-1949.9,4049.9),100,math.clamp(z,-6779.9,419.9)),Vector3.new(0,-300,0),q)
  local y=if h then h.Position.Y else -45
  local dist=shoreDistance(x,z)
  local w=1-smooth((dist-5)/70)
  y+= (math.min(y,-15)-y)*w
  local v=math.clamp(.5+math.noise(x*.012,z*.012,9)*.6,0,1)
  local col=sand:Lerp(silt,smooth((-y-12)/28)):Lerp(deep,smooth((-y-36)/50))
  col=col:Lerp(Color3.fromRGB(142,148,112),v*.10)
  col=col:Lerp(shallow,(1-smooth((dist-12)/30))*.65)
  nodes[i][j]={p=Vector3.new(x,y,z),col=col}
 end
 if i%8==0 then task.wait() end
end
local count=0
for ti=0,nx-1,16 do for tj=0,nz-1,16 do
 local m=A:CreateEditableMesh();assert(m)
 local origin=Vector3.new(-1950+ti*step,0,-6780+tj*step)
 local v={}
 for i=ti,ti+16 do
  v[i]={}
  for j=tj,tj+16 do
   local n=nodes[i][j];v[i][j]={id=m:AddVertex(n.p-origin),col=m:AddColor(n.col,1),p=n.p}
  end
 end
 local function tri(a,b,c)
  local f=m:AddTriangle(a.id,b.id,c.id)
  m:SetFaceColors(f,{a.col,b.col,c.col})
  local n=m:AddNormal((b.p-a.p):Cross(c.p-a.p).Unit);m:SetFaceNormals(f,{n,n,n})
 end
 for i=ti,ti+15 do for j=tj,tj+15 do
  local a,b,c,d=v[i][j],v[i+1][j],v[i+1][j+1],v[i][j+1]
  if (i+j)%2==0 then tri(a,c,b);tri(a,d,c) else tri(a,d,b);tri(b,d,c) end
 end end
 local result,content=A:CreateDataModelContentAsync(Content.fromObject(m));assert(result==Enum.CreateContentResult.Success)
 local p=A:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Default})
 p.Name="Sediment_"..ti.."_"..tj;p.CFrame=CFrame.new(origin);p.Anchored=true
 p.Color=Color3.new(1,1,1);p.Material=Enum.Material.Plastic;p.CanTouch=false;p.Parent=stage
 m:Destroy();count+=1;task.wait()
end end
return {tiles=count,stage=stage:GetFullName()}
