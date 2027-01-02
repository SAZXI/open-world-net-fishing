--!strict
-- Studio Edit. Build low, separated Deep Rift landforms from the shared coastline definition.
-- The caller supplies COASTS from RiftIslandCoasts.luau.
local AssetService = game:GetService("AssetService")
local storage = game:GetService("ServerStorage")
assert(not storage:FindFirstChild("ApprovedLowRiftStage"), "Rift stage already exists")
local stage = Instance.new("Folder")
stage.Name = "ApprovedLowRiftStage"
stage.Parent = storage

local function smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t*t*(3-2*t)
end
local function distance(x: number, z: number): number
	local result = -100
	for _, coast in COASTS do
		local poly = coast.Polygon
		local inside = false
		local best = 1e9
		for i = 1, #poly do
			local a, b = poly[i], poly[i % #poly + 1]
			if (a.Z > z) ~= (b.Z > z) and x < (b.X-a.X)*(z-a.Z)/(b.Z-a.Z)+a.X then
				inside = not inside
			end
			local dx, dz = b.X-a.X, b.Z-a.Z
			local t = math.clamp(((x-a.X)*dx+(z-a.Z)*dz)/(dx*dx+dz*dz), 0, 1)
			best = math.min(best, (x-a.X-t*dx)^2+(z-a.Z-t*dz)^2)
		end
		result = math.max(result, (if inside then 1 else -1)*math.sqrt(best))
	end
	return result + math.noise(x*.09,z*.09,4)*.7
end
local floor = RaycastParams.new()
floor.FilterType = Enum.RaycastFilterType.Include
floor.FilterDescendantsInstances = {workspace.Seabed}
local nodes = {}
local x0, z0 = -1180, -4630
local nx, nz, step = 222, 220, 5
for i = 0, nx do
	nodes[i] = {}
	for j = 0, nz do
		local x = x0+i*step+math.noise(i*.73,j*.73,12)*.5
		local z = z0+j*step+math.noise(i*.73,j*.73,27)*.5
		local d = distance(x,z)
		local y = -5+8.3*smooth((d+15)/25)
			+smooth((d-4)/32)*(1.0+math.noise(x*.012,z*.012,8)*1.3
				+math.noise(x*.033,z*.033,5)*.45)
		local dock = math.sqrt(math.max(0,math.abs(x+887.5)-23)^2+math.max(0,math.abs(z+4050)-5)^2)
		local shop = math.sqrt(math.max(0,math.abs(x+864)-13)^2+math.max(0,math.abs(z+4050)-13)^2)
		y += (math.min(y,1.85)-y)*(1-smooth(dock/6))
		y += (2.25-y)*(1-smooth(shop/8))
		if d < -20 then
			local h = workspace:Raycast(Vector3.new(x,30,z),Vector3.new(0,-200,0),floor)
			local bottom = if h then h.Position.Y else -35
			y += (bottom-.6-y)*smooth((-d-20)/70)
		end
		local v = math.clamp(.45+math.noise(x*.018,z*.018,8)*.38
			+math.noise(x*.055,z*.055,3)*.08,0,1)
		local edge = math.noise(x*.025,z*.025,3)*5
		local col = Color3.fromRGB(143,130,99):Lerp(Color3.fromRGB(200,180,138),smooth((d+7)/14))
		local grass = Color3.fromRGB(102,130,72):Lerp(Color3.fromRGB(143,157,89),v)
		local rock = Color3.fromRGB(91,106,101):Lerp(Color3.fromRGB(137,142,120),v)
		local exposure = smooth((math.noise(x*.014,z*.014,19)-.12)/.65)
		col = col:Lerp(grass:Lerp(rock,exposure*.42),smooth((d-4+edge)/26))
		col = col:Lerp(Color3.fromRGB(105,124,111),smooth((-d-10)/45)*.8)
		nodes[i][j] = {p=Vector3.new(x,y,z),d=d,col=col}
	end
	if i%8 == 0 then task.wait() end
end
for i = 0, nx do
	for j = 0, nz do
		local dx = nodes[math.min(i+1,nx)][j].p-nodes[math.max(i-1,0)][j].p
		local dz = nodes[i][math.min(j+1,nz)].p-nodes[i][math.max(j-1,0)].p
		nodes[i][j].normal = dz:Cross(dx).Unit
	end
end
local count = 0
for ix = 0, nx-1, 24 do
	for iz = 0, nz-1, 24 do
		local ex, ez = math.min(ix+24,nx), math.min(iz+24,nz)
		local origin = Vector3.new(x0+(ix+ex)*step/2,0,z0+(iz+ez)*step/2)
		local mesh = AssetService:CreateEditableMesh()
		assert(mesh, "EditableMesh allocation failed")
		local verts = {}
		local function vertex(i: number,j: number)
			verts[i] = verts[i] or {}
			if not verts[i][j] then
				local n = nodes[i][j]
				verts[i][j] = {id=mesh:AddVertex(n.p-origin), color=mesh:AddColor(n.col,1),
					light=mesh:AddColor(n.col:Lerp(Color3.new(1,1,1),.012),1),
					dark=mesh:AddColor(n.col:Lerp(Color3.new(0,0,0),.015),1), n=n}
			end
			return verts[i][j]
		end
		local function tri(a, b, c)
			local f = mesh:AddTriangle(a.id,b.id,c.id)
			local shade = math.floor(math.abs(math.sin(a.n.p.X*12.9898+b.n.p.Z*78.233+c.n.p.X*37.719))*10000)%7
			if shade == 0 then
				mesh:SetFaceColors(f,{a.light,b.light,c.light})
			elseif shade == 1 then
				mesh:SetFaceColors(f,{a.dark,b.dark,c.dark})
			else
				mesh:SetFaceColors(f,{a.color,b.color,c.color})
			end
			local face = (b.n.p-a.n.p):Cross(c.n.p-a.n.p).Unit
			local avg = (a.n.normal+b.n.normal+c.n.normal).Unit
			local normal = mesh:AddNormal((face*.65+avg*.35).Unit)
			mesh:SetFaceNormals(f,{normal,normal,normal})
		end
		local faces = 0
		for i = ix, ex-1 do
			for j = iz, ez-1 do
			if (nodes[i][j].d+nodes[i+1][j+1].d)*.5 < -90 then continue end
				local a,b,c,d = vertex(i,j),vertex(i+1,j),vertex(i+1,j+1),vertex(i,j+1)
				if (i+j)%2 == 0 then tri(a,c,b); tri(a,d,c) else tri(a,d,b); tri(b,d,c) end
				faces += 2
			end
		end
		if faces > 0 then
			local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
			assert(result == Enum.CreateContentResult.Success, tostring(result))
			local part = AssetService:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Default})
			part.Name = "RiftCoast_"..ix.."_"..iz
			part.CFrame = CFrame.new(origin)
			part.Anchored = true
			part.Color = Color3.new(1,1,1)
			part.Material = Enum.Material.Plastic
			part.CanTouch = false
			part.Parent = stage
			count += 1
		end
		mesh:Destroy()
		task.wait()
	end
end
return {stage=stage:GetFullName(),tiles=count}
