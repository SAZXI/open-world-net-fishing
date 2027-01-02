--!strict
-- Studio Edit. Build shallow, gently sloping shelves around the lowland islands.
local A=game:GetService("AssetService")
local S=game:GetService("ServerStorage")
assert(not S:FindFirstChild("CoastalShelfStage") and not workspace:FindFirstChild("CoastalShelves"))
local stage=Instance.new("Folder",S);stage.Name="CoastalShelfStage"
type Region={name:string,root:Instance,x0:number,x1:number,z0:number,z1:number}
local regions:{Region}={
 {name="DeepReef",root=workspace.OuterWaters.DeepReef.RiftTerrain,x0=-1600,x1=220,z0=-5050,z1=-3140},
 {name="LanternHarbor",root=workspace.LanternHarbor.Terrain,x0=-1670,x1=-100,z0=-2110,z1=-660},
 {name="Driftshore",root=workspace.OuterWaters.Driftshore.RebuiltTerrain21,x0=-120,x1=1420,z0=-3160,z1=-1750},
 {name="SunnyIsland",root=workspace.SunnyIsland.Terrain,x0=-700,x1=1450,z0=-1190,z1=300},
}
local function smooth(t:number):number t=math.clamp(t,0,1);return t*t*(3-2*t) end
local floor=RaycastParams.new();floor.FilterType=Enum.RaycastFilterType.Include;floor.FilterDescendantsInstances={workspace.Seabed}
type Node={p:Vector3,col:Color3,normal:Vector3,d:number,old:number}
local function build(r:Region)
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={r.root}
 local step=10;local nx=math.ceil((r.x1-r.x0)/step);local nz=math.ceil((r.z1-r.z0)/step)
 local dist:{{number}}={};local old:{{number}}={}
 for i=0,nx do
  dist[i+1]={};old[i+1]={}
  for j=0,nz do
   local x,z=r.x0+i*step,r.z0+j*step
   local h=workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-180,0),rp)
   local y=if h then h.Position.Y else -999
   old[i+1][j+1]=y;dist[i+1][j+1]=if y>=-.35 then 0 else 1e5
  end
  if i%8==0 then task.wait() end
 end
 local function relax(i:number,j:number,di:number,dj:number,c:number)
  local row=dist[i+di];local v=row and row[j+dj]
  if v then dist[i][j]=math.min(dist[i][j],v+c) end
 end
 for i=1,nx+1 do for j=1,nz+1 do
  relax(i,j,-1,0,step);relax(i,j,0,-1,step);relax(i,j,-1,-1,step*1.4142);relax(i,j,-1,1,step*1.4142)
 end end
 for i=nx+1,1,-1 do for j=nz+1,1,-1 do
  relax(i,j,1,0,step);relax(i,j,0,1,step);relax(i,j,1,1,step*1.4142);relax(i,j,1,-1,step*1.4142)
 end end
 local nodes:{{Node}}={}
 for i=1,nx+1 do
  nodes[i]={}
  for j=1,nz+1 do
   local x,z=r.x0+(i-1)*step,r.z0+(j-1)*step
   local d=dist[i][j];local prev=old[i][j]
   local h=workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-180,0),floor)
   local bottom=if h then h.Position.Y else -85
   if prev< -900 then prev=bottom end
   local u=math.max(0,d)
   local target=math.max(bottom-.85,-.15-.055*u-.0018*u*u)
   local y=if d==0 then prev-.3 else math.max(prev-.3,target)
   local v=math.clamp(.5+math.noise(x*.018,z*.018,4)*.35,0,1)
   local sand=Color3.fromRGB(174,154,112):Lerp(Color3.fromRGB(190,171,128),v)
   local deep=Color3.fromRGB(101,121,109):Lerp(Color3.fromRGB(122,130,110),v)
   local col=sand:Lerp(deep,smooth((d-30)/115))
   nodes[i][j]={p=Vector3.new(x,y,z),col=col,normal=Vector3.yAxis,d=d,old=prev}
  end
  if i%8==0 then task.wait() end
 end
 for i=1,nx+1 do for j=1,nz+1 do
  local l=nodes[math.max(1,i-1)][j].p;local rgt=nodes[math.min(nx+1,i+1)][j].p
  local b=nodes[i][math.max(1,j-1)].p;local f=nodes[i][math.min(nz+1,j+1)].p
  nodes[i][j].normal=Vector3.new(-(rgt.Y-l.Y)/math.max(step,rgt.X-l.X),1,-(f.Y-b.Y)/math.max(step,f.Z-b.Z)).Unit
 end end
 local folder=Instance.new("Folder",stage);folder.Name=r.name
 local tiles=0
 for ti=1,nx,16 do for tj=1,nz,16 do
  local m=A:CreateEditableMesh();assert(m,"Editable mesh unavailable")
  local origin=Vector3.new(r.x0+(ti-1)*step,0,r.z0+(tj-1)*step)
  local ids:{[Node]:number}={};local cols:{[Node]:number}={};local norms:{[Node]:number}={}
  local faces=0
  local lo=Vector3.new(math.huge,math.huge,math.huge);local hi=Vector3.new(-math.huge,-math.huge,-math.huge)
  local function vertex(n:Node):number
   if not ids[n] then local v=n.p-origin;lo=lo:Min(v);hi=hi:Max(v);ids[n]=m:AddVertex(v);cols[n]=m:AddColor(n.col,1);norms[n]=m:AddNormal(n.normal) end
   return ids[n]
  end
  local function tri(a:Node,b:Node,c:Node)
   if math.max(a.d,b.d,c.d)==0 or math.max(a.d,b.d,c.d)>245 then return end
   if math.max(a.p.Y-a.old,b.p.Y-b.old,c.p.Y-c.old)<.1 then return end
   local x,y,z=vertex(a),vertex(b),vertex(c)
   local f=m:AddTriangle(x,y,z)
   m:SetFaceColors(f,{cols[a],cols[b],cols[c]});m:SetFaceNormals(f,{norms[a],norms[b],norms[c]})
   faces+=1
  end
  for i=ti,math.min(nx,ti+15) do for j=tj,math.min(nz,tj+15) do
   local a,b,c,d=nodes[i][j],nodes[i+1][j],nodes[i+1][j+1],nodes[i][j+1]
   if (i+j)%2==0 then tri(a,c,b);tri(a,d,c) else tri(a,d,b);tri(b,d,c) end
  end end
  if faces>0 then
   local result,content=A:CreateDataModelContentAsync(Content.fromObject(m))
   assert(result==Enum.CreateContentResult.Success,"Could not store shelf")
   local p=A:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box})
   p.Name="Shelf_"..ti.."_"..tj;p.CFrame=CFrame.new(origin+(lo+hi)*.5);p.Color=Color3.new(1,1,1)
   p.Material=Enum.Material.Plastic;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false;p.DoubleSided=true
   p.Parent=folder;tiles+=1
  end
  m:Destroy();task.wait()
 end end
 return tiles
end
local counts={}
for _,r in regions do counts[r.name]=build(r) end
return counts
