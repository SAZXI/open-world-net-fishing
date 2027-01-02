--!strict
-- Client-only coastal ambience, distant gulls and brief footfall particles.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")

local Layout = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("IslandTravelLayout"))
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))
local Quality = require(script.Parent:WaitForChild("AmbientQuality"))
local player = Players.LocalPlayer
local random = Random.new()
local root = Instance.new("Folder")
root.Name = "LocalAmbientLife"
root.Parent = workspace

local function makePart(name: string, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Transparency = 1
	part.Parent = root
	return part
end

-- An isolated listener keeps these local voices out of other audio routes.
local listener = Instance.new("AudioListener")
listener.AudioInteractionGroup = "FishnettAmbientLife"
listener.AcousticSimulationEnabled = false
listener.Parent = workspace.CurrentCamera
local output = Instance.new("AudioDeviceOutput")
output.Player = player
output.Parent = root
local outputWire = Instance.new("Wire")
outputWire.SourceInstance = listener
outputWire.TargetInstance = output
outputWire.Parent = output

local soundIds: { [AudioPlayer]: string } = {}
local requested: { [AudioPlayer]: boolean } = {}
local function prepareSound(sound: AudioPlayer)
	if not requested[sound] then
		requested[sound] = true
		sound.Asset = soundIds[sound]
	end
end

local function makeSound(parent: BasePart, id: string, volume: number, looped: boolean): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.AutoLoad = true
	soundIds[sound] = id
	sound.Volume = volume
	sound.Looping = looped
	sound.Parent = root
	local emitter = Instance.new("AudioEmitter")
	emitter.AudioInteractionGroup = "FishnettAmbientLife"
	emitter.AcousticSimulationEnabled = false
	emitter:SetDistanceAttenuation({ [0] = 1, [10] = 1, [60] = 0.3, [130] = 0 })
	emitter.Parent = parent
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = emitter
	wire.Parent = emitter
	return sound
end

-- Creator Store recordings by Pro Sound Effects. Playback permissions must be
-- checked in the target experience before release.
local surfAnchor = makePart("SurfAnchor", Vector3.one * 0.1, Color3.new())
local surf = makeSound(surfAnchor, "rbxassetid://9119677305", 0, true)
local gullAnchor = makePart("GullAnchor", Vector3.one * 0.1, Color3.new())
local gullCall = makeSound(gullAnchor, "rbxassetid://9118858259", 0.12, false)

type Gull = { body: Part, left: Part, right: Part, offset: number }
local gulls: { Gull } = {}
for i = 1, 3 do
	local body = makePart("GullBody", Vector3.new(0.22, 0.20, 0.75), Color3.fromRGB(229, 230, 215))
	local left = makePart("GullWing", Vector3.new(0.83, 0.075, 0.25), Color3.fromRGB(204, 212, 207))
	local right = makePart("GullWing", Vector3.new(0.83, 0.075, 0.25), Color3.fromRGB(204, 212, 207))
	body.Shape = Enum.PartType.Ball
	left.Shape = Enum.PartType.Ball
	right.Shape = Enum.PartType.Ball
	table.insert(gulls, { body = body, left = left, right = right, offset = (i - 1) * 0.65 })
end

type Fleck = { part: Part, born: number, origin: Vector3, velocity: Vector3, color: Color3 }
local flecks: { Fleck } = {}
for _ = 1, 8 do
	local part = makePart("FootfallFleck", Vector3.one * 0.1, Color3.new())
	part.Shape = Enum.PartType.Ball
	table.insert(flecks, { part = part, born = -math.huge, origin = Vector3.zero, velocity = Vector3.zero, color = Color3.new() })
end
local nextFleck = 1
type Leaf = { part: Part, born: number, origin: Vector3, phase: number, drift: Vector3 }
local leaves: { Leaf } = {}
for _ = 1, 4 do
	local part = makePart("WindborneLeaf", Vector3.new(0.16, 0.025, 0.08), Color3.fromRGB(144, 163, 84))
	part.Shape = Enum.PartType.Ball
	table.insert(leaves, { part = part, born = -math.huge, origin = Vector3.zero, phase = 0, drift = Vector3.zero })
end
local nextLeaf = 1
local nextLeafAt = 0
type Ripple = { parts: { Part }, born: number, frame: CFrame }
local ripples: { Ripple } = {}
local nextRipple = 1
local function wetFootfall(position: Vector3, normal: Vector3)
	if #ripples == 0 then
		for _ = 1, 2 do
			local segments: { Part } = {}
			for _ = 1, 8 do
				local part = makePart("RainFootfallRipple", Vector3.new(0.03, 0.012, 0.1), Color3.fromRGB(184, 215, 211))
				table.insert(segments, part)
			end
			table.insert(ripples, { parts = segments, born = -math.huge, frame = CFrame.identity })
		end
	end
	local ripple = ripples[nextRipple]
	nextRipple = nextRipple % #ripples + 1
	local tangent = normal:Cross(if math.abs(normal.Z) < 0.9 then Vector3.zAxis else Vector3.xAxis).Unit
	ripple.frame = CFrame.fromMatrix(position + normal * 0.045, tangent, normal, tangent:Cross(normal))
	ripple.born = os.clock()
end

local function footfall(position: Vector3, grass: boolean)
	local now = os.clock()
	local color = if grass then Color3.fromRGB(129, 153, 78) else Color3.fromRGB(201, 177, 129)
	local count = if Quality.GetLevel() == "High" then 3 elseif Quality.GetLevel() == "Medium" then 2 else 1
	for _ = 1, count do
		local fleck = flecks[nextFleck]
		nextFleck = nextFleck % #flecks + 1
		fleck.born = now
		fleck.origin = position + Vector3.new(random:NextNumber(-0.2, 0.2), 0.04, random:NextNumber(-0.2, 0.2))
		fleck.velocity = Vector3.new(random:NextNumber(-1.2, 1.2), random:NextNumber(1.1, 2.2), random:NextNumber(-1.2, 1.2))
		fleck.color = color
	end
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.RespectCanCollide = true
rayParams.IgnoreWater = true
local water: { Instance } = CollectionService:GetTagged("Water")
local filterDirty = true
local connections: { RBXScriptConnection } = {}
table.insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	listener.Parent = workspace.CurrentCamera
end))
table.insert(connections, CollectionService:GetInstanceAddedSignal("Water"):Connect(function(inst)
	table.insert(water, inst)
	filterDirty = true
end))
table.insert(connections, CollectionService:GetInstanceRemovedSignal("Water"):Connect(function(inst)
	local index = table.find(water, inst)
	if index then table.remove(water, index) end
	filterDirty = true
end))
local dockPositions: { Vector3 } = {}
for _, dock in Layout.Docks do table.insert(dockPositions, dock.Spawn) end
local surfTarget: Vector3? = nil
local surfPlaced = false
local lastCoastScan: Vector3? = nil
local lastCoastScanAt = -math.huge
type CoastScan = { position: Vector3, best: Vector3?, distance: number, index: number }
local coastScan: CoastScan? = nil
local nextCall = 0
local lastStep = -math.huge
local lastPosition: Vector3? = nil
local elapsed = 0
local volume = 0
local gullsVisible = false
local filteredCharacter: Model? = nil

local function updateRayFilter(character: Model)
	if filteredCharacter == character and not filterDirty then return end
	local excluded: { Instance } = { character, root }
	for _, inst in water do table.insert(excluded, inst) end
	rayParams.FilterDescendantsInstances = excluded
	filteredCharacter = character
	filterDirty = false
end

local function surfaceKind(hit: RaycastResult): "Grass" | "Sand"?
	local material = hit.Material
	if material == Enum.Material.Grass or material == Enum.Material.LeafyGrass then return "Grass" end
	if material == Enum.Material.Sand then return "Sand" end
	local part = hit.Instance
	-- The rebuilt islands use colored Plastic wedges for both grass and sand.
	if part:IsA("BasePart") and (part.Name == "GroundFacet" or string.match(part.Name, "^Ground_")) then
		local color = part.Color
		if color.G > color.R * 1.04 then return "Grass" end
		if color.R > color.G * 1.03 then return "Sand" end
	end
	return nil
end

local function nearIsland(position: Vector3): boolean
	for _, box in Layout.Obstacles do
		if position.X >= box.MinX - 80 and position.X <= box.MaxX + 80
			and position.Z >= box.MinZ - 80 and position.Z <= box.MaxZ + 80 then return true end
	end
	-- Deep Reef has an irregular coastline outside the dock obstacle.
	return position.X >= -1152 and position.X <= -200 and position.Z >= -4608 and position.Z <= -3576
end

local function beginCoastScan(position: Vector3, dock: Vector3?, dockDistance: number): CoastScan?
	local best = if dock and dockDistance < 130 then dock else nil
	if not nearIsland(position) then
		surfTarget = best
		return nil
	end
	return { position = position, best = best, distance = if best then dockDistance else 130, index = 0 }
end

local function advanceCoastScan(scan: CoastScan, character: Model): boolean
	updateRayFilter(character)
	-- Spread the 25 surface probes across five updates.
	for _ = 1, 5 do
		local index = scan.index
		if index >= 25 then return true end
		local radius = if index == 0 then 0 elseif index <= 8 then 18 elseif index <= 16 then 40 else 65
		local a = ((index - 1) % 8) * math.pi / 4
		local x = scan.position.X + math.cos(a) * radius
		local z = scan.position.Z + math.sin(a) * radius
		local hit = workspace:Raycast(Vector3.new(x, 9, z), Vector3.new(0, -13, 0), rayParams)
		if hit and hit.Position.Y >= -1.5 and hit.Position.Y <= 2.5 and surfaceKind(hit) == "Sand" then
			local d = (hit.Position - scan.position).Magnitude
			if d < scan.distance then
				scan.distance = d
				scan.best = hit.Position + Vector3.new(0, 0.2, 0)
			end
		end
		scan.index += 1
	end
	return scan.index >= 25
end

local function hideGulls()
	if not gullsVisible then return end
	gullsVisible = false
	for _, gull in gulls do
		gull.body.Transparency = 1
		gull.left.Transparency = 1
		gull.right.Transparency = 1
	end
end

table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	elapsed += dt
	local quality = Quality.GetLevel()
	if elapsed < (if quality == "Low" then 1 / 8 else 1 / 12) then return end
	local stepDt = elapsed
	elapsed = 0
	debug.profilebegin("Fishnett/AmbientLife")
	local now = os.clock()
	local character = player.Character
	local hrp = if character then character:FindFirstChild("HumanoidRootPart") else nil
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local camera = workspace.CurrentCamera
	local nearest: Vector3? = nil
	local distance = math.huge
	if hrp and hrp:IsA("BasePart") and camera then
		for _, dock in dockPositions do
			local d = (hrp.Position - dock).Magnitude
			if d < distance then nearest, distance = dock, d end
		end
	end
	local above = camera ~= nil and camera.CFrame.Position.Y > 0
	if above and character and hrp and hrp:IsA("BasePart") then
		local position = hrp.Position
		if not coastScan and (not lastCoastScan or (position - lastCoastScan).Magnitude > 18 or now - lastCoastScanAt > 3) then
			coastScan = beginCoastScan(position, nearest, distance)
			lastCoastScan, lastCoastScanAt = position, now
		end
		local scan = coastScan
		if scan and advanceCoastScan(scan, character) then
			surfTarget = scan.best
			coastScan = nil
		end
	else
		surfTarget = nil
		lastCoastScan = nil
		coastScan = nil
	end
	local target = surfTarget
	local relocating = target ~= nil and surfPlaced and (surfAnchor.Position - target).Magnitude > 45
	local targetVolume = if above and target and not relocating then 0.22 else 0
	volume += (targetVolume - volume) * (1 - math.exp(-stepDt * 3))
	if target then
		if not surfPlaced or (relocating and volume < 0.015) then
			surfAnchor.Position = target
			surfPlaced = true
		elseif not relocating then
			surfAnchor.Position = surfAnchor.Position:Lerp(target, 1 - math.exp(-stepDt * 4))
		end
	end
	surf.Volume = if target and not relocating then volume else 0
	if surf.Volume > 0.002 then
		prepareSound(surf)
		if surf.IsReady and not surf.IsPlaying then surf:Play() end
	elseif surf.IsPlaying then
		surf:Stop()
	end

	local daytime = Lighting.ClockTime >= 6 and Lighting.ClockTime < 18.5
	if nearest and distance < 175 and above and daytime and quality ~= "Low" then
		gullsVisible = true
		local t = workspace:GetServerTimeNow()
		for i, gull in gulls do
			if quality == "Medium" and i > 2 then
				if gull.body.Transparency ~= 1 then
					gull.body.Transparency = 1
					gull.left.Transparency = 1
					gull.right.Transparency = 1
				end
				continue
			end
			local a = t * 0.13 + gull.offset
			local pos = nearest + Vector3.new(math.cos(a) * 58, 24 + gull.offset * 5 + math.sin(a * 2) * 2, math.sin(a) * 42)
			local tangent = Vector3.new(-math.sin(a) * 58, 0.8 * math.cos(a * 2), math.cos(a) * 42)
			local frame = CFrame.lookAt(pos, pos + tangent)
			local flap = math.sin(t * 5 + gull.offset * 3) * 0.32
			gull.body.CFrame = frame
			gull.left.CFrame = frame * CFrame.new(-0.48, 0, 0) * CFrame.Angles(0, 0, -flap)
			gull.right.CFrame = frame * CFrame.new(0.48, 0, 0) * CFrame.Angles(0, 0, flap)
			gull.body.Transparency = 0
			gull.left.Transparency = 0
			gull.right.Transparency = 0
		end
		gullAnchor.Position = gulls[1].body.Position
		if now >= nextCall and (camera :: Camera).CFrame.Position.Y > 0
			and ((camera :: Camera).CFrame.Position - gullAnchor.Position).Magnitude < 90 then
			prepareSound(gullCall)
			if gullCall.IsReady and not gullCall.IsPlaying then gullCall:Play() end
			if gullCall.IsPlaying then nextCall = now + random:NextNumber(14, 26) end
		end
	else
		hideGulls()
		if gullCall.IsPlaying then gullCall:Stop() end
	end

	-- A few windborne leaves appear near grass, even while the player stands still.
	if quality ~= "Low" and above and daytime and character and hrp and hrp:IsA("BasePart")
		and camera and (camera.CFrame.Position - hrp.Position).Magnitude < 30
		and player:GetAttribute("IsSwimming") ~= true and now >= nextLeafAt then
		nextLeafAt = now + random:NextNumber(2, 3.5)
		local weather = Environment.GetOceanSnapshot().weather
		if weather == "Clear" or weather == "Breezy" then
			updateRayFilter(character)
			local angle = random:NextNumber(0, math.pi * 2)
			local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(4, 9)
			local hit = workspace:Raycast(hrp.Position + offset + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), rayParams)
			if hit and surfaceKind(hit) == "Grass" then
				local limit = if quality == "Medium" then 2 else 4
				if nextLeaf > limit then nextLeaf = 1 end
				local leaf = leaves[nextLeaf]
				nextLeaf = nextLeaf % limit + 1
				leaf.born = now
				leaf.origin = hit.Position + Vector3.new(0, random:NextNumber(1.2, 3.5), 0)
				leaf.phase = random:NextNumber(0, math.pi * 2)
				leaf.drift = Vector3.new(if weather == "Breezy" then 1.7 else 0.9, 0, -0.4)
			end
		end
	end
	for i, leaf in leaves do
		local age = now - leaf.born
		if age >= 4.5 or quality == "Low" or (quality == "Medium" and i > 2)
			or (camera and (leaf.origin - camera.CFrame.Position).Magnitude > 35) then
			if leaf.born ~= -math.huge then
				leaf.part.Transparency = 1
				leaf.born = -math.huge
			end
		else
			local fade = math.min(age * 2, (4.5 - age) * 1.5, 1)
			leaf.part.Position = leaf.origin + leaf.drift * age
				+ Vector3.new(0, math.sin(age * 3 + leaf.phase) * 0.25 - age * 0.17, 0)
			leaf.part.CFrame = CFrame.new(leaf.part.Position) * CFrame.Angles(age * 2 + leaf.phase, age * 1.4, math.sin(age * 3))
			leaf.part.Transparency = 1 - fade * 0.75
		end
	end

	if hrp and hrp:IsA("BasePart") and humanoid and character and humanoid.Health > 0
		and humanoid.FloorMaterial ~= Enum.Material.Air and not humanoid.Sit
		and player:GetAttribute("IsSwimming") ~= true and humanoid.MoveDirection.Magnitude > 0.1 then
		local pos = hrp.Position
		local previous = lastPosition
		lastPosition = pos
		if previous and (pos - previous).Magnitude < 6 and now - lastStep > 0.38 then
			local speed = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z).Magnitude
			if speed > 2 then
				lastStep = now
				updateRayFilter(character)
				local hit = workspace:Raycast(pos, Vector3.new(0, -6, 0), rayParams)
				if hit then
					local surface = surfaceKind(hit)
					if surface then footfall(hit.Position, surface == "Grass") end
					local weather = Environment.GetOceanSnapshot().weather
					if (weather == "LightRain" or weather == "Rain" or weather == "Squall") and hit.Normal.Y > 0.75 then
						wetFootfall(hit.Position, hit.Normal)
					end
				end
			end
		end
	else
		lastPosition = nil
	end
	for _, fleck in flecks do
		local age = now - fleck.born
		if age >= 0.42 then
			if fleck.born ~= -math.huge then
				fleck.part.Transparency = 1
				fleck.born = -math.huge
			end
		else
			local u = age / 0.42
			fleck.part.Position = fleck.origin + fleck.velocity * age - Vector3.new(0, 3 * age * age, 0)
			fleck.part.Color = fleck.color
			fleck.part.Size = Vector3.one * (0.085 * (1 - u) + 0.015)
			fleck.part.Transparency = 0.25 + 0.75 * u
		end
	end
	for index, ripple in ripples do
		local age = now - ripple.born
		if age >= 0.55 or (quality == "Low" and index > 1) then
			if ripple.born ~= -math.huge then
				for _, part in ripple.parts do part.Transparency = 1 end
				ripple.born = -math.huge
			end
			continue
		end
		local u = math.clamp(age / 0.55, 0, 1)
		local radius = 0.12 + u * 0.9
		for i, part in ripple.parts do
			local a = (i - 1) * math.pi / 4
			local b = i * math.pi / 4
			local p = ripple.frame:PointToWorldSpace(Vector3.new(math.cos(a) * radius, 0, math.sin(a) * radius))
			local q = ripple.frame:PointToWorldSpace(Vector3.new(math.cos(b) * radius, 0, math.sin(b) * radius))
			part.CFrame = CFrame.lookAt((p + q) * 0.5, q, ripple.frame.UpVector)
			part.Size = Vector3.new(0.035 * (1 - u) + 0.008, 0.012, (q - p).Magnitude * 0.84)
			part.Transparency = 0.48 + u * 0.52
		end
	end
	debug.profileend()
end))

script.Destroying:Connect(function()
	for _, connection in connections do connection:Disconnect() end
	listener:Destroy()
	root:Destroy()
end)
