--!strict
--[[
	Client-side fish shadow renderer:
	- Hydrates active shadows via RequestShadowSnapshot -> ShadowSnapshot.
	- Smoothly interpolates server waypoint segments against workspace:GetServerTimeNow().
	- Smooth 1.5s fade-in (1 -> 0.45) on spawn and 1.5s fade-out (0.45 -> 1) on despawn.
	- Calm tail sway, heading turn, Uncommon shimmer hint, and FishShadow tagging for NetAimPreview.
]]

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))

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
	sizeSpec: FishConfig.ShadowSizeSpec,
	isTrophy: boolean,
	stock: number,
	startPos: Vector3,
	endPos: Vector3,
	moveStartTime: number,
	moveDuration: number,
	model: Model,
	bodyPart: Part,
	tailPart: Part,
	shimmerPart: Part?,
	yaw: number,
	phaseSeed: number,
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
	spawnedAt: number,
	fadeAlpha: number,
	despawning: boolean,
	despawnStartedAt: number,
	despawnStartAlpha: number,
}

local FOLDER_NAME = "FishShadows"
local TARGET_TRANSPARENCY = 0.45
local SHIMMER_TRANSPARENCY = 0.78
local TROPHY_SHIMMER_COLOR = Color3.fromRGB(255, 240, 150)
local FADE_IN_DURATION = 1.5
local FADE_OUT_DURATION = 1.5
local HOTSPOT_FADE_DURATION = 2.0
local HOTSPOT_OUTER_SEGMENTS = 24
local HOTSPOT_INNER_SEGMENTS = 18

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
local activeHotspots: { [string]: ClientHotspotEntry } = {}
local shadowsFolder: Folder

local function easeInOutSine(t: number): number
	return 0.5 - 0.5 * math.cos(t * math.pi)
end

local function easeOutQuad(t: number): number
	local inv = 1 - t
	return 1 - inv * inv
end

local function lerpAngle(a: number, b: number, t: number): number
	local diff = ((b - a + math.pi) % (math.pi * 2)) - math.pi
	return a + diff * t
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

local function createOrUpdateHotspot(data: { [string]: any })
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
	local trans = 1 - (1 - TARGET_TRANSPARENCY) * alpha
	entry.bodyPart.Transparency = trans
	entry.tailPart.Transparency = trans
	if entry.shimmerPart then
		local shimmerBase = if entry.isTrophy and pulseT
			then 0.42 + 0.24 * (0.5 + 0.5 * math.sin(pulseT * 3.8))
			else SHIMMER_TRANSPARENCY
		entry.shimmerPart.Transparency = 1 - (1 - shimmerBase) * alpha
	end
end

local function destroyShadowModel(shadowId: string)
	local entry = activeShadows[shadowId]
	if not entry then
		return
	end
	activeShadows[shadowId] = nil
	if entry.model.Parent then
		CollectionService:RemoveTag(entry.model, CastingConstants.FISH_SHADOW_TAG)
		entry.model:Destroy()
	end
end

local function createOrUpdateShadow(data: { [string]: any })
	if typeof(data) ~= "table" or typeof(data.shadowId) ~= "string" then
		return
	end

	local existing = activeShadows[data.shadowId]
	if existing and not existing.despawning then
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

	local folder = ensureShadowsFolder()
	local model = Instance.new("Model")
	model.Name = data.shadowId

	local baseColor = RARITY_BODY_COLORS[rarity] or RARITY_BODY_COLORS.Common

	local bodyPart = Instance.new("Part")
	bodyPart.Name = "Body"
	bodyPart.Shape = Enum.PartType.Ball
	bodyPart.Anchored = true
	bodyPart.CanCollide = false
	bodyPart.CanQuery = false
	bodyPart.CanTouch = false
	bodyPart.CastShadow = false
	bodyPart.Material = Enum.Material.SmoothPlastic
	bodyPart.Color = baseColor
	bodyPart.Transparency = 1
	bodyPart.Size = Vector3.new(sizeSpec.BodyWidth, sizeSpec.BodyThickness, sizeSpec.BodyLength)
	bodyPart.Position = data.startPos
	bodyPart.Parent = model

	local tailPart = Instance.new("Part")
	tailPart.Name = "Tail"
	tailPart.Shape = Enum.PartType.Wedge
	tailPart.Anchored = true
	tailPart.CanCollide = false
	tailPart.CanQuery = false
	tailPart.CanTouch = false
	tailPart.CastShadow = false
	tailPart.Material = Enum.Material.SmoothPlastic
	tailPart.Color = baseColor
	tailPart.Transparency = 1
	tailPart.Size = Vector3.new(sizeSpec.BodyThickness * 0.75, sizeSpec.TailWidth, sizeSpec.TailLength)
	tailPart.Position = data.startPos
	tailPart.Parent = model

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

	model.PrimaryPart = bodyPart
	model:SetAttribute("ShadowId", data.shadowId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("ZoneId", zoneId)
	model:SetAttribute("Stock", stock)
	model:SetAttribute("IsTrophy", isTrophy)
	model.Parent = folder
	CollectionService:AddTag(model, CastingConstants.FISH_SHADOW_TAG)

	local delta = data.endPos - data.startPos
	local initialYaw = if Vector3.new(delta.X, 0, delta.Z).Magnitude > 1e-3
		then math.atan2(-delta.X, -delta.Z)
		else math.random() * math.pi * 2

	local entry: ClientShadowEntry = {
		shadowId = data.shadowId,
		zoneId = zoneId,
		rarity = rarity,
		sizeClass = sizeClass,
		sizeSpec = sizeSpec,
		isTrophy = isTrophy,
		stock = stock,
		startPos = data.startPos,
		endPos = data.endPos,
		moveStartTime = if typeof(data.moveStartTime) == "number" then data.moveStartTime else workspace:GetServerTimeNow(),
		moveDuration = if typeof(data.moveDuration) == "number" then data.moveDuration else 0,
		model = model,
		bodyPart = bodyPart,
		tailPart = tailPart,
		shimmerPart = shimmerPart,
		yaw = initialYaw,
		phaseSeed = math.random() * 100,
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
	local toDestroy: { string } = {}

	for shadowId, entry in pairs(activeShadows) do
		if not entry.model.Parent then
			table.insert(toDestroy, shadowId)
		else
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
			applyFade(entry, t)

			-- Waypoint interpolation
			local isMoving = entry.moveDuration > 0 and serverNow < entry.moveStartTime + entry.moveDuration
			local basePos: Vector3
			if entry.moveDuration > 0 then
				local alpha = math.clamp((serverNow - entry.moveStartTime) / entry.moveDuration, 0, 1)
				basePos = entry.startPos:Lerp(entry.endPos, easeInOutSine(alpha))
			else
				basePos = entry.startPos
			end

			if isMoving then
				local dir = entry.endPos - entry.startPos
				local flatDir = Vector3.new(dir.X, 0, dir.Z)
				if flatDir.Magnitude > 1e-3 then
					local targetYaw = math.atan2(-flatDir.X, -flatDir.Z)
					entry.yaw = lerpAngle(entry.yaw, targetYaw, 1 - math.exp(-3.5 * dt))
				end
			end

			local bobY = math.sin(t * 1.5) * 0.04
			local swayOffset = if isMoving then math.sin(t * 2.2) * 0.08 else 0
			local headingCF = CFrame.new(basePos + Vector3.new(0, bobY, 0))
				* CFrame.Angles(0, entry.yaw, 0)
				* CFrame.new(swayOffset, 0, 0)

			entry.bodyPart.CFrame = headingCF
			if entry.shimmerPart then
				entry.shimmerPart.CFrame = headingCF * CFrame.new(0, -0.02, 0)
			end

			if entry.isTrophy and isMoving and not entry.despawning and clockNow >= entry.nextWakeRippleAt then
				entry.nextWakeRippleAt = clockNow + 0.9
				spawnCatchRipple(basePos, TROPHY_SHIMMER_COLOR)
			end

			local isDarting = clockNow < entry.dartUntil
			local tailSpeed = if isDarting then 14 elseif isMoving then 4.5 else 1.8
			local tailAmp = if isDarting then math.rad(22) elseif isMoving then math.rad(14) else math.rad(5)
			local tailAngle = math.sin(t * tailSpeed) * tailAmp

			local tailPivot = headingCF * CFrame.new(0, 0, entry.sizeSpec.BodyLength * 0.4)
			entry.tailPart.CFrame = tailPivot
				* CFrame.Angles(0, tailAngle, 0)
				* CFrame.new(0, 0, entry.sizeSpec.TailLength * 0.42)
				* CFrame.Angles(0, 0, math.rad(90))
		end
	end

	for _, shadowId in ipairs(toDestroy) do
		destroyShadowModel(shadowId)
	end

	-- Update Dynamic Fishing Hotspot surface rings
	local hotspotsToDestroy: { string } = {}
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

			local pulse = 0.5 + 0.5 * math.sin(clockNow * 2.2)
			local outerTrans = 1 - (1 - (0.36 - 0.10 * pulse)) * entry.fadeAlpha
			local innerTrans = 1 - (1 - (0.50 - 0.16 * pulse)) * entry.fadeAlpha
			for _, seg in ipairs(entry.outerSegments) do
				seg.Transparency = outerTrans
			end
			layoutRingSegments(
				entry.innerSegments,
				entry.centerPos,
				entry.radius * (0.56 + 0.12 * pulse),
				0.16,
				clockNow * 0.18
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
	ensureShadowsFolder()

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
		createOrUpdateHotspot(payload)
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
			spawnCatchRipple(entry.bodyPart.Position)
		end
	end)

	remotes.ShadowDespawned.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.shadowId) ~= "string" then
			return
		end
		beginDespawn(payload.shadowId)
	end)

	RunService.RenderStepped:Connect(onRenderStepped)
	remotes.RequestShadowSnapshot:FireServer()
end

return FishShadowVisualController
