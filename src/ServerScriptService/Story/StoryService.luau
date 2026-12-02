--!strict
--[[
	Server-authoritative Story Episode Engine (Season 1: "Nori's List", Eps 1-24).
	- Evaluates episode unlocks from persistent PlayerProfile state and live haul/world events.
	- Runs sequential catch-up sweeps so players clicking "Later" or importing existing saves never get stuck.
	- Strictly gates S1_E24 ("Torn Net") on S1_E23 ("The Glowtide") completion.
	- Exposes NotifyHaulCompleted and NotifyWorldEvent hooks for M4 (Glowtide) and M6 (Sub-Zones).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StoryEpisodesConfig = require(Shared:WaitForChild("StoryEpisodesConfig"))

local EconomyFolder = ServerScriptService:WaitForChild("Economy")
local PlayerInventoryService = require(EconomyFolder:WaitForChild("PlayerInventoryService"))

export type StoryRemotes = {
	RequestStorySync: RemoteEvent,
	StoryStateChanged: RemoteEvent,
	CompleteStoryEpisode: RemoteEvent,
	ReplayStoryEpisode: RemoteEvent,
}

export type HaulContext = {
	zoneId: string,
	caughtFishIds: { [string]: boolean },
	castMode: string,
	weather: string?,
	timePhase: string?,
}

local SYNC_DEBOUNCE_SECONDS = 2.0
local COMPLETE_DEBOUNCE_SECONDS = 0.3
local REPLAY_DEBOUNCE_SECONDS = 0.5

local StoryService = {}

local remotes: StoryRemotes? = nil
local lastSyncAt: { [Player]: number } = {}
local lastCompleteAt: { [Player]: number } = {}
local lastReplayAt: { [Player]: number } = {}
local playerChattedConns: { [Player]: RBXScriptConnection } = {}

local function checkDebounce(map: { [Player]: number }, player: Player, cooldown: number): boolean
	local now = os.clock()
	local prev = map[player]
	if prev and (now - prev) < cooldown then
		return false
	end
	map[player] = now
	return true
end

local function listContains(list: { string }?, value: string?): boolean
	if not list or not value then
		return false
	end
	for _, entry in ipairs(list) do
		if entry == value then
			return true
		end
	end
	return false
end

local function buildSets(state: PlayerInventoryService.StoryPersistenceState): ({ [string]: boolean }, { [string]: boolean })
	local unlockedSet: { [string]: boolean } = {}
	for _, id in ipairs(state.unlockedIds) do
		unlockedSet[id] = true
	end
	local completedSet: { [string]: boolean } = {}
	for _, id in ipairs(state.completedIds) do
		completedSet[id] = true
	end
	return unlockedSet, completedSet
end

local function buildPayload(
	player: Player,
	newlyUnlockedId: string?,
	replayEpisodeId: string?
): StoryEpisodesConfig.StoryState?
	local persisted = PlayerInventoryService.GetStoryState(player)
	if not persisted then
		return nil
	end

	local _, completedSet = buildSets(persisted)
	local pendingIds: { string } = {}
	for _, epId in ipairs(persisted.unlockedIds) do
		if not completedSet[epId] then
			table.insert(pendingIds, epId)
		end
	end

	return {
		unlockedIds = persisted.unlockedIds,
		completedIds = persisted.completedIds,
		pendingIds = pendingIds,
		newlyUnlockedId = newlyUnlockedId,
		replayEpisodeId = replayEpisodeId,
	}
end

local function emitStoryState(player: Player, newlyUnlockedId: string?, replayEpisodeId: string?)
	if not remotes or not player.Parent then
		return
	end
	local payload = buildPayload(player, newlyUnlockedId, replayEpisodeId)
	if payload then
		remotes.StoryStateChanged:FireClient(player, payload)
	end
end

local function matchesEpisodeTrigger(
	spec: StoryEpisodesConfig.EpisodeSpec,
	snap: PlayerInventoryService.StoryEvalSnapshot,
	unlockedSet: { [string]: boolean },
	completedSet: { [string]: boolean },
	haulCtx: HaulContext?,
	worldEventHook: string?
): boolean
	local trig = spec.trigger

	-- Check prerequisites
	if spec.prereqId then
		if trig.requirePreviousCompleted == true then
			if not completedSet[spec.prereqId] then
				return false
			end
		else
			if not unlockedSet[spec.prereqId] then
				return false
			end
		end
	end

	-- Special rule for S1_E21 (Welcome Back): do not auto-fire solely from an old Ch.1 Sardine.
	-- Requires either returning for a haul in LanternHarbor/SunnyIsland or 45+ Fish Book species.
	if spec.id == "S1_E21" then
		if trig.minFishBookCount and snap.discoveredCount >= trig.minFishBookCount then
			return true
		end
		if haulCtx and listContains(trig.altZoneIds, haulCtx.zoneId) then
			return true
		end
		return false
	end

	-- Special rule for S1_E24 (Torn Net): strictly gated on completing S1_E23 (checked above).
	if spec.id == "S1_E24" then
		if trig.worldEventHook and worldEventHook == trig.worldEventHook then
			return true
		end
		return completedSet["S1_E23"] == true
	end

	-- Future M4/M6 hook
	if trig.worldEventHook and worldEventHook == trig.worldEventHook then
		return true
	end

	-- Species discovery (persistent Fish Book OR caught on this live haul)
	if trig.fishId then
		if snap.fishBookEntries[trig.fishId] then
			return true
		end
		if haulCtx and haulCtx.caughtFishIds[trig.fishId] then
			return true
		end
	end

	-- Persistent milestones
	if trig.minTotalHauls and snap.totalHauls >= trig.minTotalHauls then
		return true
	end
	if trig.hasShowcaseFish and snap.hasShowcaseFish then
		return true
	end
	if trig.ownedNetId and snap.ownedNets[trig.ownedNetId] then
		return true
	end
	if trig.anyBoat and snap.hasAnyBoat then
		return true
	end
	if trig.minFishBookCount and snap.discoveredCount >= trig.minFishBookCount then
		return true
	end
	if trig.minLicenseLevel and not trig.timePhase and snap.licenseLevel >= trig.minLicenseLevel then
		return true
	end

	-- Live haul context condition
	if haulCtx and trig.zoneId and haulCtx.zoneId == trig.zoneId then
		local ok = true
		if trig.weather and not listContains(trig.weather, haulCtx.weather) then
			ok = false
		end
		if ok and trig.timePhase and not listContains(trig.timePhase, haulCtx.timePhase) then
			ok = false
		end
		if ok and trig.castMode and haulCtx.castMode ~= trig.castMode then
			ok = false
		end
		if ok and trig.minLicenseLevel and snap.licenseLevel < trig.minLicenseLevel then
			ok = false
		end
		if ok then
			return true
		end
	end

	return false
end

local function evaluateCatchUp(
	player: Player,
	haulCtx: HaulContext?,
	worldEventHook: string?
): { string }
	local snap = PlayerInventoryService.GetStoryEvalSnapshot(player)
	local persisted = PlayerInventoryService.GetStoryState(player)
	if not snap or not persisted then
		return {}
	end

	local unlockedSet, completedSet = buildSets(persisted)
	local newlyUnlocked: { string } = {}

	for _ = 1, #StoryEpisodesConfig.Order do
		local unlockedAnyInPass = false
		for _, epId in ipairs(StoryEpisodesConfig.Order) do
			if not unlockedSet[epId] then
				local spec = StoryEpisodesConfig.Get(epId)
				if spec and matchesEpisodeTrigger(spec, snap, unlockedSet, completedSet, haulCtx, worldEventHook) then
					if PlayerInventoryService.UnlockStoryEpisode(player, epId) then
						unlockedSet[epId] = true
						table.insert(newlyUnlocked, epId)
						unlockedAnyInPass = true
					end
				end
			end
		end
		if not unlockedAnyInPass then
			break
		end
	end

	return newlyUnlocked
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
		local lower = string.lower(msg)
		if string.sub(lower, 1, 6) ~= "/story" then
			return
		end

		local parts = string.split(lower, " ")
		local sub = parts[2]
		local arg = parts[3]

		if sub == "reset" then
			PlayerInventoryService.ResetStoryState(player)
			emitStoryState(player, nil, nil)
			return
		end

		if sub == "unlock" then
			if arg == "all" then
				local firstNew: string? = nil
				for _, epId in ipairs(StoryEpisodesConfig.Order) do
					if PlayerInventoryService.UnlockStoryEpisode(player, epId) and not firstNew then
						firstNew = epId
					end
				end
				emitStoryState(player, firstNew, nil)
				return
			end
			local num = tonumber(arg)
			if num then
				local clamped = math.clamp(math.floor(num), 1, #StoryEpisodesConfig.Order)
				local firstNew: string? = nil
				for idx = 1, clamped do
					local ep = StoryEpisodesConfig.GetByNumber(idx)
					if ep and PlayerInventoryService.UnlockStoryEpisode(player, ep.id) then
						if not firstNew then
							firstNew = ep.id
						end
					end
				end
				local targetEp = StoryEpisodesConfig.GetByNumber(clamped)
				emitStoryState(player, firstNew or (if targetEp then targetEp.id else nil), nil)
			end
			return
		end

		if sub == "play" then
			local num = tonumber(arg)
			if num then
				local clamped = math.clamp(math.floor(num), 1, #StoryEpisodesConfig.Order)
				for idx = 1, clamped do
					local ep = StoryEpisodesConfig.GetByNumber(idx)
					if ep then
						PlayerInventoryService.UnlockStoryEpisode(player, ep.id)
					end
				end
				local targetEp = StoryEpisodesConfig.GetByNumber(clamped)
				if targetEp then
					emitStoryState(player, nil, targetEp.id)
				end
			end
		end
	end)
end

function StoryService.NotifyHaulCompleted(
	player: Player,
	zoneId: string,
	committedRaw: { { fishId: string } },
	castMode: string,
	weather: string?,
	timePhase: string?
)
	local caughtFishIds: { [string]: boolean } = {}
	for _, fish in ipairs(committedRaw) do
		if typeof(fish.fishId) == "string" then
			caughtFishIds[fish.fishId] = true
		end
	end

	local newlyUnlocked = evaluateCatchUp(player, {
		zoneId = zoneId,
		caughtFishIds = caughtFishIds,
		castMode = castMode,
		weather = weather,
		timePhase = timePhase,
	}, nil)

	if #newlyUnlocked > 0 then
		emitStoryState(player, newlyUnlocked[1], nil)
	end
end

function StoryService.NotifyWorldEvent(playerOrAll: Player?, hookId: string)
	if typeof(hookId) ~= "string" or hookId == "" then
		return
	end

	if playerOrAll then
		local newlyUnlocked = evaluateCatchUp(playerOrAll, nil, hookId)
		if #newlyUnlocked > 0 then
			emitStoryState(playerOrAll, newlyUnlocked[1], nil)
		end
		return
	end

	for _, player in ipairs(Players:GetPlayers()) do
		local newlyUnlocked = evaluateCatchUp(player, nil, hookId)
		if #newlyUnlocked > 0 then
			emitStoryState(player, newlyUnlocked[1], nil)
		end
	end
end

function StoryService.Init(storyRemotes: StoryRemotes)
	remotes = storyRemotes

	PlayerInventoryService.SetStoryEventSink(function(player: Player, _reason: string)
		if not player.Parent then
			return
		end
		local newlyUnlocked = evaluateCatchUp(player, nil, nil)
		emitStoryState(player, newlyUnlocked[1], nil)
	end)

	storyRemotes.RequestStorySync.OnServerEvent:Connect(function(player: Player)
		if not checkDebounce(lastSyncAt, player, SYNC_DEBOUNCE_SECONDS) then
			return
		end
		local newlyUnlocked = evaluateCatchUp(player, nil, nil)
		emitStoryState(player, newlyUnlocked[1], nil)
	end)

	storyRemotes.CompleteStoryEpisode.OnServerEvent:Connect(function(player: Player, payload: unknown)
		if not checkDebounce(lastCompleteAt, player, COMPLETE_DEBOUNCE_SECONDS) then
			return
		end
		if typeof(payload) ~= "table" then
			return
		end
		local data = payload :: { [string]: unknown }
		local episodeId = data.episodeId
		if typeof(episodeId) ~= "string" or not StoryEpisodesConfig.Get(episodeId) then
			return
		end
		if data.skipped ~= nil and typeof(data.skipped) ~= "boolean" then
			return
		end

		PlayerInventoryService.MarkStoryEpisodeCompleted(player, episodeId)
		local newlyUnlocked = evaluateCatchUp(player, nil, nil)
		emitStoryState(player, newlyUnlocked[1], nil)
	end)

	storyRemotes.ReplayStoryEpisode.OnServerEvent:Connect(function(player: Player, payload: unknown)
		if not checkDebounce(lastReplayAt, player, REPLAY_DEBOUNCE_SECONDS) then
			return
		end
		if typeof(payload) ~= "table" then
			return
		end
		local data = payload :: { [string]: unknown }
		local episodeId = data.episodeId
		if typeof(episodeId) ~= "string" or not StoryEpisodesConfig.Get(episodeId) then
			return
		end

		local persisted = PlayerInventoryService.GetStoryState(player)
		if not persisted then
			return
		end
		local isUnlocked = false
		for _, id in ipairs(persisted.unlockedIds) do
			if id == episodeId then
				isUnlocked = true
				break
			end
		end
		if not isUnlocked then
			return
		end

		emitStoryState(player, nil, episodeId)
	end)

	Players.PlayerAdded:Connect(setupStudioDebugForPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		setupStudioDebugForPlayer(player)
		local newlyUnlocked = evaluateCatchUp(player, nil, nil)
		if #newlyUnlocked > 0 or PlayerInventoryService.GetStoryState(player) ~= nil then
			emitStoryState(player, newlyUnlocked[1], nil)
		end
	end

	Players.PlayerRemoving:Connect(function(player: Player)
		lastSyncAt[player] = nil
		lastCompleteAt[player] = nil
		lastReplayAt[player] = nil
		local conn = playerChattedConns[player]
		if conn then
			conn:Disconnect()
			playerChattedConns[player] = nil
		end
	end)
end

return StoryService
