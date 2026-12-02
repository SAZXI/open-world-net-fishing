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

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))

export type FishShadowRemotes = {
	RequestShadowSnapshot: RemoteEvent,
	ShadowSnapshot: RemoteEvent,
	ShadowSpawned: RemoteEvent,
	ShadowUpdated: RemoteEvent,
	ShadowDespawned: RemoteEvent,
}

export type ShadowRecord = {
	shadowId: string,
	zoneId: string,
	zonePart: BasePart,
	rarity: string,
	rarityRank: number,
	sizeClass: "S" | "M" | "L",
	isResisting: boolean,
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

export type CatchEntry = {
	fishId: string,
	rarity: string,
	weight: number,
	mutations: { string },
	estimatedValue: number,
}

type ZoneRecord = {
	part: BasePart,
	zoneId: string,
	maxShadows: number,
	nextSpawnAt: number,
}

local SPAWNER_TICK_SECONDS = 0.25
local SNAPSHOT_DEBOUNCE_SECONDS = 2.0
local SUBMERGE_DEPTH = 0.35
local EDGE_MARGIN = 5.0
local DOCK_CLEARANCE = 3.5
local CROWDING_MIN_DIST = 6.0

local FishSpawnerService = {}

local remotes: FishShadowRemotes
local rng = Random.new()
local zones: { [BasePart]: ZoneRecord } = {}
local shadows: { [string]: ShadowRecord } = {}
local lastSnapshotAt: { [Player]: number } = {}
local spawnerThread: thread? = nil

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
		stock = shadow.stock,
		maxStock = shadow.maxStock,
		startPos = shadow.startPos,
		endPos = shadow.endPos,
		moveStartTime = shadow.moveStartTime,
		moveDuration = shadow.moveDuration,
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

local function isPointInsideZone(zonePart: BasePart, worldPos: Vector3, margin: number): boolean
	local localPos = zonePart.CFrame:PointToObjectSpace(worldPos)
	local halfX = math.max(1, zonePart.Size.X * 0.5 - margin)
	local halfZ = math.max(1, zonePart.Size.Z * 0.5 - margin)
	return math.abs(localPos.X) <= halfX and math.abs(localPos.Z) <= halfZ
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

local function countShadowsInZone(zonePart: BasePart): number
	local count = 0
	for _, shadow in pairs(shadows) do
		if shadow.zonePart == zonePart then
			count += 1
		end
	end
	return count
end

local function pickSpawnRarityAndSize(zoneId: string): (string, number, "S" | "M" | "L", boolean)
	local zoneFish = FishConfig.GetZoneFish(zoneId)
	if #zoneFish == 0 then
		zoneFish = FishConfig.GetZoneFish(CastingConstants.DEFAULT_ZONE_ID)
	end
	local totalWeight = 0
	for _, spec in ipairs(zoneFish) do
		totalWeight += spec.SpawnWeight
	end

	local roll = rng:NextNumber(0, math.max(totalWeight, 1))
	local running = 0
	local chosen = zoneFish[1]
	for _, spec in ipairs(zoneFish) do
		running += spec.SpawnWeight
		if roll <= running then
			chosen = spec
			break
		end
	end

	return chosen.Rarity, chosen.RarityRank, chosen.SizeClass, chosen.IsResisting == true
end

local function spawnShadowInZone(zone: ZoneRecord, now: number): boolean
	local rayParams = buildWaterRaycastParams()
	local halfX = math.max(1, zone.part.Size.X * 0.5 - EDGE_MARGIN)
	local halfZ = math.max(1, zone.part.Size.Z * 0.5 - EDGE_MARGIN)
	local topY = zone.part.Position.Y + zone.part.Size.Y * 0.5

	for _ = 1, 12 do
		local lx = rng:NextNumber(-halfX, halfX)
		local lz = rng:NextNumber(-halfZ, halfZ)
		local candidate = zone.part.CFrame:PointToWorldSpace(Vector3.new(lx, zone.part.Size.Y * 0.5, lz))
		local valid, waterPos = probeWaterPoint(candidate, topY, rayParams)
		if valid and waterPos and not isCrowded(waterPos, nil, now) then
			local rarity, rarityRank, sizeClass, isResisting = pickSpawnRarityAndSize(zone.zoneId)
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
				zonePart = zone.part,
				rarity = rarity,
				rarityRank = rarityRank,
				sizeClass = sizeClass,
				isResisting = isResisting,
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

local function pickNextWaypoint(shadow: ShadowRecord, now: number)
	if not shadow.zonePart.Parent then
		return
	end

	local rayParams = buildWaterRaycastParams()
	local currentPos = evaluateShadowPos(shadow, now)
	local topY = shadow.zonePart.Position.Y + shadow.zonePart.Size.Y * 0.5

	for _ = 1, 10 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local dist = rng:NextNumber(6, 13)
		local candidate = currentPos + Vector3.new(math.cos(angle) * dist, 0, math.sin(angle) * dist)

		if isPointInsideZone(shadow.zonePart, candidate, EDGE_MARGIN) then
			local valid, waterPos = probeWaterPoint(candidate, topY, rayParams)
			if valid and waterPos then
				local targetSubmerged = Vector3.new(waterPos.X, waterPos.Y - SUBMERGE_DEPTH, waterPos.Z)
				local travelDist = horizontalDistance(currentPos, targetSubmerged)
				if travelDist >= 3.5 then
					local speed = rng:NextNumber(0.9, 1.7)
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

	local zone = zones[shadow.zonePart]
	if zone then
		zone.nextSpawnAt = math.max(zone.nextSpawnAt, now + rng:NextNumber(1.5, 3.0))
	end
end

local function registerZone(inst: Instance)
	if not inst:IsA("BasePart") or zones[inst] then
		return
	end
	local zoneAttr = inst:GetAttribute("ZoneId")
	local maxAttr = inst:GetAttribute("MaxShadows")
	local now = workspace:GetServerTimeNow()

	zones[inst] = {
		part = inst,
		zoneId = if typeof(zoneAttr) == "string" and zoneAttr ~= "" then zoneAttr else CastingConstants.DEFAULT_ZONE_ID,
		maxShadows = if typeof(maxAttr) == "number" and maxAttr >= 1 then math.floor(maxAttr) else 7,
		nextSpawnAt = now + rng:NextNumber(1.2, 2.2),
	}
end

local function unregisterZone(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	zones[inst] = nil

	local now = workspace:GetServerTimeNow()
	local toRemove: { ShadowRecord } = {}
	for _, shadow in pairs(shadows) do
		if shadow.zonePart == inst then
			table.insert(toRemove, shadow)
		end
	end
	for _, shadow in ipairs(toRemove) do
		despawnShadow(shadow, "Expired", now)
	end
end

local function runSpawnerLoop()
	while true do
		task.wait(SPAWNER_TICK_SECONDS)
		local now = workspace:GetServerTimeNow()

		-- 1. Staggered spawns (at most one per zone per staggered interval)
		for _, zone in pairs(zones) do
			if zone.part.Parent and now >= zone.nextSpawnAt then
				if countShadowsInZone(zone.part) < zone.maxShadows then
					local spawned = spawnShadowInZone(zone, now)
					if spawned then
						zone.nextSpawnAt = now + rng:NextNumber(1.5, 3.0)
					else
						zone.nextSpawnAt = now + 1.0
					end
				end
			end
		end

		-- 2. Calm roaming & natural expiration
		local expired: { ShadowRecord } = {}
		for _, shadow in pairs(shadows) do
			if not shadow.zonePart.Parent then
				table.insert(expired, shadow)
			elseif now >= shadow.despawnAt and shadow.soakLocks <= 0 then
				table.insert(expired, shadow)
			elseif shadow.moveDuration > 0 then
				if now >= shadow.moveStartTime + shadow.moveDuration then
					shadow.startPos = shadow.endPos
					shadow.moveDuration = 0
					shadow.pauseUntil = now + rng:NextNumber(2.0, 4.5)
				end
			elseif now >= shadow.pauseUntil then
				pickNextWaypoint(shadow, now)
			end
		end

		for _, shadow in ipairs(expired) do
			despawnShadow(shadow, "Expired", now)
		end
	end
end

local function pickWeightedFish(
	candidates: { FishConfig.FishSpec },
	luck: number,
	isShadow: boolean,
	resistingWeightMult: number?
): FishConfig.FishSpec
	local totalWeight = 0
	local weights = table.create(#candidates)

	for i, spec in ipairs(candidates) do
		local w = spec.SpawnWeight
		if spec.Rarity ~= "Common" then
			local boost = if isShadow then 1.35 else 0.75
			w = w * luck * boost
		end
		if resistingWeightMult and resistingWeightMult > 1 and spec.IsResisting == true then
			w *= resistingWeightMult
		end
		weights[i] = w
		totalWeight += w
	end

	local roll = rng:NextNumber(0, math.max(totalWeight, 1))
	local running = 0
	for i, spec in ipairs(candidates) do
		running += weights[i]
		if roll <= running then
			return spec
		end
	end

	return candidates[#candidates]
end

local function pickWeightedMutation(
	excludeId: string?,
	mutationWeightMults: { [string]: number }?
): FishConfig.MutationSpec?
	local totalWeight = 0
	local candidates: { FishConfig.MutationSpec } = {}
	local weights: { number } = {}

	for _, mut in ipairs(FishConfig.Mutations) do
		if mut.Id ~= excludeId then
			local mult = 1
			if mutationWeightMults then
				local rawMult = mutationWeightMults[mut.Id]
				if typeof(rawMult) == "number" and rawMult > 0 then
					mult = rawMult
				end
			end
			local effWeight = mut.Weight * mult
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
	mutationChanceMult: number?
): ({ string }, number)
	local mutations: { string } = {}
	local totalMult = 1
	local chanceScale = if typeof(mutationChanceMult) == "number" and mutationChanceMult > 0
		then mutationChanceMult
		else 1.0

	local firstChance = math.clamp((0.14 * luck + (if isPerfectChallenge then 0.08 else 0)) * chanceScale, 0, 0.60)
	if rng:NextNumber() < firstChance then
		local first = pickWeightedMutation(nil, mutationWeightMults)
		if first then
			table.insert(mutations, first.Id)
			totalMult *= first.Multiplier

			local highLuckDual = if luck >= 1.5 then math.clamp(0.04 + (luck - 1.5) * 0.08, 0.04, 0.24) else 0
			local perfectDual = if isPerfectChallenge then 0.18 else 0
			local secondChance = math.clamp((highLuckDual + perfectDual) * chanceScale, 0, 0.40)
			if secondChance > 0 and rng:NextNumber() < secondChance then
				local second = pickWeightedMutation(first.Id, mutationWeightMults)
				if second then
					table.insert(mutations, second.Id)
					totalMult *= second.Multiplier
				end
			end
		end
	end

	return mutations, totalMult
end

local function rollWeight(spec: FishConfig.FishSpec): number
	local t = math.pow(rng:NextNumber(), 1.35)
	local raw = spec.MinWeight + (spec.MaxWeight - spec.MinWeight) * t
	return math.floor(raw * 100 + 0.5) / 100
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
				local toShadow = flattenUnitXZ(pos - originPos)
				local dot = if toShadow then aimDir:Dot(toShadow) else 0
				local score = dist - dot * 4 - (if isSuggested then 2 else 0)

				local better = false
				if best == nil then
					better = true
				elseif catchable ~= bestCatchable then
					better = catchable
				elseif catchable and shadow.rarityRank ~= bestRank then
					better = shadow.rarityRank > bestRank
				elseif score < bestScore then
					better = true
				end

				if better then
					best = shadow
					bestPos = Vector3.new(pos.X, shadow.surfaceY, pos.Z)
					bestCatchable = catchable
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
		if a.rarityRank ~= b.rarityRank then
			return a.rarityRank > b.rarityRank
		end
		local posA = evaluateShadowPos(a, now)
		local posB = evaluateShadowPos(b, now)
		return horizontalDistance(centerPos, posA) < horizontalDistance(centerPos, posB)
	end)

	return result
end

function FishSpawnerService.SetSoakLock(shadowId: string, delta: number)
	local shadow = shadows[shadowId]
	if not shadow then
		return
	end
	shadow.soakLocks = math.max(0, shadow.soakLocks + delta)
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
	mutationChanceMult: number?
): CatchEntry?
	if rng:NextNumber() > CastingConstants.SHADOW_BITE_CHANCE then
		return nil
	end

	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local candidates = FishConfig.GetZoneFishByRarity(shadow.zoneId, shadow.rarity)
	if #candidates == 0 or shadow.rarityRank > effectiveCapRank then
		candidates = FishConfig.GetZoneFish(shadow.zoneId, effectiveCapRank)
	end
	if #candidates == 0 then
		return nil
	end

	local effectiveLuck = netData.Luck + (if typeof(bonusLuck) == "number" and bonusLuck > 0 then bonusLuck else 0)
	local chosen = pickWeightedFish(candidates, effectiveLuck, true, resistingWeightMult)
	local weight = rollWeight(chosen)
	local contextualMults = buildContextualMutationMults(shadow.zoneId, mutationWeightMults, timePhase, weather)
	local mutations, mutMult = rollMutations(effectiveLuck, contextualMults, isPerfectChallenge, mutationChanceMult)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, mutMult)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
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
	mutationChanceMult: number?
): CatchEntry?
	if rng:NextNumber() > CastingConstants.OPEN_WATER_BITE_CHANCE then
		return nil
	end

	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local candidates = FishConfig.GetZoneFish(zoneId, effectiveCapRank)
	if #candidates == 0 then
		return nil
	end

	local effectiveLuck = netData.Luck + (if typeof(bonusLuck) == "number" and bonusLuck > 0 then bonusLuck else 0)
	local chosen = pickWeightedFish(candidates, effectiveLuck, false, resistingWeightMult)
	local weight = rollWeight(chosen)
	local contextualMults = buildContextualMutationMults(zoneId, mutationWeightMults, timePhase, weather)
	local mutations, mutMult = rollMutations(effectiveLuck, contextualMults, isPerfectChallenge, mutationChanceMult)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, mutMult)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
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
	mutationChanceMult: number?
): CatchEntry?
	local effectiveCapRank = rarityCapRankOverride or netData.RarityCapRank
	local candidates = FishConfig.GetZoneFish(zoneId, effectiveCapRank)
	if #candidates == 0 then
		candidates = FishConfig.GetZoneFish(CastingConstants.DEFAULT_ZONE_ID, effectiveCapRank)
	end
	if #candidates == 0 then
		return nil
	end

	local effectiveLuck = netData.Luck + (if typeof(bonusLuck) == "number" and bonusLuck > 0 then bonusLuck else 0)
	local chosen = pickWeightedFish(candidates, effectiveLuck, isShadow == true, resistingWeightMult)
	local weight = rollWeight(chosen)
	local contextualMults = buildContextualMutationMults(zoneId, mutationWeightMults, timePhase, weather)
	local mutations, mutMult = rollMutations(effectiveLuck, contextualMults, isPerfectChallenge, mutationChanceMult)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, mutMult)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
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
	local weight = rollWeight(chosen)
	local estimatedValue = FishConfig.ComputeEstimatedValue(chosen, weight, 1)

	return {
		fishId = chosen.Id,
		rarity = chosen.Rarity,
		weight = weight,
		mutations = {},
		estimatedValue = estimatedValue,
	}
end

function FishSpawnerService.Init(fishShadowRemotes: FishShadowRemotes)
	remotes = fishShadowRemotes

	for _, inst in ipairs(CollectionService:GetTagged(CastingConstants.WATER_TAG)) do
		registerZone(inst)
	end
	CollectionService:GetInstanceAddedSignal(CastingConstants.WATER_TAG):Connect(registerZone)
	CollectionService:GetInstanceRemovedSignal(CastingConstants.WATER_TAG):Connect(unregisterZone)

	remotes.RequestShadowSnapshot.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		local last = lastSnapshotAt[player]
		if last and now - last < SNAPSHOT_DEBOUNCE_SECONDS then
			return
		end
		lastSnapshotAt[player] = now

		local list = {}
		for _, shadow in pairs(shadows) do
			table.insert(list, serializeShadow(shadow))
		end

		remotes.ShadowSnapshot:FireClient(player, {
			serverTime = workspace:GetServerTimeNow(),
			shadows = list,
		})
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastSnapshotAt[player] = nil
	end)

	if spawnerThread then
		pcall(task.cancel, spawnerThread)
	end
	spawnerThread = task.spawn(runSpawnerLoop)
end

return FishSpawnerService
