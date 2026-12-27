--!strict
-- Local wildlife. A fixed pool keeps the coast lively without replication.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local Quality = require(script.Parent:WaitForChild("AmbientQuality"))
local player = Players.LocalPlayer
local rng = Random.new()
local root = Instance.new("Folder")
root.Name = "LocalCoastalWildlife"
root.Parent = workspace

local function part(name: string, size: Vector3, color: Color3, wedge: boolean?): BasePart
	local p: BasePart = if wedge then Instance.new("WedgePart") else Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Transparency = 1
	p.Parent = root
	return p
end

type Butterfly = {body: BasePart, left: BasePart, right: BasePart, anchor: Vector3?, phase: number}
local butterflies: {Butterfly} = {}
local colors = { Color3.fromRGB(224, 173, 83), Color3.fromRGB(151, 193, 183), Color3.fromRGB(220, 190, 125) }
for i = 1, 3 do
	table.insert(butterflies, {
		body = part("ButterflyBody", Vector3.new(0.08, 0.09, 0.3), Color3.fromRGB(72, 55, 39)),
		left = part("ButterflyWing", Vector3.new(0.38, 0.025, 0.34), colors[i], true),
		right = part("ButterflyWing", Vector3.new(0.38, 0.025, 0.34), colors[i], true),
		anchor = nil, phase = i * 2.1,
	})
end

type Crab = {body: BasePart, limbs: {BasePart}, anchor: Vector3?, phase: number}
local crabs: {Crab} = {}
for i = 1, 2 do
	local limbs: {BasePart} = {}
	local rust = Color3.fromRGB(166, 92, 63)
	for _ = 1, 8 do
		table.insert(limbs, part("CrabLeg", Vector3.new(0.07, 0.08, 0.44), rust))
	end
	for _ = 1, 2 do
		table.insert(limbs, part("CrabClaw", Vector3.new(0.23, 0.18, 0.3), rust, true))
	end
	local shell = part("CrabShell", Vector3.new(0.68, 0.25, 0.48), rust)
	if shell:IsA("Part") then shell.Shape = Enum.PartType.Ball end
	table.insert(crabs, { body = shell,
		limbs = limbs, anchor = nil, phase = i * 3.1 })
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.RespectCanCollide = true
params.IgnoreWater = true
local function surface(hit: RaycastResult): string?
	if hit.Material == Enum.Material.Sand then return "Sand" end
	if hit.Material == Enum.Material.Grass or hit.Material == Enum.Material.LeafyGrass then return "Grass" end
	local p = hit.Instance
	if p:IsA("BasePart") and (p.Name == "GroundFacet" or p.Name:match("^Ground_") or p.Name:match("^Meadow_") or p.Name:match("^Sand_")) then
		if p.Color.G > p.Color.R * 1.04 then return "Grass" end
		if p.Color.R > p.Color.G * 1.03 then return "Sand" end
	end
	return nil
end
local function findAnchor(position: Vector3, kind: string): Vector3?
	for _ = 1, 5 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(8, 24)
		local origin = position + Vector3.new(math.cos(a) * d, 12, math.sin(a) * d)
		local hit = workspace:Raycast(origin, Vector3.new(0, -30, 0), params)
		if hit and hit.Position.Y > -0.5 and hit.Normal.Y > 0.86 and surface(hit) == kind then
			return hit.Position
		end
	end
	return nil
end
local function hide(p: BasePart)
	if p.Transparency ~= 1 then p.Transparency = 1 end
end
local function hideAll()
	for _, b in butterflies do
		b.anchor = nil
		hide(b.body); hide(b.left); hide(b.right)
	end
	for _, c in crabs do
		c.anchor = nil
		hide(c.body)
		for _, p in c.limbs do hide(p) end
	end
end

local elapsed = 0
local nextProbe = 0
local lastPosition: Vector3? = nil
local connection = RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	local quality = Quality.GetLevel()
	if elapsed < (if quality == "Low" then 0.2 else 1 / 15) then return end
	elapsed = 0
	local character = player.Character
	local hrp = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local camera = workspace.CurrentCamera
	if not character or not hrp or not hrp:IsA("BasePart") or not camera
		or camera.CFrame.Position.Y < 0 or player:GetAttribute("IsSwimming") == true
		or Lighting.ClockTime < 6 or Lighting.ClockTime >= 18.5 then
		hideAll()
		lastPosition = nil
		return
	end
	local pos = hrp.Position
	local now = os.clock()
	if not lastPosition or (pos - lastPosition).Magnitude > 18 then
		hideAll()
		lastPosition = pos
		nextProbe = 0
	end
	if now >= nextProbe then
		params.FilterDescendantsInstances = { character, root }
		-- One anchor per probe spreads ground queries over time.
		local index = math.floor(now / 1.5) % 5 + 1
		if index <= 3 then
			local b = butterflies[index]
			if not b.anchor then b.anchor = findAnchor(pos, "Grass") end
		else
			local c = crabs[index - 3]
			if not c.anchor then c.anchor = findAnchor(pos, "Sand") end
		end
		nextProbe = now + 1.5
	end
	for i, b in butterflies do
		local anchor = b.anchor
		if not anchor or (anchor - pos).Magnitude > 34 or (quality == "Low" and i > 1) then
			hide(b.body); hide(b.left); hide(b.right)
			continue
		end
		local t = now + b.phase
		local a = t * 0.85
		local p = anchor + Vector3.new(math.cos(a) * 2.2, 1.5 + math.sin(t * 2.1) * 0.38, math.sin(a) * 1.7)
		local frame = CFrame.lookAt(p, p + Vector3.new(-math.sin(a), 0.1 * math.cos(t * 2), math.cos(a)))
		local flap = 0.25 + math.abs(math.sin(t * 12)) * 0.95
		b.body.CFrame = frame
		b.left.CFrame = frame * CFrame.new(-0.19, 0, 0) * CFrame.Angles(0, 0, -flap)
		b.right.CFrame = frame * CFrame.new(0.19, 0, 0) * CFrame.Angles(0, math.pi, flap)
		b.body.Transparency = 0; b.left.Transparency = 0; b.right.Transparency = 0
	end
	for i, c in crabs do
		local anchor = c.anchor
		if not anchor or (anchor - pos).Magnitude > 32 or (quality == "Low" and i > 1) then
			hide(c.body)
			for _, p in c.limbs do hide(p) end
			continue
		end
		local t = now * 0.65 + c.phase
		local p = anchor + Vector3.new(math.sin(t) * 0.8, 0.16, 0)
		local frame = CFrame.new(p) * CFrame.Angles(0, if math.cos(t) > 0 then 0 else math.pi, 0)
		c.body.CFrame = frame
		c.body.Transparency = 0
		for j, limb in c.limbs do
			local side = if j % 2 == 0 then 1 else -1
			if j <= 8 then
				local z = (math.floor((j - 1) / 2) - 1.5) * 0.11
				limb.CFrame = frame * CFrame.new(side * 0.4, -0.06, z) * CFrame.Angles(0, side * 0.9 + math.sin(t * 12 + j) * 0.12, 0)
			else
				limb.CFrame = frame * CFrame.new(side * 0.3, 0.03, -0.33) * CFrame.Angles(0, side * 0.45, 0)
			end
			limb.Transparency = 0
		end
	end
end)
script.Destroying:Connect(function()
	connection:Disconnect()
	root:Destroy()
end)
