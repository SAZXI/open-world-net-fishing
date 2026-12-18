--!strict
-- Local, surface-following accents for weather and ocean surges.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))
local Waves = require(script.Parent:WaitForChild("OceanWaveVisualController"))

local OceanSurfaceVfx = {}
local initialized = false
local STEP = 0.1
local SEGMENTS = 8
type Patch = { parts: { Part }, position: Vector3?, seed: number }

local function makePatch(parent: Folder, name: string): Patch
	local parts: { Part } = {}
	for i = 1, SEGMENTS do
		local p = Instance.new("Part")
		p.Name = name .. "_" .. tostring(i)
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 1
		p.Size = Vector3.new(0.04, 0.04, 0.04)
		p.Parent = parent
		table.insert(parts, p)
	end
	return { parts = parts, position = nil, seed = 0 }
end

local function hide(patch: Patch)
	for _, part in patch.parts do part.Transparency = 1 end
end

local function isWater(hit: RaycastResult): boolean
	if hit.Instance == workspace.Terrain then return hit.Material == Enum.Material.Water end
	local current: Instance? = hit.Instance
	while current and current ~= workspace do
		if CollectionService:HasTag(current, "Water") then return true end
		current = current.Parent
	end
	return false
end

local function hash(x: number, z: number): number
	return (math.sin(x * 127.1 + z * 311.7) * 43758.5453) % 1
end

local function surfacePoint(x: number, z: number, time: number, amplitude: number): Vector3
	local scale = OceanWaveMath.GetSpatialScale(x, z)
	local y = OceanWaveMath.SampleHeight(x, z, time, amplitude, scale) + OceanWaveMath.GetCoveDepression(x, z)
	return Vector3.new(x, y + 0.11, z)
end

-- Each segment follows a short path. Coordinates are local to a patch on the sea.
local function pathPoint(kind: string, segment: number, endPoint: number, age: number): Vector2?
	local t = (segment - 1 + endPoint) / SEGMENTS
	if kind == "LightRain" or kind == "GlowtideSurge" then
		local angle = t * math.pi * 2
		if kind == "GlowtideSurge" then angle = t * math.pi * 1.65 + age * 1.1 end
		local r = if kind == "LightRain" then 0.1 + age * 0.9 else 0.4 + age * 2.1 + t * 0.45
		return Vector2.new(math.cos(angle) * r, math.sin(angle) * r)
	elseif kind == "NightDrift" or kind == "Misty" then
		-- Two separated, gently curved strokes.
		local half = if segment <= 4 then 0 else 1
		local u = ((segment - 1) % 4 + endPoint) / 4
		return Vector2.new((u - 0.5) * (2.5 + age) + half * 0.6, half * 0.8 + math.sin(u * math.pi) * 0.3)
	elseif kind == "DeepFrenzy" then
		local half = if segment <= 4 then 0 else 1
		local u = ((segment - 1) % 4 + endPoint) / 4
		local angle = u * math.pi * 1.4 + age
		local sign = if half == 0 then 1 else -1
		return Vector2.new(sign * math.cos(angle) * (0.5 + age * 1.5), math.sin(angle) * (0.6 + age))
	elseif kind == "StormSurge" or kind == "Squall" then
		-- Four short chevrons facing the prevailing wind.
		local pair = math.min(3, math.floor((segment - 1) / 2))
		local side = (segment - 1) % 2
		local u = if side == 0 then endPoint else 1 - endPoint
		return Vector2.new(pair * 0.65 - 1 + u * 0.45, (if side == 0 then -1 else 1) * (1 - u) * 0.42)
	else
		-- Breezy weather carries narrow, broken surface streaks.
		local pair = math.floor((segment - 1) / 2)
		local u = ((segment - 1) % 2 + endPoint) / 2
		return Vector2.new((u - 0.5) * (2 + age), pair * 0.38 - 0.6 + math.sin(u * math.pi) * 0.12)
	end
end

local function draw(patch: Patch, kind: string, color: Color3, strength: number, now: number, waveTime: number, amplitude: number)
	local pos = patch.position
	if not pos or strength <= 0.01 then hide(patch); return end
	local period = if kind == "LightRain" then 1.15 elseif kind == "Squall" then 1.4 else 3.8
	local age = (now / period + patch.seed) % 1
	local fade = math.sin(age * math.pi) * strength
	local angle = patch.seed * math.pi * 2
	local cs, sn = math.cos(angle), math.sin(angle)
	-- Approximate the small patch with the local surface tangent. Sampling the
	-- wave spectrum for every segment endpoint is unnecessary at this scale.
	local center = surfacePoint(pos.X, pos.Z, waveTime, amplitude)
	local slopeX = surfacePoint(pos.X + 1, pos.Z, waveTime, amplitude).Y - center.Y
	local slopeZ = surfacePoint(pos.X, pos.Z + 1, waveTime, amplitude).Y - center.Y
	local function world(p: Vector2): Vector3
		local dx = p.X * cs - p.Y * sn
		local dz = p.X * sn + p.Y * cs
		return Vector3.new(pos.X + dx, center.Y + slopeX * dx + slopeZ * dz, pos.Z + dz)
	end
	for i, part in patch.parts do
		local a = pathPoint(kind, i, 0, age)
		local b = pathPoint(kind, i, 1, age)
		if not a or not b or (a - b).Magnitude < 0.001 then
			part.Transparency = 1
			continue
		end
		local event = kind == "GlowtideSurge" or kind == "NightDrift" or kind == "DeepFrenzy" or kind == "StormSurge"
		local scale = if event then 1.55 else 1
		local p, q = world(a * scale), world(b * scale)
		local length = (q - p).Magnitude
		if length < 0.001 then part.Transparency = 1; continue end
		part.CFrame = CFrame.lookAt((p + q) * 0.5, q)
		local width = if event then 0.18 elseif kind == "Misty" then 0.14 elseif kind == "Squall" then 0.10 else 0.075
		part.Size = Vector3.new(width, 0.025, length)
		part.Material = if event then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = if kind == "DeepFrenzy" and i > 4 then Color3.fromRGB(255, 166, 134) else color
		part.Transparency = math.clamp(1 - fade * (if event then 0.72 elseif kind == "Misty" then 0.18 else 0.48), 0.28, 1)
	end
end

function OceanSurfaceVfx.Init()
	if initialized then return end
	initialized = true
	local root = Instance.new("Folder")
	root.Name = "LocalOceanSurfaceAccents"
	root.Parent = workspace
	local weather: { Patch } = {}
	local events: { Patch } = {}
	for i = 1, 6 do
		table.insert(weather, makePatch(root, "Weather"))
		table.insert(events, makePatch(root, "Surge"))
	end
	local elapsed = 0
	local lastX, lastZ = math.huge, math.huge
	local lastRefresh = -math.huge
	local lastEventId: string? = nil
	local weatherKind = "Clear"
	local weatherBlend = 0
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root }
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < STEP then return end
		elapsed = 0
		local camera = workspace.CurrentCamera
		local snapshot = Environment.GetOceanSnapshot()
		if snapshot.eventId then lastEventId = snapshot.eventId end
		local eventSpec = WorldEventConfig.GetSpec(lastEventId)
		if snapshot.weather ~= "Clear" then weatherKind = snapshot.weather end
		local targetWeather = if snapshot.weather == "Clear" then 0 else 1
		weatherBlend += (targetWeather - weatherBlend) * 0.28
		local wet = weatherBlend > 0.015 and weatherKind ~= "Clear"
		local surge = snapshot.surgeBlend > 0.015 and eventSpec ~= nil
		if not camera or camera.CFrame.Position.Y < -3 or (not wet and not surge) then
			for _, p in weather do hide(p) end
			for _, p in events do hide(p) end
			return
		end
		local cam = camera.CFrame.Position
		local gx, gz = math.floor(cam.X / 12), math.floor(cam.Z / 12)
		local now = os.clock()
		if gx ~= lastX or gz ~= lastZ or now - lastRefresh > 2 then
			lastX, lastZ = gx, gz
			lastRefresh = now
			params.FilterDescendantsInstances = { root, if game.Players.LocalPlayer.Character then game.Players.LocalPlayer.Character else root }
			for i = 1, 6 do
				local x = gx + ((i - 1) % 3) - 1
				local z = gz + math.floor((i - 1) / 3) - 1
				local seed = hash(x, z)
				local wx, wz = (x + 0.2 + seed * 0.6) * 12, (z + 0.8 - seed * 0.6) * 12
				local hit = workspace:Raycast(Vector3.new(wx, 35, wz), Vector3.new(0, -55, 0), params)
				local position = if hit and isWater(hit) then Vector3.new(wx, 0, wz) else nil
				weather[i].position, weather[i].seed = position, seed
				events[i].position, events[i].seed = position, (seed + 0.37) % 1
			end
		end
		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local limit = if touch then 3 else 6
		local time = workspace:GetServerTimeNow()
		local amp = Waves.GetLiveWaveParams().amplitude
		local weatherColor = if weatherKind == "Squall" then Color3.fromRGB(167, 207, 230) else Color3.fromRGB(188, 224, 231)
		for i = 1, 6 do
			if wet and i <= limit then draw(weather[i], weatherKind, weatherColor, weatherBlend * 0.8, time, time, amp) else hide(weather[i]) end
			local spec = eventSpec
			if surge and spec and i <= limit then draw(events[i], spec.Id, spec.AccentColor, snapshot.surgeBlend, time, time, amp) else hide(events[i]) end
		end
	end)
end

return OceanSurfaceVfx
