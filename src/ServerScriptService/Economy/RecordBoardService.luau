--!strict
--[[
	Server-authoritative Career Record Board aggregator (D5).
	Recomputes live server Crowns & Top-5 standings strictly in memory from connected
	players' existing career records (zero DataStore schema churn), throttled >= 2s.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))

local EconomyFolder = ServerScriptService:WaitForChild("Economy")
local PlayerInventoryService = require(EconomyFolder:WaitForChild("PlayerInventoryService"))

export type RecordBoardRemotes = {
	RequestRecordBoardSync: RemoteEvent,
	RecordBoardUpdated: RemoteEvent,
}

export type ServerCrownEntry = {
	userId: number,
	displayName: string,
	valueText: string,
	numericValue: number,
}

export type ServerStandingEntry = {
	userId: number,
	displayName: string,
	rankTitle: string,
	licenseLevel: number,
	rebirths: number,
	discoveredCount: number,
	totalCatches: number,
	heaviestWeightKg: number,
	bestValueCoins: number,
	perfectChallenges: number,
}

export type RecordBoardSnapshot = {
	totalSpecies: number,
	updatedAt: number,
	crowns: {
		heaviest: ServerCrownEntry?,
		bestValue: ServerCrownEntry?,
		perfectChallenges: ServerCrownEntry?,
		fishBook: ServerCrownEntry?,
	},
	standings: { ServerStandingEntry },
}

local BROADCAST_THROTTLE_SECONDS = 2.0
local MAX_STANDINGS = 5

local RecordBoardService = {}

local remotes: RecordBoardRemotes? = nil
local cachedSnapshot: RecordBoardSnapshot = {
	totalSpecies = #FishConfig.Order,
	updatedAt = 0,
	crowns = {
		heaviest = nil,
		bestValue = nil,
		perfectChallenges = nil,
		fishBook = nil,
	},
	standings = {},
}
local lastSyncByPlayer: { [Player]: number } = {}
local lastBroadcastTime = 0
local pendingFlushThread: thread? = nil

local function formatCommas(n: number): string
	local rounded = math.floor(n + 0.5)
	local s = tostring(rounded)
	local k
	while true do
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return s
end

local function isBetterCrownCandidate(valA: number, userIdA: number, bestVal: number, bestUserId: number): boolean
	if valA <= 0 then
		return false
	end
	if valA ~= bestVal then
		return valA > bestVal
	end
	return userIdA < bestUserId
end

local function formatCrownLine(prefix: string, crown: ServerCrownEntry?, emptyText: string): string
	if not crown then
		return prefix .. ": " .. emptyText
	end
	return string.format("%s: %s (%s)", prefix, crown.displayName, crown.valueText)
end

local function updateWorldBoards(snapshot: RecordBoardSnapshot)
	local boards = CollectionService:GetTagged(EconomyConstants.RECORD_BOARD_TAG)
	local playerCount = #Players:GetPlayers()
	local topLeader = snapshot.standings[1]
	local footerText = if topLeader
		then string.format(
			"Top Angler: %s (%d/%d) • %d Active • Interact [E]",
			topLeader.displayName,
			topLeader.discoveredCount,
			snapshot.totalSpecies,
			playerCount
		)
		else string.format("Live Server Records • %d Active • Interact [E]", playerCount)

	for _, board in ipairs(boards) do
		local backing = board:FindFirstChild("BoardBacking")
		local surfaceGui = if backing then backing:FindFirstChild("BoardDisplayFace") else nil
		if surfaceGui and surfaceGui:IsA("SurfaceGui") then
			local heaviestLbl = surfaceGui:FindFirstChild("HeaviestLabel")
			if heaviestLbl and heaviestLbl:IsA("TextLabel") then
				heaviestLbl.Text = formatCrownLine("Heaviest", snapshot.crowns.heaviest, "None yet")
			end
			local bestValLbl = surfaceGui:FindFirstChild("BestValueLabel")
			if bestValLbl and bestValLbl:IsA("TextLabel") then
				bestValLbl.Text = formatCrownLine("Best Catch", snapshot.crowns.bestValue, "None yet")
			end
			local perfectsLbl = surfaceGui:FindFirstChild("PerfectsLabel")
			if perfectsLbl and perfectsLbl:IsA("TextLabel") then
				perfectsLbl.Text = formatCrownLine("Most Perfects", snapshot.crowns.perfectChallenges, "None yet")
			end
			local collectorLbl = surfaceGui:FindFirstChild("CollectorLabel")
			if collectorLbl and collectorLbl:IsA("TextLabel") then
				collectorLbl.Text = formatCrownLine("Fish Book", snapshot.crowns.fishBook, "None yet")
			end
			local footerLbl = surfaceGui:FindFirstChild("FooterLabel")
			if footerLbl and footerLbl:IsA("TextLabel") then
				footerLbl.Text = footerText
			end
		end
	end
end

local function buildSnapshot(): RecordBoardSnapshot
	local summaries: { PlayerInventoryService.CareerBoardSummary } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local summary = PlayerInventoryService.GetCareerBoardSummary(player)
		if summary then
			table.insert(summaries, summary)
		end
	end

	local bestHeaviest: PlayerInventoryService.CareerBoardSummary? = nil
	local bestValue: PlayerInventoryService.CareerBoardSummary? = nil
	local bestPerfects: PlayerInventoryService.CareerBoardSummary? = nil
	local bestFishBook: PlayerInventoryService.CareerBoardSummary? = nil

	for _, s in ipairs(summaries) do
		if isBetterCrownCandidate(s.heaviestWeightKg, s.userId, if bestHeaviest then bestHeaviest.heaviestWeightKg else 0, if bestHeaviest then bestHeaviest.userId else math.huge) then
			bestHeaviest = s
		end
		if isBetterCrownCandidate(s.bestValueCoins, s.userId, if bestValue then bestValue.bestValueCoins else 0, if bestValue then bestValue.userId else math.huge) then
			bestValue = s
		end
		if isBetterCrownCandidate(s.perfectChallenges, s.userId, if bestPerfects then bestPerfects.perfectChallenges else 0, if bestPerfects then bestPerfects.userId else math.huge) then
			bestPerfects = s
		end
		if isBetterCrownCandidate(s.discoveredCount, s.userId, if bestFishBook then bestFishBook.discoveredCount else 0, if bestFishBook then bestFishBook.userId else math.huge) then
			bestFishBook = s
		end
	end

	table.sort(summaries, function(a, b)
		if a.discoveredCount ~= b.discoveredCount then
			return a.discoveredCount > b.discoveredCount
		end
		if a.heaviestWeightKg ~= b.heaviestWeightKg then
			return a.heaviestWeightKg > b.heaviestWeightKg
		end
		if a.totalCatches ~= b.totalCatches then
			return a.totalCatches > b.totalCatches
		end
		return a.userId < b.userId
	end)

	local totalSpecies = math.max(1, #FishConfig.Order)
	local standings: { ServerStandingEntry } = {}
	for i = 1, math.min(MAX_STANDINGS, #summaries) do
		local s = summaries[i]
		table.insert(standings, {
			userId = s.userId,
			displayName = s.displayName,
			rankTitle = s.rankTitle,
			licenseLevel = s.licenseLevel,
			rebirths = s.rebirths,
			discoveredCount = s.discoveredCount,
			totalCatches = s.totalCatches,
			heaviestWeightKg = s.heaviestWeightKg,
			bestValueCoins = s.bestValueCoins,
			perfectChallenges = s.perfectChallenges,
		})
	end

	local heaviestCrown: ServerCrownEntry? = nil
	if bestHeaviest then
		local speciesSpec = if bestHeaviest.heaviestSpeciesId then FishConfig.Get(bestHeaviest.heaviestSpeciesId) else nil
		local speciesName = if speciesSpec then speciesSpec.DisplayName elseif bestHeaviest.heaviestSpeciesId then bestHeaviest.heaviestSpeciesId else "Fish"
		heaviestCrown = {
			userId = bestHeaviest.userId,
			displayName = bestHeaviest.displayName,
			valueText = string.format("%.2f kg • %s", bestHeaviest.heaviestWeightKg, speciesName),
			numericValue = bestHeaviest.heaviestWeightKg,
		}
	end

	local bestValueCrown: ServerCrownEntry? = nil
	if bestValue then
		local label = bestValue.bestValueLabel or "Catch"
		bestValueCrown = {
			userId = bestValue.userId,
			displayName = bestValue.displayName,
			valueText = string.format("%s C • %s", formatCommas(bestValue.bestValueCoins), label),
			numericValue = bestValue.bestValueCoins,
		}
	end

	local perfectsCrown: ServerCrownEntry? = nil
	if bestPerfects then
		perfectsCrown = {
			userId = bestPerfects.userId,
			displayName = bestPerfects.displayName,
			valueText = string.format("%s Perfect", formatCommas(bestPerfects.perfectChallenges)),
			numericValue = bestPerfects.perfectChallenges,
		}
	end

	local fishBookCrown: ServerCrownEntry? = nil
	if bestFishBook then
		local pct = math.floor((bestFishBook.discoveredCount / totalSpecies) * 100 + 0.5)
		fishBookCrown = {
			userId = bestFishBook.userId,
			displayName = bestFishBook.displayName,
			valueText = string.format("%d/%d (%d%%)", bestFishBook.discoveredCount, totalSpecies, pct),
			numericValue = bestFishBook.discoveredCount,
		}
	end

	return {
		totalSpecies = totalSpecies,
		updatedAt = workspace:GetServerTimeNow(),
		crowns = {
			heaviest = heaviestCrown,
			bestValue = bestValueCrown,
			perfectChallenges = perfectsCrown,
			fishBook = fishBookCrown,
		},
		standings = standings,
	}
end

local function flushRecomputeAndBroadcast()
	pendingFlushThread = nil
	lastBroadcastTime = os.clock()
	cachedSnapshot = buildSnapshot()
	updateWorldBoards(cachedSnapshot)
	if remotes then
		remotes.RecordBoardUpdated:FireAllClients(cachedSnapshot)
	end
end

local function scheduleRecompute()
	local elapsed = os.clock() - lastBroadcastTime
	if elapsed >= BROADCAST_THROTTLE_SECONDS then
		if pendingFlushThread then
			pcall(task.cancel, pendingFlushThread)
			pendingFlushThread = nil
		end
		flushRecomputeAndBroadcast()
		return
	end

	if not pendingFlushThread then
		local delaySec = math.max(0.05, BROADCAST_THROTTLE_SECONDS - elapsed)
		pendingFlushThread = task.delay(delaySec, flushRecomputeAndBroadcast)
	end
end

function RecordBoardService.GetSnapshot(): RecordBoardSnapshot
	return cachedSnapshot
end

function RecordBoardService.Init(recordRemotes: RecordBoardRemotes)
	remotes = recordRemotes

	PlayerInventoryService.RegisterRecordsChangedListener(function(_player: Player)
		scheduleRecompute()
	end)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastSyncByPlayer[player] = nil
	end)

	recordRemotes.RequestRecordBoardSync.OnServerEvent:Connect(function(player: Player)
		local now = os.clock()
		local last = lastSyncByPlayer[player] or 0
		if now - last < EconomyConstants.SYNC_DEBOUNCE_SECONDS then
			return
		end
		lastSyncByPlayer[player] = now
		recordRemotes.RecordBoardUpdated:FireClient(player, cachedSnapshot)
	end)

	flushRecomputeAndBroadcast()
end

return RecordBoardService
