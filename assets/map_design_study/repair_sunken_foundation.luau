--!strict
-- Studio Edit only. Extend the Sunken Reach rock shell down into the seabed.
local root = workspace.OuterWaters.SunkenReach
local storage = game:GetService("ServerStorage")
assert(not root:FindFirstChild("RockFoundationStage"), "Foundation stage already exists")
assert(not storage:FindFirstChild("SunkenFoundationPrevious"), "Foundation backup already exists")
local source = {}
for _, p in root:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.9 and p.Name:match("^SunkenReach_Column_0_") then
		table.insert(source, p)
	end
end
assert(#source > 50, "Missing pillar shell")
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
params.FilterDescendantsInstances = source
local center = Vector3.new(1186, 0, -5620)
local n = 48
local rings: {{Vector3}} = {}
local radii: {number} = {}
local dirs: {Vector3} = {}
local apron: {number} = {}
local apronParams = RaycastParams.new()
apronParams.FilterType = Enum.RaycastFilterType.Include
apronParams.FilterDescendantsInstances = {root.NativeApron}
for i = 1, n do
	local angle = (i - 1) * 2 * math.pi / n
	local d = Vector3.new(math.cos(angle), 0, math.sin(angle))
	local origin = center + Vector3.new(0, -8, 0) + d * 110
	local hit = workspace:Raycast(origin, -d * 110, params)
	assert(hit, "Missing upper shell sample " .. i)
	dirs[i] = d
	radii[i] = (hit.Position - (center + Vector3.new(0, -8, 0))).Magnitude
	apron[i] = radii[i]
	-- Survey the shore apron so its projecting edge has rock underneath.
	for distance = 45, 155, 2 do
		local pos = center + d*distance + Vector3.new(0, 60, 0)
		local shore = workspace:Raycast(pos, Vector3.new(0, -90, 0), apronParams)
		if shore and shore.Position.Y > -15 then
			apron[i] = math.max(apron[i], distance)
		end
	end
	if i%8 == 0 then task.wait() end
end
local extra: {number} = {}
for i = 1, n do
	extra[i] = math.max(0, apron[i] - radii[i] - 4)
end
local smoothed: {number} = {}
for i = 1, n do
	smoothed[i] = math.max(extra[i], (extra[(i-2)%n+1]+extra[i]+extra[i%n+1])/3)
end
-- Keep the upper connection inside the existing rock. Broaden the lower
-- strata unevenly and bury the last ring below the surveyed seabed.
local levels = {
	{-8, -1.5, 0, 0}, {-16, 0, .4, 1}, {-43, 4, 2, .78},
	{-72, 10, 3, .55}, {-103, 20, 4, .30}, {-132, 31, 5, .10}, {-150, 36, 5, 0},
}
for j, level in levels do
	local ring = {}
	for i = 1, n do
		local a = (i - 1) * 2 * math.pi / n
		local r = radii[i] + level[2] + level[3] * math.sin(3*a + j*.45) + smoothed[i]*level[4]
		local y = level[1] + (if j <= 2 then 0 else 1.5 * math.sin(2*a + j))
		ring[i] = center + dirs[i] * r + Vector3.new(0, y, 0)
	end
	rings[j] = ring
end
local folder = Instance.new("Folder")
folder.Name = "RockFoundationStage"
folder.Parent = root
local count = 0
local upper = Color3.fromRGB(96, 112, 112)
local lower = Color3.fromRGB(76, 92, 96)
local function triangle(a: Vector3, b: Vector3, c: Vector3, color: Color3)
	-- Slightly overlap adjoining faces to avoid pinholes.
	local centroid = (a+b+c)/3
	a = centroid + (a-centroid)*1.012
	b = centroid + (b-centroid)*1.012
	c = centroid + (c-centroid)*1.012
	if (a-b).Magnitude > (b-c).Magnitude and (a-b).Magnitude >= (c-a).Magnitude then
		a,b,c = c,a,b
	elseif (c-a).Magnitude > (b-c).Magnitude then
		a,b,c = b,c,a
	end
	if (c-b).Magnitude < .05 then return end
	local back = (c-b).Unit
	local foot = b + back * (a-b):Dot(back)
	local h = (a-foot).Magnitude
	if h < .05 then return end
	local up = (a-foot).Unit
	local right = up:Cross(back).Unit
	local function wedge(v: Vector3, w: Vector3, direction: number)
		local length = (w-v).Magnitude
		if length < .05 then return end
		local p = Instance.new("WedgePart")
		p.Name = "FoundationFacet"
		p.Size = Vector3.new(.3, h+.01, length+.01)
		local mid = (v+w)/2 + up*h/2
		p.CFrame = if direction == 1 then CFrame.fromMatrix(mid-right*.15,right,up,back)
			else CFrame.fromMatrix(mid+right*.15,-right,up,-back)
		p.Color = color
		p.Material = Enum.Material.Plastic
		p.Anchored = true
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = folder
		count += 1
	end
	wedge(b,foot,1)
	wedge(foot,c,-1)
end
for j = 1, #rings-1 do
	for i = 1, n do
		local k = i%n+1
		local a,b,c,d = rings[j][i],rings[j][k],rings[j+1][k],rings[j+1][i]
		local color = upper:Lerp(lower, (j-1)/(#rings-2))
		if (i+j)%2 == 0 then
			triangle(a,b,c,color); triangle(a,c,d,color)
		else
			triangle(a,b,d,color); triangle(b,c,d,color)
		end
	end
	task.wait()
end
local previous = root:FindFirstChild("RockFoundationRepair")
if previous then previous.Name = "SunkenFoundationPrevious"; previous.Parent = storage end
folder.Name = "RockFoundationRepair"
return count
