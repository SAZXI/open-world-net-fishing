--!strict
-- Studio Edit only. Add small coastal details to the approved Sunny ground.
local RunService = game:GetService("RunService")
assert(not RunService:IsRunning())
local island = workspace.SunnyIsland
assert(not island:FindFirstChild("ShoreDetails"))
local rng = Random.new(5721)
local folder = Instance.new("Folder")
folder.Name = "ShoreDetails"
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = { island.Terrain }
local protected: {BasePart} = {}
for _, name in {"Paths", "Plots", "Facilities", "Docks", "OldManBarnaby", "SpawnLocation", "RecordBoardPad"} do
	local root = island:FindFirstChild(name)
	if root then
		if root:IsA("BasePart") then table.insert(protected, root) end
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") then table.insert(protected, p) end
		end
	end
end
local function clear(pos: Vector3): boolean
	for _, p in protected do
		local q = p.CFrame:PointToObjectSpace(pos)
		local half = p.Size / 2
		if math.abs(q.X) < half.X + 5 and math.abs(q.Y) < half.Y + 8 and math.abs(q.Z) < half.Z + 5 then return false end
	end
	return true
end
local function make(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, shape: Enum.PartType): Part
	local p = Instance.new("Part")
	p.Name = name; p.Shape = shape; p.Size = size; p.CFrame = cf; p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true; p.CanCollide = false; p.CanTouch = false; p.CanQuery = false; p.CastShadow = false
	p.Parent = parent
	return p
end
local stone = {Color3.fromRGB(132, 129, 111), Color3.fromRGB(162, 150, 126), Color3.fromRGB(115, 123, 112)}
local used: {Vector3} = {}
local count = 0
for _ = 1, 2400 do
	if count >= 36 then break end
	local x = rng:NextNumber(-210, 960)
	local z = rng:NextNumber(-710, -185)
	local hit = workspace:Raycast(Vector3.new(x, 30, z), Vector3.new(0, -40, 0), params)
	if not hit or hit.Position.Y < -0.15 or hit.Position.Y > 1.8 or hit.Normal.Y < 0.91 then continue end
	local color = if hit.Instance:IsA("BasePart") then hit.Instance.Color else Color3.new()
	if hit.Material ~= Enum.Material.Sand and color.R <= color.G * 1.03 then continue end
	if not clear(hit.Position) then continue end
	local far = true
	for _, p in used do if (p - hit.Position).Magnitude < 13 then far = false; break end end
	if not far then continue end
	table.insert(used, hit.Position); count += 1
	local group = Instance.new("Folder"); group.Name = "TideWrack_" .. count; group.Parent = folder
	local pos = hit.Position
	if count % 6 == 0 then
		local frame = CFrame.new(pos + Vector3.yAxis * 0.22) * CFrame.Angles(0, rng:NextNumber(0, math.pi*2), 0)
		local wood = Color3.fromRGB(139, 113, 83)
		make(group, "Driftwood", Vector3.new(3.1, 0.38, 0.43), frame, wood, Enum.PartType.Cylinder)
		make(group, "Branch", Vector3.new(1.15, 0.17, 0.19), frame * CFrame.new(0.5, 0.12, 0.33) * CFrame.Angles(0, -0.7, 0.1), wood, Enum.PartType.Cylinder)
	else
		for j = 1, 4 do
			local a = rng:NextNumber(0, math.pi*2)
			local d = rng:NextNumber(0.15, 0.95)
			local size = rng:NextNumber(0.12, 0.35)
			local frame = CFrame.new(pos + Vector3.new(math.cos(a)*d, size*0.2, math.sin(a)*d)) * CFrame.Angles(0, a, 0)
			make(group, "ShorePebble", Vector3.new(size*1.4, size*0.65, size), frame, stone[(j % #stone)+1], Enum.PartType.Ball)
		end
	end
end
folder.Parent = island
return count
