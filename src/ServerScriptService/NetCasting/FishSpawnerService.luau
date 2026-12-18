--!strict
--[[
	Server-authoritative fish shadow spawner, calm waypoint roaming loop,
	depletion/expiry lifecycle, snapshot replication, and catch/weight/mutation RNG.
]]

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))

local WorldEventService = require(
	ServerScriptService:WaitForChild("World"):WaitForChild("WorldEventService")
)

export type FishShadowRemotes = {
	RequestShadowSnapshot: RemoteEvent,
	ShadowSnapshot: RemoteEvent,
	ShadowSpawned: RemoteEvent,
	ShadowUpdated: RemoteEvent,
	ShadowDespawned: RemoteEvent,
	HotspotSpawned: RemoteEvent,
	HotspotDespawned: RemoteEvent,
}

export type ShadowRecord = {
	shadowId: string,
	zoneId: string,
	zonePart: BasePart?,
	rarity: string,
	rarityRank: number,
	sizeClass: "S" | "M" | "L",
	shadowGroup: FishConfig.ShadowGroupId?,
	isResisting: boolean,
	isTrophy: boolean?,
	hotspotId: string?,
	stock: number,
	maxStock: number,
	startPos: Vector3,
	endPos: Vector3,
	moveStartTime: number,
	moveDuration: number,
	pauseUntil: number,
	despawnAt: number,
	soakLocks: number,
	surfaceY: number,
}

export type HotspotRecord = {
	hotspotId: string,
	zoneId: string,
	zonePart: BasePart?,
	hotspotType: FishConfig.HotspotTypeId,
	centerPos: Vector3,
	radius: number,
	spawnedAt: number,
	expiresAt: number,
}

export type CatchEntry = {
	fishId: string,
	rarity: string,
	weight: number,
	sizeTier: FishConfig.SizeTierId,
	oddsDenom: number,
	mutations: { string },
	estimatedValue: number,
}

export type PityRollOptions = {
	rarityDryStreak: number?,
	mutationDryStreak: number?,
}

type ZoneRecord = {
	zoneId: string,
	spec: ZoneMapConfig.ZoneSpec,
	maxShadows: number,
	nextSpawnAt: number,
}

local SPAWNER_TICK_SECONDS = 0.25
local SNAPSHOT_DEBOUNCE_SECONDS = 2.0
local SUBMERGE_DEPTH = 0.35
local EDGE_MARGIN = 5.0
local DOCK_CLEARANCE = 3.5
local CROWDING_MIN_DIST = 6.0
local OUTER_PLAYER_PROXIMITY_CHANCE = 0.60
local OUTER_PLAYER_NEAR_MIN_RADIUS = 45
local OUTER_PLAYER_NEAR_MAX_RADIUS = 240
local OUTER_PLAYER_ZONE_SEARCH_RADIUS = 260

local FishSpawnerService = {}

local remotes: FishShadowRemotes
local rng = Random.new()
local zones: { [string]: ZoneRecord } = {}
local shadows: { [string]: ShadowRecord } = {}
local hotspots: { [string]: HotspotRecord } = {}
local lastSnapshotAt: { [Player]: number } = {}
local playerChattedConns: { [Player]: RBXScriptConnection } = {}
local spawnerThread: thread? = nil
local nextHotspotSpawnAt = 0
local nextTrophySpawnAt = 0

local function horizontalDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function flattenUnitXZ(v: Vector3): Vector3?
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < 1e-4 then
		return nil
	end
	return flat.Unit
end

local function evaluateShadowPos(shadow: ShadowRecord, serverTime: number): Vector3
	if shadow.moveDuration <= 0 then
		return shadow.startPos
	end
	local alpha = math.clamp((serverTime - shadow.moveStartTime) / shadow.moveDuration, 0, 1)
	local eased = 0.5 - 0.5 * math.cos(alpha * math.pi)
	return shadow.startPos:Lerp(shadow.endPos, eased)
end

local function serializeShadow(shadow: ShadowRecord)
	return {
		shadowId = shadow.shadowId,
		zoneId = shadow.zoneId,
		rarity = shadow.rarity,
		sizeClass = shadow.sizeClass,
		shadowGroup = shadow.shadowGroup,
		isTrophy = shadow.isTrophy == true,
		hotspotId = shadow.hotspotId,
		stock = shadow.stock,
		maxStock = shadow.maxStock,
		startPos = shadow.startPos,
		endPos = shadow.endPos,
		moveStartTime = shadow.moveStartTime,
		moveDuration = shadow.moveDuration,
	}
end

local function serializeHotspot(hotspot: HotspotRecord)
	return {
		hotspotId = hotspot.hotspotId,
		zoneId = hotspot.zoneId,
		hotspotType = hotspot.hotspotType,
		centerPos = hotspot.centerPos,
		radius = hotspot.radius,
		spawnedAt = hotspot.spawnedAt,
		expiresAt = hotspot.expiresAt,
	}
end

local function buildWaterRaycastParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = false

	local exclude: { Instance } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then
			table.insert(exclude, plr.Character)
		end
	end
	for _, folderName in ipairs({ "NetCastingVisuals", "FishShadows", "ActiveBoats", "ShowcaseFishVisuals" }) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			table.insert(exclude, folder)
		end
	end

	params.FilterDescendantsInstances = exclude
	return params
end

local function isWaterHit(result: RaycastResult): boolean
	if result.Material == Enum.Material.Water then
		return true
	end
	local inst = result.Instance
	if inst then
		if CollectionService:HasTag(inst, CastingConstants.WATER_TAG) then
			return true
		end
		if string.lower(inst.Name) == "water" then
			return true
		end
	end
	return false
end

local function probeWaterPoint(worldXZ: Vector3, refY: number, rayParams: RaycastParams): (boolean, Vector3?)
	local centerHit = workspace:Raycast(Vector3.new(worldXZ.X, refY + 12, worldXZ.Z), Vector3.new(0, -45, 0), rayParams)
	if not centerHit or not isWaterHit(centerHit) then
		return false, nil
	end

	-- Ensure clearance from docks or solid edges
	local offsets = {
		Vector3.new(DOCK_CLEARANCE, 0, 0),
		Vector3.new(-DOCK_CLEARANCE, 0, 0),
		Vector3.new(0, 0, DOCK_CLEARANCE),
		Vector3.new(0, 0, -DOCK_CLEARANCE),
	}
	for _, offset in ipairs(offsets) do
		local checkHit = workspace:Raycast(
			Vector3.new(worldXZ.X + offset.X, refY + 12, worldXZ.Z + offset.Z),
			Vector3.new(0, -45, 0),
			rayParams
		)
		if not checkHit or not isWaterHit(checkHit) then
			return false, nil
		end
	end

	return true, centerHit.Position
end

local function isPointInsideZone(zoneId: string, worldPos: Vector3, margin: number): boolean
	return ZoneMapConfig.IsValidWaterPositionInZone(zoneId, worldPos.X, worldPos.Z, margin)
end

local function isCrowded(worldPos: Vector3, excludeShadowId: string?, serverTime: number): boolean
	for id, other in pairs(shadows) do
		if id ~= excludeShadowId then
			local otherPos = evaluateShadowPos(other, serverTime)
			if horizontalDistance(worldPos, otherPos) < CROWDING_MIN_DIST then
				return true
			end
		end
	end
	return false
end

local function isClearOfAnchors(worldPos: Vector3, minClearance: number): boolean
	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.NET_SHOP_ANCHOR_TAG)) do
		local anchorPos: Vector3? = nil
		if tagged:IsA("BasePart") then
			anchorPos = tagged.Position
		elseif tagged:IsA("Model") then
			anchorPos = tagged:GetPivot().Position
		end
		if anchorPos and horizontalDistance(worldPos, anchorPos) < minClearance then
			return false
		end
	end
	return true
end

local function probeHotspotWaterPoint(
	worldXZ: Vector3,
	refY: number,
	radius: number,
	rayParams: RaycastParams
): (boolean, Vector3?)
	local centerHit = workspace:Raycast(Vector3.new(worldXZ.X, refY + 12, worldXZ.Z), Vector3.new(0, -45, 0), rayParams)
	if not centerHit or not isWaterHit(centerHit) then
		return false, nil
	end

	local probeRadius = radius + 4
	for i = 0, 7 do
		local angle = (i / 8) * math.pi * 2
		local px = worldXZ.X + math.cos(angle) * probeRadius
		local pz = worldXZ.Z + math.sin(angle) * probeRadius
		local hit = workspace:Raycast(Vector3.new(px, refY + 12, pz), Vector3.new(0, -45, 0), rayParams)
		if not hit or not isWaterHit(hit) then
			return false, nil
		end
	end

	if not isClearOfAnchors(centerHit.Position, radius + 16) then
		return false, nil
	end

	for _, other in pairs(hotspots) do
		if horizontalDistance(centerHit.Position, other.centerPos) < FishConfig.HotspotSettings.MIN_HOTSPOT_SEPARATION then
			return false, nil
		end
	end

	return true, centerHit.Position
end

local function countShadowsInZone(zoneId: string): number
	local count = 0
	for _, shadow in pairs(shadows) do
		if shadow.zoneId == zoneId and shadow.hotspotId == nil and shadow.isTrophy ~= true then
			count += 1
		end
	end
	return count
end

local function countActiveHotspots(): number
	local count = 0
	for _ in pairs(hotspots) do
		count += 1
	end
	return count
end

local function countActiveTrophies(): number
	local count = 0
	for _, shadow in pairs(shadows) do
		if shadow.isTrophy == true then
			count += 1
		end
	end
	return count
end

local function zoneHasActiveHotspot(zoneId: string): boolean
	for _, hotspot in pairs(hotspots) do
		if hotspot.zoneId == zoneId then
			return true
		end
	end
	return false
end

local function getPlayersInOrNearZone(zoneId: string, nearRadius: number): { Vector3 }
	local result: { Vector3 } = {}
	local spec = ZoneMapConfig.GetZoneSpec(zoneId)
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if hrp and hrp:IsA("BasePart") then
			local pos = hrp.Position
			if ZoneMapConfig.GetZoneAtPosition(pos.X, pos.Z) == zoneId then
				table.insert(result, pos)
			elseif spec and horizontalDistance(pos, spec.AnchorPos) <= nearRadius then
				table.insert(result, pos)
			end
		end
	end
	return result
end

local function zoneHasNearbyPlayer(zoneId: string, radius: number): boolean
	return #getPlayersInOrNearZone(zoneId, radius) > 0
end

local function pickSpawnRarityAndSize(
	zoneId: string,
	minRarityRankBias: number?,
	forceMaxRank: boolean?
): (string, number, "S" | "M" | "L", boolean, FishConfig.ShadowGroupId?)
	local zoneFish = FishConfig.GetZoneFish(zoneId)
	if #zoneFish == 0 then
		zoneFish = FishConfig.GetZoneFish(CastingConstants.DEFAULT_ZONE_ID)
	end

	if forceMaxRank then
		local maxRank = 1
		for _, spec in ipairs(zoneFish) do
			if spec.RarityRank > maxRank then
				maxRank = spec.RarityRank
			end
		end
		local topSpecs: { FishConfig.FishSpec } = {}
		for _, spec in ipairs(zoneFish) do
			if spec.RarityRank == maxRank then
				table.insert(topSpecs, spec)
			end
		end
		local chosen = if #topSpecs > 0 then topSpecs[rng:NextInteger(1, #topSpecs)] else zoneFish[1]
		return chosen.Rarity, chosen.RarityRank, "L", true, FishConfig.GetShadowGroup(chosen.Id)
	end

	local pool = zoneFish
	if minRarityRankBias and minRarityRankBias > 1 then
		local filtered: { FishConfig.FishSpec } = {}
		for _, spec in ipairs(zoneFish) do
			if spec.RarityRank >= minRarityRankBias then
				table.insert(filtered, spec)
			end
		end
		if #filtered > 0 then
			pool = filtered
		end
	end

	local totalWeight = 0
	for _, spec in ipairs(pool) do
		totalWeight += spec.SpawnWeight
	end

	local roll = rng:NextNumber(0, math.max(totalWeight, 1))
	local running = 0
	local chosen = pool[1]
	for _, spec in ipairs(pool) do
		running += spec.SpawnWeight
		if roll <= running then
			chosen = spec
			break
		end
	end

	return chosen.Rarity, chosen.RarityRank, chosen.SizeClass, chosen.IsResisting == true, FishConfig.GetShadowGroup(chosen.Id)
end

local function spawnShadowInZone(zone: ZoneRecord, now: number): boolean
	local rayParams = buildWaterRaycastParams()
	local topY = ZoneMapConfig.WATER_SURFACE_Y
	local nearPos: Vector3? = nil
	if zone.spec.CoveBias == nil and rng:NextNumber() < OUTER_PLAYER_PROXIMITY_CHANCE then
		local nearPlayers = getPlayersInOrNearZone(zone.zoneId, OUTER_PLAYER_ZONE_SEARCH_RADIUS)
		if #nearPlayers > 0 then
			nearPos = nearPlayers[rng:NextInteger(1, #nearPlayers)]
		end
	end

	for _ = 1, 12 do
		local sx, sz = ZoneMapConfig.SampleWaterPointInZone(
			zone.zoneId,
			rng,
			EDGE_MARGIN,
			nearPos,
			OUTER_PLAYER_NEAR_MIN_RADIUS,
			OUTER_PLAYER_NEAR_MAX_RADIUS
		)
		if sx == nil or sz == nil then
			continue
		end
		local candidate = Vector3.new(sx, topY, sz)
		local valid, waterPos = probeWaterPoint(candidate, topY, rayParams)
		if valid and waterPos and not isCrowded(waterPos, nil, now) then
			local rarity, rarityRank, sizeClass, isResisting, shadowGroup = pickSpawnRarityAndSize(zone.zoneId)
			local maxStock = if rarity == "SuperRare" or rarity == "DoubleRare"
				then rng:NextInteger(1, 2)
				elseif rarity == "Rare" then rng:NextInteger(1, 3)
				elseif rarity == "Fine" or rarity == "Unusual" then rng:NextInteger(2, 3)
				elseif rarity == "Uncommon" then rng:NextInteger(2, 4)
				else rng:NextInteger(3, 5)
			local submergedPos = Vector3.new(waterPos.X, waterPos.Y - SUBMERGE_DEPTH, waterPos.Z)
			local shadowId = "Shadow_" .. HttpService:GenerateGUID(false)

			local record: ShadowRecord = {
				shadowId = shadowId,
				zoneId = zone.zoneId,
				zonePart = nil,
				rarity = rarity,
				rarityRank = rarityRank,
				sizeClass = sizeClass,
				shadowGroup = shadowGroup,
				isResisting = isResisting,
				isTrophy = false,
				hotspotId = nil,
				stock = maxStock,
				maxStock = maxStock,
				startPos = submergedPos,
				endPos = submergedPos,
				moveStartTime = now,
				moveDuration = 0,
				pauseUntil = now + rng:NextNumber(1.8, 3.0),
				despawnAt = now + rng:NextNumber(55, 95),
				soakLocks = 0,
				surfaceY = waterPos.Y,
			}

			shadows[shadowId] = record
			remotes.ShadowSpawned:FireAllClients(serializeShadow(record))
			return true
		end
	end

	return false
end

local function spawnHotspotShadow(hotspot: HotspotRecord, spec: FishConfig.HotspotTypeSpec, now: number): boolean
	local rayParams = buildWaterRaycastParams()
	local topY = hotspot.centerPos.Y

	for _ = 1, 10 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(1.5, hotspot.radius * 0.72)
		local candidate = hotspot.centerPos + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		local valid, waterPos = probeWaterPoint(candidate, topY, rayParams)
		if valid and waterPos and not isCrowded(waterPos, nil, now) then
			local rarity, rarityRank, sizeClass, isResisting, shadowGroup = pickSpawnRarityAndSize(hotspot.zoneId, spec.MinRarityRankBias, false)
			local baseStock = if rarity == "SuperRare" or rarity == "DoubleRare"
				then rng:NextInteger(1, 2)
				elseif rarity == "Rare" then rng:NextInteger(1, 3)
				elseif rarity == "Fine" or rarity == "Unusual" then rng:NextInteger(2, 3)
				elseif rarity == "Uncommon" then rng:NextInteger(2, 4)
				else rng:NextInteger(3, 5)
			local maxStock = math.min(FishConfig.HotspotSettings.EXTRA_STOCK_CAP, baseStock + spec.BonusStock)
			local submergedPos = Vector3.new(waterPos.X, waterPos.Y - SUBMERGE_DEPTH, waterPos.Z)
			local shadowId = "Shadow_" .. HttpService:GenerateGUID(false)

			local record: ShadowRecord = {
				shadowId = shadowId,
				zoneId = hotspot.zoneId,
				zonePart = nil,
				rarity = rarity,
				rarityRank = rarityRank,
				sizeClass = sizeClass,
				shadowGroup = shadowGroup,
				isResisting = isResisting,
				isTrophy = false,
				hotspotId = hotspot.hotspotId,
				stock = maxStock,
				maxStock = maxStock,
				startPos = submergedPos,
				endPos = submergedPos,
				moveStartTime = now,
				moveDuration = 0,
				pauseUntil = now + rng:NextNumber(1.0, 2.0),
				despawnAt = hotspot.expiresAt,
				soakLocks = 0,
				surfaceY = waterPos.Y,
			}

			shadows[shadowId] = record
			remotes.ShadowSpawned:FireAllClients(serializeShadow(record))
			return true
		end
	end

	return false
end

local function pickZoneCandidate(
	forcedZoneId: string?,
	excludeHotspotZones: boolean,
	nearWeight: number
): ZoneRecord?
	local weighted: { { zone: ZoneRecord, weight: number } } = {}
	local totalWeight = 0
	local outerZoneWeightMult = 1.0
	if excludeHotspotZones then
		local _, _, _, mult = WorldEventService.GetHotspotSurgeModifiers()
		outerZoneWeightMult = mult
	end

	for _, spec in ipairs(ZoneMapConfig.ORDERED_ZONES) do
		local zone = zones[spec.Id]
		if zone then
			local matchesForce = forcedZoneId == nil or string.lower(zone.zoneId) == string.lower(forcedZoneId)
			local blockedByHotspot = excludeHotspotZones and zoneHasActiveHotspot(zone.zoneId)
			if matchesForce and not blockedByHotspot then
				local w = if zoneHasNearbyPlayer(zone.zoneId, FishConfig.HotspotSettings.PLAYER_NEAR_RADIUS)
					then nearWeight
					else FishConfig.HotspotSettings.BASE_ZONE_WEIGHT
				if outerZoneWeightMult > 1 and WorldEventConfig.IsOuterZone(zone.zoneId) then
					w *= outerZoneWeightMult
				end
				table.insert(weighted, { zone = zone, weight = w })
				totalWeight += w
			end
		end
	end

	if #weighted == 0 or totalWeight <= 0 then
		return nil
	end

	local roll = rng:NextNumber(0, totalWeight)
	local running = 0
	for _, entry in ipairs(weighted) do
		running += entry.weight
		if roll <= running then
			return entry.zone
		end
	end
	return weighted[#weighted].zone
end

local function pickHotspotType(forcedType: FishConfig.HotspotTypeId?): FishConfig.HotspotTypeSpec
	if forcedType and FishConfig.HotspotTypes[forcedType] then
		return FishConfig.HotspotTypes[forcedType]
	end
	local _, _, shimmerWeightMult = WorldEventService.GetHotspotSurgeModifiers()
	local entries = {
		{ spec = FishConfig.HotspotTypes.FeedingFrenzy, weight = FishConfig.HotspotTypes.FeedingFrenzy.Weight },
		{
			spec = FishConfig.HotspotTypes.ShimmeringSchool,
			weight = FishConfig.HotspotTypes.ShimmeringSchool.Weight * shimmerWeightMult,
		},
	}
	local totalWeight = 0
	for _, entry in ipairs(entries) do
		totalWeight += entry.weight
	end
	local roll = rng:NextNumber(0, totalWeight)
	local running = 0
	for _, entry in ipairs(entries) do
		running += entry.weight
		if roll <= running then
			return entry.spec
		end
	end
	return entries[1].spec
end

local function spawnHotspot(
	now: number,
	forcedZoneId: string?,
	forcedType: FishConfig.HotspotTypeId?,
	fixedCenter: Vector3?
): HotspotRecord?
	local extraMax = WorldEventService.GetHotspotSurgeModifiers()
	if countActiveHotspots() >= (FishConfig.HotspotSettings.MAX_ACTIVE + extraMax) then
		return nil
	end

	local zone = pickZoneCandidate(forcedZoneId, true, FishConfig.HotspotSettings.PLAYER_NEAR_WEIGHT)
	if not zone then
		return nil
	end

	local spec = pickHotspotType(forcedType)
	local isStarter = zone.zoneId == "SunnyIsland" or zone.zoneId == "LanternHarbor"
	local radius = if isStarter
		then FishConfig.HotspotSettings.STARTER_RADIUS
		else FishConfig.HotspotSettings.OUTER_RADIUS

	local margin = radius + EDGE_MARGIN
	local topY = ZoneMapConfig.WATER_SURFACE_Y
	local rayParams = buildWaterRaycastParams()
	local nearPlayers = getPlayersInOrNearZone(zone.zoneId, OUTER_PLAYER_ZONE_SEARCH_RADIUS)
	local nearPos: Vector3? = if #nearPlayers > 0 then nearPlayers[rng:NextInteger(1, #nearPlayers)] else nil

	for _ = 1, (if fixedCenter then 1 else 20) do
		local sx: number?, sz: number?
		if fixedCenter then
			sx, sz = fixedCenter.X, fixedCenter.Z
			if not ZoneMapConfig.IsValidWaterPositionInZone(zone.zoneId, fixedCenter.X, fixedCenter.Z, margin) then
				return nil
			end
		else
			sx, sz = ZoneMapConfig.SampleWaterPointInZone(
				zone.zoneId, rng, margin, nearPos, OUTER_PLAYER_NEAR_MIN_RADIUS, OUTER_PLAYER_NEAR_MAX_RADIUS
			)
		end
		if sx == nil or sz == nil then
			continue
		end
		local candidate = Vector3.new(sx, topY, sz)
		local valid, waterPos = probeHotspotWaterPoint(candidate, topY, radius, rayParams)
		if valid and waterPos then
			local hotspotId = "Hotspot_" .. HttpService:GenerateGUID(false)
			local record: HotspotRecord = {
				hotspotId = hotspotId,
				zoneId = zone.zoneId,
				zonePart = nil,
				hotspotType = spec.Id,
				centerPos = Vector3.new(waterPos.X, waterPos.Y, waterPos.Z),
				radius = radius,
				spawnedAt = now,
				expiresAt = now + FishConfig.HotspotSettings.DURATION_SECONDS,
			}
			hotspots[hotspotId] = record
			remotes.HotspotSpawned:FireAllClients(serializeHotspot(record))

			local extraCount = rng:NextInteger(spec.ExtraShadowsMin, spec.ExtraShadowsMax)
			for _ = 1, extraCount do
				spawnHotspotShadow(record, spec, now)
			end
			return record
		end
	end

	return nil
end

local function spawnTrophyShadow(now: number, forcedZoneId: string?): ShadowRecord?
	if countActiveTrophies() >= FishConfig.TrophySettings.MAX_ACTIVE then
		return nil
	end
	local zone = pickZoneCandidate(forcedZoneId, false, 2)
	if not zone then
		return nil
	end

	local rayParams = buildWaterRaycastParams()
	local margin = EDGE_MARGIN + 4
	local topY = ZoneMapConfig.WATER_SURFACE_Y
	local nearPlayers = getPlayersInOrNearZone(zone.zoneId, OUTER_PLAYER_ZONE_SEARCH_RADIUS)
	local nearPos: Vector3? = if #nearPlayers > 0 then nearPlayers[rng:NextInteger(1, #nearPlayers)] else nil

	for _ = 1, 16 do
		local sx, sz = ZoneMapConfig.SampleWaterPointInZone(
			zone.zoneId,
			rng,
			margin,
			nearPos,
			OUTER_PLAYER_NEAR_MIN_RADIUS,
			OUTER_PLAYER_NEAR_MAX_RADIUS
		)
		if sx == nil or sz == nil then
			continue
		end
		local candidate = Vector3.new(sx, topY, sz)
		local valid, waterPos = probeWaterPoint(candidate, topY, rayParams)
		if valid and waterPos and isClearOfAnchors(waterPos, 16) then
			local rarity, rarityRank, sizeClass, isResisting, shadowGroup = pickSpawnRarityAndSize(zone.zoneId, nil, true)
			local submergedPos = Vector3.new(waterPos.X, waterPos.Y - SUBMERGE_DEPTH, waterPos.Z)
			local shadowId = "Trophy_" .. HttpService:GenerateGUID(false)

			local record: ShadowRecord = {
				shadowId = shadowId,
				zoneId = zone.zoneId,
				zonePart = nil,
				rarity = rarity,
				rarityRank = rarityRank,
				sizeClass = sizeClass,
				shadowGroup = shadowGroup,
				isResisting = isResisting,
				isTrophy = true,
				hotspotId = nil,
				stock = FishConfig.TrophySettings.STOCK,
				maxStock = FishConfig.TrophySettings.STOCK,
				startPos = submergedPos,
				endPos = submergedPos,
				moveStartTime = now,
				moveDuration = 0,
				pauseUntil = now + rng:NextNumber(FishConfig.TrophySettings.PAUSE_MIN, FishConfig.TrophySettings.PAUSE_MAX),
				despawnAt = now + FishConfig.TrophySettings.LIFETIME_SECONDS,
				soakLocks = 0,
				surfaceY = waterPos.Y,
			}

			shadows[shadowId] = record
			remotes.ShadowSpawned:FireAllClients(serializeShadow(record))
			return record
		end
	end

	return nil
end

local function pickTrophyWaypoint(shadow: ShadowRecord, now: number)
	if shadow.soakLocks > 0 then
		return
	end

	local rayParams = buildWaterRaycastParams()
	local currentPos = evaluateShadowPos(shadow, now)
	local topY = shadow.surfaceY
	local margin = EDGE_MARGIN + 4

	for _ = 1, 16 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(FishConfig.TrophySettings.LEG_MIN, FishConfig.TrophySettings.LEG_MAX)
		local candidate = currentPos + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)

		if isPointInsideZone(shadow.zoneId, candidate, margin) then
			local pathClear = true
			local finalWaterPos: Vector3? = nil
			for _, t in ipairs({ 0.25, 0.5, 0.75, 1.0 }) do
				local sample = currentPos:Lerp(candidate, t)
				local valid, waterPos = probeWaterPoint(sample, topY, rayParams)
				if not valid or not waterPos or not isClearOfAnchors(waterPos, 12) then
					pathClear = false
					break
				end
				if t == 1.0 then
					finalWaterPos = waterPos
				end
			end

			if pathClear and finalWaterPos then
				local targetSubmerged = Vector3.new(finalWaterPos.X, finalWaterPos.Y - SUBMERGE_DEPTH, finalWaterPos.Z)
				local travelDist = horizontalDistance(currentPos, targetSubmerged)
				if travelDist >= FishConfig.TrophySettings.LEG_MIN * 0.8 then
					local speed = rng:NextNumber(FishConfig.TrophySettings.SPEED_MIN, FishConfig.TrophySettings.SPEED_MAX)
					local duration = travelDist / speed

					shadow.startPos = currentPos
					shadow.endPos = targetSubmerged
					shadow.moveStartTime = now
					shadow.moveDuration = duration
					shadow.surfaceY = finalWaterPos.Y

					remotes.ShadowUpdated:FireAllClients({
						shadowId = shadow.shadowId,
						startPos = shadow.startPos,
						endPos = shadow.endPos,
						moveStartTime = shadow.moveStartTime,
						moveDuration = shadow.moveDuration,
					})
					return
				end
			end
		end
	end

	shadow.pauseUntil = now + rng:NextNumber(FishConfig.TrophySettings.PAUSE_MIN, FishConfig.TrophySettings.PAUSE_MAX)
end

local function pickNextWaypoint(shadow: ShadowRecord, now: number)
	if shadow.isTrophy == true then
		pickTrophyWaypoint(shadow, now)
		return
	end

	local rayParams = buildWaterRaycastParams()
	local currentPos = evaluateShadowPos(shadow, now)
	local topY = shadow.surfaceY
	local activeHotspot = if shadow.hotspotId then hotspots[shadow.hotspotId] else nil

	for _ = 1, 10 do
		local candidate: Vector3
		if activeHotspot then
			local angle = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(1.5, activeHotspot.radius * 0.85)
			candidate = activeHotspot.centerPos + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		else
			local angle = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(6, 13)
			candidate = currentPos + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)
		end

		if isPointInsideZone(shadow.zoneId, candidate, EDGE_MARGIN) then
			local valid, waterPos = probeWaterPoint(candidate, topY, rayParams)
			if valid and waterPos then
				local targetSubmerged = Vector3.new(waterPos.X, waterPos.Y - SUBMERGE_DEPTH, waterPos.Z)
				local travelDist = horizontalDistance(currentPos, targetSubmerged)
				if travelDist >= 3.5 then
					local speedMin = 0.9
					local speedMax = 1.7
					if shadow.shadowGroup then
						local behavior = FishConfig.GetArchetypeBehavior(shadow.shadowGroup)
						local sizeScalar = FishConfig.GetSizeClassScalar(shadow.sizeClass)
						local baseCruise = behavior.CruiseSpeed * 0.65 * (0.85 + 0.15 * sizeScalar.TurnMultiplier)
						speedMin = math.max(0.75, baseCruise * 0.78)
						speedMax = math.max(speedMin + 0.25, baseCruise * 1.18)
					end
					local speed = rng:NextNumber(speedMin, speedMax)
					local duration = travelDist / speed

					shadow.startPos = currentPos
					shadow.endPos = targetSubmerged
					shadow.moveStartTime = now
					shadow.moveDuration = duration
					shadow.surfaceY = waterPos.Y

					remotes.ShadowUpdated:FireAllClients({
						shadowId = shadow.shadowId,
						startPos = shadow.startPos,
						endPos = shadow.endPos,
						moveStartTime = shadow.moveStartTime,
						moveDuration = shadow.moveDuration,
					})
					return
				end
			end
		end
	end

	-- No clean waypoint found this check: drift calmly a bit longer
	shadow.pauseUntil = now + rng:NextNumber(1.5, 3.0)
end

local function despawnShadow(shadow: ShadowRecord, reason: string, now: number)
	shadows[shadow.shadowId] = nil
	remotes.ShadowDespawned:FireAllClients({
		shadowId = shadow.shadowId,
		reason = reason,
	})

	if shadow.isTrophy == true then
		nextTrophySpawnAt = math.max(
			nextTrophySpawnAt,
			now + rng:NextNumber(FishConfig.TrophySettings.RESPAWN_MIN, FishConfig.TrophySettings.RESPAWN_MAX)
		)
	elseif shadow.hotspotId == nil then
		local zone = zones[shadow.zoneId]
		if zone then
			zone.nextSpawnAt = math.max(zone.nextSpawnAt, now + rng:NextNumber(1.5, 3.0))
		end
	end
end

local function hasLockedHotspotShadow(hotspotId: string): boolean
	for _, shadow in pairs(shadows) do
		if shadow.hotspotId == hotspotId and shadow.soakLocks > 0 then
			return true
		end
	end
	return false
end

local function despawnHotspot(hotspot: HotspotRecord, reason: string, now: number)
	hotspots[hotspot.hotspotId] = nil

	local attached: { ShadowRecord } = {}
	for _, shadow in pairs(shadows) do
		if shadow.hotspotId == hotspot.hotspotId then
			table.insert(attached, shadow)
		end
	end
	for _, shadow in ipairs(attached) do
		despawnShadow(shadow, "Expired", now)
	end

	remotes.HotspotDespawned:FireAllClients({
		hotspotId = hotspot.hotspotId,
		reason = reason,
	})
end

local function initPolygonZones(now: number)
	table.clear(zones)
	for _, spec in ipairs(ZoneMapConfig.ORDERED_ZONES) do
		zones[spec.Id] = {
			zoneId = spec.Id,
			spec = spec,
			maxShadows = spec.MaxShadows,
			nextSpawnAt = now + rng:NextNumber(1.2, 2.2),
		}
	end
end

-- A dive calls a public school above the pocket. Normal hotspot capacity,
-- zone exclusivity, water probes and catch rolls still apply.
local nextRiftAt = 0
local riftPendingUntil = 0
local riftCheckAt = 0
local function updateRift(now: number)
	if now < riftCheckAt then return end
	riftCheckAt = now + 1
	local waters = workspace:FindFirstChild("OuterWaters")
	local rift = waters and waters:FindFirstChild("DriftshoreRift")
	local pearl = rift and rift:FindFirstChild("TidePearl")
	if not pearl or not pearl:IsA("BasePart") then return end
	local hint = pearl:FindFirstChild("Discovery")
	local label = hint and hint:FindFirstChild("Hint")
	local function say(message: string, state: string)
		if pearl:GetAttribute("SchoolState") ~= state then pearl:SetAttribute("SchoolState", state) end
		if label and label:IsA("TextLabel") and label.Text ~= message then label.Text = message end
	end
	if now < nextRiftAt then
		for _, spot in pairs(hotspots) do
			if spot.zoneId == "Driftshore" and horizontalDistance(spot.centerPos, pearl.Position) < 2 then
				say("School above!  •  Surface to cast", "Active")
				return
			end
		end
		say("The pearl is resting  •  " .. math.ceil(nextRiftAt - now) .. "s", "Resting")
		return
	end
	if now >= riftPendingUntil then
		say("Swim close to call a school", "Ready")
		for _, player in Players:GetPlayers() do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if root and root:IsA("BasePart") and hum and hum.Health > 0 and not hum.SeatPart
				and (root.Position - pearl.Position).Magnitude <= 12 then
				riftPendingUntil = now + 120
				break
			end
		end
	end
	if now < riftPendingUntil then
		local school = spawnHotspot(now, "Driftshore", "ShimmeringSchool", pearl.Position)
		if school then
			nextRiftAt = now + 300
			riftPendingUntil = 0
			say("School above!  •  Surface to cast", "Active")
		else
			say("Dive complete  •  School queued", "Pending")
			riftCheckAt = now + 3
		end
	end
end

local function runSpawnerLoop()
	while true do
		task.wait(SPAWNER_TICK_SECONDS)
		local now = workspace:GetServerTimeNow()

		-- 1. Staggered standard spawns (at most one per zone per staggered interval)
		for _, spec in ipairs(ZoneMapConfig.ORDERED_ZONES) do
			local zone = zones[spec.Id]
			if zone and now >= zone.nextSpawnAt then
				if countShadowsInZone(zone.zoneId) < zone.maxShadows then
					local spawned = spawnShadowInZone(zone, now)
					if spawned then
						zone.nextSpawnAt = now + rng:NextNumber(1.5, 3.0)
					else
						zone.nextSpawnAt = now + 1.0
					end
				end
			end
		end

		-- 2. Dynamic Fishing Hotspots spawn & expiry (deferred if any hotspot shadow is soaked)
		local expiredHotspots: { HotspotRecord } = {}
		for _, hotspot in pairs(hotspots) do
			if now >= hotspot.expiresAt and not hasLockedHotspotShadow(hotspot.hotspotId) then
				table.insert(expiredHotspots, hotspot)
			end
		end
		for _, hotspot in ipairs(expiredHotspots) do
			despawnHotspot(hotspot, "Expired", now)
		end

		-- Offer a newly freed slot to a waiting dive before random spawns.
		if #expiredHotspots > 0 and now < riftPendingUntil then
			riftCheckAt = now
		end
		updateRift(now)
		if now >= nextHotspotSpawnAt then
			local extraMax, intervalMult = WorldEventService.GetHotspotSurgeModifiers()
			if countActiveHotspots() < (FishConfig.HotspotSettings.MAX_ACTIVE + extraMax) then
				local created = spawnHotspot(now)
				if created then
					local delayMin = math.max(10, FishConfig.HotspotSettings.SPAWN_INTERVAL_MIN * intervalMult)
					local delayMax = math.max(delayMin, FishConfig.HotspotSettings.SPAWN_INTERVAL_MAX * intervalMult)
					nextHotspotSpawnAt = now + rng:NextNumber(delayMin, delayMax)
				else
					nextHotspotSpawnAt = now + 5.0
				end
			else
				nextHotspotSpawnAt = now + 10.0
			end
		end

		-- 3. Roaming Trophy Shadow spawn
		if now >= nextTrophySpawnAt then
			if countActiveTrophies() < FishConfig.TrophySettings.MAX_ACTIVE then
				local created = spawnTrophyShadow(now)
				nextTrophySpawnAt = now + (if created then 15.0 else 6.0)
			else
				nextTrophySpawnAt = now + 10.0
			end
		end

		-- 4. Calm roaming, Trophy sweeping paths, & natural expiration
		local expired: { ShadowRecord } = {}
		for _, shadow in pairs(shadows) do
			if now >= shadow.despawnAt and shadow.soakLocks <= 0 then
				table.insert(expired, shadow)
			elseif shadow.moveDuration > 0 then
				if now >= shadow.moveStartTime + shadow.moveDuration then
					shadow.startPos = shadow.endPos
					shadow.moveDuration = 0
					shadow.pauseUntil = now + (if shadow.isTrophy
						then rng:NextNumber(FishConfig.TrophySettings.PAUSE_MIN, FishConfig.TrophySettings.PAUSE_MAX)
						else rng:NextNumber(2.0, 4.5))
				end
			elseif now >= shadow.pauseUntil and not (shadow.isTrophy and shadow.soakLocks > 0) then
				pickNextWaypoint(shadow, now)
			end
		end

		for _, shadow in ipairs(expired) do
			despawnShadow(shadow, "Expired", now)
		end
	end
end

local function computeZoneTargetRarityRank(zoneId: string, effectiveCapRank: number): number
	local zonePool = FishConfig.GetZoneFish(zoneId, effectiveCapRank)
	if #zonePool == 0 then
		zonePool = FishConfig.GetZoneFish(CastingConstants.DEFAULT_ZONE_ID, effectiveCapRank)
	end
	local bestRank = 1
	for _, spec in ipairs(zonePool) do
		if spec.RarityRank > bestRank then
			bestRank = spec.RarityRank
		end
	end
	return bestRank
end

function FishSpawnerService.GetZoneTargetRarityRank(zoneId: string, effectiveCapRank: number): number
	return computeZoneTargetRarityRank(zoneId, effectiveCapRank)
end

local function pickWeightedFish(
	candidates: { FishConfig.FishSpec },
	luck: number,
	isShadow: boolean,
	resistingWeightMult: number?,
	targetRarityRank: number?,
	rarityDryStreak: number?
): FishConfig.FishSpec
	local activeCandidates = candidates
	local effectiveLuck = luck
	local targetWeightBoost = 1.0

	if targetRarityRank and targetRarityRank > 1 and typeof(rarityDryStreak) == "number" and rarityDryStreak > 0 then
		if rarityDryStreak >= CastingConstants.PITY_RARITY_HARD_FLOOR then
			local bestAvailableRank = 0
			for _, spec in ipairs(candidates) do
				if spec.RarityRank <= targetRarityRank and spec.RarityRank > bestAvailableRank then
					bestAvailableRank = spec.RarityRank
				end
			end
			if bestAvailableRank > 0 then
				local filtered: { FishConfig.FishSpec } = {}
				for _, spec in ipairs(candidates) do
					if spec.RarityRank == bestAvailableRank then
						table.insert(filtered, spec)
					end
				end
				if #filtered > 0 then
					activeCandidates = filtered
				end
			end
		elseif rarityDryStreak > CastingConstants.PITY_RARITY_SOFT_START then
			local extra = rarityDryStreak - CastingConstants.PITY_RARITY_SOFT_START
			effectiveLuck += math.min(
				CastingConstants.PITY_RARITY_LUCK_CAP,
				extra * CastingConstants.PITY_RARITY_LUCK_PER_DRY
			)
			targetWeightBoost = 1 + extra * CastingConstants.PITY_RARITY_WEIGHT_PER_DRY
		end
	end

	local totalWeight = 0
	local weights = table.create(#activeCandidates)

	for i, spec in ipairs(activeCandidates) do
		local w = spec.SpawnWeight
		if spec.RarityRank > 1 then
			local boost = if isShadow then 1.35 else 0.75
			local rankPower = math.max(0, spec.RarityRank - 1) * 0.45
			w = w * math.pow(math.max(1.0, effectiveLuck), rankPower) * boost
		end
		if targetWeightBoost > 1 and targetRarityRank and spec.RarityRank >= targetRarityRank then
			w *= targetWeightBoost
		end
		if resistingWeightMult and resistingWeightMult > 1 and spec.IsResisting == true then
			w *= resistingWeightMult
		end
		weights[i] = w
		totalWeight += w
	end

	local roll = rng:NextNumber(0, math.max(totalWeight, 1))
	local running = 0
	for i, spec in ipairs(activeCandidates) do
		running += weights[i]
		if roll <= running then
			return spec
		end
	end

	return activeCandidates[#activeCandidates]
end

local function pickWeightedMutation(
	excludeId: string?,
	mutationWeightMults: { [string]: number }?,
	luck: number?
): FishConfig.MutationSpec?
	local totalWeight = 0
	local candidates: { FishConfig.MutationSpec } = {}
	local weights: { number } = {}
	local luckDelta = math.max(0, (luck or 1) - 1.0)

	for _, mut in ipairs(FishConfig.Mutations) do
		if mut.Id ~= excludeId then
			local mult = 1
			if mutationWeightMults then
				local rawMult = mutationWeightMults[mut.Id]
				if typeof(rawMult) == "number" and rawMult > 0 then
					mult = rawMult
				end
			end
			local rareTilt = if mut.Weight <= 16 and luckDelta > 0
				then math.min(3.0, 1 + luckDelta * (16 / mut.Weight) * 0.12)
				else 1.0
			local effWeight = mut.Weight * mult * rareTilt
			table.insert(candidates, mut)
			table.insert(weights, effWeight)
			totalWeight += effWeight
		end
	end

	if totalWeight <= 0 or #candidates == 0 then
		return nil
	end

	local roll = rng:NextNumber(0, totalWeight)
	local running = 0
	for i, mut in ipairs(candidates) do
		running += weights[i]
		if roll <= running then
			return mut
		end
	end

	return candidates[#candidates]
end

local function buildContextualMutationMults(
	zoneId: string,
	baseMults: { [string]: number }?,
	timePhase: string?,
	weather: string?
): { [string]: number }
	local out: { [string]: number } = {}
	if baseMults then
		for mutId, mult in pairs(baseMults) do
			if typeof(mult) == "number" and mult == mult and math.abs(mult) < math.huge and mult > 0 then
				out[mutId] = mult
			end
		end
	end

	local function boost(mutId: string, factor: number)
		out[mutId] = (out[mutId] or 1) * factor
	end

	if timePhase == "Night" then
		boost("Lantern", 2.2)
		boost("Star", 2.5)
		boost("Shadow", 2.0)
	elseif timePhase == "Dusk" then
		boost("Lantern", 1.6)
		boost("Star", 1.5)
	end

	if zoneId == "Driftshore" then
		boost("Coral", 1.9)
	elseif zoneId == "Bluewide" then
		boost("Storm", 1.8)
	elseif zoneId == "DeepReef" then
		boost("Frost", 1.8)
		boost("Coral", 2.3)
	elseif zoneId == "SunkenReach" then
		boost("Frost", 2.4)
		boost("Storm", 2.0)
		boost("Shadow", 2.4)
	end

	if weather == "LightRain" then
		boost("Storm", 2.2)
	end

	return out
end

local function rollMutations(
	luck: number,
	mutationWeightMults: { [string]: number }?,
	isPerfectChallenge: boolean?,
	mutationChanceMult: number?,
	mutationDryStreak: number?
): ({ string }, number)
	local mutations: { string } = {}
	local totalMult = 1
	local chanceScale = if typeof(mutationChanceMult) == "number" and mutationChanceMult > 0
		then mutationChanceMult
		else 1.0

	local firstChance = math.clamp((0.14 * luck + (if isPerfectChallenge then 0.08 else 0)) * chanceScale, 0, 0.72)
	if typeof(mutationDryStreak) == "number" then
		if mutationDryStreak >= CastingConstants.PITY_MUTATION_HARD_FLOOR then
			firstChance = 1.0
		elseif mutationDryStreak > CastingConstants.PITY_MUTATION_SOFT_START then
			local extra = mutationDryStreak - CastingConstants.PITY_MUTATION_SOFT_START
			firstChance = math.clamp(firstChance + extra * CastingConstants.PITY_MUTATION_CHANCE_PER_DRY, 0, 0.95)
		end
	end
	if rng:NextNumber() < firstChance then
		local first = pickWeightedMutation(nil, mutationWeightMults, luck)
		if first then
			table.insert(mutations, first.Id)
			totalMult *= first.Multiplier

			local highLuckDual = if luck >= 1.25 then math.clamp(0.04 + (luck - 1.25) * 0.08, 0.04, 0.28) else 0
			local perfectDual = if isPerfectChallenge then 0.18 else 0
			local secondChance = math.clamp((highLuckDual + perfectDual) * chanceScale, 0, 0.40)
			if secondChance > 0 and rng:NextNumber() < secondChance then
				local second = pickWeightedMutation(first.Id, mutationWeightMults, luck)
				if second then
					table.insert(mutations, second.Id)
					totalMult *= second.Multiplier
				end
			end
		end
	end

	return mutations, totalMult
end

local function rollSizeTier(effectiveLuck: number, isTrophy: boolean?): FishConfig.SizeTierSpec
	local luckDelta = math.max(0, effectiveLuck - 1.0)
	local weights: { number } = table.create(#FishConfig.SizeTierOrder)
	local total = 0

	for i, sizeId in ipairs(FishConfig.SizeTierOrder) do
		local spec = FishConfig.SizeTiers[sizeId]
		local w = 0
		if isTrophy and (sizeId == "Small" or sizeId == "Normal") then
			w = 0
		elseif sizeId == "Small" then
			w = spec.Weight / (1 + luckDelta * 0.35)
		elseif sizeId == "Normal" then
			w = spec.Weight
		elseif sizeId == "Big" then
			w = spec.Weight * (1 + luckDelta * 0.45)
		elseif sizeId == "Huge" then
			w = spec.Weight * (1 + luckDelta * 0.85)
		elseif sizeId == "Colossal" then
			w = spec.Weight * math.min(5.0, 1 + luckDelta * 1.40)
		end
		weights[i] = w
		total += w
	end

	if total <= 0 then
		return FishConfig.SizeTiers.Normal
	end

	local roll = rng:NextNumber(0, total)
	local running = 0
	for i, sizeId in ipairs(FishConfig.SizeTierOrder) do
		running += weights[i]
		if roll <= running then
			return FishConfig.SizeTiers[sizeId]
		end
	end

	return FishConfig.SizeTiers.Normal
end

local function rollWeight(spec: FishConfig.FishSpec, sizeSpec: FishConfig.SizeTierSpec, isTrophy: boolean?): number
	local tBase = if isTrophy
		then FishConfig.TrophySettings.WEIGHT_MIN_T + (1 - FishConfig.TrophySettings.WEIGHT_MIN_T) * rng:NextNumber()
		else rng:NextNumber()
	local baseW = spec.MinWeight + (spec.MaxWeight - spec.MinWeight) * tBase
	local tierMult = sizeSpec.WeightMultMin + (sizeSpec.WeightMultMax - sizeSpec.WeightMultMin) * rng:NextNumber()
	return math.max(0.01, math.floor(baseW * tierMult * 100 + 0.5) / 100)
end

function FishSpawnerService.FindNearestShadow(
	searchPos: Vector3,
	originPos: Vector3,
	maxReach: number,
	maxSnapRadius: number,
	preferredShadowId: string?
): (ShadowRecord?, Vector3?)
	local now = workspace:GetServerTimeNow()
	local best: ShadowRecord? = nil
	local bestPos: Vector3? = nil
	local bestPreferred = false
	local bestDist = math.huge

	for _, shadow in pairs(shadows) do
		if shadow.stock > 0 then
			local pos = evaluateShadowPos(shadow, now)
			local originDist = horizontalDistance(originPos, pos)
			if originDist <= maxReach then
				local cursorDist = horizontalDistance(searchPos, pos)
				if cursorDist <= maxSnapRadius then
					local isPreferred = preferredShadowId ~= nil and shadow.shadowId == preferredShadowId
					local better = false
					if best == nil then
						better = true
					elseif isPreferred ~= bestPreferred then
						better = isPreferred
					elseif cursorDist < bestDist then
						better = true
					end

					if better then
						best = shadow
						bestPos = Vector3.new(pos.X, shadow.surfaceY, pos.Z)
						bestPreferred = isPreferred
						bestDist = cursorDist
					end
				end
			end
		end
	end

	return best, bestPos
end

function FishSpawnerService.FindBestAutoAimShadow(
	originPos: Vector3,
	aimDir: Vector3,
	netData: NetConfig.NetSpec,
	suggestedShadowId: string?,
	reachOverride: number?,
	rarityCapRankOverride: number?
): (ShadowRecord?, Vector3?)
	local now = workspace:GetServerTimeNow()
	local effectiveReach = reachOverride or netData.Reach
	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local best: ShadowRecord? = nil
	local bestPos: Vector3? = nil
	local bestCatchable = false
	local bestTrophy = false
	local bestRank = -1
	local bestScore = math.huge

	for _, shadow in pairs(shadows) do
		if shadow.stock > 0 then
			local pos = evaluateShadowPos(shadow, now)
			local dist = horizontalDistance(originPos, pos)
			local isSuggested = suggestedShadowId ~= nil and shadow.shadowId == suggestedShadowId
			local maxDist = if isSuggested
				then effectiveReach + CastingConstants.REACH_LATENCY_TOLERANCE
				else effectiveReach

			if dist <= maxDist then
				local catchable = shadow.rarityRank <= effectiveCapRank
				local isTrophy = shadow.isTrophy == true
				local toShadow = flattenUnitXZ(pos - originPos)
				local dot = if toShadow then aimDir:Dot(toShadow) else 0
				local hotspotPref = if shadow.hotspotId ~= nil then 3 else 0
				local score = dist - dot * 4 - (if isSuggested then 2 else 0) - hotspotPref

				local better = false
				if best == nil then
					better = true
				elseif catchable ~= bestCatchable then
					better = catchable
				elseif catchable and isTrophy ~= bestTrophy then
					better = isTrophy
				elseif catchable and shadow.rarityRank ~= bestRank then
					better = shadow.rarityRank > bestRank
				elseif score < bestScore then
					better = true
				end

				if better then
					best = shadow
					bestPos = Vector3.new(pos.X, shadow.surfaceY, pos.Z)
					bestCatchable = catchable
					bestTrophy = isTrophy
					bestRank = shadow.rarityRank
					bestScore = score
				end
			end
		end
	end

	return best, bestPos
end

function FishSpawnerService.GetShadowsInRadius(centerPos: Vector3, radius: number): { ShadowRecord }
	local now = workspace:GetServerTimeNow()
	local result: { ShadowRecord } = {}

	for _, shadow in pairs(shadows) do
		if shadow.stock > 0 then
			local pos = evaluateShadowPos(shadow, now)
			if horizontalDistance(centerPos, pos) <= radius then
				table.insert(result, shadow)
			end
		end
	end

	table.sort(result, function(a, b)
		if a.isTrophy ~= b.isTrophy then
			return a.isTrophy == true
		end
		if a.rarityRank ~= b.rarityRank then
			return a.rarityRank > b.rarityRank
		end
		local posA = evaluateShadowPos(a, now)
		local posB = evaluateShadowPos(b, now)
		return horizontalDistance(centerPos, posA) < horizontalDistance(centerPos, posB)
	end)

	return result
end

function FishSpawnerService.GetShadowById(shadowId: string): (ShadowRecord?, Vector3?)
	local shadow = shadows[shadowId]
	if not shadow or shadow.stock <= 0 then
		return nil, nil
	end
	local pos = evaluateShadowPos(shadow, workspace:GetServerTimeNow())
	return shadow, Vector3.new(pos.X, shadow.surfaceY, pos.Z)
end

function FishSpawnerService.GetActiveHotspotAtPos(
	worldPos: Vector3,
	extraRadius: number?
): (HotspotRecord?, FishConfig.HotspotTypeSpec?)
	local pad = if typeof(extraRadius) == "number" and extraRadius > 0 then extraRadius else 0
	for _, hotspot in pairs(hotspots) do
		if horizontalDistance(worldPos, hotspot.centerPos) <= hotspot.radius + pad then
			local spec = FishConfig.HotspotTypes[hotspot.hotspotType]
			return hotspot, spec
		end
	end
	return nil, nil
end

function FishSpawnerService.TriggerSurgeHotspotCheck()
	nextHotspotSpawnAt = math.min(nextHotspotSpawnAt, workspace:GetServerTimeNow() + 2.0)
end

function FishSpawnerService.SetSoakLock(shadowId: string, delta: number)
	local shadow = shadows[shadowId]
	if not shadow then
		return
	end
	shadow.soakLocks = math.max(0, shadow.soakLocks + delta)

	-- Hold a locked Trophy shadow calmly in place during throw/soak so it stays inside the net
	if delta > 0 and shadow.isTrophy == true then
		local now = workspace:GetServerTimeNow()
		if shadow.moveDuration > 0 then
			local currentPos = evaluateShadowPos(shadow, now)
			shadow.startPos = currentPos
			shadow.endPos = currentPos
			shadow.moveStartTime = now
			shadow.moveDuration = 0
			remotes.ShadowUpdated:FireAllClients({
				shadowId = shadow.shadowId,
				startPos = shadow.startPos,
				endPos = shadow.endPos,
				moveStartTime = shadow.moveStartTime,
				moveDuration = 0,
			})
		end
		shadow.pauseUntil = math.max(shadow.pauseUntil, now + 2.0)
	end
end

function FishSpawnerService.GetShadowSoakLocks(shadowId: string): number
	local shadow = shadows[shadowId]
	return if shadow then shadow.soakLocks else 0
end

function FishSpawnerService.ForceDespawnShadow(shadowId: string): boolean
	if not RunService:IsStudio() then
		return false
	end
	local shadow = shadows[shadowId]
	if not shadow then
		return false
	end
	despawnShadow(shadow, "Expired", workspace:GetServerTimeNow())
	return true
end

function FishSpawnerService.ConsumeShadowStock(shadowId: string): boolean
	local shadow = shadows[shadowId]
	if not shadow or shadow.stock <= 0 then
		return false
	end

	shadow.stock -= 1
	if shadow.stock <= 0 then
		despawnShadow(shadow, "Depleted", workspace:GetServerTimeNow())
	else
		remotes.ShadowUpdated:FireAllClients({
			shadowId = shadow.shadowId,
			stock = shadow.stock,
			caughtEffect = true,
		})
	end
	return true
end

function FishSpawnerService.RollCatchFromShadow(
	shadow: ShadowRecord,
	netData: NetConfig.NetSpec,
	bonusLuck: number?,
	mutationWeightMults: { [string]: number }?,
	rarityCapRankOverride: number?,
	timePhase: string?,
	weather: string?,
	isPerfectChallenge: boolean?,
	resistingWeightMult: number?,
	mutationChanceMult: number?,
	pity: PityRollOptions?
): CatchEntry?
	local isTrophy = shadow.isTrophy == true
	local biteChance = if isTrophy then FishConfig.TrophySettings.BITE_CHANCE else CastingConstants.SHADOW_BITE_CHANCE
	if rng:NextNumber() > biteChance then
		return nil
	end

	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local targetRank = computeZoneTargetRarityRank(shadow.zoneId, effectiveCapRank)
	local rarityDry = if pity then pity.rarityDryStreak else nil
	local mutationDry = if pity then pity.mutationDryStreak else nil

	local candidates: { FishConfig.FishSpec }
	if shadow.rarityRank > effectiveCapRank then
		-- Trophy or shadow exceeds equipped net rarity cap: fall back to highest catchable tier in zone
		local cappedPool = FishConfig.GetZoneFish(shadow.zoneId, effectiveCapRank)
		local highestRank = 0
		for _, spec in ipairs(cappedPool) do
			if spec.RarityRank > highestRank then
				highestRank = spec.RarityRank
			end
		end
		candidates = {}
		if highestRank > 0 then
			for _, spec in ipairs(cappedPool) do
				if spec.RarityRank == highestRank then
					table.insert(candidates, spec)
				end
			end
		end
		if #candidates == 0 then
			candidates = cappedPool
		end
	else
		candidates = FishConfig.GetZoneFishByRarity(shadow.zoneId, shadow.rarity)
		if
			#candidates == 0
			or (typeof(rarityDry) == "number" and rarityDry >= CastingConstants.PITY_RARITY_HARD_FLOOR and targetRank > 1 and shadow.rarityRank < targetRank)
		then
			candidates = FishConfig.GetZoneFish(shadow.zoneId, effectiveCapRank)
		end
	end
	if #candidates == 0 then
		return nil
	end

	local trophyLuck = if isTrophy then FishConfig.TrophySettings.BONUS_LUCK else 0
	local effectiveLuck = netData.Luck + trophyLuck + (if typeof(bonusLuck) == "number" and bonusLuck > 0 then bonusLuck else 0)
	local effectiveMutChanceMult = (if typeof(mutationChanceMult) == "number" and mutationChanceMult > 0 then mutationChanceMult else 1.0)
		* (if isTrophy then FishConfig.TrophySettings.MUTATION_CHANCE_MULT else 1.0)

	local chosen = pickWeightedFish(candidates, effectiveLuck, true, resistingWeightMult, targetRank, rarityDry)
	local sizeSpec = rollSizeTier(effectiveLuck, isTrophy)
	local weight = rollWeight(chosen, sizeSpec, isTrophy)
	local contextualMults = buildContextualMutationMults(shadow.zoneId, mutationWeightMults, timePhase, weather)
	local mutations, mutMult = rollMutations(effectiveLuck, contextualMults, isPerfectChallenge, effectiveMutChanceMult, mutationDry)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, mutMult, sizeSpec.Id)
	local oddsDenom = FishConfig.ComputeCatchOdds(chosen.Rarity, mutations, sizeSpec.Id)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
		sizeTier = sizeSpec.Id,
		oddsDenom = oddsDenom,
		mutations = mutations,
		estimatedValue = estimatedValue,
	}
end

function FishSpawnerService.RollOpenWaterCatch(
	zoneId: string,
	netData: NetConfig.NetSpec,
	bonusLuck: number?,
	mutationWeightMults: { [string]: number }?,
	rarityCapRankOverride: number?,
	timePhase: string?,
	weather: string?,
	isPerfectChallenge: boolean?,
	resistingWeightMult: number?,
	mutationChanceMult: number?,
	pity: PityRollOptions?,
	skipBiteChance: boolean?
): CatchEntry?
	if not skipBiteChance and rng:NextNumber() > CastingConstants.OPEN_WATER_BITE_CHANCE then
		return nil
	end

	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local candidates = FishConfig.GetZoneFish(zoneId, effectiveCapRank)
	if #candidates == 0 then
		return nil
	end

	local targetRank = computeZoneTargetRarityRank(zoneId, effectiveCapRank)
	local rarityDry = if pity then pity.rarityDryStreak else nil
	local mutationDry = if pity then pity.mutationDryStreak else nil

	local effectiveLuck = netData.Luck + (if typeof(bonusLuck) == "number" and bonusLuck > 0 then bonusLuck else 0)
	local chosen = pickWeightedFish(candidates, effectiveLuck, false, resistingWeightMult, targetRank, rarityDry)
	local sizeSpec = rollSizeTier(effectiveLuck, false)
	local weight = rollWeight(chosen, sizeSpec, false)
	local contextualMults = buildContextualMutationMults(zoneId, mutationWeightMults, timePhase, weather)
	local mutations, mutMult = rollMutations(effectiveLuck, contextualMults, isPerfectChallenge, mutationChanceMult, mutationDry)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, mutMult, sizeSpec.Id)
	local oddsDenom = FishConfig.ComputeCatchOdds(chosen.Rarity, mutations, sizeSpec.Id)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
		sizeTier = sizeSpec.Id,
		oddsDenom = oddsDenom,
		mutations = mutations,
		estimatedValue = estimatedValue,
	}
end

function FishSpawnerService.RollBonusChallengeCatch(
	zoneId: string,
	netData: NetConfig.NetSpec,
	bonusLuck: number?,
	mutationWeightMults: { [string]: number }?,
	isShadow: boolean?,
	rarityCapRankOverride: number?,
	timePhase: string?,
	weather: string?,
	isPerfectChallenge: boolean?,
	resistingWeightMult: number?,
	mutationChanceMult: number?,
	pity: PityRollOptions?
): CatchEntry?
	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local candidates = FishConfig.GetZoneFish(zoneId, effectiveCapRank)
	if #candidates == 0 then
		candidates = FishConfig.GetZoneFish(CastingConstants.DEFAULT_ZONE_ID, effectiveCapRank)
	end
	if #candidates == 0 then
		return nil
	end

	local targetRank = computeZoneTargetRarityRank(zoneId, effectiveCapRank)
	local rarityDry = if pity then pity.rarityDryStreak else nil
	local mutationDry = if pity then pity.mutationDryStreak else nil

	local effectiveLuck = netData.Luck + (if typeof(bonusLuck) == "number" and bonusLuck > 0 then bonusLuck else 0)
	local chosen = pickWeightedFish(candidates, effectiveLuck, isShadow == true, resistingWeightMult, targetRank, rarityDry)
	local sizeSpec = rollSizeTier(effectiveLuck, false)
	local weight = rollWeight(chosen, sizeSpec, false)
	local contextualMults = buildContextualMutationMults(zoneId, mutationWeightMults, timePhase, weather)
	local mutations, mutMult = rollMutations(effectiveLuck, contextualMults, isPerfectChallenge, mutationChanceMult, mutationDry)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, mutMult, sizeSpec.Id)
	local oddsDenom = FishConfig.ComputeCatchOdds(chosen.Rarity, mutations, sizeSpec.Id)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
		sizeTier = sizeSpec.Id,
		oddsDenom = oddsDenom,
		mutations = mutations,
		estimatedValue = estimatedValue,
	}
end

function FishSpawnerService.RollPityCatch(zoneId: string): CatchEntry
	local commons = FishConfig.GetZoneFishByRarity(zoneId, "Common")
	if #commons == 0 then
		commons = FishConfig.GetZoneFishByRarity(CastingConstants.DEFAULT_ZONE_ID, "Common")
	end
	local chosen = commons[rng:NextInteger(1, #commons)]
	local sizeSpec = FishConfig.SizeTiers.Normal
	local weight = rollWeight(chosen, sizeSpec, false)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, 1, sizeSpec.Id)
	local oddsDenom = FishConfig.ComputeCatchOdds(chosen.Rarity, nil, sizeSpec.Id)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
		sizeTier = sizeSpec.Id,
		oddsDenom = oddsDenom,
		mutations = {},
		estimatedValue = estimatedValue,
	}
end

local function setupStudioDebugForPlayer(player: Player)
	if not RunService:IsStudio() then
		return
	end
	local oldConn = playerChattedConns[player]
	if oldConn then
		oldConn:Disconnect()
		playerChattedConns[player] = nil
	end

	playerChattedConns[player] = player.Chatted:Connect(function(msg: string)
		local trimmed = string.gsub(msg, "^%s*(.-)%s*$", "%1")
		local lower = string.lower(trimmed)
		local parts = string.split(lower, " ")
		local cmd = parts[1]
		local sub = parts[2]
		local now = workspace:GetServerTimeNow()

		if cmd == "/hotspot" then
			if sub == "clear" then
				local toClear: { HotspotRecord } = {}
				for _, hotspot in pairs(hotspots) do
					table.insert(toClear, hotspot)
				end
				for _, hotspot in ipairs(toClear) do
					despawnHotspot(hotspot, "Expired", now)
				end
				nextHotspotSpawnAt = now + rng:NextNumber(
					FishConfig.HotspotSettings.SPAWN_INTERVAL_MIN,
					FishConfig.HotspotSettings.SPAWN_INTERVAL_MAX
				)
				return
			elseif sub == "spawn" then
				local arg3 = parts[3]
				local arg4 = parts[4]
				local forcedZone: string? = nil
				local forcedType: FishConfig.HotspotTypeId? = nil

				local function parseType(token: string?): FishConfig.HotspotTypeId?
					if token == "frenzy" or token == "feedingfrenzy" then
						return "FeedingFrenzy"
					elseif token == "shimmer" or token == "shimmeringschool" then
						return "ShimmeringSchool"
					end
					return nil
				end

				local t3 = parseType(arg3)
				if t3 then
					forcedType = t3
				elseif arg3 and arg3 ~= "" then
					forcedZone = arg3
					forcedType = parseType(arg4)
				end
				spawnHotspot(now, forcedZone, forcedType)
			end
		elseif cmd == "/trophy" then
			if sub == "clear" then
				local toClear: { ShadowRecord } = {}
				for _, shadow in pairs(shadows) do
					if shadow.isTrophy == true then
						table.insert(toClear, shadow)
					end
				end
				for _, shadow in ipairs(toClear) do
					despawnShadow(shadow, "Expired", now)
				end
				return
			elseif sub == "spawn" then
				local forcedZone = if parts[3] and parts[3] ~= "" then parts[3] else nil
				spawnTrophyShadow(now, forcedZone)
			end
		end
	end)
end

function FishSpawnerService.Init(fishShadowRemotes: FishShadowRemotes)
	remotes = fishShadowRemotes

	local initNow = workspace:GetServerTimeNow()
	nextHotspotSpawnAt = initNow + rng:NextNumber(
		FishConfig.HotspotSettings.INITIAL_SPAWN_MIN,
		FishConfig.HotspotSettings.INITIAL_SPAWN_MAX
	)
	nextTrophySpawnAt = initNow + rng:NextNumber(
		FishConfig.TrophySettings.INITIAL_SPAWN_MIN,
		FishConfig.TrophySettings.INITIAL_SPAWN_MAX
	)

	initPolygonZones(initNow)

	remotes.RequestShadowSnapshot.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		local last = lastSnapshotAt[player]
		if last and now - last < SNAPSHOT_DEBOUNCE_SECONDS then
			return
		end
		lastSnapshotAt[player] = now

		local shadowList = {}
		for _, shadow in pairs(shadows) do
			table.insert(shadowList, serializeShadow(shadow))
		end

		local hotspotList = {}
		for _, hotspot in pairs(hotspots) do
			table.insert(hotspotList, serializeHotspot(hotspot))
		end

		remotes.ShadowSnapshot:FireClient(player, {
			serverTime = workspace:GetServerTimeNow(),
			shadows = shadowList,
			hotspots = hotspotList,
		})
	end)

	Players.PlayerAdded:Connect(setupStudioDebugForPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		setupStudioDebugForPlayer(player)
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		lastSnapshotAt[player] = nil
		local conn = playerChattedConns[player]
		if conn then
			conn:Disconnect()
			playerChattedConns[player] = nil
		end
	end)

	if spawnerThread then
		pcall(task.cancel, spawnerThread)
	end
	spawnerThread = task.spawn(runSpawnerLoop)
end

return FishSpawnerService
