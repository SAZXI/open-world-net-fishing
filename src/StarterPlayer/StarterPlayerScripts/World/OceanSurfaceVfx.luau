--!strict
-- Local, surface-following accents for weather, calm currents, ocean surges,
-- and lightweight open-sea ambient cues (surface dimples, drifting foam wisps,
-- and circling gulls above active Hotspots). Visual-only; zero physics impact.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))
local Environment = require(script.Parent:WaitForChild("WorldEnvironmentController"))
local Waves = require(script.Parent:WaitForChild("OceanWaveVisualController"))
local AmbientQuality = require(script.Parent:WaitForChild("AmbientQuality"))

local OceanSurfaceVfx = {}
local initialized = false
local STEP = 0.08
local SEGMENTS = 8
local DIMPLE_SEGMENTS = 10
local DIMPLE_POOL_COUNT = 3
local FOAM_WISP_COUNT = 4
local HOTSPOT_GULL_COUNT = 3

local CLEAR_GLINT_COLOR = Color3.fromRGB(208, 238, 248)
local FOAM_WISP_COLOR = Color3.fromRGB(224, 246, 252)
local DIMPLE_COLOR = Color3.fromRGB(214, 242, 250)

type Patch = { parts: { Part }, position: Vector3?, seed: number, waterPoints: { [number]: Vector3 }, driftable: { [number]: boolean } }
type DimpleRing = { parts: { Part }, center: Vector3?, bornAt: number, duration: number, maxRadius: number }
type FoamWisp = { part: Part, anchor: Vector3?, seed: number, length: number }
type HotspotGull = { body: Part, left: Part, right: Part, phase: number, radius: number, height: number }

local function makeCosmeticPart(parent: Instance, name: string, color: Color3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.Color = color or CLEAR_GLINT_COLOR
	p.Transparency = 1
	p.Size = Vector3.new(0.04, 0.04, 0.04)
	p.Parent = parent
	return p
end

local function makePatch(parent: Folder, name: string): Patch
	local parts: { Part } = {}
	for i = 1, SEGMENTS do
		table.insert(parts, makeCosmeticPart(parent, name .. "_" .. tostring(i)))
	end
	return { parts = parts, position = nil, seed = 0, waterPoints = {}, driftable = {} }
end

local function makeDimple(parent: Folder, index: number): DimpleRing
	local parts: { Part } = {}
	for i = 1, DIMPLE_SEGMENTS do
		table.insert(parts, makeCosmeticPart(parent, string.format("SurfaceDimple_%d_%d", index, i), DIMPLE_COLOR))
	end
	return { parts = parts, center = nil, bornAt = -100, duration = 1.6, maxRadius = 2.6 }
end

local function makeHotspotGull(parent: Folder, index: number): HotspotGull
	local body = makeCosmeticPart(parent, "HotspotGullBody_" .. tostring(index), Color3.fromRGB(234, 236, 226))
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(0.24, 0.22, 0.82)
	local left = makeCosmeticPart(parent, "HotspotGullWingL_" .. tostring(index), Color3.fromRGB(210, 218, 216))
	left.Shape = Enum.PartType.Ball
	left.Size = Vector3.new(0.92, 0.08, 0.28)
	local right = makeCosmeticPart(parent, "HotspotGullWingR_" .. tostring(index), Color3.fromRGB(210, 218, 216))
	right.Shape = Enum.PartType.Ball
	right.Size = Vector3.new(0.92, 0.08, 0.28)
	return {
		body = body,
		left = left,
		right = right,
		phase = (index - 1) * (math.pi * 2 / HOTSPOT_GULL_COUNT),
		radius = 12 + index * 3.5,
		height = 17 + index * 2.8,
	}
end

local function hidePatch(patch: Patch)
	for _, part in patch.parts do
		if part.Transparency ~= 1 then part.Transparency = 1 end
	end
end

local function hideDimple(dimple: DimpleRing)
	for _, part in dimple.parts do
		if part.Transparency ~= 1 then part.Transparency = 1 end
	end
end

local function hideGull(gull: HotspotGull)
	if gull.body.Transparency ~= 1 then gull.body.Transparency = 1 end
	if gull.left.Transparency ~= 1 then gull.left.Transparency = 1 end
	if gull.right.Transparency ~= 1 then gull.right.Transparency = 1 end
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

-- Point emitters stay on checked water and never carry particles to a new anchor.
local NIGHT_DRIFT_OFFSET = Vector3.new(1.65, 0, 0.8)
local SOFT_MOTE = "rbxasset://textures/particles/smoke_main.dds"
local PEARL_MOTE = "rbxasset://textures/particles/sparkles_main.dds"
local EVENT_STYLES: { [string]: { color: ColorSequence, size: number, rate: number, life: NumberRange } } = {
	GlowtideSurge = { color = ColorSequence.new(Color3.fromRGB(95, 250, 200), Color3.fromRGB(255, 233, 157)), size = 1.25, rate = 6.2, life = NumberRange.new(0.85, 1.45) },
	NightDrift = { color = ColorSequence.new(Color3.fromRGB(155, 176, 253), Color3.fromRGB(231, 243, 255)), size = 0.37, rate = 1.5, life = NumberRange.new(1.4, 2.15) },
	DeepFrenzy = { color = ColorSequence.new(Color3.fromRGB(92, 236, 167), Color3.fromRGB(255, 192, 148)), size = 0.82, rate = 15.0, life = NumberRange.new(0.28, 0.55) },
}

local function hideMotes(patch: Patch)
	for _, part in ipairs(patch.parts) do
		local e = part:FindFirstChildWhichIsA("Attachment")
		local emitter = if e then e:FindFirstChildWhichIsA("ParticleEmitter") else nil
		if emitter and emitter.Enabled then
			emitter.Enabled = false
			emitter:Clear()
		end
	end
end

local function drawEventMotes(patch: Patch, id: string, strength: number, time: number,
	steady: boolean, low: boolean, opening: number?)
	local style = EVENT_STYLES[id]
	if not style then hideMotes(patch); return end
	local isGlow = id == "GlowtideSurge"
	local isNight = id == "NightDrift"
	local isDeep = id == "DeepFrenzy"
	local drawn = 0
	local sourceLimit = if low then 2 elseif isGlow then 6 elseif isNight then 3 else 4
	for i, part in ipairs(patch.parts) do
		local p = patch.waterPoints[i]
		local attachment = part:FindFirstChildWhichIsA("Attachment")
		local emitter = if attachment then attachment:FindFirstChildWhichIsA("ParticleEmitter") else nil
		if not p or drawn >= sourceLimit then
			if emitter and emitter.Enabled then emitter.Enabled = false; emitter:Clear() end
			continue
		end
		drawn += 1
		if not emitter then
			local point = Instance.new("Attachment")
			point.Parent = part
			emitter = Instance.new("ParticleEmitter")
			emitter.Name = "SurfacePlankton"
			emitter.Enabled = false
			emitter.Speed = NumberRange.new(0)
			emitter.Acceleration = Vector3.zero
			emitter.VelocityInheritance = 0
			emitter.LockedToPart = true
			emitter.LightEmission = 0.63
			emitter.LightInfluence = 0.12
			emitter.Rotation = NumberRange.new(0, 180)
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.29, 0.35),
				NumberSequenceKeypoint.new(0.64, 0.56), NumberSequenceKeypoint.new(1, 1),
			})
			emitter.Parent = point
		end
		if emitter:GetAttribute("EventStyle") ~= id then
			emitter:Clear()
			emitter:SetAttribute("EventStyle", id)
			emitter.Texture = if isNight then PEARL_MOTE else SOFT_MOTE
			emitter.Color = style.color
			local peakTransparency = if isGlow then 0.48 elseif isNight then 0.20 else 0.33
			emitter.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.26, peakTransparency),
				NumberSequenceKeypoint.new(0.60, peakTransparency + 0.15), NumberSequenceKeypoint.new(1, 1),
			})
			emitter.Lifetime = style.life
			emitter.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, style.size * 0.18),
				NumberSequenceKeypoint.new(0.40, style.size),
				NumberSequenceKeypoint.new(1, style.size * 0.16),
			})
		end
		if emitter:GetAttribute("WaterAnchor") ~= p then
			emitter:Clear()
			emitter:SetAttribute("WaterAnchor", p)
		end
		local point = p
		local rate = style.rate
		if steady then
			-- Preserve wide washes, sparse pearls, and tight foam clusters without pulses.
			rate *= if isDeep then 0.12 else 0.48
		elseif isGlow then
			-- One broad, coherent crest rolls diagonally through neighboring patches.
			local phase = (time / 4.4 - p.X * 0.033 - p.Z * 0.021) % 1
			local crest = math.exp(-((phase - 0.5) / 0.19) ^ 2)
			local arrival = if opening and not low then math.sin(opening * math.pi) * 0.35 else 0
			rate *= 0.13 + 0.87 * crest + arrival
		elseif isNight then
			-- Independent pearls glide slowly within separately verified water strips.
			local shift = math.sin(time * 0.48 + patch.seed * 6 + i * 1.76)
			if patch.driftable[i] and not low then point += NIGHT_DRIFT_OFFSET * shift end
			rate *= 0.74 + 0.26 * math.sin(time * 0.9 + i * 2.61 + patch.seed * 9)
		else
			-- Double boil: two nearby bursts, then a distinct lull in the same cluster.
			local phase = if opening then opening * 0.47 else (time / 5.8 + patch.seed * 1.2) % 1
			local first = math.exp(-((phase - 0.12) / 0.038) ^ 2)
			local second = math.exp(-((phase - 0.26) / 0.048) ^ 2)
			rate *= math.max(first, second * 0.57)
		end
		part.Position = Vector3.new(point.X, Waves.SampleVisibleHeight(point.X, point.Z, time) + 0.14, point.Z)
		emitter.Rate = rate * strength * (if low then 0.62 else 1)

		emitter.Enabled = true
	end
end

local function surfacePoint(x: number, z: number, time: number): Vector3
	local y = Waves.SampleSurfaceHeight(x, z, time)
	return Vector3.new(x, y + 0.11, z)
end

-- Each segment follows a short path. Coordinates are local to a patch on the sea.
local function pathPoint(kind: string, segment: number, endPoint: number, age: number): Vector2?
	local t = (segment - 1 + endPoint) / SEGMENTS
	if kind == "LightRain" or kind == "Rain" then
		local angle = t * math.pi * 2
		local r = if kind == "Rain" then 0.12 + age * 1.15 else 0.1 + age * 0.9
		return Vector2.new(math.cos(angle) * r, math.sin(angle) * r)
	elseif kind == "Misty" then
		local half = if segment <= 4 then 0 else 1
		local u = ((segment - 1) % 4 + endPoint) / 4
		return Vector2.new((u - 0.5) * (2.5 + age) + half * 0.6, half * 0.8 + math.sin(u * math.pi) * 0.3)
	elseif kind == "StormSurge" or kind == "Squall" then
		return nil
	elseif kind == "Clear" then
		-- Gentle, widely spaced calm-sea current glints (kept soft and subordinate to fish).
		local pair = math.floor((segment - 1) / 2)
		if pair >= 2 then return nil end
		local u = ((segment - 1) % 2 + endPoint) / 2
		local drift = (age - 0.5) * 1.4
		return Vector2.new((u - 0.5) * 2.4 + drift, (pair - 0.5) * 1.35 + math.sin(u * math.pi) * 0.14)
	else
		-- Breezy weather carries narrow, broken surface streaks.
		local pair = math.floor((segment - 1) / 2)
		local u = ((segment - 1) % 2 + endPoint) / 2
		return Vector2.new((u - 0.5) * (2 + age), pair * 0.38 - 0.6 + math.sin(u * math.pi) * 0.12)
	end
end

local function drawPatch(patch: Patch, kind: string, color: Color3, strength: number, time: number, steady: boolean, opening: number?)
	local pos = patch.position
	if not pos or strength <= 0.01 then hidePatch(patch); return end
	local period = if kind == "LightRain" then 1.15 elseif kind == "Rain" then 1.02 elseif kind == "Squall" then 1.4 elseif kind == "Clear" then 5.2 else 3.8
	local age = if opening then opening elseif steady then 0.5 else (time / period + patch.seed) % 1
	local fade = math.sin(age * math.pi) * strength
	local angle = if kind == "Clear" then math.atan2(OceanWaveMath.PRIMARY_WIND_DIR_Z, OceanWaveMath.PRIMARY_WIND_DIR_X)
		else patch.seed * math.pi * 2
	local cs, sn = math.cos(angle), math.sin(angle)
	local center = surfacePoint(pos.X, pos.Z, time)
	local slopeX = surfacePoint(pos.X + 1, pos.Z, time).Y - center.Y
	local slopeZ = surfacePoint(pos.X, pos.Z + 1, time).Y - center.Y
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
		local event = kind == "GlowtideSurge" or kind == "NightDrift"
		local p, q = world(a), world(b)
		local length = (q - p).Magnitude
		if length < 0.001 then part.Transparency = 1; continue end
		part.CFrame = CFrame.lookAt((p + q) * 0.5, q)
		local width = if opening then 0.29 elseif event then 0.20
			elseif kind == "Misty" then 0.14
			elseif kind == "Squall" then 0.10
			elseif kind == "Clear" then 0.06
			else 0.075
		part.Size = Vector3.new(width, 0.025, length)
		part.Material = if event then Enum.Material.Neon else Enum.Material.SmoothPlastic
		part.Color = color
		local opacityWeight = if event then 0.72
			elseif kind == "Misty" then 0.18
			elseif kind == "Clear" then 0.22
			else 0.48
		local minTrans = if kind == "Clear" then 0.76 else 0.28
		part.Transparency = math.clamp(1 - fade * opacityWeight, minTrans, 1)
	end
end

local function findNearestHotspotCenter(camPos: Vector3): Vector3?
	local folder = workspace:FindFirstChild("FishShadows")
	if not folder then return nil end
	local bestPos: Vector3? = nil
	local bestDist = 340
	for _, child in ipairs(folder:GetChildren()) do
		if child:IsA("Model") and child:FindFirstChild("HotspotEmitter") then
			local emitter = child:FindFirstChild("HotspotEmitter")
			if emitter and emitter:IsA("BasePart") then
				local dist = Vector2.new(emitter.Position.X - camPos.X, emitter.Position.Z - camPos.Z).Magnitude
				if dist < bestDist then
					bestDist = dist
					bestPos = emitter.Position
				end
			end
		end
	end
	return bestPos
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
	local dimples: { DimpleRing } = {}
	for i = 1, DIMPLE_POOL_COUNT do
		table.insert(dimples, makeDimple(root, i))
	end
	local foamWisps: { FoamWisp } = {}
	for i = 1, FOAM_WISP_COUNT do
		table.insert(foamWisps, {
			part = makeCosmeticPart(root, "FoamWisp_" .. tostring(i), FOAM_WISP_COLOR),
			anchor = nil,
			seed = hash(i * 7.3, 19.1),
			length = 2.6 + (i % 3) * 0.9,
		})
	end
	local hotspotGulls: { HotspotGull } = {}
	for i = 1, HOTSPOT_GULL_COUNT do
		table.insert(hotspotGulls, makeHotspotGull(root, i))
	end

	local elapsed = 0
	local lastX, lastZ = math.huge, math.huge
	local lastRefresh = -math.huge
	local lastHotspotScan = -math.huge
	local nextDimpleAt = 0
	local dimpleCursor = 0
	local cachedHotspotCenter: Vector3? = nil
	local lastEventId: WorldEventConfig.WorldEventId? = nil
	local stormWasActive = false
	local weatherKind = "Clear"
	local weatherBlend = 0
	local rng = Random.new()

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { root }

	local function hideAmbient()
		for _, d in dimples do hideDimple(d) end
		for _, w in foamWisps do
			if w.part.Transparency ~= 1 then w.part.Transparency = 1 end
		end
		for _, g in hotspotGulls do hideGull(g) end
	end

	local connection = RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < STEP then return end
		elapsed = 0
		local camera = workspace.CurrentCamera
		local wave = Waves.GetLiveWaveParams()
		if not camera or camera.CFrame.Position.Y < -2.5 then
			for _, p in weather do hidePatch(p) end
			for _, p in events do hideMotes(p) end
			hideAmbient()
			return
		end

		local snapshot = Environment.GetOceanSnapshot()
		local eventChanged = snapshot.eventId ~= lastEventId
		lastEventId = snapshot.eventId
		local eventSpec = WorldEventConfig.GetSpec(lastEventId)
		local isStorm = snapshot.eventId == "StormSurge" and snapshot.eventPhase == "Active"
		local stormChanged = isStorm ~= stormWasActive
		stormWasActive = isStorm
		local surfaceSurge = eventSpec ~= nil
			and (eventSpec.Id == "GlowtideSurge" or eventSpec.Id == "NightDrift" or eventSpec.Id == "DeepFrenzy")
		local effectiveWeather = if snapshot.weather == "Clear" and snapshot.hasMist then "Misty" else snapshot.weather
		if effectiveWeather ~= "Clear" then weatherKind = effectiveWeather end
		local targetWeather = if effectiveWeather == "Clear" then 0 else 1
		weatherBlend += (targetWeather - weatherBlend) * 0.28
		local wet = weatherBlend > 0.015 and weatherKind ~= "Clear"
		local surge = snapshot.surgeBlend > 0.015 and eventSpec ~= nil

		local cam = camera.CFrame.Position
		local gx, gz = math.floor(cam.X / 12), math.floor(cam.Z / 12)
		local look = camera.CFrame.LookVector
		local eventX, eventZ = math.floor((cam.X + look.X * 16) / 12), math.floor((cam.Z + look.Z * 16) / 12)
		local now = os.clock()
		if eventChanged or stormChanged or gx ~= lastX or gz ~= lastZ or now - lastRefresh > 2 then
			lastX, lastZ = gx, gz
			lastRefresh = now
			params.FilterDescendantsInstances = { root, Players.LocalPlayer.Character or root }
			local waterParams = if surfaceSurge
				then OceanWaterQuery.CreateParams(params.FilterDescendantsInstances) else nil
			for i = 1, 6 do
				local x = gx + ((i - 1) % 3) - 1
				local z = gz + math.floor((i - 1) / 3) - 1
				local seed = hash(x, z)
				local wx, wz = (x + 0.2 + seed * 0.6) * 12, (z + 0.8 - seed * 0.6) * 12
				local hit = workspace:Raycast(Vector3.new(wx, 35, wz), Vector3.new(0, -55, 0), params)
				local position = if hit and isWater(hit) then Vector3.new(wx, 0, wz) else nil
				weather[i].position, weather[i].seed = position, seed
				if waterParams then
					local ex = eventX + ((i - 1) % 3) - 1
					local ez = eventZ + math.floor((i - 1) / 3)
					local seedAtCell = hash(ex, ez)
					local cx = (ex + 0.2 + seedAtCell * 0.6) * 12
					local cz = (ez + 0.8 - seedAtCell * 0.6) * 12
					local patch = events[i]
					table.clear(patch.waterPoints)
					table.clear(patch.driftable)
					patch.seed = seedAtCell
					for j = 1, SEGMENTS do
						local h = hash(ex * 13 + j, ez * 17 - j)
						local angle = j * 2.39996323 + seedAtCell * math.pi * 2
						local radius = if eventSpec and eventSpec.Id == "DeepFrenzy" then 0.36 + math.sqrt(h) * 1.65 else 0.8 + math.sqrt(h) * 4.2
						local point = Vector3.new(cx + math.cos(angle) * radius, 0, cz + math.sin(angle) * radius)
						if OceanWaterQuery.IsOceanArea(point.X, point.Z, 1.1) then
							local surface = OceanWaterQuery.GetSurface(point, waterParams)
							if surface then
								patch.waterPoints[j] = surface
								patch.driftable[j] = eventSpec ~= nil and eventSpec.Id == "NightDrift"
									and OceanWaterQuery.GetSurface(surface - NIGHT_DRIFT_OFFSET, waterParams) ~= nil
									and OceanWaterQuery.GetSurface(surface + NIGHT_DRIFT_OFFSET, waterParams) ~= nil
							end
						end
					end
				end
			end
			for i, wisp in foamWisps do
				local angle = (i / FOAM_WISP_COUNT) * math.pi * 2 + wisp.seed * 1.4
				local dist = 22 + (i % 3) * 14
				local wx, wz = cam.X + math.cos(angle) * dist, cam.Z + math.sin(angle) * dist
				if OceanWaterQuery.IsOceanArea(wx, wz, 6) then
					wisp.anchor = Vector3.new(wx, 0, wz)
				else
					wisp.anchor = nil
				end
			end
		end

		local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
		local limit = if touch then 3 else 6
		local serverTime = workspace:GetServerTimeNow()
		local reducedMotion = GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
		local quality = AmbientQuality.GetLevel()
		local eventLimit = if eventSpec and eventSpec.Id == "DeepFrenzy" then (if quality == "Low" then 1 else 2)
			elseif quality == "Low" then 2 elseif touch or quality == "Medium" then 3 else 6
		local opening = if reducedMotion or not surfaceSurge or isStorm
			then nil else Environment.GetSurgeOpeningProgress(serverTime)

		-- 1. Weather, calm-day current glints, and Ocean Surge surface patches
		local weatherStrength = weatherBlend * 0.8 * (1 - 0.35 * snapshot.surgeBlend)
		local weatherColor = if weatherKind == "Squall"
			then Color3.fromRGB(167, 207, 230)
			elseif weatherKind == "Rain" then Color3.fromRGB(174, 212, 234)
			else Color3.fromRGB(188, 224, 231)
		local clearStrength = (1 - weatherBlend) * (1 - 0.6 * snapshot.surgeBlend)
		local eventDrawn = 0
		for i = 1, 6 do
			if i <= limit and not isStorm and wave.tier ~= "Low" then
				if wet then
					drawPatch(weather[i], weatherKind, weatherColor, weatherStrength, serverTime, reducedMotion)
				elseif clearStrength > 0.05 then
					drawPatch(weather[i], "Clear", CLEAR_GLINT_COLOR, clearStrength, serverTime, reducedMotion)
				else
					hidePatch(weather[i])
				end
			else
				hidePatch(weather[i])
			end

			local spec = eventSpec
			local patch = events[i]
			if surge and surfaceSurge and spec and next(patch.waterPoints) and eventDrawn < eventLimit then
				eventDrawn += 1
				drawEventMotes(patch, spec.Id, snapshot.surgeBlend, serverTime, reducedMotion, quality == "Low", opening)
			else
				hideMotes(patch)
			end
		end
		if isStorm or wave.tier == "Low" then
			hideAmbient()
			return
		end

		-- 2. Subtle open-sea surface dimple rings (occasional soft sea-life rings)
		local dimpleLimit = if touch then 2 else DIMPLE_POOL_COUNT
		if not reducedMotion and now >= nextDimpleAt then
			nextDimpleAt = now + rng:NextNumber(1.6, 3.2)
			dimpleCursor = (dimpleCursor % dimpleLimit) + 1
			local ring = dimples[dimpleCursor]
			local look = camera.CFrame.LookVector
			local baseAngle = math.atan2(look.Z, look.X) + rng:NextNumber(-1.2, 1.2)
			local dist = rng:NextNumber(18, 66)
			local dx, dz = cam.X + math.cos(baseAngle) * dist, cam.Z + math.sin(baseAngle) * dist
			if OceanWaterQuery.IsOceanArea(dx, dz, 8) then
				ring.center = Vector3.new(dx, 0, dz)
				ring.bornAt = now
				ring.duration = rng:NextNumber(1.4, 2.1)
				ring.maxRadius = rng:NextNumber(1.8, 3.1)
			end
		end
		for idx, ring in dimples do
			local center = ring.center
			local age = if center then (now - ring.bornAt) / ring.duration else 1
			if idx > dimpleLimit or reducedMotion or not center or age < 0 or age >= 1 then
				hideDimple(ring)
				continue
			end
			local radius = 0.25 + (1 - (1 - age) ^ 2) * ring.maxRadius
			local segLen = 2 * radius * math.sin(math.pi / DIMPLE_SEGMENTS) * 1.04
			local y = Waves.SampleSurfaceHeight(center.X, center.Z, serverTime) + 0.09
			local trans = math.clamp(0.70 + age * 0.30, 0.70, 1)
			for j, seg in ring.parts do
				local angle = ((j - 1) / DIMPLE_SEGMENTS) * math.pi * 2
				local p = Vector3.new(center.X + math.cos(angle) * radius, y, center.Z + math.sin(angle) * radius)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				seg.Size = Vector3.new(segLen, 0.024, 0.065)
				seg.CFrame = CFrame.lookAt(p, p + tangent) * CFrame.Angles(0, math.pi * 0.5, 0)
				seg.Transparency = trans
			end
		end

		-- 3. Drifting open-sea foam wisps (subtle wind-aligned streaks riding waves)
		local foamLimit = if touch then 2 else FOAM_WISP_COUNT
		local windDirX, windDirZ = OceanWaveMath.PRIMARY_WIND_DIR_X, OceanWaveMath.PRIMARY_WIND_DIR_Z
		local windYaw = math.atan2(-windDirX, -windDirZ)
		for idx, wisp in foamWisps do
			local anchor = wisp.anchor
			if idx > foamLimit or not anchor then
				if wisp.part.Transparency ~= 1 then wisp.part.Transparency = 1 end
				continue
			end
			local spatial = OceanWaveMath.GetSpatialScale(anchor.X, anchor.Z)
			local openFade = math.clamp((spatial - OceanWaveMath.OPEN_INNER_FLOOR) / 0.35, 0.25, 1)
			local phase = if reducedMotion then 0.5 else (serverTime * 0.14 + wisp.seed) % 1
			local drift = (phase - 0.5) * 14
			local wx = anchor.X + windDirX * drift
			local wz = anchor.Z + windDirZ * drift
			local y = Waves.SampleSurfaceHeight(wx, wz, serverTime) + 0.08
			local fade = math.sin(phase * math.pi) * openFade
			wisp.part.Size = Vector3.new(0.11, 0.025, wisp.length * (0.75 + 0.35 * fade))
			wisp.part.CFrame = CFrame.new(wx, y, wz) * CFrame.Angles(0, windYaw, 0)
			wisp.part.Transparency = math.clamp(1 - fade * 0.26, 0.72, 1)
		end

		-- 4. Circling seabirds above the nearest active Hotspot (nautical visual landmark)
		if now - lastHotspotScan >= 1.5 then
			lastHotspotScan = now
			cachedHotspotCenter = findNearestHotspotCenter(cam)
		end
		local hotspotPos = cachedHotspotCenter
		local daylight = Lighting.ClockTime >= 5.5 and Lighting.ClockTime <= 20.5
		if hotspotPos and daylight then
			local gullLimit = if touch then 2 else HOTSPOT_GULL_COUNT
			for idx, gull in hotspotGulls do
				if idx > gullLimit then
					hideGull(gull)
					continue
				end
				local orbitSpeed = if reducedMotion then 0.12 else 0.52
				local angle = serverTime * orbitSpeed + gull.phase
				local gxPos = hotspotPos.X + math.cos(angle) * gull.radius
				local gzPos = hotspotPos.Z + math.sin(angle) * gull.radius
				local bob = if reducedMotion then 0 else math.sin(serverTime * 1.4 + gull.phase) * 0.9
				local pos = Vector3.new(gxPos, gull.height + bob, gzPos)
				local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
				local cf = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, 0, math.rad(16))
				local flap = if reducedMotion then 0.08 else math.sin(serverTime * 6.5 + gull.phase * 2) * 0.32
				gull.body.CFrame = cf
				gull.left.CFrame = cf * CFrame.new(-0.46, 0.05, 0) * CFrame.Angles(0, 0, flap)
				gull.right.CFrame = cf * CFrame.new(0.46, 0.05, 0) * CFrame.Angles(0, 0, -flap)
				gull.body.Transparency = 0.08
				gull.left.Transparency = 0.08
				gull.right.Transparency = 0.08
			end
		else
			for _, gull in hotspotGulls do hideGull(gull) end
		end
	end)
end

return OceanSurfaceVfx
