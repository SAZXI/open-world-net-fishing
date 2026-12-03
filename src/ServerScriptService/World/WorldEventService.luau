--!strict
--[[
	Server-authoritative Ocean Surge Event manager (M4: Multi-Event Ocean Surges).
	- Rotates GlowtideSurge, NightDrift, DeepFrenzy, and StormSurge on an Idle -> Warning -> Active -> Idle schedule.
	- Exposes fishing luck/mutation/interval/challenge & D2 hotspot surge modifiers.
	- Notifies StoryService.NotifyWorldEvent(nil, "M4_Glowtide") strictly when GlowtideSurge enters Active.
	- Pushes late-join snapshots via RequestWorldEventSync / WorldEventStateChanged.
	- Includes Studio-only /event chat commands cleanly disconnected on PlayerRemoving.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))

local StoryService = require(
	ServerScriptService:WaitForChild("Story"):WaitForChild("StoryService")
)

export type WorldEventRemotes = {
	RequestWorldEventSync: RemoteEvent,
	WorldEventStateChanged: RemoteEvent,
}

export type WorldEventCallbacks = {
	onSurgeActivated: (() -> ())?,
}

local WorldEventService = {}

local rng = Random.new()
local remotes: WorldEventRemotes? = nil
local callbacks: WorldEventCallbacks? = nil

local phase: WorldEventConfig.WorldEventPhase = "Idle"
local activeEventId: WorldEventConfig.WorldEventId? = nil
local lastEventId: WorldEventConfig.WorldEventId? = nil
local phaseStartedAt = 0
local phaseEndsAt = 0
local nextEventAt = 0
local pendingDurationOverride: number? = nil

local lastRequestAt: { [Player]: number } = {}
local playerChattedConns: { [Player]: RBXScriptConnection } = {}
local globalConnections: { RBXScriptConnection } = {}
local loopThread: thread? = nil

local EVENT_COMMAND_ALIASES: { [string]: WorldEventConfig.WorldEventId } = {
	glowtide = "GlowtideSurge",
	glowtidesurge = "GlowtideSurge",
	surge = "GlowtideSurge",
	nightdrift = "NightDrift",
	drift = "NightDrift",
	deepfrenzy = "DeepFrenzy",
	frenzy = "DeepFrenzy",
	stormsurge = "StormSurge",
	storm = "StormSurge",
}

local function buildSnapshotAt(now: number): WorldEventConfig.WorldEventStatePayload
	local spec = WorldEventConfig.GetSpec(activeEventId)
	return {
		serverTime = now,
		phase = phase,
		eventId = activeEventId,
		displayName = if spec then spec.DisplayName else nil,
		phaseStartedAt = phaseStartedAt,
		phaseEndsAt = phaseEndsAt,
		nextEventAt = nextEventAt,
	}
end

local function broadcastEventState(now: number?)
	local activeRemotes = remotes
	if not activeRemotes then
		return
	end
	local snapshot = buildSnapshotAt(now or workspace:GetServerTimeNow())
	activeRemotes.WorldEventStateChanged:FireAllClients(snapshot)
end

local function pickNextEventId(): WorldEventConfig.WorldEventId
	local candidates: { WorldEventConfig.WorldEventSpec } = {}
	local totalWeight = 0
	for _, id in ipairs(WorldEventConfig.ORDER) do
		local spec = WorldEventConfig.EVENTS[id]
		if spec and (#WorldEventConfig.ORDER <= 1 or id ~= lastEventId) then
			table.insert(candidates, spec)
			totalWeight += math.max(1, spec.Weight)
		end
	end
	if #candidates == 0 then
		return "GlowtideSurge"
	end
	local roll = rng:NextNumber(0, totalWeight)
	local running = 0
	for _, spec in ipairs(candidates) do
		running += math.max(1, spec.Weight)
		if roll <= running then
			return spec.Id
		end
	end
	return candidates[#candidates].Id
end

local function enterWarning(now: number, eventId: WorldEventConfig.WorldEventId, customActiveDuration: number?)
	local spec = WorldEventConfig.GetSpec(eventId)
	if not spec then
		return
	end
	phase = "Warning"
	activeEventId = spec.Id
	phaseStartedAt = now
	phaseEndsAt = now + spec.WarningSeconds
	pendingDurationOverride = customActiveDuration
	broadcastEventState(now)
end

local function enterActive(now: number, eventId: WorldEventConfig.WorldEventId, customActiveDuration: number?)
	local spec = WorldEventConfig.GetSpec(eventId)
	if not spec then
		return
	end
	local duration = if customActiveDuration then customActiveDuration else (pendingDurationOverride or spec.ActiveSeconds)
	pendingDurationOverride = nil

	phase = "Active"
	activeEventId = spec.Id
	lastEventId = spec.Id
	phaseStartedAt = now
	phaseEndsAt = now + duration
	broadcastEventState(now)

	-- Passive M4 hook strictly for GlowtideSurge (zero story/dialogue UI)
	if spec.Id == "GlowtideSurge" then
		task.spawn(function()
			pcall(StoryService.NotifyWorldEvent, nil, "M4_Glowtide")
		end)
	end

	if callbacks and callbacks.onSurgeActivated and spec.HotspotExtraMax > 0 then
		task.spawn(callbacks.onSurgeActivated)
	end
end

local function enterIdle(now: number)
	phase = "Idle"
	activeEventId = nil
	phaseStartedAt = now
	phaseEndsAt = 0
	pendingDurationOverride = nil
	nextEventAt = now + rng:NextInteger(WorldEventConfig.COOLDOWN_MIN, WorldEventConfig.COOLDOWN_MAX)
	broadcastEventState(now)
end

function WorldEventService.GetActiveState(): WorldEventConfig.WorldEventStatePayload
	return buildSnapshotAt(workspace:GetServerTimeNow())
end

function WorldEventService.IsEventActive(eventId: string?): boolean
	if phase ~= "Active" then
		return false
	end
	if eventId ~= nil then
		return activeEventId == eventId
	end
	return activeEventId ~= nil
end

function WorldEventService.GetFishingModifiers(zoneId: string?): (number, number, { [string]: number }?, number, number, number)
	if phase ~= "Active" then
		return 0, 1.0, nil, 1.0, 1.0, 0
	end
	local spec = WorldEventConfig.GetSpec(activeEventId)
	if not spec then
		return 0, 1.0, nil, 1.0, 1.0, 0
	end

	local bonusLuck = spec.BonusLuck
	local intervalMult = spec.IntervalMultiplier
	local mutMults: { [string]: number } = {}
	for mutId, mult in pairs(spec.MutationWeightMults) do
		mutMults[mutId] = mult
	end

	if WorldEventConfig.IsOuterZone(zoneId) then
		bonusLuck += spec.OuterZoneBonusLuck
		intervalMult *= spec.OuterZoneIntervalMultiplier
		if spec.OuterZoneMutationWeightMults then
			for mutId, extraMult in pairs(spec.OuterZoneMutationWeightMults) do
				mutMults[mutId] = (mutMults[mutId] or 1) * extraMult
			end
		end
	end

	if spec.DeepZoneId ~= nil and zoneId == spec.DeepZoneId then
		bonusLuck += spec.DeepExtraBonusLuck
		for mutId, extraMult in pairs(spec.DeepExtraMutationWeightMults) do
			mutMults[mutId] = (mutMults[mutId] or 1) * extraMult
		end
	end

	return bonusLuck,
		spec.MutationChanceMult,
		mutMults,
		intervalMult,
		spec.ChallengeWindowScale,
		spec.ChallengeBonusLuck
end

function WorldEventService.GetHotspotSurgeModifiers(): (number, number, number, number)
	if phase ~= "Active" then
		return 0, 1.0, 1.0, 1.0
	end
	local spec = WorldEventConfig.GetSpec(activeEventId)
	if not spec then
		return 0, 1.0, 1.0, 1.0
	end
	return spec.HotspotExtraMax,
		spec.HotspotIntervalMult,
		spec.HotspotShimmerWeightMult,
		spec.HotspotOuterZoneWeightMult
end

function WorldEventService.TriggerEvent(
	eventId: WorldEventConfig.WorldEventId,
	durationSeconds: number?,
	skipWarning: boolean?
)
	local spec = WorldEventConfig.GetSpec(eventId)
	if not spec then
		return
	end
	local now = workspace:GetServerTimeNow()
	local validDuration: number? = nil
	if typeof(durationSeconds) == "number" and durationSeconds == durationSeconds and math.abs(durationSeconds) < math.huge then
		validDuration = math.clamp(
			math.floor(durationSeconds + 0.5),
			WorldEventConfig.DEBUG_MIN_DURATION,
			WorldEventConfig.DEBUG_MAX_DURATION
		)
	end

	if skipWarning == true then
		enterActive(now, spec.Id, validDuration)
	else
		enterWarning(now, spec.Id, validDuration)
	end
end

function WorldEventService.TriggerGlowtide(durationSeconds: number?, skipWarning: boolean?)
	WorldEventService.TriggerEvent("GlowtideSurge", durationSeconds, skipWarning)
end

function WorldEventService.ClearEvent()
	enterIdle(workspace:GetServerTimeNow())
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
		if parts[1] ~= "/event" then
			return
		end

		local sub = parts[2]
		if sub == "clear" or sub == "stop" then
			WorldEventService.ClearEvent()
		elseif sub == "warn" or sub == "warning" then
			local targetId = EVENT_COMMAND_ALIASES[parts[3] or ""]
			if targetId then
				WorldEventService.TriggerEvent(targetId, tonumber(parts[4]), false)
			else
				WorldEventService.TriggerEvent("GlowtideSurge", tonumber(parts[3]), false)
			end
		else
			local directId = EVENT_COMMAND_ALIASES[sub or ""]
			if directId then
				WorldEventService.TriggerEvent(directId, tonumber(parts[3]), true)
			end
		end
	end)
end

local function setupPlayer(player: Player)
	setupStudioDebugForPlayer(player)
	local activeRemotes = remotes
	if activeRemotes and player.Parent then
		activeRemotes.WorldEventStateChanged:FireClient(player, WorldEventService.GetActiveState())
	end
end

local function cleanupPlayer(player: Player)
	lastRequestAt[player] = nil
	local conn = playerChattedConns[player]
	if conn then
		conn:Disconnect()
		playerChattedConns[player] = nil
	end
end

local function runEventLoop()
	while true do
		task.wait(1.0)
		local now = workspace:GetServerTimeNow()

		if phase == "Idle" then
			if now >= nextEventAt then
				enterWarning(now, pickNextEventId(), nil)
			end
		elseif phase == "Warning" then
			if now >= phaseEndsAt then
				enterActive(now, activeEventId or "GlowtideSurge", nil)
			end
		elseif phase == "Active" then
			if now >= phaseEndsAt then
				enterIdle(now)
			end
		end
	end
end

function WorldEventService.Init(eventRemotes: WorldEventRemotes, eventCallbacks: WorldEventCallbacks?)
	remotes = eventRemotes
	callbacks = eventCallbacks

	for _, conn in ipairs(globalConnections) do
		conn:Disconnect()
	end
	table.clear(globalConnections)

	local now = workspace:GetServerTimeNow()
	phase = "Idle"
	activeEventId = nil
	lastEventId = nil
	phaseStartedAt = now
	phaseEndsAt = 0
	pendingDurationOverride = nil
	nextEventAt = now + rng:NextInteger(WorldEventConfig.INITIAL_DELAY_MIN, WorldEventConfig.INITIAL_DELAY_MAX)

	table.insert(
		globalConnections,
		eventRemotes.RequestWorldEventSync.OnServerEvent:Connect(function(player: Player)
			local clockNow = os.clock()
			local last = lastRequestAt[player]
			if last and clockNow - last < WorldEventConfig.REQUEST_DEBOUNCE_SECONDS then
				return
			end
			lastRequestAt[player] = clockNow
			eventRemotes.WorldEventStateChanged:FireClient(player, WorldEventService.GetActiveState())
		end)
	)

	table.insert(globalConnections, Players.PlayerAdded:Connect(setupPlayer))
	table.insert(globalConnections, Players.PlayerRemoving:Connect(cleanupPlayer))

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end

	if loopThread then
		pcall(task.cancel, loopThread)
	end
	loopThread = task.spawn(runEventLoop)
end

return WorldEventService
