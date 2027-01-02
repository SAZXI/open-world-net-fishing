--!strict
-- Studio Edit. Retain the original seabed for collision and restoration.
local RunService = game:GetService("RunService")
assert(not RunService:IsRunning(), "Use Edit mode")
local original = workspace:WaitForChild("Seabed")
assert(not workspace:FindFirstChild("SmoothSeabedSurface"), "Surface already exists")
local step, nx, nz = 50, 120, 144
local x0, z0 = -2025, -6892.5
local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Include
ray.FilterDescendantsInstances = {original}
local h: {{number}} = {}
local colors: {{Color3}} = {}
for i = 1, nx+1 do
	h[i] = {}; colors[i] = {}
	for j = 1, nz+1 do
		local hit = workspace:Raycast(Vector3.new(x0+(i-1)*step, 500, z0+(j-1)*step), Vector3.new(0,-800,0), ray)
		h[i][j] = if hit then hit.Position.Y else 0/0
		colors[i][j] = if hit then (hit.Instance :: BasePart).Color else Color3.fromRGB(156,144,108)
	end
	if i%12 == 0 then task.wait() end
end
for pass = 1, 8 do
	local changes = {}
	for i = 1,nx+1 do for j = 1,nz+1 do
		if h[i][j] == h[i][j] then continue end
		local sum, n = 0, 0
		for di = -1,1 do for dj = -1,1 do
			local row = h[i+di]
			local v = row and row[j+dj]
			if v and v == v then sum += v; n += 1 end
		end end
		if n > 0 then table.insert(changes,{i,j,sum/n}) end
	end end
	for _, v in changes do h[v[1]][v[2]] = v[3] end
	if #changes == 0 then break end
	task.wait()
end
for i = 1,nx+1 do for j = 1,nz+1 do
	if h[i][j] ~= h[i][j] then h[i][j] = -95 end
end end
-- Smooth height and color on a shared grid, including across tile boundaries.
for pass = 1, 2 do
	local hh, cc = {}, {}
	for i = 1,nx+1 do
		hh[i] = {}; cc[i] = {}
		for j = 1,nz+1 do
			local y, r, g, b, n = 0,0,0,0,0
			for di = -1,1 do for dj = -1,1 do
				local row, crow = h[i+di], colors[i+di]
				if row and row[j+dj] then
					local w = if di == 0 and dj == 0 then 4 else 1
					local c = crow[j+dj]
					y += row[j+dj]*w; r += c.R*w; g += c.G*w; b += c.B*w; n += w
				end
			end end
			hh[i][j] = y/n; cc[i][j] = Color3.new(r/n,g/n,b/n)
		end
		if i%24 == 0 then task.wait() end
	end
	h, colors = hh, cc
end
local function point(i: number, j: number): Vector3
	return Vector3.new(x0+(i-1)*step,h[i][j],z0+(j-1)*step)
end
local function average(a: Color3,b: Color3,c: Color3): Color3
	return Color3.new((a.R+b.R+c.R)/3,(a.G+b.G+c.G)/3,(a.B+b.B+c.B)/3)
end
local root = Instance.new("Folder")
root.Name = "SmoothSeabedSurface"
root.Parent = workspace
local count = 0
local function triangle(parent: Instance, a: Vector3,b: Vector3,c: Vector3,color: Color3)
	local ab, ac, bc = b-a,c-a,c-b
	if ab.Magnitude > ac.Magnitude and ab.Magnitude > bc.Magnitude then c,a = a,c
	elseif ac.Magnitude > bc.Magnitude and ac.Magnitude > ab.Magnitude then a,b = b,a end
	ab,ac,bc = b-a,c-a,c-b
	if bc.Magnitude < .05 or ac:Cross(ab).Magnitude < .05 then return end
	local right = ac:Cross(ab).Unit
	if right.Y < 0 then
		b,c = c,b
		ab,ac,bc = b-a,c-a,c-b
		right = ac:Cross(ab).Unit
	end
	local up, back = bc:Cross(right).Unit, bc.Unit
	local height = math.abs(ab:Dot(up))
	local function wedge(size: Vector3, cf: CFrame)
		if size.Y < .05 or size.Z < .05 then return end
		local p = Instance.new("WedgePart")
		p.Name = "SandFacet"
		p.Size = size
		-- The upper triangular face lies exactly on the shared surface.
		p.CFrame = cf - right*.1
		p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false
		p.CastShadow = false; p.Material = Enum.Material.Plastic; p.Color = color
		p.Parent = parent
		count += 1
	end
	wedge(Vector3.new(.2,height,math.abs(ab:Dot(back))),CFrame.fromMatrix((a+b)/2,right,up,back))
	wedge(Vector3.new(.2,height,math.abs(ac:Dot(back))),CFrame.fromMatrix((a+c)/2,-right,up,-back))
end
local ok, err = pcall(function()
	for ti = 0,9 do for tj = 0,11 do
		local tile = Instance.new("Folder")
		tile.Name = string.format("Tile_%d_%d",ti,tj)
		tile.Parent = root
		for i = ti*12+1,ti*12+12 do for j = tj*12+1,tj*12+12 do
			triangle(tile,point(i,j),point(i,j+1),point(i+1,j),average(colors[i][j],colors[i][j+1],colors[i+1][j]))
			triangle(tile,point(i+1,j),point(i,j+1),point(i+1,j+1),average(colors[i+1][j],colors[i][j+1],colors[i+1][j+1]))
		end end
		task.wait()
	end end
end)
if not ok then root:Destroy(); error(err) end
for i,p in original:GetChildren() do
	if p:IsA("BasePart") then
		p:SetAttribute("OriginalSeabedTransparency",p.Transparency)
		p.Transparency = 1
	end
	if i%100 == 0 then task.wait() end
end
return {tiles = #root:GetChildren(), facets = count, originals = #original:GetChildren()}
