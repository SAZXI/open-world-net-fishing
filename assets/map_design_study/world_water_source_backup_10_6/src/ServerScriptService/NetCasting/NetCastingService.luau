--!strict
--[[
	Server-authoritative Net Casting state machine, auto-aim targeting,
	soaking/haul timers, pity floor, validation, and lifecycle cleanup.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local EnchantsConfig = require(Shared:WaitForChild("EnchantsConfig"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local VisibleFish = require(Shared:WaitForChild("VisibleFishPrototype"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))
local FishSpawnerService = require(script.Parent:WaitForChild("FishSpawnerService"))
local HaulPreviewSelection = require(script.Parent:WaitForChild("HaulPreviewSelection"))
local PlayerInventoryService = require(
	ServerScriptService:WaitForChild("Economy"):WaitForChild("PlayerInventoryService")
)
local SeasonRankService = require(
	ServerScriptService:WaitForChild("Economy"):WaitForChild("SeasonRankService")
)
local WorldEnvironmentService = require(
	ServerScriptService:WaitForChild("World"):WaitForChild("WorldEnvironmentService")
)
local WorldEventService = require(
	ServerScriptService:WaitForChild("World"):WaitForChild("WorldEventService")
)
local StoryService = require(
	ServerScriptService:WaitForChild("Story"):WaitForChild("StoryService")
)

export type RemotesTable = {
	RequestCast: RemoteEvent,
	RequestCancelCast: RemoteEvent,
	SetAutoCast: RemoteEvent,
	SubmitChallengeTiming: RemoteEvent,
	CastStateChanged: RemoteEvent,
	HaulCompleted: RemoteEvent,
	NetVisualSync: RemoteEvent,
}

export type CoopStatusPayload = {
	crewAllies: number,
	sameBoatAllies: number,
	sharedAllies: number,
	bonusLuckPct: number,
	intervalReductionPct: number,
	mutChanceBonusPct: number,
}

type MockCoopConfig = {
	count: number,
}

type ChallengeWindowPayload = {
	startTime: number,
	duration: number,
	targetCenter: number,
	perfectHalfWidth: number,
	goodHalfWidth: number,
	isResisting: boolean?,
}

type PlayerSession = {
	player: Player,
	state: string,
	castMode: string,
	autoCastEnabled: boolean,
	netId: string,
	cycleId: number,
	activeThread: thread?,
	lastCastRequestAt: number,
	lastAutoCastToggleAt: number,
	targetPos: Vector3?,
	targetShadowId: string?,
	pendingCatches: { FishSpawnerService.CatchEntry },
	visibleClaims: { string },
	forcePityNext: boolean,
	lastCoopKey: string,
	lastBoatModel: Model?,
	challengeActive: boolean,
	challengeResolved: boolean,
	challengeGrade: string?,
	challengeWindowStartAt: number,
	challengeWindowDuration: number,
	challengeTargetCenter: number,
	challengeIsResisting: boolean,
	challengePerfectHalfWidth: number,
	challengeGoodHalfWidth: number,
	connections: { RBXScriptConnection },
	characterConnections: { RBXScriptConnection },
}

local OPEN_WATER_ANGLES_DEG = { 0, 15, -15, 30, -30, 45, -45, 60, -60, 90, -90, 135, -135, 180 }
local OPEN_WATER_RATIOS = {
	CastingConstants.OPEN_WATER_REACH_RATIO,
	0.5,
	0.85,
	0.35,
	1.0,
}

local NetCastingService = {}
local sessions: { [Player]: PlayerSession } = {}
local mockCoopByPlayer: { [Player]: MockCoopConfig } = {}
local remotes: RemotesTable
local challengeRng = Random.new()

local function isFiniteNumber(n: any): boolean
	return typeof(n) == "number" and n == n and math.abs(n) ~= math.huge
end

local function isValidVector3(v: any): boolean
	return typeof(v) == "Vector3"
		and isFiniteNumber(v.X)
		and isFiniteNumber(v.Y)
		and isFiniteNumber(v.Z)
end

local function flattenUnitXZ(v: Vector3): Vector3?
	local flat = Vector3.new(v.X, 0, v.Z)
	if flat.Magnitude < 1e-4 then
		return nil
	end
	return flat.Unit
end

local function rotateVectorY(dir: Vector3, degrees: number): Vector3
	local rad = math.rad(degrees)
	local c = math.cos(rad)
	local s = math.sin(rad)
	return Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c).Unit
end

local function horizontalDistance(a: Vector3, b: Vector3): number
	local dx = a.X - b.X
	local dz = a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function emitState(
	session: PlayerSession,
	extra: {
		mode: string?,
		cycleId: number?,
		targetPos: Vector3?,
		catchPos: Vector3?,
		catchMotion: { fishId: string, mutations: { string }, target: Vector3 }?,
		duration: number?,
		caughtCount: number?,
		capacity: number?,
		isResisting: boolean?,
		challengeWindow: ChallengeWindowPayload?,
		challengeGrade: string?,
		errorCode: string?,
		coop: CoopStatusPayload?,
	}?
)
	-- Keep the ranked mode status aligned with the actual casting session, including failures.
	SeasonRankService.SetPlayerAutoCastState(session.player, session.autoCastEnabled)
	local payload: { [string]: any } = {
		state = session.state,
		autoCastEnabled = session.autoCastEnabled,
	}
	if extra then
		if extra.mode ~= nil then
			payload.mode = extra.mode
		end
		if extra.cycleId ~= nil then
			payload.cycleId = extra.cycleId
		end
		if extra.targetPos ~= nil then
			payload.targetPos = extra.targetPos
		end
		if extra.catchMotion ~= nil then
			payload.catchPos = extra.catchPos
			payload.catchMotion = extra.catchMotion
		end
		if extra.duration ~= nil then
			payload.duration = extra.duration
		end
		if extra.caughtCount ~= nil then
			payload.caughtCount = extra.caughtCount
		end
		if extra.capacity ~= nil then
			payload.capacity = extra.capacity
		end
		if extra.isResisting ~= nil then
			payload.isResisting = extra.isResisting
		end
		if extra.challengeWindow ~= nil then
			payload.challengeWindow = extra.challengeWindow
		end
		if extra.challengeGrade ~= nil then
			payload.challengeGrade = extra.challengeGrade
		end
		if extra.errorCode ~= nil then
			payload.errorCode = extra.errorCode
		end
		if extra.coop ~= nil then
			payload.coop = extra.coop
		end
	end
	remotes.CastStateChanged:FireClient(session.player, payload)
end

local function getSeatedBoatModel(player: Player): Model?
	local char = player.Character
	local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local seatPart = if humanoid then humanoid.SeatPart else nil
	local activeBoats = workspace:FindFirstChild("ActiveBoats")
	if seatPart and seatPart.Parent and seatPart.Parent:IsA("Model") and activeBoats and seatPart.Parent.Parent == activeBoats then
		return seatPart.Parent :: Model
	end
	return nil
end

local function computeCoopBonuses(
	session: PlayerSession,
	_myOrigin: Vector3?,
	myTargetPos: Vector3?,
	myHotspotId: string?
): (number, number, number, CoopStatusPayload, string)
	local player = session.player
	local myBoat = getSeatedBoatModel(player)

	local sameBoatAllies = 0
	local sharedAllies = 0

	if myBoat ~= nil then
		for otherPlayer, otherSession in pairs(sessions) do
			if otherPlayer ~= player and otherPlayer.Parent ~= nil then
				local otherBoat = getSeatedBoatModel(otherPlayer)
				if otherBoat == myBoat then
					-- Unique Crew Ally check (active fishing states only; never idle)
					if otherSession.state ~= CastingConstants.STATES.Idle then
						sameBoatAllies += 1
					end

					-- Unique Shared Net check (both seated on the same boat and actively Soaking in same hotspot or <= 14 studs XZ)
					if
						session.state == CastingConstants.STATES.Soaking
						and myTargetPos ~= nil
						and otherSession.state == CastingConstants.STATES.Soaking
						and otherSession.targetPos ~= nil
					then
						local sharedHit = false
						if myHotspotId ~= nil then
							local otherNet = NetConfig.Get(otherSession.netId)
							local otherPad = if otherNet then (otherNet.RingDiameter * 0.5 + 1.5) * 0.5 else 4.0
							local otherHotspot = FishSpawnerService.GetActiveHotspotAtPos(otherSession.targetPos, otherPad)
							if otherHotspot and otherHotspot.hotspotId == myHotspotId then
								sharedHit = true
							end
						end
						if not sharedHit and horizontalDistance(myTargetPos, otherSession.targetPos) <= CastingConstants.COOP_SHARED_NET_RADIUS then
							sharedHit = true
						end
						if sharedHit then
							sharedAllies += 1
						end
					end
				end
			end
		end

		-- Studio-only /coop mock solo test helper (applies only while seated on a boat)
		if RunService:IsStudio() then
			local mock = mockCoopByPlayer[player]
			if mock and mock.count > 0 then
				sameBoatAllies += mock.count
				if session.state == CastingConstants.STATES.Soaking and myTargetPos ~= nil then
					sharedAllies += math.min(mock.count, 2)
				end
			end
		end
	end

	local crewAllies = sameBoatAllies
	local crewLuck = math.min(
		CastingConstants.COOP_CREW_LUCK_CAP,
		sameBoatAllies * CastingConstants.COOP_SAME_BOAT_LUCK
	)
	local intervalReduction = math.min(
		CastingConstants.COOP_CREW_INTERVAL_REDUCTION_CAP,
		sameBoatAllies * CastingConstants.COOP_SAME_BOAT_INTERVAL_REDUCTION
	)
	local crewIntervalMult = 1 - intervalReduction

	local sharedLuck = math.min(
		CastingConstants.COOP_SHARED_LUCK_CAP,
		sharedAllies * CastingConstants.COOP_SHARED_LUCK_PER_ALLY
	)
	local sharedMutBonus = math.min(
		CastingConstants.COOP_SHARED_MUT_CHANCE_CAP,
		sharedAllies * CastingConstants.COOP_SHARED_MUT_CHANCE_PER_ALLY
	)
	local totalCoopLuck = crewLuck + sharedLuck
	local sharedMutChanceMult = 1 + sharedMutBonus

	local payload: CoopStatusPayload = {
		crewAllies = crewAllies,
		sameBoatAllies = sameBoatAllies,
		sharedAllies = sharedAllies,
		bonusLuckPct = math.floor(totalCoopLuck * 100 + 0.5),
		intervalReductionPct = math.floor(intervalReduction * 100 + 0.5),
		mutChanceBonusPct = math.floor(sharedMutBonus * 100 + 0.5),
	}
	local coopKey = string.format("%d:%d:%d:%d", crewAllies, sameBoatAllies, sharedAllies, payload.bonusLuckPct)
	return totalCoopLuck, crewIntervalMult, sharedMutChanceMult, payload, coopKey
end

local function syncCoopForPlayer(targetSession: PlayerSession)
	local player = targetSession.player
	if player.Parent == nil then
		return
	end
	local myTargetPos = if targetSession.state == CastingConstants.STATES.Soaking
		then targetSession.targetPos
		else nil
	local hotspotId: string? = nil
	if myTargetPos ~= nil then
		local myNet = NetConfig.Get(targetSession.netId)
		local myPad = if myNet then (myNet.RingDiameter * 0.5 + 1.5) * 0.5 else 4.0
		local activeHotspot = FishSpawnerService.GetActiveHotspotAtPos(myTargetPos, myPad)
		if activeHotspot then
			hotspotId = activeHotspot.hotspotId
		end
	end
	local _, _, _, coopPayload, coopKey = computeCoopBonuses(targetSession, nil, myTargetPos, hotspotId)
	if coopKey ~= targetSession.lastCoopKey then
		targetSession.lastCoopKey = coopKey
		emitState(targetSession, {
			mode = targetSession.castMode,
			cycleId = targetSession.cycleId,
			targetPos = targetSession.targetPos,
			caughtCount = #targetSession.pendingCatches,
			coop = coopPayload,
		})
	end
end

local function refreshBoatmatesCoopStatus(boatModel: Model?, excludePlayer: Player?)
	if not boatModel then
		return
	end
	for otherPlayer, otherSession in pairs(sessions) do
		if otherPlayer ~= excludePlayer and otherPlayer.Parent ~= nil then
			if getSeatedBoatModel(otherPlayer) == boatModel then
				syncCoopForPlayer(otherSession)
			end
		end
	end
end

type HaulPreviewCatch = {
	fishId: string,
	sizeTier: string?,
	mutations: { string }?,
}

local function broadcastVisual(
	player: Player,
	action: string,
	netId: string,
	originPos: Vector3?,
	targetPos: Vector3?,
	duration: number?,
	previewCatches: { HaulPreviewCatch }?,
	castMode: string?
)
	remotes.NetVisualSync:FireAllClients({
		playerId = player.UserId,
		action = action,
		netId = netId,
		originPos = originPos,
		targetPos = targetPos,
		duration = duration,
		previewCatches = previewCatches,
		castMode = castMode,
	})
end

local function isInventoryFull(session: PlayerSession): boolean
	return PlayerInventoryService.IsInventoryFull(session.player)
end

local function getAuthoritativeOrigin(player: Player): (boolean, Vector3?, Vector3?, BasePart?, string?)
	local character = player.Character
	if not character then
		return false, nil, nil, nil, nil
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return false, nil, nil, nil, nil
	end

	local seatPart = humanoid.SeatPart
	if seatPart and seatPart:IsA("BasePart") then
		local vel = seatPart.AssemblyLinearVelocity
		local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
		if horizSpeed > CastingConstants.MAX_BOAT_SPEED then
			return false, nil, nil, seatPart, CastingConstants.ERROR_CODES.BOAT_MOVING_TOO_FAST
		end
		local look = flattenUnitXZ(seatPart.CFrame.LookVector) or Vector3.new(0, 0, -1)
		return true, seatPart.Position, look, seatPart, nil
	end

	local look = flattenUnitXZ(hrp.CFrame.LookVector) or Vector3.new(0, 0, -1)
	return true, hrp.Position, look, nil, nil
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
	for _, folderName in ipairs({ "NetCastingVisuals", "FishShadows", "ActiveBoats" }) do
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

local function findWaterSurfaceAt(xzPos: Vector3, originY: number, rayParams: RaycastParams): (boolean, Vector3?, string?)
	local rayOrigin = Vector3.new(xzPos.X, originY + 12, xzPos.Z)
	local result = workspace:Raycast(rayOrigin, Vector3.new(0, -100, 0), rayParams)
	if not result or not isWaterHit(result) then
		return false, nil, nil
	end

	local hitPos = result.Position
	local zoneId = ZoneMapConfig.GetZoneAtPosition(hitPos.X, hitPos.Z)
	if not ZoneMapConfig.IsWithinWorldBounds(hitPos.X, hitPos.Z) and result.Instance then
		local zoneAttr = result.Instance:GetAttribute("ZoneId")
		if typeof(zoneAttr) == "string" and zoneAttr ~= "" then
			zoneId = zoneAttr
		end
	end

	return true, hitPos, zoneId
end

local function resolveCastTarget(
	originPos: Vector3,
	aimDir: Vector3,
	netData: NetConfig.NetSpec,
	suggestedShadowId: string?,
	requestedTargetPos: Vector3?,
	reachOverride: number?,
	rarityCapRankOverride: number?,
	manualAim: boolean
): (boolean, Vector3?, FishSpawnerService.ShadowRecord?, string?)
	local rayParams = buildWaterRaycastParams()
	local effectiveReach = reachOverride or netData.Reach

	-- Challenge casts land only at the player-selected water position.
	if manualAim then
		if not requestedTargetPos then return false, nil, nil, nil end
		local distance = horizontalDistance(originPos, requestedTargetPos)
		if distance < CastingConstants.MIN_CAST_DISTANCE or distance > effectiveReach + CastingConstants.REACH_LATENCY_TOLERANCE then
			return false, nil, nil, nil
		end
		local hasWater, waterPos, zoneId = findWaterSurfaceAt(requestedTargetPos, originPos.Y, rayParams)
		return hasWater, waterPos, nil, zoneId
	end

	if requestedTargetPos then
		local offsetXZ = Vector3.new(requestedTargetPos.X - originPos.X, 0, requestedTargetPos.Z - originPos.Z)
		local distXZ = offsetXZ.Magnitude
		if distXZ < 1e-4 then
			offsetXZ = aimDir * CastingConstants.MIN_CAST_DISTANCE
		elseif distXZ < CastingConstants.MIN_CAST_DISTANCE then
			offsetXZ = offsetXZ.Unit * CastingConstants.MIN_CAST_DISTANCE
		elseif distXZ > effectiveReach then
			offsetXZ = offsetXZ.Unit * effectiveReach
		end
		local clampedXZ = originPos + offsetXZ

		local matchedShadow, shadowPos = FishSpawnerService.FindNearestShadow(
			clampedXZ,
			originPos,
			effectiveReach + CastingConstants.REACH_LATENCY_TOLERANCE,
			CastingConstants.AIM_SHADOW_SNAP_RADIUS,
			suggestedShadowId
		)
		if matchedShadow and shadowPos then
			return true, shadowPos, matchedShadow, matchedShadow.zoneId
		end

		local hasWater, waterPos, zoneId = findWaterSurfaceAt(clampedXZ, originPos.Y, rayParams)
		if hasWater and waterPos then
			return true, waterPos, nil, zoneId or CastingConstants.DEFAULT_ZONE_ID
		end

		return false, nil, nil, nil
	end

	local autoShadow, autoShadowPos = FishSpawnerService.FindBestAutoAimShadow(
		originPos,
		aimDir,
		netData,
		suggestedShadowId,
		effectiveReach,
		rarityCapRankOverride
	)
	if autoShadow and autoShadowPos then
		return true, autoShadowPos, autoShadow, autoShadow.zoneId
	end

	-- Open-water fallback: check 65% straight ahead first, then fan across reachable angles/distances
	for _, ratio in ipairs(OPEN_WATER_RATIOS) do
		local dist = effectiveReach * ratio
		for _, angleDeg in ipairs(OPEN_WATER_ANGLES_DEG) do
			local probeDir = rotateVectorY(aimDir, angleDeg)
			local probeXZ = originPos + probeDir * dist
			local hasWater, waterPos, zoneId = findWaterSurfaceAt(probeXZ, originPos.Y, rayParams)
			if hasWater and waterPos then
				return true, waterPos, nil, zoneId or CastingConstants.DEFAULT_ZONE_ID
			end
		end
	end

	return false, nil, nil, nil
end

local function releaseSessionSoakLock(session: PlayerSession)
	if session.targetShadowId then
		FishSpawnerService.SetSoakLock(session.targetShadowId, -1)
		session.targetShadowId = nil
	end
end

local function resetChallengeFields(session: PlayerSession)
	session.castMode = CastingConstants.MODES.Easy
	session.challengeActive = false
	session.challengeResolved = false
	session.challengeGrade = nil
	session.challengeWindowStartAt = 0
	session.challengeWindowDuration = 0
	session.challengeTargetCenter = 0.5
	session.challengeIsResisting = false
	session.challengePerfectHalfWidth = CastingConstants.CHALLENGE_PERFECT_HALF_WIDTH
	session.challengeGoodHalfWidth = CastingConstants.CHALLENGE_GOOD_HALF_WIDTH
end

local function cancelSession(session: PlayerSession, reason: string?, disableAutoCast: boolean, errorCode: string?)
	local wasActive = session.state ~= CastingConstants.STATES.Idle
	session.cycleId += 1

	local running = coroutine.running()
	if session.activeThread and session.activeThread ~= running then
		pcall(task.cancel, session.activeThread)
	end
	session.activeThread = nil

	releaseSessionSoakLock(session)
	for _, id in ipairs(session.visibleClaims) do
		FishSpawnerService.FinishVisibleFish(id, false)
	end
	table.clear(session.visibleClaims)
	session.state = CastingConstants.STATES.Idle
	session.targetPos = nil
	table.clear(session.pendingCatches)
	resetChallengeFields(session)

	if disableAutoCast then
		session.autoCastEnabled = false
		SeasonRankService.SetPlayerAutoCastState(session.player, false)
	end

	if wasActive then
		broadcastVisual(session.player, CastingConstants.VISUAL_ACTIONS.Cancel, session.netId, nil, nil, nil)
	end

	if session.player.Parent then
		local _, _, _, coopPayload, coopKey = computeCoopBonuses(session, nil, nil, nil)
		session.lastCoopKey = coopKey
		emitState(session, {
			errorCode = errorCode,
			coop = coopPayload,
		})
		refreshBoatmatesCoopStatus(getSeatedBoatModel(session.player) or session.lastBoatModel, session.player)
	end

	local _ = reason
end

local tryStartCast: (Player, PlayerSession, string?, string?, Vector3?, Vector3?) -> ()

local function isSessionValidForCycle(session: PlayerSession, cycleId: number): boolean
	return session.player.Parent ~= nil and session.cycleId == cycleId
end

local function pickCatchableShadowInRadius(
	centerPos: Vector3,
	radius: number,
	effectiveCapRank: number,
	lockedShadowId: string?
): FishSpawnerService.ShadowRecord?
	local searchRadius = if VisibleFish.Enabled then math.max(0, radius - VisibleFish.ClaimInset) else radius
	if VisibleFish.Enabled and lockedShadowId then
		local selected, pos = FishSpawnerService.GetShadowById(lockedShadowId)
		if selected and pos and selected.rarityRank <= effectiveCapRank
			and horizontalDistance(centerPos, pos) <= searchRadius then
			return selected
		end
	end
	if lockedShadowId then
		local lockedShadow, lockedPos = FishSpawnerService.GetShadowById(lockedShadowId)
		if lockedShadow and lockedShadow.isTrophy == true and lockedShadow.rarityRank <= effectiveCapRank and lockedPos then
			if horizontalDistance(centerPos, lockedPos) <= radius + FishConfig.TrophySettings.LOCK_CATCH_GRACE_STUDS then
				return lockedShadow
			end
		end
	end

	local inRadius = FishSpawnerService.GetShadowsInRadius(centerPos, searchRadius)
	for _, shadow in ipairs(inRadius) do
		if shadow.rarityRank <= effectiveCapRank then
			return shadow
		end
	end
	return nil
end

local function mergeMutationMults(a: { [string]: number }?, b: { [string]: number }?): { [string]: number }
	local out: { [string]: number } = {}
	if a then
		for k, v in pairs(a) do
			if typeof(v) == "number" and v > 0 then
				out[k] = (out[k] or 1) * v
			end
		end
	end
	if b then
		for k, v in pairs(b) do
			if typeof(v) == "number" and v > 0 then
				out[k] = (out[k] or 1) * v
			end
		end
	end
	return out
end

local function computeSpecialNetPerks(
	netData: NetConfig.NetSpec,
	timePhase: string,
	tide: string,
	weather: string?,
	zoneId: string?,
	inHotspot: boolean?,
	stormEventActive: boolean?
): (number, number, number, number, { [string]: number }, number, number)
	local perk = netData.SpecialPerk
	if not netData.IsSpecial or typeof(perk) ~= "string" then
		return 0, 0, 1.0, CastingConstants.OPEN_WATER_INTERVAL_MULTIPLIER, {}, 1.0, 0
	end

	local capacityBonus = 0
	local bonusLuck = 0
	local intervalMult = 1.0
	local openWaterMult = CastingConstants.OPEN_WATER_INTERVAL_MULTIPLIER
	local mutMults: { [string]: number } = {}
	local mutChanceMult = 1.0
	local chainProcChance = 0

	if perk == "Lantern" then
		mutMults.Lantern = 3.0
		if timePhase == "Night" or timePhase == "Dusk" then
			bonusLuck = 0.25
		end
	elseif perk == "Night" then
		mutMults.Star = 2.8
		mutMults.Shadow = 2.8
		if timePhase == "Night" or timePhase == "Dusk" then
			intervalMult = 0.80
			bonusLuck = 0.20
		end
	elseif perk == "Tide" then
		mutMults.Coral = 2.5
		mutMults.Bubble = 2.5
		if tide == "High" then
			bonusLuck = 0.25
		elseif tide == "Low" then
			intervalMult = 0.82
			mutMults.Moss = 2.2
		end
	elseif perk == "Bubble" then
		mutMults.Bubble = 4.0
		mutMults.Coral = 2.2
		mutChanceMult = 1.25
		if timePhase == "Day" or weather == "Clear" or weather == "Breezy" then
			intervalMult = 0.88
		end
	elseif perk == "Magnet" then
		capacityBonus = 2
		openWaterMult = 1.0
		mutMults.Storm = 2.0
	elseif perk == "Storm" then
		mutMults.Storm = 4.0
		if weather == "Squall" or stormEventActive == true then
			intervalMult = 0.78
			bonusLuck = 0.30
			openWaterMult = 1.0
		elseif weather == "LightRain" then
			intervalMult = 0.88
			bonusLuck = 0.14
		end
	elseif perk == "Chain" then
		chainProcChance = 0.28
		mutMults.Shadow = 2.2
		mutMults.Frost = 2.0
		if inHotspot or zoneId == "Bluewide" or zoneId == "DeepReef" or zoneId == "SunkenReach" then
			bonusLuck = 0.15
		end
	elseif perk == "Golden" then
		bonusLuck = 0.20
		mutMults.Gold = 3.5
		mutMults.Rainbow = 4.0
	end

	return capacityBonus, bonusLuck, intervalMult, openWaterMult, mutMults, mutChanceMult, chainProcChance
end

local function recordCatchForPity(
	player: Player,
	catchZoneId: string,
	effectiveRarityCapRank: number,
	catchEntry: FishSpawnerService.CatchEntry
)
	local targetRank = FishSpawnerService.GetZoneTargetRarityRank(catchZoneId, effectiveRarityCapRank)
	local caughtSpec = FishConfig.Get(catchEntry.fishId)
	local caughtRank = if caughtSpec then caughtSpec.RarityRank else 1
	PlayerInventoryService.RecordCatchPityOutcome(
		player,
		targetRank > 1,
		caughtRank >= targetRank,
		#catchEntry.mutations > 0
	)
end

local function computeBoatPassivePerks(boatId: string?, timePhase: string?): (number, number, number, { [string]: number }?)
	local perk = BoatConfig.GetPassivePerk(boatId)
	if not perk then
		return 0, 0, 1.0, nil
	end

	local capBonus = perk.CapacityBonus or 0
	local bonusLuck = perk.BonusLuck or 0
	if perk.DuskNightBonusLuck and (timePhase == "Dusk" or timePhase == "Night") then
		bonusLuck += perk.DuskNightBonusLuck
	end
	local intervalMult = perk.IntervalMultiplier or 1.0
	local mutMults: { [string]: number }? = nil
	if perk.LanternMutationWeightMult then
		mutMults = { Lantern = perk.LanternMutationWeightMult }
	end

	return capBonus, bonusLuck, intervalMult, mutMults
end

local function getActiveSeatBoatId(player: Player, seatPart: BasePart?): string?
	if not seatPart then
		return nil
	end
	local boatModel = seatPart.Parent
	local activeBoats = workspace:FindFirstChild("ActiveBoats")
	if not boatModel or not boatModel:IsA("Model") or not activeBoats or boatModel.Parent ~= activeBoats then
		return nil
	end
	if boatModel:GetAttribute("OwnerUserId") ~= player.UserId then
		return nil
	end
	local boatId = boatModel:GetAttribute("BoatId")
	return if typeof(boatId) == "string" and #boatId > 0 then boatId else nil
end

local function runCastCycle(
	session: PlayerSession,
	cycleId: number,
	castMode: string,
	netData: NetConfig.NetSpec,
	initialOrigin: Vector3,
	initialTargetPos: Vector3,
	initialShadow: FishSpawnerService.ShadowRecord?,
	initialZoneId: string,
	initialSeat: BasePart?
)
	local player = session.player
	local sizeBonus, reachBonus, netLuckBonus, netIntervalMult, netHaulMult =
		PlayerInventoryService.GetEquippedNetBonuses(player, netData.Id)
	local effectiveRarityCapRank = PlayerInventoryService.GetEffectiveNetRarityCapRank(player, netData.Id)
	local initCapBonus = if netData.IsSpecial and netData.SpecialPerk == "Magnet" then 2 else 0
	local seatBoatId = getActiveSeatBoatId(player, initialSeat)
	local cabinLuckBonus, cabinIntervalMult = if seatBoatId
		then PlayerInventoryService.GetBoatFishingBonuses(player, seatBoatId)
		else 0, 1
	local boatPerkCapBonus = computeBoatPassivePerks(seatBoatId, nil)
	local activeBait = PlayerInventoryService.GetEquippedBaitSpec(player)
	local enchantEffects = PlayerInventoryService.GetNetEnchantEffects(player, netData.Id)
	local enchantDeepLuck = if EnchantsConfig.IsDeepZone(initialZoneId) then enchantEffects.deepZoneLuckBonus else 0
	local effectiveCapacity = netData.Capacity + sizeBonus + initCapBonus + boatPerkCapBonus
	local effectiveReach = netData.Reach + reachBonus

	-- Phase 1: Casting
	session.state = CastingConstants.STATES.Casting
	session.castMode = castMode
	session.targetPos = initialTargetPos
	local _, _, _, castingCoopPayload, castingCoopKey = computeCoopBonuses(session, nil, nil, nil)
	session.lastCoopKey = castingCoopKey
	releaseSessionSoakLock(session)
	if initialShadow then
		session.targetShadowId = initialShadow.shadowId
		FishSpawnerService.SetSoakLock(initialShadow.shadowId, 1)
	end
	table.clear(session.pendingCatches)

	local challengeWindow: ChallengeWindowPayload? = nil
	if castMode == CastingConstants.MODES.Challenge then
		local center = math.floor(
			challengeRng:NextNumber(CastingConstants.CHALLENGE_CENTER_MIN, CastingConstants.CHALLENGE_CENTER_MAX) * 1000
				+ 0.5
		) / 1000
		local isResisting = initialShadow ~= nil and initialShadow.isResisting == true
		local windowScale = if isResisting then CastingConstants.CHALLENGE_RESISTING_WINDOW_SCALE else 1.0
		local _, _, _, _, eventChallengeWindowScale = WorldEventService.GetFishingModifiers(initialZoneId)
		local effectiveWindowScale = windowScale * eventChallengeWindowScale
		local perfHalf = math.min(0.14, CastingConstants.CHALLENGE_PERFECT_HALF_WIDTH * effectiveWindowScale)
		local goodHalf = math.min(0.30, CastingConstants.CHALLENGE_GOOD_HALF_WIDTH * effectiveWindowScale)
		local startNow = workspace:GetServerTimeNow()
		session.challengeActive = true
		session.challengeResolved = false
		session.challengeGrade = nil
		session.challengeWindowStartAt = startNow
		session.challengeWindowDuration = CastingConstants.CHALLENGE_TIMING_DURATION
		session.challengeTargetCenter = center
		session.challengeIsResisting = isResisting
		session.challengePerfectHalfWidth = perfHalf
		session.challengeGoodHalfWidth = goodHalf
		challengeWindow = {
			startTime = startNow,
			duration = session.challengeWindowDuration,
			targetCenter = center,
			perfectHalfWidth = perfHalf,
			goodHalfWidth = goodHalf,
			isResisting = isResisting,
		}
	else
		resetChallengeFields(session)
	end

	emitState(session, {
		mode = castMode,
		cycleId = cycleId,
		targetPos = initialTargetPos,
		duration = CastingConstants.CAST_DURATION,
		isResisting = session.challengeIsResisting,
		challengeWindow = challengeWindow,
		coop = castingCoopPayload,
	})
	refreshBoatmatesCoopStatus(getSeatedBoatModel(player) or session.lastBoatModel, player)
	broadcastVisual(
		player,
		CastingConstants.VISUAL_ACTIONS.Cast,
		netData.Id,
		initialOrigin,
		initialTargetPos,
		CastingConstants.CAST_DURATION,
		nil,
		castMode
	)

	local castElapsed = 0
	while castElapsed < CastingConstants.CAST_DURATION do
		local step = math.min(CastingConstants.MONITOR_STEP_SECONDS, CastingConstants.CAST_DURATION - castElapsed)
		task.wait(step)
		if not isSessionValidForCycle(session, cycleId) then
			return
		end
		castElapsed += step

		local ok, originNow, _, seatNow, err = getAuthoritativeOrigin(player)
		if not ok or not originNow or seatNow ~= initialSeat or session.netId ~= netData.Id then
			cancelSession(session, "ValidationFailed", true, err)
			return
		end
		if horizontalDistance(originNow, initialTargetPos) > effectiveReach * CastingConstants.TETHER_MULTIPLIER then
			cancelSession(session, "TetherBroken", true, CastingConstants.ERROR_CODES.TETHER_BROKEN)
			return
		end
	end

	-- Phase 2: Soaking
	local effectiveRadius = netData.RingDiameter * 0.5 + 1.5
	session.state = CastingConstants.STATES.Soaking
	local initialHotspot = FishSpawnerService.GetActiveHotspotAtPos(initialTargetPos, effectiveRadius * 0.5)
	local _, _, _, initialCoopPayload, initialCoopKey = computeCoopBonuses(
		session,
		initialOrigin,
		initialTargetPos,
		if initialHotspot then initialHotspot.hotspotId else nil
	)
	session.lastCoopKey = initialCoopKey
	emitState(session, {
		mode = castMode,
		cycleId = cycleId,
		targetPos = initialTargetPos,
		duration = netData.MaxSoakTime,
		caughtCount = 0,
		capacity = effectiveCapacity,
		coop = initialCoopPayload,
	})
	refreshBoatmatesCoopStatus(getSeatedBoatModel(player), player)
	broadcastVisual(
		player,
		CastingConstants.VISUAL_ACTIONS.Splash,
		netData.Id,
		nil,
		initialTargetPos,
		nil
	)

	local soakElapsed = 0
	local tickElapsed = 0

	while soakElapsed < netData.MaxSoakTime and #session.pendingCatches < effectiveCapacity do
		local step = math.min(CastingConstants.MONITOR_STEP_SECONDS, netData.MaxSoakTime - soakElapsed)
		task.wait(step)
		if not isSessionValidForCycle(session, cycleId) then
			return
		end
		soakElapsed += step
		tickElapsed += step

		local ok, originNow, _, seatNow, err = getAuthoritativeOrigin(player)
		if not ok or not originNow or seatNow ~= initialSeat or session.netId ~= netData.Id then
			cancelSession(session, "ValidationFailed", true, err)
			return
		end
		if horizontalDistance(originNow, initialTargetPos) > effectiveReach * CastingConstants.TETHER_MULTIPLIER then
			cancelSession(session, "TetherBroken", true, CastingConstants.ERROR_CODES.TETHER_BROKEN)
			return
		end

		if
			session.challengeActive
			and workspace:GetServerTimeNow()
				> session.challengeWindowStartAt + session.challengeWindowDuration + CastingConstants.CHALLENGE_LATENCY_GRACE
		then
			session.challengeActive = false
			session.challengeResolved = true
			session.challengeGrade = CastingConstants.CHALLENGE_GRADES.Miss
			emitState(session, {
				mode = castMode,
				cycleId = cycleId,
				targetPos = initialTargetPos,
				caughtCount = #session.pendingCatches,
				capacity = effectiveCapacity,
				challengeGrade = CastingConstants.CHALLENGE_GRADES.Miss,
				isResisting = session.challengeIsResisting,
			})
		end

		local challengeReward = if castMode == CastingConstants.MODES.Challenge and session.challengeResolved
			then (
				CastingConstants.CHALLENGE_REWARDS[session.challengeGrade or CastingConstants.CHALLENGE_GRADES.Miss]
					or CastingConstants.CHALLENGE_REWARDS.Miss
			)
			else CastingConstants.CHALLENGE_REWARDS.Miss

		local activeHotspot, hotspotSpec = FishSpawnerService.GetActiveHotspotAtPos(initialTargetPos, effectiveRadius * 0.5)
		local hotspotIntervalMult = if hotspotSpec then hotspotSpec.IntervalMultiplier else 1.0
		local hotspotBonusLuck = if hotspotSpec then hotspotSpec.BonusLuck else 0
		local hotspotMutChanceMult = if hotspotSpec then hotspotSpec.MutationChanceMult else 1.0
		local hotspotMutMults = if hotspotSpec then hotspotSpec.MutationWeightMults else nil

		local worldBonusLuck, worldMutMults, timePhase, tide, weather = WorldEnvironmentService.GetFishingContext()
		local eventBonusLuck, eventMutChanceMult, eventMutMults, eventIntervalMult, _, eventChallengeBonusLuck =
			WorldEventService.GetFishingModifiers(initialZoneId)
		local isStormEventActive = WorldEventService.IsEventActive("StormSurge")
		local _, perkBonusLuck, perkIntervalMult, openWaterMult, perkMutMults, perkMutChanceMult, perkChainProcChance =
			computeSpecialNetPerks(netData, timePhase, tide, weather, initialZoneId, activeHotspot ~= nil, isStormEventActive)
		local _, boatPerkLuck, boatPerkIntervalMult, boatPerkMutMults =
			computeBoatPassivePerks(seatBoatId, timePhase)
		local baitIntervalMult = if activeBait and activeBait.IntervalMultiplier then activeBait.IntervalMultiplier else 1.0
		local baitLuckBonus = if activeBait and activeBait.BonusLuck then activeBait.BonusLuck else 0
		local baitMutMults = if activeBait then activeBait.MutationWeightMults else nil
		local baitResistingMult = if activeBait then activeBait.ResistingWeightMult else nil

		local coopBonusLuck, coopIntervalMult, coopMutChanceMult, coopPayload, coopKey = computeCoopBonuses(
			session,
			originNow,
			initialTargetPos,
			if activeHotspot then activeHotspot.hotspotId else nil
		)
		if coopKey ~= session.lastCoopKey then
			session.lastCoopKey = coopKey
			emitState(session, {
				mode = castMode,
				cycleId = cycleId,
				targetPos = initialTargetPos,
				caughtCount = #session.pendingCatches,
				capacity = effectiveCapacity,
				coop = coopPayload,
			})
		end

		local activeShadow = pickCatchableShadowInRadius(
			initialTargetPos,
			effectiveRadius,
			effectiveRarityCapRank,
			session.targetShadowId
		)
		local scaledBaseInterval = math.max(
			0.65,
			netData.CatchInterval * netIntervalMult * cabinIntervalMult * perkIntervalMult * boatPerkIntervalMult * baitIntervalMult * enchantEffects.intervalMult * challengeReward.IntervalMultiplier * hotspotIntervalMult * coopIntervalMult * eventIntervalMult
		)
		local catchInterval = if activeShadow
			then scaledBaseInterval
			else scaledBaseInterval * openWaterMult

		while tickElapsed >= catchInterval and #session.pendingCatches < effectiveCapacity do
			tickElapsed -= catchInterval

			if not session.forcePityNext or VisibleFish.Enabled then
				local shadowNow = pickCatchableShadowInRadius(
					initialTargetPos,
					effectiveRadius,
					effectiveRarityCapRank,
					session.targetShadowId
				)
				local isGoodOrPerfect = session.challengeGrade == CastingConstants.CHALLENGE_GRADES.Perfect
					or session.challengeGrade == CastingConstants.CHALLENGE_GRADES.Good
				local resistingBonusLuck = if session.challengeIsResisting and isGoodOrPerfect
					then CastingConstants.CHALLENGE_RESISTING_BONUS_LUCK
					else 0
				local isPerfectChallenge = castMode == CastingConstants.MODES.Challenge
					and session.challengeGrade == CastingConstants.CHALLENGE_GRADES.Perfect
				local challengeEventLuck = if castMode == CastingConstants.MODES.Challenge and isGoodOrPerfect
					then eventChallengeBonusLuck
					else 0
				local bonusLuck = PlayerInventoryService.GetLicenseLuckBonus(player)
					+ PlayerInventoryService.GetRebirthLuckBonus(player)
					+ worldBonusLuck
					+ eventBonusLuck
					+ coopBonusLuck
					+ netLuckBonus
					+ cabinLuckBonus
					+ perkBonusLuck
					+ boatPerkLuck
					+ baitLuckBonus
					+ enchantDeepLuck
					+ hotspotBonusLuck
					+ challengeReward.BonusLuck
					+ resistingBonusLuck
					+ challengeEventLuck
				local combinedMutMults = mergeMutationMults(
					mergeMutationMults(
						mergeMutationMults(
							mergeMutationMults(mergeMutationMults(worldMutMults, perkMutMults), boatPerkMutMults),
							baitMutMults
						),
						hotspotMutMults
					),
					eventMutMults
				)
				local effectiveMutChanceMult = enchantEffects.mutationChanceMult * perkMutChanceMult * hotspotMutChanceMult * eventMutChanceMult * coopMutChanceMult
				local pityState = PlayerInventoryService.GetPityState(player)
				local catchEntry = if VisibleFish.Enabled
					then (if shadowNow then FishSpawnerService.TryClaimVisibleFish(shadowNow.shadowId, initialTargetPos) else nil)
					elseif shadowNow
					then FishSpawnerService.RollCatchFromShadow(
						shadowNow,
						netData,
						bonusLuck,
						combinedMutMults,
						effectiveRarityCapRank,
						timePhase,
						weather,
						isPerfectChallenge,
						baitResistingMult,
						effectiveMutChanceMult,
						pityState
					)
					else FishSpawnerService.RollOpenWaterCatch(
						initialZoneId,
						netData,
						bonusLuck,
						combinedMutMults,
						effectiveRarityCapRank,
						timePhase,
						weather,
						isPerfectChallenge,
						baitResistingMult,
						effectiveMutChanceMult,
						pityState
					)

				if catchEntry then
					if VisibleFish.Enabled and catchEntry.instanceId then
						table.insert(session.visibleClaims, catchEntry.instanceId)
					end
					recordCatchForPity(
						player,
						if shadowNow then shadowNow.zoneId else initialZoneId,
						effectiveRarityCapRank,
						catchEntry
					)
					table.insert(session.pendingCatches, catchEntry)

					if shadowNow and not VisibleFish.Enabled then
						FishSpawnerService.ConsumeShadowStock(shadowNow.shadowId, {
							fishId = catchEntry.fishId,
							mutations = catchEntry.mutations,
							target = initialTargetPos,
						})
					end

					if not VisibleFish.Enabled and perkChainProcChance > 0 and #session.pendingCatches < effectiveCapacity and math.random() < perkChainProcChance then
						local chainZoneId = if shadowNow then shadowNow.zoneId else initialZoneId
						local chainPityState = PlayerInventoryService.GetPityState(player)
						local chainEntry = FishSpawnerService.RollOpenWaterCatch(
							chainZoneId,
							netData,
							bonusLuck,
							combinedMutMults,
							effectiveRarityCapRank,
							timePhase,
							weather,
							isPerfectChallenge,
							baitResistingMult,
							effectiveMutChanceMult,
							chainPityState,
							true
						)
						if chainEntry then
							recordCatchForPity(player, chainZoneId, effectiveRarityCapRank, chainEntry)
							table.insert(session.pendingCatches, chainEntry)
						end
					end
					broadcastVisual(player, CastingConstants.VISUAL_ACTIONS.Bite, session.netId, nil, initialTargetPos, nil, nil)

					emitState(session, {
						mode = castMode,
						cycleId = cycleId,
						targetPos = initialTargetPos,
						catchPos = if not shadowNow then initialTargetPos + Vector3.new(3, 0, 0) else nil,
						catchMotion = if not shadowNow then {
							fishId = catchEntry.fishId, mutations = catchEntry.mutations, target = initialTargetPos,
						} else nil,
						caughtCount = #session.pendingCatches,
						capacity = effectiveCapacity,
					})
				end
			end
		end
	end

	releaseSessionSoakLock(session)

	if session.challengeActive then
		session.challengeActive = false
		session.challengeResolved = true
		session.challengeGrade = CastingConstants.CHALLENGE_GRADES.Miss
		emitState(session, {
			mode = castMode,
			cycleId = cycleId,
			targetPos = initialTargetPos,
			caughtCount = #session.pendingCatches,
			capacity = effectiveCapacity,
			challengeGrade = CastingConstants.CHALLENGE_GRADES.Miss,
			isResisting = session.challengeIsResisting,
		})
	end

	local finalReward = if castMode == CastingConstants.MODES.Challenge
		then (
			CastingConstants.CHALLENGE_REWARDS[session.challengeGrade or CastingConstants.CHALLENGE_GRADES.Miss]
				or CastingConstants.CHALLENGE_REWARDS.Miss
		)
		else CastingConstants.CHALLENGE_REWARDS.Miss

	local isGoodOrPerfectFinal = session.challengeGrade == CastingConstants.CHALLENGE_GRADES.Perfect
		or session.challengeGrade == CastingConstants.CHALLENGE_GRADES.Good
	local resistingBonusRollsFinal = if session.challengeIsResisting and isGoodOrPerfectFinal
		then CastingConstants.CHALLENGE_RESISTING_BONUS_ROLLS
		else 0
	local totalBonusRolls = finalReward.BonusCatchRolls + resistingBonusRollsFinal

	local bonusCatchesAdded = 0
	if not VisibleFish.Enabled and castMode == CastingConstants.MODES.Challenge and totalBonusRolls > 0 and not session.forcePityNext then
		local activeHotspotFinal, hotspotSpecFinal = FishSpawnerService.GetActiveHotspotAtPos(initialTargetPos, effectiveRadius * 0.5)
		local hotspotBonusLuckFinal = if hotspotSpecFinal then hotspotSpecFinal.BonusLuck else 0
		local hotspotMutChanceMultFinal = if hotspotSpecFinal then hotspotSpecFinal.MutationChanceMult else 1.0
		local hotspotMutMultsFinal = if hotspotSpecFinal then hotspotSpecFinal.MutationWeightMults else nil
		local worldBonusLuck, worldMutMults, timePhase, tide, weather = WorldEnvironmentService.GetFishingContext()
		local eventBonusLuckFinal, eventMutChanceMultFinal, eventMutMultsFinal, _, _, eventChallengeBonusLuckFinal =
			WorldEventService.GetFishingModifiers(initialZoneId)
		local isStormEventFinal = WorldEventService.IsEventActive("StormSurge")
		local _, perkBonusLuck, _, _, perkMutMults, perkMutChanceMultFinal =
			computeSpecialNetPerks(netData, timePhase, tide, weather, initialZoneId, activeHotspotFinal ~= nil, isStormEventFinal)
		local _, boatPerkLuck, _, boatPerkMutMults = computeBoatPassivePerks(seatBoatId, timePhase)
		local coopBonusLuckFinal, _, coopMutChanceFinal = computeCoopBonuses(
			session,
			nil,
			initialTargetPos,
			if activeHotspotFinal then activeHotspotFinal.hotspotId else nil
		)
		local baitLuckBonusFinal = if activeBait and activeBait.BonusLuck then activeBait.BonusLuck else 0
		local baitMutMultsFinal = if activeBait then activeBait.MutationWeightMults else nil
		local baitResistingMultFinal = if activeBait then activeBait.ResistingWeightMult else nil
		local combinedMutMults = mergeMutationMults(
			mergeMutationMults(
				mergeMutationMults(
					mergeMutationMults(mergeMutationMults(worldMutMults, perkMutMults), boatPerkMutMults),
					baitMutMultsFinal
				),
				hotspotMutMultsFinal
			),
			eventMutMultsFinal
		)
		local effectiveMutChanceFinal = enchantEffects.mutationChanceMult * perkMutChanceMultFinal * hotspotMutChanceMultFinal * eventMutChanceMultFinal * coopMutChanceFinal
		local resistingBonusLuckFinal = if session.challengeIsResisting and isGoodOrPerfectFinal
			then CastingConstants.CHALLENGE_RESISTING_BONUS_LUCK
			else 0
		local isPerfectFinal = session.challengeGrade == CastingConstants.CHALLENGE_GRADES.Perfect
		local challengeEventLuckFinal = if isGoodOrPerfectFinal then eventChallengeBonusLuckFinal else 0
		local totalBonusLuck = PlayerInventoryService.GetLicenseLuckBonus(player)
			+ PlayerInventoryService.GetRebirthLuckBonus(player)
			+ worldBonusLuck
			+ eventBonusLuckFinal
			+ coopBonusLuckFinal
			+ netLuckBonus
			+ cabinLuckBonus
			+ perkBonusLuck
			+ boatPerkLuck
			+ baitLuckBonusFinal
			+ enchantDeepLuck
			+ hotspotBonusLuckFinal
			+ finalReward.BonusLuck
			+ resistingBonusLuckFinal
			+ challengeEventLuckFinal
		for _ = 1, totalBonusRolls do
			local pityState = PlayerInventoryService.GetPityState(player)
			local bonusEntry = FishSpawnerService.RollBonusChallengeCatch(
				initialZoneId,
				netData,
				totalBonusLuck,
				combinedMutMults,
				initialShadow ~= nil,
				effectiveRarityCapRank,
				timePhase,
				weather,
				isPerfectFinal,
				baitResistingMultFinal,
				effectiveMutChanceFinal,
				pityState
			)
			if bonusEntry then
				recordCatchForPity(player, initialZoneId, effectiveRarityCapRank, bonusEntry)
				table.insert(session.pendingCatches, bonusEntry)
				bonusCatchesAdded += 1
			end
		end
	end

	-- Pity floor: guarantee at least 1 Common fish on empty full soak
	local usedPity = false
	if #session.pendingCatches == 0 and not VisibleFish.Enabled then
		table.insert(session.pendingCatches, FishSpawnerService.RollPityCatch(initialZoneId))
		usedPity = true
	end
	session.forcePityNext = false

	-- Phase 3: Hauling
	local effectiveHaulDuration = math.max(0.55, netData.HaulDuration * netHaulMult * finalReward.HaulDurationMultiplier)
	local haulOk, haulOrigin, _, _, haulErr = getAuthoritativeOrigin(player)
	if not haulOk or not haulOrigin or session.netId ~= netData.Id then
		cancelSession(session, "HaulAborted", true, haulErr)
		return
	end

	session.state = CastingConstants.STATES.Hauling
	local _, _, _, haulingCoopPayload, haulingCoopKey = computeCoopBonuses(session, nil, nil, nil)
	session.lastCoopKey = haulingCoopKey
	emitState(session, {
		mode = castMode,
		cycleId = cycleId,
		targetPos = initialTargetPos,
		duration = effectiveHaulDuration,
		caughtCount = #session.pendingCatches,
		capacity = effectiveCapacity,
		coop = haulingCoopPayload,
	})
	refreshBoatmatesCoopStatus(getSeatedBoatModel(player) or session.lastBoatModel, player)
	local previewCatches: { HaulPreviewCatch } = {}
	for _, entry in HaulPreviewSelection.Select(session.pendingCatches, 3) do
		table.insert(previewCatches, {
			fishId = entry.fishId,
			sizeTier = entry.sizeTier,
			mutations = entry.mutations,
		})
	end

	broadcastVisual(
		player,
		CastingConstants.VISUAL_ACTIONS.Haul,
		netData.Id,
		haulOrigin,
		initialTargetPos,
		effectiveHaulDuration,
		if #previewCatches > 0 then previewCatches else nil
	)

	local haulElapsed = 0
	while haulElapsed < effectiveHaulDuration do
		local step = math.min(CastingConstants.MONITOR_STEP_SECONDS, effectiveHaulDuration - haulElapsed)
		task.wait(step)
		if not isSessionValidForCycle(session, cycleId) then
			return
		end
		haulElapsed += step

		local ok, _, _, _, checkErr = getAuthoritativeOrigin(player)
		if not ok or session.netId ~= netData.Id then
			cancelSession(session, "HaulInterrupted", true, checkErr)
			return
		end
	end

	-- Commit catches to server PlayerInventoryService
	local committedRaw = table.clone(session.pendingCatches)
	table.clear(session.pendingCatches)
	local added, autoSoldCount, autoSoldCoins, acceptedInstances =
		PlayerInventoryService.AddCatches(player, committedRaw, initialZoneId, castMode, session.challengeGrade, netData.Id)
	for _, id in ipairs(session.visibleClaims) do
		FishSpawnerService.FinishVisibleFish(id, acceptedInstances[id] == true)
	end
	table.clear(session.visibleClaims)
	if VisibleFish.Enabled then
		-- Only accepted inventory entries should feed haul rewards and progression.
		local awarded: { FishSpawnerService.CatchEntry } = {}
		for _, entry in ipairs(committedRaw) do
			if entry.instanceId and acceptedInstances[entry.instanceId] then
				table.insert(awarded, entry)
			end
		end
		committedRaw = awarded
	end
	if activeBait and (#added > 0 or autoSoldCount > 0) then
		PlayerInventoryService.ConsumeEquippedBaitCharge(player)
	end

	local _, _, storyTimePhase, _, storyWeather = WorldEnvironmentService.GetFishingContext()
	StoryService.NotifyHaulCompleted(player, initialZoneId, committedRaw, castMode, storyWeather, storyTimePhase)

	local completedGrade = if castMode == CastingConstants.MODES.Challenge then session.challengeGrade else nil
	local isTrophyCast = initialShadow ~= nil and initialShadow.isTrophy == true
	local isResistingCast = session.challengeIsResisting == true
	if castMode == CastingConstants.MODES.Challenge and completedGrade == CastingConstants.CHALLENGE_GRADES.Miss then
		local isEmptyOpenWaterSoak = usedPity and not isResistingCast and not isTrophyCast
		if not isEmptyOpenWaterSoak then
			SeasonRankService.NotifyChallengeMiss(player, isResistingCast or isTrophyCast, nil)
		end
	else
		local rankCatches = table.create(#committedRaw)
		for i, c in ipairs(committedRaw) do
			rankCatches[i] = {
				fishId = c.fishId,
				rarity = c.rarity,
				sizeTier = c.sizeTier,
				mutations = c.mutations,
			}
		end
		local activeSpotNow = initialHotspot
			or FishSpawnerService.GetActiveHotspotAtPos(initialTargetPos, effectiveRadius * 0.5)
		SeasonRankService.NotifyHaulCompleted(player, rankCatches, {
			castMode = castMode,
			challengeGrade = completedGrade,
			isResisting = isResistingCast,
			isHotspot = activeSpotNow ~= nil,
			isTrophy = isTrophyCast,
			isGlowtideSurge = WorldEventService.IsEventActive("GlowtideSurge"),
		})
	end

	local haulCatches = table.create(#added)
	for i, fish in ipairs(added) do
		haulCatches[i] = {
			uid = fish.uid,
			fishId = fish.fishId,
			rarity = fish.rarity,
			weight = fish.weight,
			sizeTier = fish.sizeTier,
			oddsDenom = fish.oddsDenom,
			mutations = fish.mutations,
			estimatedValue = fish.value,
		}
	end

	remotes.HaulCompleted:FireClient(player, {
		catches = haulCatches,
		usedPity = usedPity,
		mode = castMode,
		challengeGrade = completedGrade,
		bonusCatches = bonusCatchesAdded,
		autoSoldCount = autoSoldCount,
		autoSoldCoins = autoSoldCoins,
	})

	local pausedForFullBag = session.autoCastEnabled and isInventoryFull(session)
	if pausedForFullBag then
		session.autoCastEnabled = false
		SeasonRankService.SetPlayerAutoCastState(player, false)
	end

	-- Phase 4: Cooldown
	session.state = CastingConstants.STATES.Cooldown
	session.targetPos = nil
	session.targetShadowId = nil
	resetChallengeFields(session)
	emitState(session, {
		duration = CastingConstants.COOLDOWN_DURATION,
		errorCode = if pausedForFullBag then CastingConstants.ERROR_CODES.INVENTORY_FULL else nil,
	})

	task.wait(CastingConstants.COOLDOWN_DURATION)
	if not isSessionValidForCycle(session, cycleId) then
		return
	end

	session.activeThread = nil
	session.state = CastingConstants.STATES.Idle

	if session.autoCastEnabled then
		tryStartCast(player, session, CastingConstants.MODES.Easy, nil, nil)
	else
		local _, _, _, coopPayload, coopKey = computeCoopBonuses(session, nil, nil, nil)
		session.lastCoopKey = coopKey
		emitState(session, { coop = coopPayload })
		refreshBoatmatesCoopStatus(getSeatedBoatModel(player) or session.lastBoatModel, player)
	end
end

tryStartCast = function(
	player: Player,
	session: PlayerSession,
	castMode: string?,
	suggestedShadowId: string?,
	aimHint: Vector3?,
	requestedTargetPos: Vector3?
)
	if session.state ~= CastingConstants.STATES.Idle then
		emitState(session, {
			errorCode = CastingConstants.ERROR_CODES.BUSY,
		})
		return
	end

	local netData = NetConfig.Get(session.netId)
	if not netData then
		session.autoCastEnabled = false
		emitState(session, {
			errorCode = CastingConstants.ERROR_CODES.INVALID_NET,
		})
		return
	end

	if isInventoryFull(session) then
		session.autoCastEnabled = false
		emitState(session, {
			errorCode = CastingConstants.ERROR_CODES.INVENTORY_FULL,
		})
		return
	end

	local ok, originPos, defaultLook, seatPart, errCode = getAuthoritativeOrigin(player)
	if not ok or not originPos or not defaultLook then
		session.autoCastEnabled = false
		emitState(session, {
			errorCode = errCode,
		})
		return
	end

	local _, reachBonus = PlayerInventoryService.GetEquippedNetBonuses(player, netData.Id)
	local effectiveReach = netData.Reach + reachBonus
	local effectiveRarityCapRank = PlayerInventoryService.GetEffectiveNetRarityCapRank(player, netData.Id)
	local aimDir = (if aimHint then flattenUnitXZ(aimHint) else nil) or defaultLook
	local foundWater, targetPos, targetShadow, zoneId = resolveCastTarget(
		originPos,
		aimDir,
		netData,
		suggestedShadowId,
		requestedTargetPos,
		effectiveReach,
		effectiveRarityCapRank,
		castMode == CastingConstants.MODES.Challenge
	)
	if not foundWater or not targetPos then
		session.autoCastEnabled = false
		emitState(session, {
			errorCode = CastingConstants.ERROR_CODES.NO_WATER_IN_RANGE,
		})
		return
	end

	session.cycleId += 1
	local cycleId = session.cycleId
	local resolvedMode = if castMode == CastingConstants.MODES.Challenge
		then CastingConstants.MODES.Challenge
		else CastingConstants.MODES.Easy
	session.activeThread = task.spawn(
		runCastCycle,
		session,
		cycleId,
		resolvedMode,
		netData,
		originPos,
		targetPos,
		targetShadow,
		zoneId or CastingConstants.DEFAULT_ZONE_ID,
		seatPart
	)
end

local function bindCharacter(session: PlayerSession, character: Model)
	for _, conn in ipairs(session.characterConnections) do
		conn:Disconnect()
	end
	table.clear(session.characterConnections)

	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	if sessions[session.player] ~= session or session.player.Character ~= character then
		return
	end

	table.insert(
		session.characterConnections,
		humanoid.Died:Connect(function()
			if sessions[session.player] ~= session then
				return
			end
			cancelSession(session, "Died", true, nil)
		end)
	)

	table.insert(
		session.characterConnections,
		humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
			if sessions[session.player] ~= session then
				return
			end
			local prevBoat = session.lastBoatModel
			local newBoat = getSeatedBoatModel(session.player)
			session.lastBoatModel = newBoat
			if session.state == CastingConstants.STATES.Casting or session.state == CastingConstants.STATES.Soaking then
				cancelSession(session, "SeatChanged", true, nil)
			end
			syncCoopForPlayer(session)
			refreshBoatmatesCoopStatus(prevBoat, session.player)
			if newBoat and newBoat ~= prevBoat then
				refreshBoatmatesCoopStatus(newBoat, session.player)
			end
		end)
	)
end

local function setupPlayer(player: Player)
	if sessions[player] then
		return
	end

	local initialNetAttr = player:GetAttribute("EquippedNet")
	local resolvedInitial = if typeof(initialNetAttr) == "string" then NetConfig.ResolveId(initialNetAttr) else nil
	local initialNetId = resolvedInitial or NetConfig.DefaultNetId

	player:SetAttribute("EquippedNet", initialNetId)

	local session: PlayerSession = {
		player = player,
		state = CastingConstants.STATES.Idle,
		castMode = CastingConstants.MODES.Easy,
		autoCastEnabled = false,
		netId = initialNetId,
		cycleId = 0,
		activeThread = nil,
		lastCastRequestAt = 0,
		lastAutoCastToggleAt = -math.huge,
		targetPos = nil,
		targetShadowId = nil,
		pendingCatches = {},
		visibleClaims = {},
		forcePityNext = false,
		lastCoopKey = "",
		lastBoatModel = getSeatedBoatModel(player),
		challengeActive = false,
		challengeResolved = false,
		challengeGrade = nil,
		challengeWindowStartAt = 0,
		challengeWindowDuration = 0,
		challengeTargetCenter = 0.5,
		challengeIsResisting = false,
		challengePerfectHalfWidth = CastingConstants.CHALLENGE_PERFECT_HALF_WIDTH,
		challengeGoodHalfWidth = CastingConstants.CHALLENGE_GOOD_HALF_WIDTH,
		connections = {},
		characterConnections = {},
	}
	sessions[player] = session

	table.insert(
		session.connections,
		player:GetAttributeChangedSignal("EquippedNet"):Connect(function()
			local rawAttr = player:GetAttribute("EquippedNet")
			local newNet = if typeof(rawAttr) == "string" then NetConfig.ResolveId(rawAttr) else nil
			if newNet then
				if rawAttr ~= newNet then
					player:SetAttribute("EquippedNet", newNet)
				end
				if newNet ~= session.netId then
					session.netId = newNet
					if session.state ~= CastingConstants.STATES.Idle then
						cancelSession(session, "NetSwapped", true, nil)
					end
				end
			else
				session.netId = ""
				if session.state ~= CastingConstants.STATES.Idle then
					cancelSession(session, "InvalidNet", true, CastingConstants.ERROR_CODES.INVALID_NET)
				end
			end
		end)
	)

	table.insert(
		session.connections,
		player.CharacterAdded:Connect(function(char)
			bindCharacter(session, char)
		end)
	)
	table.insert(
		session.connections,
		player.CharacterRemoving:Connect(function()
			local prevBoat = getSeatedBoatModel(player) or session.lastBoatModel
			session.lastBoatModel = nil
			if session.state ~= CastingConstants.STATES.Idle then
				cancelSession(session, "CharacterRemoving", true, nil)
			end
			for _, conn in ipairs(session.characterConnections) do
				conn:Disconnect()
			end
			table.clear(session.characterConnections)
			refreshBoatmatesCoopStatus(prevBoat, player)
		end)
	)
	if player.Character then
		bindCharacter(session, player.Character)
	end

	if RunService:IsStudio() then
		table.insert(
			session.connections,
			player.Chatted:Connect(function(msg: string)
				local trimmed = string.lower(string.gsub(msg, "^%s*(.-)%s*$", "%1"))
				if trimmed == "/net twine" then
					player:SetAttribute("EquippedNet", "Twine")
				elseif trimmed == "/net rope" then
					player:SetAttribute("EquippedNet", "Rope")
				elseif trimmed == "/net reed" then
					player:SetAttribute("EquippedNet", "Reed")
				elseif trimmed == "/net bamboo" then
					player:SetAttribute("EquippedNet", "Bamboo")
				elseif trimmed == "/net iron" then
					player:SetAttribute("EquippedNet", "Iron")
				elseif trimmed == "/net steel" then
					player:SetAttribute("EquippedNet", "Steel")
				elseif trimmed == "/net silver" then
					player:SetAttribute("EquippedNet", "Silver")
				elseif trimmed == "/net lantern" then
					player:SetAttribute("EquippedNet", "LanternNet")
				elseif trimmed == "/net night" then
					player:SetAttribute("EquippedNet", "NightNet")
				elseif trimmed == "/net tide" then
					player:SetAttribute("EquippedNet", "TideNet")
				elseif trimmed == "/net bubble" then
					player:SetAttribute("EquippedNet", "BubbleNet")
				elseif trimmed == "/net magnet" then
					player:SetAttribute("EquippedNet", "MagnetNet")
				elseif trimmed == "/net storm" then
					player:SetAttribute("EquippedNet", "StormNet")
				elseif trimmed == "/net chain" then
					player:SetAttribute("EquippedNet", "ChainNet")
				elseif trimmed == "/net golden" then
					player:SetAttribute("EquippedNet", "GoldenNet")
				elseif trimmed == "/pity" then
					session.forcePityNext = true
				elseif string.sub(trimmed, 1, 10) == "/coop mock" then
					local parts = string.split(trimmed, " ")
					local arg3 = parts[3]
					local arg4 = parts[4]
					local countNum = tonumber(arg3)
					if arg3 == "boat" then
						countNum = tonumber(arg4) or 1
					end
					local count = if countNum then math.clamp(math.floor(countNum), 0, 3) else 0
					if count <= 0 then
						mockCoopByPlayer[player] = nil
					else
						mockCoopByPlayer[player] = { count = count }
					end
					local _, _, _, coopPayload, coopKey = computeCoopBonuses(
						session,
						nil,
						session.targetPos,
						nil
					)
					session.lastCoopKey = coopKey
					emitState(session, { coop = coopPayload })
				end
			end)
		)
	end

	emitState(session)
end

local function cleanupPlayer(player: Player)
	mockCoopByPlayer[player] = nil
	local session = sessions[player]
	if not session then
		return
	end

	local prevBoat = getSeatedBoatModel(player) or session.lastBoatModel
	session.lastBoatModel = nil

	cancelSession(session, "PlayerRemoving", true, nil)

	for _, conn in ipairs(session.characterConnections) do
		conn:Disconnect()
	end
	table.clear(session.characterConnections)

	for _, conn in ipairs(session.connections) do
		conn:Disconnect()
	end
	table.clear(session.connections)

	sessions[player] = nil
	refreshBoatmatesCoopStatus(prevBoat, player)
end

local function onRequestCast(player: Player, payload: any)
	local session = sessions[player]
	if not session then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	if payload.mode ~= CastingConstants.MODES.Easy and payload.mode ~= CastingConstants.MODES.Challenge then
		return
	end
	if not PlayerInventoryService.IsProfileLoaded(player) then
		emitState(session)
		return
	end

	local now = os.clock()
	if now - session.lastCastRequestAt < CastingConstants.DEBOUNCE_SECONDS then
		return
	end
	session.lastCastRequestAt = now

	local suggestedShadowId: string? = nil
	if payload.suggestedShadowId ~= nil then
		if typeof(payload.suggestedShadowId) ~= "string" then
			return
		end
		if #payload.suggestedShadowId <= 64 and payload.suggestedShadowId ~= "" then
			suggestedShadowId = payload.suggestedShadowId
		end
	end

	local aimHint: Vector3? = nil
	if payload.aimDirection ~= nil then
		if not isValidVector3(payload.aimDirection) then
			return
		end
		aimHint = flattenUnitXZ(payload.aimDirection)
	end

	local requestedTargetPos: Vector3? = nil
	if payload.targetPos ~= nil then
		if not isValidVector3(payload.targetPos) then
			return
		end
		requestedTargetPos = payload.targetPos
	end

	if payload.mode == CastingConstants.MODES.Challenge then
		if not requestedTargetPos then
			emitState(session, { errorCode = CastingConstants.ERROR_CODES.NO_WATER_IN_RANGE })
			return
		end
		session.autoCastEnabled = false
	end
	tryStartCast(player, session, payload.mode, suggestedShadowId, aimHint, requestedTargetPos)
end

local function onRequestCancelCast(player: Player, payload: any)
	local session = sessions[player]
	if not session then
		return
	end
	if payload ~= nil and typeof(payload) ~= "table" then
		return
	end

	local reason = "PlayerCancel"
	if typeof(payload) == "table" and payload.reason ~= nil then
		if typeof(payload.reason) ~= "string" then
			return
		end
		if payload.reason == "PlayerCancel" or payload.reason == "Unequip" or payload.reason == "PhotoMode" then
			reason = payload.reason
		end
	end

	if session.state == CastingConstants.STATES.Casting or session.state == CastingConstants.STATES.Soaking then
		cancelSession(session, reason, true, nil)
	end
end

local function onSetAutoCast(player: Player, payload: any)
	local session = sessions[player]
	if not session then
		return
	end
	if typeof(payload) ~= "table" or typeof(payload.enabled) ~= "boolean" then
		return
	end

	local now = os.clock()
	if now - session.lastAutoCastToggleAt < CastingConstants.DEBOUNCE_SECONDS then
		emitState(session)
		return
	end
	session.lastAutoCastToggleAt = now

	if payload.enabled and isInventoryFull(session) then
		session.autoCastEnabled = false
		emitState(session, {
			errorCode = CastingConstants.ERROR_CODES.INVENTORY_FULL,
		})
		return
	end

	session.autoCastEnabled = payload.enabled
	SeasonRankService.SetPlayerAutoCastState(player, session.autoCastEnabled)
	emitState(session)

	if session.autoCastEnabled and session.state == CastingConstants.STATES.Idle then
		tryStartCast(player, session, CastingConstants.MODES.Easy, nil, nil)
	end
end

local function onSubmitChallengeTiming(player: Player, payload: any)
	local session = sessions[player]
	if not session then
		return
	end
	if typeof(payload) ~= "table" then
		return
	end
	local cycleId = payload.cycleId
	if not isFiniteNumber(cycleId) or math.floor(cycleId) ~= cycleId then
		return
	end
	if cycleId ~= session.cycleId then
		return
	end
	if session.castMode ~= CastingConstants.MODES.Challenge or not session.challengeActive or session.challengeResolved then
		return
	end
	if session.state ~= CastingConstants.STATES.Casting and session.state ~= CastingConstants.STATES.Soaking then
		return
	end

	local elapsed = workspace:GetServerTimeNow() - session.challengeWindowStartAt
	local grade = CastingConstants.CHALLENGE_GRADES.Miss
	if elapsed >= 0 and elapsed <= session.challengeWindowDuration + CastingConstants.CHALLENGE_LATENCY_GRACE then
		local progress = math.clamp(elapsed / math.max(session.challengeWindowDuration, 0.1), 0, 1)
		local delta = math.abs(progress - session.challengeTargetCenter)
		if delta <= session.challengePerfectHalfWidth then
			grade = CastingConstants.CHALLENGE_GRADES.Perfect
		elseif delta <= session.challengeGoodHalfWidth then
			grade = CastingConstants.CHALLENGE_GRADES.Good
		end
	end

	session.challengeActive = false
	session.challengeResolved = true
	session.challengeGrade = grade

	emitState(session, {
		mode = session.castMode,
		cycleId = session.cycleId,
		challengeGrade = grade,
		isResisting = session.challengeIsResisting,
		targetPos = session.targetPos,
		caughtCount = if session.state == CastingConstants.STATES.Soaking then #session.pendingCatches else nil,
	})
end

local function setupStudioDebugHook()
	if not RunService:IsStudio() then
		return
	end

	local existing = ServerStorage:FindFirstChild("NetCastingDebug")
	local debugFn: BindableFunction
	if existing and existing:IsA("BindableFunction") then
		debugFn = existing
	else
		if existing then
			existing:Destroy()
		end
		debugFn = Instance.new("BindableFunction")
		debugFn.Name = "NetCastingDebug"
		debugFn.Parent = ServerStorage
	end

	debugFn.OnInvoke = function(action: string, arg: any): any
		if typeof(arg) ~= "table" or typeof(arg.userId) ~= "number" then
			return nil
		end
		local plr = Players:GetPlayerByUserId(arg.userId)
		local session = if plr then sessions[plr] else nil
		if not plr or not session then
			return nil
		end

		if action == "GetSessionState" then
			return {
				state = session.state,
				castMode = session.castMode,
				autoCastEnabled = session.autoCastEnabled,
				netId = session.netId,
				cycleId = session.cycleId,
				hasActiveThread = session.activeThread ~= nil,
				pendingCount = #session.pendingCatches,
				pendingVisibleIds = if VisibleFish.Enabled then table.clone(session.visibleClaims) else nil,
				targetShadowId = session.targetShadowId,
				challengeActive = session.challengeActive,
				challengeResolved = session.challengeResolved,
				challengeGrade = session.challengeGrade,
				challengeTargetCenter = session.challengeTargetCenter,
				challengeWindowStartAt = session.challengeWindowStartAt,
				challengeWindowDuration = session.challengeWindowDuration,
				connectionsCount = #session.connections,
				charConnectionsCount = #session.characterConnections,
			}
		elseif action == "TestVisibleClaimRace" and VisibleFish.Enabled and typeof(arg.shadowId) == "string" then
			-- Studio service check: two contenders enter the same nonyielding claim.
			local first = FishSpawnerService.TryClaimVisibleFish(arg.shadowId)
			local second = FishSpawnerService.TryClaimVisibleFish(arg.shadowId)
			if first then FishSpawnerService.FinishVisibleFish(arg.shadowId, false) end
			return { first = first, second = second, restored = FishSpawnerService.GetShadowById(arg.shadowId) ~= nil }
		elseif action == "SetForcePity" then
			session.forcePityNext = arg.enabled == true
			return session.forcePityNext
		elseif action == "DespawnTargetedShadow" then
			local sid = session.targetShadowId
			if sid then
				FishSpawnerService.ForceDespawnShadow(sid)
				return sid
			end
			return nil
		end

		return nil
	end
end

function NetCastingService.CancelPlayerCast(player: Player, reason: string?)
	local session = sessions[player]
	if not session then
		return
	end
	if session.state ~= CastingConstants.STATES.Idle or session.autoCastEnabled then
		cancelSession(session, reason or "ExternalCancel", true, nil)
	elseif reason == "BoatDespawned" then
		local prevBoat = session.lastBoatModel
		session.lastBoatModel = nil
		syncCoopForPlayer(session)
		refreshBoatmatesCoopStatus(prevBoat, player)
	end
end

function NetCastingService.Init(remotesTable: RemotesTable)
	remotes = remotesTable
	setupStudioDebugHook()

	remotes.RequestCast.OnServerEvent:Connect(onRequestCast)
	remotes.RequestCancelCast.OnServerEvent:Connect(onRequestCancelCast)
	remotes.SetAutoCast.OnServerEvent:Connect(onSetAutoCast)
	remotes.SubmitChallengeTiming.OnServerEvent:Connect(onSubmitChallengeTiming)

	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(cleanupPlayer)

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
end

return NetCastingService
