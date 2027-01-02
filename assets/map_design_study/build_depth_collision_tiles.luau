--!strict
-- Studio Edit. Build deeper seabed tiles with collision matching the visual mesh.
-- Original Seabed parts are sampled as the reference surface. Their collision
-- settings are restored after sampling. The baked tiles provide collision.
local DEPTH_FACTOR = 1.6
local assets = game:GetService("AssetService")
local geometry = game:GetService("GeometryService")
local run = game:GetService("RunService")
assert(not run:IsRunning(), "Use Edit mode")
local original = workspace:WaitForChild("Seabed")

local x0,z0,step,nx,nz = -2025,-6892.5,25,240,288
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
local sourceParts = {}
local originalQuery = {}
for _, part in original:GetChildren() do
	if part:IsA("BasePart") and (string.match(part.Name, "^SedimentPatch_") or part.Name == "Wedge") then
		table.insert(sourceParts, part)
		originalQuery[part] = part.CanQuery
		part.CanQuery = true
	end
end
ray.FilterDescendantsInstances = sourceParts
local heights: {{number}} = {}
local colors: {{Color3}} = {}
for i=1,nx+1 do
	heights[i] = {}; colors[i] = {}
	for j=1,nz+1 do
		local hit = workspace:Raycast(Vector3.new(x0+(i-1)*step,500,z0+(j-1)*step),Vector3.new(0,-800,0),ray)
		heights[i][j] = if hit then hit.Position.Y else 0/0
		colors[i][j] = if hit then (hit.Instance :: BasePart).Color else Color3.fromRGB(156,144,108)
	end
	if i%16==0 then task.wait() end
end
for part, wasQuery in originalQuery do part.CanQuery = wasQuery end
for pass=1,8 do
	local changes = {}
	for i=1,nx+1 do for j=1,nz+1 do
		if heights[i][j] == heights[i][j] then continue end
		local sum,n = 0,0
		for di=-1,1 do for dj=-1,1 do
			local row = heights[i+di]
			local y = row and row[j+dj]
			if y and y==y then sum+=y; n+=1 end
		end end
		if n>0 then table.insert(changes,{i,j,sum/n}) end
	end end
	for _,v in changes do heights[v[1]][v[2]]=v[3] end
	if #changes==0 then break end
	task.wait()
end
for i=1,nx+1 do for j=1,nz+1 do
	if heights[i][j]~=heights[i][j] then heights[i][j]=-95 end
end end
for pass=1,3 do
	local hh,cc = {},{}
	for i=1,nx+1 do
		hh[i]={}; cc[i]={}
		for j=1,nz+1 do
			local y,r,g,b,n=0,0,0,0,0
			for di=-1,1 do for dj=-1,1 do
				local row,cr=heights[i+di],colors[i+di]
				if row and row[j+dj] then
					local w=if di==0 and dj==0 then 4 else 1
					local c=cr[j+dj]
					y+=row[j+dj]*w; r+=c.R*w; g+=c.G*w; b+=c.B*w; n+=w
				end
			end end
			hh[i][j]=y/n; cc[i][j]=Color3.new(r/n,g/n,b/n)
		end
		if i%24==0 then task.wait() end
	end
	heights,colors=hh,cc
end
for i=1,nx+1 do for j=1,nz+1 do heights[i][j]*=DEPTH_FACTOR end end

local FIRST_TILE, LAST_TILE = 0,119
local MAX_ERROR=3
local surface=original:WaitForChild("SeabedDepthSurface")
local output=original:FindFirstChild("DepthCollision") or Instance.new("Folder")
output.Name="DepthCollision";output.Parent=original
local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include
local function errorFor(part:BasePart,tx:number,tz:number,ix:number,iz:number,n:number):number
 q.FilterDescendantsInstances={part}
 local max=0
 for i=1,n-1 do for j=1,n-1 do
  local gx,gz=tx*24+ix+i,tz*24+iz+j
  local hit=workspace:Raycast(Vector3.new(x0+gx*step,200,z0+gz*step),Vector3.new(0,-800,0),q)
  if not hit then return math.huge end
  max=math.max(max,math.abs(hit.Position.Y-heights[gx+1][gz+1]))
 end end
 return max
end
local function make(tx:number,tz:number,ix:number,iz:number,n:number):BasePart
 local gx,gz=tx*24+ix,tz*24+iz
 local cx,cz=x0+(gx+n/2)*step,z0+(gz+n/2)*step
 local lo,hi=math.huge,-math.huge
 for i=0,n do for j=0,n do
  local h=heights[gx+i+1][gz+j+1];lo=math.min(lo,h);hi=math.max(hi,h)
 end end
 local bottom=lo-8
 local cy=(bottom+hi)/2
 local m=assets:CreateEditableMesh()
 local v={}
 for i=0,n do v[i]={} for j=0,n do
  v[i][j]=m:AddVertex(Vector3.new((i-n/2)*step,heights[gx+i+1][gz+j+1]-cy,(j-n/2)*step))
 end end
 for i=0,n-1 do for j=0,n-1 do
  m:AddTriangle(v[i][j],v[i][j+1],v[i+1][j])
  m:AddTriangle(v[i+1][j],v[i][j+1],v[i+1][j+1])
 end end
 local ring,coords={},{}
 local function edge(i:number,j:number)
  table.insert(ring,v[i][j])
  table.insert(coords,Vector3.new((i-n/2)*step,bottom-cy,(j-n/2)*step))
 end
 for j=0,n do edge(0,j) end
 for i=1,n do edge(i,n) end
 for j=n-1,0,-1 do edge(n,j) end
 for i=n-1,1,-1 do edge(i,0) end
 local low={} for i,p in coords do low[i]=m:AddVertex(p) end
 local center=m:AddVertex(Vector3.new(0,bottom-cy,0))
 for i=1,#ring do local j=i%#ring+1
  m:AddTriangle(ring[i],low[i],low[j]);m:AddTriangle(ring[i],low[j],ring[j])
  m:AddTriangle(center,low[j],low[i])
 end
 local part=assets:CreateMeshPartAsync(Content.fromObject(m),{CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition})
 local inner=Instance.new("Part");inner.Size=Vector3.new(1,1,1)
 inner.CFrame=part.CFrame*CFrame.new(0,bottom-cy+2,0)
 local ok,res=pcall(function()
  return geometry:UnionAsync(part,{inner},{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition,RenderFidelity=Enum.RenderFidelity.Precise})
 end)
 part:Destroy();inner:Destroy();m:Destroy();assert(ok,tostring(res))
 local p=res[1];assert(p and p:IsA("MeshPart"),"Expected baked mesh")
 p.CFrame=CFrame.new(cx,cy,cz)
 p.Name=string.format("Collision_%d_%d_%d",ix,iz,n)
 p.Anchored=true;p.Transparency=1;p.CanCollide=true;p.CanQuery=true;p.CanTouch=false;p.CastShadow=false
 return p
end
local function section(group:Instance,tx:number,tz:number,ix:number,iz:number,n:number):number
 local p=make(tx,tz,ix,iz,n)
 p.Parent=group
 local err=errorFor(p,tx,tz,ix,iz,n)
 if err>MAX_ERROR and n>3 then
  p:Destroy()
  local half=n/2
  for dx=0,1 do for dz=0,1 do
   section(group,tx,tz,ix+dx*half,iz+dz*half,half)
  end end
  return 0
 end
 p:SetAttribute("SampledMaxError",err)
 return err
end
local built,proxies=0,0
for index=FIRST_TILE,LAST_TILE do
 local tx,tz=math.floor(index/12),index%12
 local tile=surface:FindFirstChild(string.format("Seabed_%d_%d",tx,tz))
 assert(tile and tile:IsA("MeshPart"),"Missing visual tile")
 local name=string.format("Tile_%d_%d",tx,tz)
 local group=output:FindFirstChild(name)
 if group and group:GetAttribute("Complete") then continue end
 if group then group:Destroy() end
 local err=0
 if tile.CanQuery then
  q.FilterDescendantsInstances={tile}
  for i=3,21,3 do for j=3,21,3 do
   local gx,gz=tx*24+i,tz*24+j
   local h=workspace:Raycast(Vector3.new(x0+gx*step,200,z0+gz*step),Vector3.new(0,-800,0),q)
   err=if h then math.max(err,math.abs(h.Position.Y-heights[gx+1][gz+1])) else math.huge
  end end
 end
 if err>MAX_ERROR then
  group=Instance.new("Folder");group.Name=name;group.Parent=output
  for dx=0,1 do for dz=0,1 do section(group,tx,tz,dx*12,dz*12,12) end end
  group:SetAttribute("Complete",true)
  tile.CanCollide=false;tile.CanQuery=false
  built+=1;proxies+=#group:GetChildren()
 end
 task.wait()
end
return {replacedTiles=built,proxies=proxies,totalGroups=#output:GetChildren()}
