--!strict
--[[
	Client-side fish shadow renderer:
	- Hydrates active shadows via RequestShadowSnapshot -> ShadowSnapshot.
	- Smoothly interpolates server waypoint segments against workspace:GetServerTimeNow().
	- Smooth 1.5s fade-in (1 -> 0.45) on spawn and 1.5s fade-out (0.45 -> 1) on despawn.
	- Calm tail sway, heading turn, Uncommon shimmer hint, and FishShadow tagging for NetAimPreview.
]]

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local VisibleFish = require(Shared:WaitForChild("VisibleFishPrototype"))

local FishVisualRigUtil = require(script.Parent:WaitForChild("FishVisualRigUtil"))
local MutationVfx = require(script.Parent:WaitForChild("MutationVfx"))
local FishCatchAnimation = require(script.Parent:WaitForChild("FishCatchAnimation"))
local SurfaceSampling = require(script.Parent:WaitForChild("FishSurfaceSampling"))
local BedClearance = require(script.Parent:WaitForChild("FishBedClearance"))
local World = script.Parent.Parent:WaitForChild("World")
local WorldEnvironment = require(World:WaitForChild("WorldEnvironmentController"))
local AmbientQuality = require(World:WaitForChild("AmbientQuality"))

export type FishShadowRemotes = {
	RequestShadowSnapshot: RemoteEvent,
	ShadowSnapshot: RemoteEvent,
	ShadowSpawned: RemoteEvent,
	ShadowUpdated: RemoteEvent,
	ShadowDespawned: RemoteEvent,
	HotspotSpawned: RemoteEvent,
	HotspotDespawned: RemoteEvent,
}

type ClientShadowEntry = {
	shadowId: string,
	zoneId: string,
	rarity: string,
	sizeClass: string,
	shadowGroup: FishConfig.ShadowGroupId?,
	displaySpeciesId: string?,
	visualDepth: number?,
	mutations: { string },
	sourceData: { [string]: any },
	hotspotId: string?,
	behavior: FishConfig.ArchetypeBehaviorSpec,
	sizeScalar: FishConfig.SizeScalarSpec,
	sizeSpec: FishConfig.ShadowSizeSpec,
	isTrophy: boolean,
	stock: number,
	startPos: Vector3,
	endPos: Vector3,
	moveStartTime: number,
	moveDuration: number,
	model: Model,
	rigHandle: FishVisualRigUtil.RiggedFishHandle?,
	heroHandle: FishVisualRigUtil.RiggedFishHandle?,
	bedCache: BedClearance.Cache,
	heroClear: boolean,
	bodyPart: BasePart,
	tailPart: Part?,
	shimmerPart: Part?,
	yaw: number,
	yawVelocity: number,
	pitch: number,
	roll: number,
	prevPos: Vector3,
	phaseSeed: number,
	surfaceHeight: number,
	nextWaveSampleAt: number,
	spawnedAt: number,
	fadeAlpha: number,
	despawning: boolean,
	despawnStartedAt: number,
	despawnStartAlpha: number,
	dartUntil: number,
	nextWakeRippleAt: number,
}

type ClientHotspotEntry = {
	hotspotId: string,
	hotspotType: string,
	centerPos: Vector3,
	radius: number,
	color: Color3,
	model: Model,
	outerSegments: { Part },
	innerSegments: { Part },
	particles: ParticleEmitter,
	surface: SurfaceSampling.Cache,
	liveSpawnAt: number?,
	deepFrenzyMarker: boolean,
	lastBoilEventStart: number?,
	boilStartedAt: number?,
	spawnedAt: number,
	fadeAlpha: number,
	despawning: boolean,
	despawnStartedAt: number,
	despawnStartAlpha: number,
}

local FOLDER_NAME = "FishShadows"
local TARGET_TRANSPARENCY = 0.40
local SHADOW_ONLY_TRANSPARENCY = 0.36
local SHADOW_HERO_TRANSPARENCY = 0.50
local SHADOW_SURFACE_Y = 0.015
local SHIMMER_TRANSPARENCY = 0.78
local TROPHY_SHIMMER_COLOR = Color3.fromRGB(255, 240, 150)
local FADE_IN_DURATION = 0.45
local FADE_OUT_DURATION = 1.5
local HOTSPOT_FADE_DURATION = 2.0
local HOTSPOT_OUTER_SEGMENTS = 24
local HOTSPOT_INNER_SEGMENTS = 18
local MAX_VISIBLE_HERO_SWIMMERS = 72
local LOW_VISIBLE_HERO_SWIMMERS = 32
local HERO_SWIMMER_RANGE = 95
local HERO_SWIMMER_HYSTERESIS = 12
local HERO_BUDGET_REFRESH_INTERVAL = 0.40

local RARITY_BODY_COLORS: { [string]: Color3 } = {
	Common = Color3.fromRGB(14, 28, 40),
	Uncommon = Color3.fromRGB(16, 48, 66),
	Unusual = Color3.fromRGB(14, 58, 52),
	Fine = Color3.fromRGB(36, 32, 76),
	Rare = Color3.fromRGB(18, 36, 78),
	DoubleRare = Color3.fromRGB(68, 22, 44),
	SuperRare = Color3.fromRGB(28, 30, 72),
}

local RARITY_SHIMMER_COLORS: { [string]: Color3 } = {
	Uncommon = Color3.fromRGB(58, 178, 214),
	Unusual = Color3.fromRGB(82, 224, 168),
	Fine = Color3.fromRGB(154, 134, 255),
	Rare = Color3.fromRGB(255, 206, 86),
	DoubleRare = Color3.fromRGB(255, 110, 148),
	SuperRare = Color3.fromRGB(255, 236, 152),
}

local FishShadowVisualController = {}
local activeShadows: { [string]: ClientShadowEntry } = {}
local pendingShadows: { [string]: { [string]: any } } = {}
local activeHotspots: { [string]: ClientHotspotEntry } = {}
local shadowsFolder: Folder
local nextHeroBudgetRefreshAt = 0
local nextPendingRefreshAt = 0
local nextWaveTierCheckAt = 0
local lowWaveSampling = false
local nextVisualUpdateAt = 0
local lastVisualUpdateAt = 0

local function easeInOutSine(t: number): number
	return 0.5 - 0.5 * math.cos(t * math.pi)
end

local function easeOutQuad(t: number): number
	local inv = 1 - t
	return 1 - inv * inv
end

-- Ease angular velocity as well as heading so a new waypoint has a soft entry.
local function stepHeading(yaw: number, velocity: number, target: number?, rate: number, dt: number): (number, number)
	local step = math.clamp(dt, 1 / 240, 0.1)
	local errorAngle = if target then ((target - yaw + math.pi) % (2 * math.pi)) - math.pi else 0
	if math.abs(errorAngle) > math.pi - 0.08 and velocity * errorAngle < 0 then
		errorAngle += math.sign(velocity) * 2 * math.pi
	end
	local desired = if target then math.clamp(errorAngle * 3.5, -rate, rate) else 0
	local nextVelocity = velocity + (desired - velocity) * (1 - math.exp(-8 * step))
	local turn = (velocity + nextVelocity) * 0.5 * step
	if target and turn * errorAngle > 0 and math.abs(turn) >= math.abs(errorAngle) then
		turn, nextVelocity = errorAngle, 0
	elseif not target then
		turn = 0
	end
	return yaw + turn, nextVelocity
end

local function ensureShadowsFolder(): Folder
	if shadowsFolder and shadowsFolder.Parent then
		return shadowsFolder
	end
	local existing = workspace:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		shadowsFolder = existing
		return shadowsFolder
	end
	local folder = Instance.new("Folder")
	folder.Name = FOLDER_NAME
	folder.Parent = workspace
	shadowsFolder = folder
	return folder
end

local function spawnCatchRipple(centerPos: Vector3, colorOverride: Color3?)
	local folder = ensureShadowsFolder()
	local ring = Instance.new("Part")
	ring.Name = "ShadowCatchRipple"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = colorOverride or Color3.fromRGB(205, 240, 255)
	ring.Transparency = 0.45
	ring.Size = Vector3.new(0.08, 1.8, 1.8)
	ring.CFrame = CFrame.new(centerPos + Vector3.new(0, 0.38, 0)) * CFrame.Angles(0, 0, math.rad(90))
	ring.Parent = folder

	local started = os.clock()
	local life = 0.55
	local conn: RBXScriptConnection
	conn = RunService.Heartbeat:Connect(function()
		if not ring.Parent then
			conn:Disconnect()
			return
		end
		local alpha = math.clamp((os.clock() - started) / life, 0, 1)
		local diam = 1.8 + 3.2 * easeOutQuad(alpha)
		ring.Size = Vector3.new(0.08, diam, diam)
		ring.Transparency = 0.45 + alpha * 0.55
		if alpha >= 1 then
			conn:Disconnect()
			ring:Destroy()
		end
	end)
end

local function spawnShadowCatchEffect(centerPos: Vector3, color: Color3)
	local viewer = workspace.CurrentCamera
	if viewer and (viewer.CFrame.Position - centerPos).Magnitude > 120 then return end
	spawnCatchRipple(centerPos, color)
	local folder = ensureShadowsFolder()
	local offset = math.random() * math.pi * 2
	for i = 1, 6 do
		local angle = offset + i * math.pi * 2 / 6
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local drop = Instance.new("Part")
		drop.Name = "ShadowCatchSplash"
		drop.Shape = Enum.PartType.Ball
		drop.Size = Vector3.new(0.18, 0.32, 0.18)
		drop.Anchored = true
		drop.CanCollide = false
		drop.CanQuery = false
		drop.CanTouch = false
		drop.CastShadow = false
		drop.Material = Enum.Material.Neon
		drop.Color = color
		drop.Transparency = 0.15
		drop.Position = centerPos + Vector3.new(0, 0.3, 0) + direction * 0.35
		drop.Parent = folder
		TweenService:Create(drop, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Position = centerPos + direction * (1.1 + math.random() * 1.1) + Vector3.new(0, 0.8 + math.random() * 1.2, 0),
			Transparency = 1,
			Size = Vector3.new(0.06, 0.1, 0.06),
		}):Play()
		Debris:AddItem(drop, 0.5)
	end
end

local function makeRingSegment(parent: Instance, name: string, color: Color3): Part
	local seg = Instance.new("Part")
	seg.Name = name
	seg.Shape = Enum.PartType.Block
	seg.Anchored = true
	seg.CanCollide = false
	seg.CanQuery = false
	seg.CanTouch = false
	seg.CastShadow = false
	seg.Material = Enum.Material.Neon
	seg.Color = color
	seg.Transparency = 1
	seg.Parent = parent
	return seg
end

local function layoutRingSegments(segments: { Part }, centerPos: Vector3, radius: number, thickness: number, yawOffset: number)
	local count = #segments
	if count == 0 then
		return
	end
	local segLen = 2 * radius * math.sin(math.pi / count) * 1.06
	local y = centerPos.Y + 0.08
	for i, seg in ipairs(segments) do
		local angle = yawOffset + ((i - 1) / count) * math.pi * 2
		local pos = Vector3.new(centerPos.X + math.cos(angle) * radius, y, centerPos.Z + math.sin(angle) * radius)
		local tangent = Vector3.new(-math.sin(angle), 0, math.cos(angle))
		seg.Size = Vector3.new(segLen, 0.07, thickness)
		seg.CFrame = CFrame.lookAt(pos, pos + tangent) * CFrame.Angles(0, math.rad(90), 0)
	end
end

local function destroyHotspotModel(hotspotId: string)
	local entry = activeHotspots[hotspotId]
	if not entry then
		return
	end
	activeHotspots[hotspotId] = nil
	if entry.model.Parent then
		entry.model:Destroy()
	end
end

local function createOrUpdateHotspot(data: { [string]: any }, liveSpawn: boolean?)
	if typeof(data) ~= "table" or typeof(data.hotspotId) ~= "string" or typeof(data.centerPos) ~= "Vector3" then
		return
	end

	local existing = activeHotspots[data.hotspotId]
	if existing and not existing.despawning then
		return
	end
	if existing then
		destroyHotspotModel(data.hotspotId)
	end

	local hotspotType = if typeof(data.hotspotType) == "string" then data.hotspotType else "FeedingFrenzy"
	local typeSpec = FishConfig.HotspotTypes[hotspotType :: FishConfig.HotspotTypeId]
	local color = if typeSpec then typeSpec.RingColor else Color3.fromRGB(255, 206, 78)
	local radius = if typeof(data.radius) == "number" and data.radius > 0 then data.radius else 14
	local centerPos = data.centerPos

	local folder = ensureShadowsFolder()
	local model = Instance.new("Model")
	model.Name = data.hotspotId

	local outerSegments = table.create(HOTSPOT_OUTER_SEGMENTS)
	for i = 1, HOTSPOT_OUTER_SEGMENTS do
		outerSegments[i] = makeRingSegment(model, "OuterSeg_" .. tostring(i), color)
	end
	layoutRingSegments(outerSegments, centerPos, radius, 0.24, 0)

	local innerSegments = table.create(HOTSPOT_INNER_SEGMENTS)
	for i = 1, HOTSPOT_INNER_SEGMENTS do
		innerSegments[i] = makeRingSegment(model, "InnerSeg_" .. tostring(i), color)
	end
	layoutRingSegments(innerSegments, centerPos, radius * 0.62, 0.16, 0)

	local emitterPart = Instance.new("Part")
	emitterPart.Name = "HotspotEmitter"
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CanTouch = false
	emitterPart.CastShadow = false
	emitterPart.Transparency = 1
	emitterPart.Size = Vector3.new(radius * 0.9, 0.2, radius * 0.9)
	emitterPart.Position = centerPos + Vector3.new(0, 0.12, 0)
	emitterPart.Parent = model

	local particles = Instance.new("ParticleEmitter")
	particles.Name = "HotspotSparkles"
	particles.Rate = 10
	particles.Lifetime = NumberRange.new(0.8, 1.4)
	particles.Speed = NumberRange.new(1.5, 3.0)
	particles.SpreadAngle = Vector2.new(35, 35)
	particles.Color = ColorSequence.new(color)
	particles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(1, 0.04),
	})
	particles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 1),
	})
	particles.LightEmission = 0.7
	particles.Parent = emitterPart

	model.Parent = folder

	activeHotspots[data.hotspotId] = {
		hotspotId = data.hotspotId,
		hotspotType = hotspotType,
		centerPos = centerPos,
		radius = radius,
		color = color,
		model = model,
		outerSegments = outerSegments,
		innerSegments = innerSegments,
		particles = particles,
		surface = { phaseSeed = 0, surfaceHeight = centerPos.Y, nextWaveSampleAt = 0 },
		liveSpawnAt = if liveSpawn and typeof(data.spawnedAt) == "number" then data.spawnedAt else nil,
		deepFrenzyMarker = false,
		lastBoilEventStart = nil,
		boilStartedAt = nil,
		spawnedAt = os.clock(),
		fadeAlpha = 0,
		despawning = false,
		despawnStartedAt = 0,
		despawnStartAlpha = 1,
	}
end

local function beginHotspotDespawn(hotspotId: string)
	local entry = activeHotspots[hotspotId]
	if not entry or entry.despawning then
		return
	end
	entry.despawning = true
	entry.despawnStartedAt = os.clock()
	entry.despawnStartAlpha = entry.fadeAlpha
	entry.particles.Enabled = false
end

local function applyFade(entry: ClientShadowEntry, pulseT: number?)
	local alpha = math.clamp(entry.fadeAlpha, 0, 1)
	-- Keep the flush Y = 0 water-surface shadow clearly visible both for shadow-only fish
	-- (0.36) and nearby submerged 3D hero swimmers (0.50, zero overlap with hero body below).
	local targetTrans = if entry.heroHandle and entry.visualDepth then 1
		elseif entry.heroHandle
		then SHADOW_HERO_TRANSPARENCY
		else (if entry.rigHandle then SHADOW_ONLY_TRANSPARENCY else TARGET_TRANSPARENCY)
	local trans = 1 - (1 - targetTrans) * alpha
	if entry.rigHandle then
		FishVisualRigUtil.SetTransparency(entry.rigHandle, trans)
	else
		entry.bodyPart.Transparency = trans
		if entry.tailPart then
			entry.tailPart.Transparency = trans
		end
	end
	if entry.heroHandle then
		FishVisualRigUtil.SetTransparency(entry.heroHandle, if entry.heroClear then 1 - alpha else 1)
	end
	if entry.shimmerPart then
		local shimmerBase = if entry.isTrophy and pulseT
			then 0.42 + 0.24 * (0.5 + 0.5 * math.sin(pulseT * 3.8))
			else SHIMMER_TRANSPARENCY
		entry.shimmerPart.Transparency = if entry.heroHandle and entry.visualDepth then 1
			else 1 - (1 - shimmerBase) * alpha
	end
end

local function clearEntryHeroSwimmer(entry: ClientShadowEntry)
	if entry.heroHandle then
		FishVisualRigUtil.DestroyHandle(entry.heroHandle)
		entry.heroHandle = nil
	end
end

local function destroyShadowModel(shadowId: string)
	local entry = activeShadows[shadowId]
	if not entry then
		return
	end
	activeShadows[shadowId] = nil
	clearEntryHeroSwimmer(entry)
	if entry.model.Parent then
		CollectionService:RemoveTag(entry.model, CastingConstants.FISH_SHADOW_TAG)
	end
	if entry.rigHandle then
		FishVisualRigUtil.DestroyHandle(entry.rigHandle)
		entry.rigHandle = nil
	elseif entry.model.Parent then
		entry.model:Destroy()
	end
end

local function getViewerAnchorPosition(): Vector3?
	local localPlayer = Players.LocalPlayer
	if localPlayer and localPlayer.Character then
		local hrp = localPlayer.Character:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			return hrp.Position
		end
	end
	local cam = workspace.CurrentCamera
	if cam then
		return cam.CFrame.Position
	end
	return nil
end

local function refreshVisibleHeroSwimmerBudget()
	local viewerPos = getViewerAnchorPosition()
	if not viewerPos then
		return
	end

	type Candidate = {
		entry: ClientShadowEntry,
		score: number,
	}
	local candidates: { Candidate } = {}

	for _, entry in pairs(activeShadows) do
		if entry.despawning or not entry.displaySpeciesId or not entry.model.Parent then
			clearEntryHeroSwimmer(entry)
			continue
		end

		local pos = entry.prevPos
		local dx = pos.X - viewerPos.X
		local dz = pos.Z - viewerPos.Z
		local dist = math.sqrt(dx * dx + dz * dz)
		local maxRange = if entry.heroHandle then (HERO_SWIMMER_RANGE + HERO_SWIMMER_HYSTERESIS) else HERO_SWIMMER_RANGE

		if dist <= maxRange then
			-- Lower score = higher priority: Trophy -> Hotspot -> closest nearby shadows
			local priorityBias = 0
			if entry.isTrophy then
				priorityBias = -120
			elseif entry.hotspotId ~= nil then
				priorityBias = -45
			end
			if entry.heroHandle then
				priorityBias -= 8 -- Slight hysteresis to avoid swapping flicker
			end
			table.insert(candidates, {
				entry = entry,
				score = dist + priorityBias,
			})
		else
			clearEntryHeroSwimmer(entry)
		end
	end

	table.sort(candidates, function(a: Candidate, b: Candidate): boolean
		return a.score < b.score
	end)

	local promoted: { [string]: boolean } = {}
	local folder = ensureShadowsFolder()
	local activeCount = 0
	local heroBudget = if lowWaveSampling then LOW_VISIBLE_HERO_SWIMMERS else MAX_VISIBLE_HERO_SWIMMERS
	for _, cand in ipairs(candidates) do
		if activeCount >= heroBudget then
			break
		end
		local entry = cand.entry
		promoted[entry.shadowId] = true
		activeCount += 1

		if not entry.heroHandle and entry.displaySpeciesId then
			local heroScale = math.clamp(
				0.72 * entry.sizeScalar.ShadowSize * (if entry.isTrophy then FishConfig.TrophySettings.VISUAL_SCALE else 1.0),
				0.55,
				1.35
			)
			local handle = FishVisualRigUtil.CloneHeroFish(
				entry.displaySpeciesId,
				heroScale,
				folder,
				"SwimHero_" .. entry.shadowId,
				false
			)
			if handle then
				FishVisualRigUtil.ApplyMutationVisuals(handle, entry.mutations)
				FishVisualRigUtil.SetTransparency(handle, 1 - math.clamp(entry.fadeAlpha, 0, 1))
				local visualSpec = FishConfig.GetVisualSpec(entry.displaySpeciesId)
				if visualSpec then
					FishVisualRigUtil.SetSwimSpeed(handle, visualSpec.BaseAnimSpeed)
				end
				entry.heroHandle = handle
			end
		end
	end

	for shadowId, entry in pairs(activeShadows) do
		if entry.heroHandle and not promoted[shadowId] then
			clearEntryHeroSwimmer(entry)
		end
	end
end

local function createOrUpdateShadow(data: { [string]: any })
	if typeof(data) ~= "table" or typeof(data.shadowId) ~= "string" then
		return
	end
	local viewer = getViewerAnchorPosition()
	if viewer and not activeShadows[data.shadowId] and typeof(data.startPos) == "Vector3" and typeof(data.endPos) == "Vector3" then
		local duration = if typeof(data.moveDuration) == "number" then data.moveDuration else 0
		local startTime = if typeof(data.moveStartTime) == "number" then data.moveStartTime else 0
		local alpha = if duration > 0 then math.clamp((workspace:GetServerTimeNow() - startTime) / duration, 0, 1) else 0
		local pos = data.startPos:Lerp(data.endPos, easeInOutSine(alpha))
		local dx, dz = pos.X - viewer.X, pos.Z - viewer.Z
		if dx * dx + dz * dz > 200 * 200 then
			pendingShadows[data.shadowId] = data
			return
		end
	end
	pendingShadows[data.shadowId] = nil

	local existing = activeShadows[data.shadowId]
	if existing and not existing.despawning then
		existing.sourceData = data
		if typeof(data.startPos) == "Vector3" then
			existing.startPos = data.startPos
		end
		if typeof(data.endPos) == "Vector3" then
			existing.endPos = data.endPos
		end
		if typeof(data.moveStartTime) == "number" then
			existing.moveStartTime = data.moveStartTime
		end
		if typeof(data.moveDuration) == "number" then
			existing.moveDuration = data.moveDuration
		end
		if typeof(data.stock) == "number" then
			existing.stock = data.stock
			existing.model:SetAttribute("Stock", data.stock)
		end
		return
	end

	if existing then
		destroyShadowModel(data.shadowId)
	end

	if typeof(data.startPos) ~= "Vector3" or typeof(data.endPos) ~= "Vector3" then
		return
	end

	local rarity = if typeof(data.rarity) == "string" then data.rarity else "Common"
	local isTrophy = data.isTrophy == true
	local sizeClass = if isTrophy
		then "L"
		elseif typeof(data.sizeClass) == "string" and FishConfig.ShadowSizes[data.sizeClass] then data.sizeClass
		else "S"
	local baseSizeSpec = FishConfig.ShadowSizes[sizeClass]
	local scale = if isTrophy then FishConfig.TrophySettings.VISUAL_SCALE else 1.0
	local sizeSpec: FishConfig.ShadowSizeSpec = {
		BodyLength = baseSizeSpec.BodyLength * scale,
		BodyWidth = baseSizeSpec.BodyWidth * scale,
		BodyThickness = baseSizeSpec.BodyThickness * scale,
		TailLength = baseSizeSpec.TailLength * scale,
		TailWidth = baseSizeSpec.TailWidth * scale,
	}
	local zoneId = if typeof(data.zoneId) == "string" then data.zoneId else CastingConstants.DEFAULT_ZONE_ID
	local stock = if typeof(data.stock) == "number" then data.stock else 3
	local shadowGroup: FishConfig.ShadowGroupId? = if typeof(data.shadowGroup) == "string"
			and FishConfig.GetShadowModelName(data.shadowGroup) ~= nil
		then (data.shadowGroup :: FishConfig.ShadowGroupId)
		else nil
	local behavior = FishConfig.GetArchetypeBehavior(shadowGroup)
	local sizeScalar = FishConfig.GetSizeClassScalar(sizeClass)

	local folder = ensureShadowsFolder()
	local model: Model
	local rigHandle: FishVisualRigUtil.RiggedFishHandle? = nil
	local bodyPart: BasePart
	local tailPart: Part? = nil

	if shadowGroup then
		local proxyScale = sizeScalar.ShadowSize * scale
		rigHandle = FishVisualRigUtil.CloneShadowProxy(shadowGroup, proxyScale, folder, data.shadowId)
	end

	if rigHandle then
		model = rigHandle.model
		bodyPart = rigHandle.rootPart
		bodyPart.CFrame = CFrame.new(data.startPos)
	else
		local procModel = Instance.new("Model")
		procModel.Name = data.shadowId

		local baseColor = RARITY_BODY_COLORS[rarity] or RARITY_BODY_COLORS.Common

		local procBody = Instance.new("Part")
		procBody.Name = "Body"
		procBody.Shape = Enum.PartType.Ball
		procBody.Anchored = true
		procBody.CanCollide = false
		procBody.CanQuery = false
		procBody.CanTouch = false
		procBody.CastShadow = false
		procBody.Material = Enum.Material.SmoothPlastic
		procBody.Color = baseColor
		procBody.Transparency = 1
		procBody.Size = Vector3.new(sizeSpec.BodyWidth, sizeSpec.BodyThickness, sizeSpec.BodyLength)
		procBody.Position = data.startPos
		procBody.Parent = procModel

		local procTail = Instance.new("Part")
		procTail.Name = "Tail"
		procTail.Shape = Enum.PartType.Wedge
		procTail.Anchored = true
		procTail.CanCollide = false
		procTail.CanQuery = false
		procTail.CanTouch = false
		procTail.CastShadow = false
		procTail.Material = Enum.Material.SmoothPlastic
		procTail.Color = baseColor
		procTail.Transparency = 1
		procTail.Size = Vector3.new(sizeSpec.BodyThickness * 0.75, sizeSpec.TailWidth, sizeSpec.TailLength)
		procTail.Position = data.startPos
		procTail.Parent = procModel

		procModel.PrimaryPart = procBody
		procModel.Parent = folder
		model = procModel
		bodyPart = procBody
		tailPart = procTail
	end

	local shimmerPart: Part? = nil
	local shimmerColor = if isTrophy then TROPHY_SHIMMER_COLOR else RARITY_SHIMMER_COLORS[rarity]
	if shimmerColor then
		local shimmer = Instance.new("Part")
		shimmer.Name = "Shimmer"
		shimmer.Shape = Enum.PartType.Ball
		shimmer.Anchored = true
		shimmer.CanCollide = false
		shimmer.CanQuery = false
		shimmer.CanTouch = false
		shimmer.CastShadow = false
		shimmer.Material = Enum.Material.Neon
		shimmer.Color = shimmerColor
		shimmer.Transparency = 1
		local shimmerScale = if isTrophy then 1.32 else 1.2
		shimmer.Size = Vector3.new(sizeSpec.BodyWidth * shimmerScale, sizeSpec.BodyThickness * 0.6, sizeSpec.BodyLength * 1.15)
		shimmer.Position = data.startPos
		shimmer.Parent = model
		shimmerPart = shimmer
	end

	model:SetAttribute("ShadowId", data.shadowId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("ZoneId", zoneId)
	model:SetAttribute("Stock", stock)
	model:SetAttribute("IsTrophy", isTrophy)
	if shadowGroup then
		model:SetAttribute("ShadowGroup", shadowGroup)
	end
	CollectionService:AddTag(model, CastingConstants.FISH_SHADOW_TAG)

	local delta = data.endPos - data.startPos
	local initialYaw = if Vector3.new(delta.X, 0, delta.Z).Magnitude > 1e-3
		then math.atan2(-delta.X, -delta.Z)
		else math.random() * math.pi * 2

	if rigHandle then
		bodyPart.CFrame = FishVisualRigUtil.ToMeshCFrame(
			CFrame.new(data.startPos.X, SHADOW_SURFACE_Y, data.startPos.Z) * CFrame.Angles(0, initialYaw, 0)
		)
	end

	local phaseSeed = math.random() * 100
	local hotspotId = if typeof(data.hotspotId) == "string" then data.hotspotId else nil
	local visualDepth = if (data.visualKind == "Deep" or data.visualKind == "School")
		and typeof(data.visualDepth) == "number" then data.visualDepth else nil
	local displaySpeciesId = if visualDepth and typeof(data.fishId) == "string" then data.fishId else nil
	local mutations: { string } = {}
	if typeof(data.mutations) == "table" then
		for _, id in ipairs(data.mutations) do
			if typeof(id) == "string" and MutationVfx.Color(id) then table.insert(mutations, id) end
		end
	end
	local mutationColor = if mutations[1] then MutationVfx.Color(mutations[1]) else nil
	if mutationColor then bodyPart.Color = bodyPart.Color:Lerp(mutationColor, 0.65) end

	local entry: ClientShadowEntry = {
		shadowId = data.shadowId,
		zoneId = zoneId,
		rarity = rarity,
		sizeClass = sizeClass,
		shadowGroup = shadowGroup,
		displaySpeciesId = displaySpeciesId,
		visualDepth = visualDepth,
		mutations = mutations,
		sourceData = data,
		hotspotId = hotspotId,
		behavior = behavior,
		sizeScalar = sizeScalar,
		sizeSpec = sizeSpec,
		isTrophy = isTrophy,
		stock = stock,
		startPos = data.startPos,
		endPos = data.endPos,
		moveStartTime = if typeof(data.moveStartTime) == "number" then data.moveStartTime else workspace:GetServerTimeNow(),
		moveDuration = if typeof(data.moveDuration) == "number" then data.moveDuration else 0,
		model = model,
		rigHandle = rigHandle,
		heroHandle = nil,
		bedCache = BedClearance.NewCache(),
		heroClear = false,
		bodyPart = bodyPart,
		tailPart = tailPart,
		shimmerPart = shimmerPart,
		yaw = initialYaw,
		yawVelocity = 0,
		pitch = 0,
		roll = 0,
		prevPos = data.startPos,
		phaseSeed = phaseSeed,
		surfaceHeight = 0,
		nextWaveSampleAt = 0,
		spawnedAt = os.clock(),
		fadeAlpha = 0,
		despawning = false,
		despawnStartedAt = 0,
		despawnStartAlpha = 1,
		dartUntil = 0,
		nextWakeRippleAt = os.clock() + 0.9,
	}

	activeShadows[data.shadowId] = entry
end

local function beginDespawn(shadowId: string)
	local entry = activeShadows[shadowId]
	if not entry or entry.despawning then
		return
	end
	entry.despawning = true
	entry.despawnStartedAt = os.clock()
	entry.despawnStartAlpha = entry.fadeAlpha
	CollectionService:RemoveTag(entry.model, CastingConstants.FISH_SHADOW_TAG)
end

local function onRenderStepped(dt: number)
	local serverNow = workspace:GetServerTimeNow()
	local clockNow = os.clock()
	if clockNow >= nextWaveTierCheckAt then
		nextWaveTierCheckAt = clockNow + 0.5
		lowWaveSampling = SurfaceSampling.IsLow()
	end
	local interval = if lowWaveSampling then 1 / 15 else 1 / 30
	if clockNow < nextVisualUpdateAt then return end
	local safeDt = math.max(clockNow - lastVisualUpdateAt, dt, 1 / 240)
	lastVisualUpdateAt = clockNow
	nextVisualUpdateAt = math.max(nextVisualUpdateAt + interval, clockNow)

	if clockNow >= nextPendingRefreshAt then
		nextPendingRefreshAt = clockNow + 0.15
		local viewer = getViewerAnchorPosition()
		if viewer then
			for id, data in pairs(pendingShadows) do
				local duration = if typeof(data.moveDuration) == "number" then data.moveDuration else 0
				local startTime = if typeof(data.moveStartTime) == "number" then data.moveStartTime else 0
				local alpha = if duration > 0 then math.clamp((serverNow - startTime) / duration, 0, 1) else 0
				local pos = data.startPos:Lerp(data.endPos, easeInOutSine(alpha))
				local dx, dz = pos.X - viewer.X, pos.Z - viewer.Z
				if dx * dx + dz * dz <= 190 * 190 then
					pendingShadows[id] = nil
					createOrUpdateShadow(data)
				end
			end
		end
	end
	if clockNow >= nextHeroBudgetRefreshAt then
		nextHeroBudgetRefreshAt = clockNow + HERO_BUDGET_REFRESH_INTERVAL
		refreshVisibleHeroSwimmerBudget()
	end

	local toDestroy: { string } = {}
	local moveParts: { BasePart } = {}
	local moveCFrames: { CFrame } = {}
	local viewerPos = getViewerAnchorPosition()

	for shadowId, entry in pairs(activeShadows) do
		if not entry.model.Parent then
			table.insert(toDestroy, shadowId)
		else
			-- Keep distant records for updates, but skip their visual work.
			if viewerPos and not entry.despawning then
				local alpha = if entry.moveDuration > 0
					then math.clamp((serverNow - entry.moveStartTime) / entry.moveDuration, 0, 1) else 0
				local current = entry.startPos:Lerp(entry.endPos, easeInOutSine(alpha))
				local dx, dz = current.X - viewerPos.X, current.Z - viewerPos.Z
				if dx * dx + dz * dz > 220 * 220 then
					pendingShadows[shadowId] = entry.sourceData
					destroyShadowModel(shadowId)
					continue
				end
			end
			-- Smooth 1.5s fade-in / fade-out
			if entry.despawning then
				local fadeOutProgress = math.clamp((clockNow - entry.despawnStartedAt) / FADE_OUT_DURATION, 0, 1)
				entry.fadeAlpha = entry.despawnStartAlpha * (1 - easeOutQuad(fadeOutProgress))
				if fadeOutProgress >= 1 then
					table.insert(toDestroy, shadowId)
					continue
				end
			else
				local fadeInProgress = math.clamp((clockNow - entry.spawnedAt) / FADE_IN_DURATION, 0, 1)
				entry.fadeAlpha = easeOutQuad(fadeInProgress)
			end
			local t = clockNow + entry.phaseSeed

			-- Waypoint interpolation
			local isMoving = entry.moveDuration > 0 and serverNow < entry.moveStartTime + entry.moveDuration
			local basePos: Vector3
			if entry.moveDuration > 0 then
				local alpha = math.clamp((serverNow - entry.moveStartTime) / entry.moveDuration, 0, 1)
				basePos = entry.startPos:Lerp(entry.endPos, easeInOutSine(alpha))
			else
				basePos = entry.startPos
			end

			-- Instantaneous horizontal swim speed for Animator AdjustSpeed & surface wake cues
			local frameDeltaXZ = Vector3.new(basePos.X - entry.prevPos.X, 0, basePos.Z - entry.prevPos.Z)
			local instSpeed = frameDeltaXZ.Magnitude / safeDt
			entry.prevPos = basePos

			local effectiveTurnRate = entry.behavior.TurnRate * entry.sizeScalar.TurnMultiplier
			local targetYaw: number? = nil
			if entry.moveDuration > 0 then
				local dir = entry.endPos - entry.startPos
				local flatDir = Vector3.new(dir.X, 0, dir.Z)
				if flatDir.Magnitude > 1e-3 then
					local phase = math.clamp((serverNow - entry.moveStartTime) / entry.moveDuration, 0, 1)
					local wander = math.sin(t * 1.45) * entry.behavior.WanderNoise * 0.10 * math.sin(math.pi * phase)
					targetYaw = math.atan2(-flatDir.X, -flatDir.Z) + wander
				end
			end
			local prevYaw = entry.yaw
			entry.yaw, entry.yawVelocity = stepHeading(entry.yaw, entry.yawVelocity, targetYaw, effectiveTurnRate, safeDt)
			local yawDiff = ((entry.yaw - prevYaw + math.pi) % (2 * math.pi)) - math.pi
			local yawRate = yawDiff / math.clamp(safeDt, 1 / 240, 0.1)

			-- Positive yaw turns the fish left. Positive roll banks its top left.
			local bankLimit = if entry.shadowGroup == "Flat" then 4 elseif entry.shadowGroup == "Disky" then 7 else 14
			local targetRoll = math.clamp(yawRate * 0.10, math.rad(-bankLimit), math.rad(bankLimit))
			local targetPitch = if isMoving then math.sin(t * 1.5) * math.rad(2.5) else 0
			local attitudeAlpha = 1 - math.exp(-5 * math.clamp(safeDt, 1 / 240, 0.1))
			entry.roll += (targetRoll - entry.roll) * attitudeAlpha
			entry.pitch += (targetPitch - entry.pitch) * attitudeAlpha

			local surfaceY = SHADOW_SURFACE_Y
				+ SurfaceSampling.Sample(entry, basePos, serverNow, clockNow, lowWaveSampling)
			local bobY = math.sin(t * 1.5) * 0.02
			local heroHandle = entry.heroHandle
			local heroActive = heroHandle ~= nil and heroHandle.model.Parent ~= nil
			local shadowHalfH = entry.bodyPart.Size.Y * 0.5
			local swayOffset = if isMoving then math.sin(t * 2.2) * 0.06 else 0
			local headingCF = CFrame.new(basePos.X, surfaceY, basePos.Z)
				* CFrame.Angles(0, entry.yaw, 0)
				* CFrame.new(swayOffset, 0, 0)

			local bodyTargetCF = if entry.rigHandle then FishVisualRigUtil.ToMeshCFrame(headingCF) else headingCF
			table.insert(moveParts, entry.bodyPart)
			table.insert(moveCFrames, bodyTargetCF)

			if heroActive and heroHandle then
				local heroHalfH = heroHandle.rootPart.Size.Y * 0.5
				local desiredY = if entry.visualDepth then surfaceY - entry.visualDepth + bobY
					else surfaceY - (heroHalfH + shadowHalfH) + bobY
				local heroY = BedClearance.CenterY(entry.bedCache, basePos, entry.yaw,
					heroHandle.rootPart.Size, surfaceY, desiredY, clockNow)
				entry.heroClear = heroY ~= nil
				if heroY then
					local heroHeadingCF = CFrame.new(basePos.X, heroY, basePos.Z)
						* CFrame.Angles(0, entry.yaw, 0)
						* CFrame.Angles(entry.pitch, 0, entry.roll)
						* CFrame.new(swayOffset, 0, 0)
					table.insert(moveParts, heroHandle.rootPart)
					table.insert(moveCFrames, FishVisualRigUtil.ToMeshCFrame(heroHeadingCF))
				end
			end
			applyFade(entry, t)

			if entry.shimmerPart then
				table.insert(moveParts, entry.shimmerPart)
				table.insert(moveCFrames, CFrame.new(basePos.X, surfaceY, basePos.Z) * CFrame.Angles(0, entry.yaw, 0) * CFrame.new(swayOffset, 0, 0))
			end

			local isDarting = clockNow < entry.dartUntil

			-- Drive Swim_Loop cadence (smooth idle/hover floor -> cruise -> burst, scaled by species
			-- BaseAnimSpeed and inverse size/trophy weight) + procedural PreSimulation turn curvature.
			local visualSpec = if entry.displaySpeciesId then FishConfig.GetVisualSpec(entry.displaySpeciesId) else nil
			local baseAnimSpeed = if visualSpec then visualSpec.BaseAnimSpeed else 1.0
			local cruiseAnimSpeed = FishVisualRigUtil.ComputeSwimSpeed(
				instSpeed,
				entry.behavior.CruiseSpeed,
				baseAnimSpeed,
				entry.sizeScalar.TurnMultiplier,
				false,
				entry.isTrophy
			)
			-- Ease the escape stroke in and out; retain the approved cruise cycle.
			local dartPhase = math.clamp((clockNow - (entry.dartUntil - 0.5)) / 0.5, 0, 1)
			local dartBlend = if isDarting then math.sin(math.pi * dartPhase) ^ 2 else 0
			local targetAnimSpeed = cruiseAnimSpeed + (math.max(cruiseAnimSpeed, 1.95) - cruiseAnimSpeed) * dartBlend

			if entry.heroHandle then
				FishVisualRigUtil.UpdateMutationVisuals(entry.heroHandle, clockNow, entry.phaseSeed)
				FishVisualRigUtil.SetSwimSpeed(entry.heroHandle, targetAnimSpeed, safeDt)
				FishVisualRigUtil.SetTurnCurvature(entry.heroHandle, yawRate)
			end
			if entry.rigHandle then
				FishVisualRigUtil.SetSwimSpeed(entry.rigHandle, targetAnimSpeed, safeDt)
				FishVisualRigUtil.SetTurnCurvature(entry.rigHandle, yawRate)
			elseif entry.tailPart then
				local baseTailSpeed = if isMoving then 4.5 else 1.8
				local baseTailAmp = if isMoving then math.rad(14) else math.rad(5)
				local tailSpeed = baseTailSpeed + (14 - baseTailSpeed) * dartBlend
				local tailAmp = baseTailAmp + (math.rad(22) - baseTailAmp) * dartBlend
				local tailAngle = math.sin(t * tailSpeed) * tailAmp

				local tailPivot = headingCF * CFrame.new(0, 0, entry.sizeSpec.BodyLength * 0.4)
				local tailCF = tailPivot
					* CFrame.Angles(0, tailAngle, 0)
					* CFrame.new(0, 0, entry.sizeSpec.TailLength * 0.42)
					* CFrame.Angles(0, 0, math.rad(90))
				table.insert(moveParts, entry.tailPart)
				table.insert(moveCFrames, tailCF)
			end

			-- Readable Y = 0 surface wake cues across graphics levels (trophies & brisk shadow turns/bursts)
			if not entry.despawning and clockNow >= entry.nextWakeRippleAt then
				if entry.isTrophy and isMoving then
					entry.nextWakeRippleAt = clockNow + 0.9
					spawnCatchRipple(Vector3.new(basePos.X, 0, basePos.Z), TROPHY_SHIMMER_COLOR)
				elseif isMoving and (isDarting or math.abs(yawRate) > 0.95) then
					entry.nextWakeRippleAt = clockNow + 2.4
					spawnCatchRipple(Vector3.new(basePos.X, 0, basePos.Z), Color3.fromRGB(190, 232, 250))
				end
			end
		end
	end

	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	for _, shadowId in ipairs(toDestroy) do
		destroyShadowModel(shadowId)
	end

	-- Update Dynamic Fishing Hotspot surface rings
	local hotspotsToDestroy: { string } = {}
	local surge = if next(activeHotspots) then WorldEnvironment.GetEventState() else nil
	local deepFrenzyStart = if surge and surge.phase == "Active" and surge.eventId == "DeepFrenzy"
		then surge.phaseStartedAt else nil
	local reducedMotion = GuiService.ReducedMotionEnabled
		or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
	local lowFx = AmbientQuality.GetLevel() == "Low"
	local camera = workspace.CurrentCamera
	for hotspotId, entry in pairs(activeHotspots) do
		if not entry.model.Parent then
			table.insert(hotspotsToDestroy, hotspotId)
		else
			if entry.despawning then
				local fadeOutProgress = math.clamp((clockNow - entry.despawnStartedAt) / HOTSPOT_FADE_DURATION, 0, 1)
				entry.fadeAlpha = entry.despawnStartAlpha * (1 - easeOutQuad(fadeOutProgress))
				if fadeOutProgress >= 1 then
					table.insert(hotspotsToDestroy, hotspotId)
					continue
				end
			else
				local fadeInProgress = math.clamp((clockNow - entry.spawnedAt) / HOTSPOT_FADE_DURATION, 0, 1)
				entry.fadeAlpha = easeOutQuad(fadeInProgress)
			end

			local pulse = if reducedMotion or deepFrenzyStart then 0.5 else 0.5 + 0.5 * math.sin(clockNow * 2.2)
			local outerTrans = 1 - (1 - (0.36 - 0.10 * pulse)) * entry.fadeAlpha
			local innerTrans = 1 - (1 - (0.50 - 0.16 * pulse)) * entry.fadeAlpha
			local center = entry.centerPos
			local innerRadius = entry.radius * (0.56 + 0.12 * pulse)
			local yaw = if reducedMotion then 0 else clockNow * 0.18
			local waterOnlyEvent = surge and surge.phase == "Active"
				and (surge.eventId == "GlowtideSurge" or surge.eventId == "NightDrift" or surge.eventId == "DeepFrenzy")
			if waterOnlyEvent and entry.particles.Enabled then entry.particles:Clear() end
			entry.particles.Enabled = not entry.despawning and not reducedMotion and not lowFx and not waterOnlyEvent
			if deepFrenzyStart then
				local previousHeight = entry.surface.surfaceHeight
				local height = SurfaceSampling.Sample(entry.surface, center, serverNow, clockNow, lowFx)
				center = Vector3.new(center.X, height, center.Z)
				if not entry.deepFrenzyMarker or height ~= previousHeight then
					layoutRingSegments(entry.outerSegments, center, entry.radius, 0.30, 0)
				end
				entry.deepFrenzyMarker = true
				outerTrans = 1 - 0.76 * entry.fadeAlpha
				innerTrans = 1
				local liveSpawn = entry.liveSpawnAt
				local freshSchool = liveSpawn ~= nil and liveSpawn >= deepFrenzyStart
					and liveSpawn - deepFrenzyStart <= 3 and serverNow - liveSpawn < 1
				if not entry.despawning and not reducedMotion and entry.lastBoilEventStart ~= deepFrenzyStart
					and (WorldEnvironment.GetSurgeOpeningProgress(serverNow) ~= nil or freshSchool)
					and camera and (camera.CFrame.Position - center).Magnitude < 110 then
					entry.lastBoilEventStart = deepFrenzyStart
					entry.boilStartedAt = clockNow
				end
				local boilStart = entry.boilStartedAt
				if boilStart and not reducedMotion and not entry.despawning then
					local age = (clockNow - boilStart) / 1.25
					if age < 1 then
						innerRadius = entry.radius * (0.24 + 0.68 * easeOutQuad(age))
						innerTrans = 1 - 0.8 * math.sin(age * math.pi) * entry.fadeAlpha
					else
						entry.boilStartedAt = nil
					end
				end
				yaw = 0
			elseif entry.deepFrenzyMarker then
				entry.deepFrenzyMarker = false
				entry.boilStartedAt = nil
				layoutRingSegments(entry.outerSegments, entry.centerPos, entry.radius, 0.24, 0)
				entry.lastBoilEventStart = nil
			end
			for _, seg in ipairs(entry.outerSegments) do
				seg.Transparency = outerTrans
			end
			layoutRingSegments(
				entry.innerSegments,
				center,
				innerRadius,
				0.16,
				yaw
			)
			for _, seg in ipairs(entry.innerSegments) do
				seg.Transparency = innerTrans
			end
		end
	end

	for _, hotspotId in ipairs(hotspotsToDestroy) do
		destroyHotspotModel(hotspotId)
	end
end

function FishShadowVisualController.Init(remotes: FishShadowRemotes)
	if VisibleFish.Enabled then
		local PrototypeController = require(script.Parent:WaitForChild("VisibleFishVisualController"))
		PrototypeController.Init(remotes)
		return
	end
	local folder = ensureShadowsFolder()
	-- Purge any stale shadow/hotspot remnants before hydrating fresh snapshot
	for _, child in ipairs(folder:GetChildren()) do
		CollectionService:RemoveTag(child, CastingConstants.FISH_SHADOW_TAG)
		child:Destroy()
	end
	table.clear(activeShadows)
	table.clear(pendingShadows)
	table.clear(activeHotspots)

	remotes.ShadowSnapshot.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.shadows) ~= "table" then
			return
		end
		local seen: { [string]: boolean } = {}
		for _, entry in ipairs(payload.shadows) do
			if typeof(entry) == "table" and typeof(entry.shadowId) == "string" then
				seen[entry.shadowId] = true
				createOrUpdateShadow(entry)
			end
		end
		for id in pairs(activeShadows) do
			if not seen[id] then
				beginDespawn(id)
			end
		end
		for id in pairs(pendingShadows) do
			if not seen[id] then pendingShadows[id] = nil end
		end

		if typeof(payload.hotspots) == "table" then
			local seenHotspots: { [string]: boolean } = {}
			for _, hEntry in ipairs(payload.hotspots) do
				if typeof(hEntry) == "table" and typeof(hEntry.hotspotId) == "string" then
					seenHotspots[hEntry.hotspotId] = true
					createOrUpdateHotspot(hEntry)
				end
			end
			for id in pairs(activeHotspots) do
				if not seenHotspots[id] then
					beginHotspotDespawn(id)
				end
			end
		end
	end)

	remotes.ShadowSpawned.OnClientEvent:Connect(function(payload: any)
		createOrUpdateShadow(payload)
	end)

	remotes.HotspotSpawned.OnClientEvent:Connect(function(payload: any)
		createOrUpdateHotspot(payload, true)
	end)

	remotes.HotspotDespawned.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.hotspotId) ~= "string" then
			return
		end
		beginHotspotDespawn(payload.hotspotId)
	end)

	remotes.ShadowUpdated.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.shadowId) ~= "string" then
			return
		end
		local entry = activeShadows[payload.shadowId]
		if payload.caughtEffect == true then FishCatchAnimation.PlayPayload(payload) end
		local source = if entry then entry.sourceData else pendingShadows[payload.shadowId]
		if source then
			for _, key in ipairs({ "startPos", "endPos", "moveStartTime", "moveDuration", "stock" }) do
				if payload[key] ~= nil then source[key] = payload[key] end
			end
		end
		if not entry and payload.caughtEffect == true and typeof(payload.catchPos) == "Vector3" then
			spawnShadowCatchEffect(payload.catchPos, Color3.fromRGB(205, 240, 255))
		end
		if not entry or entry.despawning then
			return
		end
		if typeof(payload.startPos) == "Vector3" then
			entry.startPos = payload.startPos
		end
		if typeof(payload.endPos) == "Vector3" then
			entry.endPos = payload.endPos
		end
		if typeof(payload.moveStartTime) == "number" then
			entry.moveStartTime = payload.moveStartTime
		end
		if typeof(payload.moveDuration) == "number" then
			entry.moveDuration = payload.moveDuration
		end
		if typeof(payload.stock) == "number" then
			entry.stock = payload.stock
			entry.model:SetAttribute("Stock", payload.stock)
		end
		if payload.caughtEffect == true then
			entry.dartUntil = os.clock() + 0.5
			local pos = if typeof(payload.catchPos) == "Vector3" then payload.catchPos else entry.bodyPart.Position
			spawnShadowCatchEffect(pos, RARITY_SHIMMER_COLORS[entry.rarity] or Color3.fromRGB(205, 240, 255))
		end
	end)

	remotes.ShadowDespawned.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.shadowId) ~= "string" then
			return
		end
		local entry = activeShadows[payload.shadowId]
		pendingShadows[payload.shadowId] = nil
		if payload.reason == "Depleted" and typeof(payload.catchPos) == "Vector3" then
			FishCatchAnimation.PlayPayload(payload)
			local color = if entry then RARITY_SHIMMER_COLORS[entry.rarity] else nil
			spawnShadowCatchEffect(payload.catchPos, color or Color3.fromRGB(205, 240, 255))
			if entry and typeof(payload.catchMotion) == "table" then
				entry.fadeAlpha = 0
				clearEntryHeroSwimmer(entry)
			end
		end
		beginDespawn(payload.shadowId)
	end)

	RunService.RenderStepped:Connect(onRenderStepped)
	remotes.RequestShadowSnapshot:FireServer()
end

return FishShadowVisualController
