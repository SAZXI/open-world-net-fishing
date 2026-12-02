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
}

type ClientShadowEntry = {
	shadowId: string,
	zoneId: string,
	rarity: string,
	sizeClass: string,
	sizeSpec: FishConfig.ShadowSizeSpec,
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
}

local FOLDER_NAME = "FishShadows"
local TARGET_TRANSPARENCY = 0.45
local SHIMMER_TRANSPARENCY = 0.78
local FADE_IN_DURATION = 1.5
local FADE_OUT_DURATION = 1.5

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

local function spawnCatchRipple(centerPos: Vector3)
	local folder = ensureShadowsFolder()
	local ring = Instance.new("Part")
	ring.Name = "ShadowCatchRipple"
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CastShadow = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(205, 240, 255)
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

local function applyFade(entry: ClientShadowEntry)
	local alpha = math.clamp(entry.fadeAlpha, 0, 1)
	local trans = 1 - (1 - TARGET_TRANSPARENCY) * alpha
	entry.bodyPart.Transparency = trans
	entry.tailPart.Transparency = trans
	if entry.shimmerPart then
		entry.shimmerPart.Transparency = 1 - (1 - SHIMMER_TRANSPARENCY) * alpha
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
	local sizeClass = if typeof(data.sizeClass) == "string" and FishConfig.ShadowSizes[data.sizeClass]
		then data.sizeClass
		else "S"
	local sizeSpec = FishConfig.ShadowSizes[sizeClass]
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
	tailPart.CastShadow = false
	tailPart.Material = Enum.Material.SmoothPlastic
	tailPart.Color = baseColor
	tailPart.Transparency = 1
	tailPart.Size = Vector3.new(sizeSpec.BodyThickness * 0.75, sizeSpec.TailWidth, sizeSpec.TailLength)
	tailPart.Position = data.startPos
	tailPart.Parent = model

	local shimmerPart: Part? = nil
	local shimmerColor = RARITY_SHIMMER_COLORS[rarity]
	if shimmerColor then
		local shimmer = Instance.new("Part")
		shimmer.Name = "Shimmer"
		shimmer.Shape = Enum.PartType.Ball
		shimmer.Anchored = true
		shimmer.CanCollide = false
		shimmer.CanQuery = false
		shimmer.CastShadow = false
		shimmer.Material = Enum.Material.Neon
		shimmer.Color = shimmerColor
		shimmer.Transparency = 1
		shimmer.Size = Vector3.new(sizeSpec.BodyWidth * 1.2, sizeSpec.BodyThickness * 0.55, sizeSpec.BodyLength * 1.12)
		shimmer.Position = data.startPos
		shimmer.Parent = model
		shimmerPart = shimmer
	end

	model.PrimaryPart = bodyPart
	model:SetAttribute("ShadowId", data.shadowId)
	model:SetAttribute("Rarity", rarity)
	model:SetAttribute("ZoneId", zoneId)
	model:SetAttribute("Stock", stock)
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
			applyFade(entry)

			-- Waypoint interpolation
			local isMoving = entry.moveDuration > 0 and serverNow < entry.moveStartTime + entry.moveDuration
			local basePos: Vector3
			if entry.moveDuration > 0 then
				local alpha = math.clamp((serverNow - entry.moveStartTime) / entry.moveDuration, 0, 1)
				basePos = entry.startPos:Lerp(entry.endPos, easeInOutSine(alpha))
			else
				basePos = entry.startPos
			end

			local t = clockNow + entry.phaseSeed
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
	end)

	remotes.ShadowSpawned.OnClientEvent:Connect(function(payload: any)
		createOrUpdateShadow(payload)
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
