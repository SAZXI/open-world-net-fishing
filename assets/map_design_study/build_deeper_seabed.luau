--!strict
-- Studio Edit. Build deeper seabed tiles with collision matching the visual mesh.
-- Original Seabed parts are sampled as the reference surface. Their collision
-- settings are restored after sampling. The baked tiles provide collision.
local FIRST_TILE, LAST_TILE = 0, 119
local DEPTH_FACTOR = 1.6
local assets = game:GetService("AssetService")
local geometry = game:GetService("GeometryService")
local run = game:GetService("RunService")
assert(not run:IsRunning(), "Use Edit mode")
local original = workspace:WaitForChild("Seabed")
local output = original:FindFirstChild("SeabedDepthSurface") or workspace:FindFirstChild("SeabedDepthSurfaceRebuild")
if not output then
	output = Instance.new("Folder")
	output.Name = "SeabedDepthSurfaceRebuild"
	output.Parent = workspace
end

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
local function normal(i:number,j:number): Vector3
	local l,r=math.max(1,i-1),math.min(nx+1,i+1)
	local b,f=math.max(1,j-1),math.min(nz+1,j+1)
	return Vector3.new(-(heights[r][j]-heights[l][j])/((r-l)*step),1,
		-(heights[i][f]-heights[i][b])/((f-b)*step)).Unit
end
local function build(tx:number,tz:number): MeshPart
	local m=assets:CreateEditableMesh()
	local vs,ns,cs,positions={},{},{},{}
	local cx,cz=x0+(tx*24+12)*step,z0+(tz*24+12)*step
	local bottom=-220*DEPTH_FACTOR
	local highest=-math.huge
	for i=0,24 do for j=0,24 do
		highest=math.max(highest,heights[tx*24+i+1][tz*24+j+1])
	end end
	local cy=(bottom+highest)/2
	for i=0,24 do
		vs[i]={};ns[i]={};cs[i]={};positions[i]={}
		for j=0,24 do
			local ix,iz=tx*24+i+1,tz*24+j+1
			local pos=Vector3.new((i-12)*step,heights[ix][iz]-cy,(j-12)*step)
			positions[i][j]=pos
			vs[i][j]=m:AddVertex(pos)
			ns[i][j]=m:AddNormal(normal(ix,iz))
			cs[i][j]=m:AddColor(colors[ix][iz],1)
		end
	end
	local function face(i:number,j:number,k:number,l:number,u:number,v:number)
		local f=m:AddTriangle(vs[i][j],vs[k][l],vs[u][v])
		m:SetFaceNormals(f,{ns[i][j],ns[k][l],ns[u][v]})
		m:SetFaceColors(f,{cs[i][j],cs[k][l],cs[u][v]})
	end
	for i=0,23 do for j=0,23 do
		face(i,j,i,j+1,i+1,j); face(i+1,j,i,j+1,i+1,j+1)
	end end
	-- Close the mesh well below its visible surface for the CSG bake.
	local ring,pos={},{}
	local function edge(i:number,j:number)
		table.insert(ring,vs[i][j]);table.insert(pos,positions[i][j])
	end
	for j=0,24 do edge(0,j) end
	for i=1,24 do edge(i,24) end
	for j=23,0,-1 do edge(24,j) end
	for i=23,1,-1 do edge(i,0) end
	local low={}
	for k,p in ipairs(pos) do low[k]=m:AddVertex(Vector3.new(p.X,bottom-cy,p.Z)) end
	local center=m:AddVertex(Vector3.new(0,bottom-cy,0))
	for k,v in ipairs(ring) do
		local n=k%#ring+1
		m:AddTriangle(v,low[k],low[n]);m:AddTriangle(v,low[n],ring[n])
		m:AddTriangle(center,low[n],low[k])
	end
	local part=assets:CreateMeshPartAsync(Content.fromObject(m),{CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition})
	local inner=Instance.new("Part")
	inner.Size=Vector3.new(2,2,2)
	inner.CFrame=part.CFrame*CFrame.new(0,bottom-cy+5,0)
	local ok,res=pcall(function()
		return geometry:UnionAsync(part,{inner},{SplitApart=false,CollisionFidelity=Enum.CollisionFidelity.PreciseConvexDecomposition,RenderFidelity=Enum.RenderFidelity.Precise})
	end)
	part:Destroy();inner:Destroy();m:Destroy()
	assert(ok,tostring(res))
	local baked=res[1]
	assert(baked and baked:IsA("MeshPart"),"Expected baked MeshPart")
	baked.CFrame=CFrame.new(cx,cy,cz)
	baked.Name=string.format("Seabed_%d_%d",tx,tz)
	baked.Anchored=true;baked.CanCollide=true;baked.CanTouch=false;baked.CanQuery=true
	baked.CastShadow=false;baked.Material=Enum.Material.Plastic;baked.Color=Color3.new(1,1,1)
	return baked
end
local count=0
for index=FIRST_TILE,LAST_TILE do
	local tx,tz=math.floor(index/12),index%12
	local name=string.format("Seabed_%d_%d",tx,tz)
	if not output:FindFirstChild(name) then
		local baked=build(tx,tz)
		baked.Parent=output
		count+=1
		task.wait()
	end
end
return {built=count,total=#output:GetChildren()}
