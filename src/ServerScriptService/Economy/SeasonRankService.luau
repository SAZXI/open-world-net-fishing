--!strict
--[[
	Server-authoritative Monthly Seasonal Ranked Fishing service (Bronze 1 -> Netmaster):
	- Monthly UTC cadence (YYYY-MM), SeasonThemesConfig metadata, and locked per-month rpScale
	  (1.00x at 7 rarities, +0.25x per extra rarity beyond 7, or manual override).
	- Haul RP (Best + 20% extra, additive active bonuses), Gold 4 Auto cap ((12,000*rpScale)-1),
	  Platinum+ Auto freeze, Option A Challenge penalties (+25% 3+ miss escalation up to 2.00x),
	  and 3-charge Tier-1 Demotion Shields (Platinum 1, Diamond 1, Master 1).
	- Division-granular rewards (Silver1..Legend4 + 20% mini Coins + Netmaster Final Top 100),
	  manual division claims, automatic rollover settlement and monthly soft reset,
	  and New Season Recap persistence/acknowledgement.
	- Safe OrderedDataStore ("SeasonRank_<YYYY-MM>") budget with Studio Memory-Only fallback.
	- Studio-only /rank chat commands & SeasonRankDebug BindableFunction.
	- Zero impact on Fishing License, Rebirths, Nets, Boats, Upgrades, or Fish Book.
]]

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SeasonRankConfig = require(Shared:WaitForChild("SeasonRankConfig"))
local SeasonThemesConfig = require(Shared:WaitForChild("SeasonThemesConfig"))

local DataStorePersistenceService = require(script.Parent:WaitForChild("DataStorePersistenceService"))
local PlayerInventoryService = require(script.Parent:WaitForChild("PlayerInventoryService"))

export type SeasonRankRemotes = {
	RequestSeasonRankSync: RemoteEvent,
	AcknowledgeSeasonRecap: RemoteEvent,
	SeasonRankStateChanged: RemoteEvent,
	SeasonRankLeaderboardUpdated: RemoteEvent,
	SeasonRankFeedback: RemoteEvent,
}

export type LeaderboardEntry = {
	rank: number,
	userId: number,
	displayName: string,
	rp: number,
}

export type LeaderboardSnapshot = {
	seasonKey: string,
	updatedAt: number,
	cutoffRp: number,
	entries: { LeaderboardEntry },
}

export type MutationOutcome = {
	changed: boolean,
	deltaRp: number,
	oldDivisionId: string,
	newDivisionId: string,
	feedbackKind: string?,
	feedbackMessage: string?,
	unlockedDivisions: { string },
	shieldUsed: boolean,
	promoted: boolean,
	demoted: boolean,
	awardedPrevTop100: boolean?,
}

local RETRY_DELAYS = { 0.5, 1.5, 3.0 }
local RECAP_ACK_DEBOUNCE_SECONDS = 0.5

local SeasonRankService = {}

local remotes: SeasonRankRemotes? = nil
local initialized = false
local isShuttingDown = false
local orderedMemoryOnly = false
local warnedOrderedMemoryOnly = false

local activeSeasonKey = SeasonRankConfig.GetUtcMonthKey()
local activeRpScale = SeasonRankConfig.ResolveSeasonRpScale(activeSeasonKey)
local studioScaleOverride: number? = nil

local activeOrderedStore: OrderedDataStore? = nil
local orderedStoreSnapshot: { LeaderboardEntry } = {}
local lastOrderedPollAt = 0
local cachedLeaderboard: LeaderboardSnapshot = {
	seasonKey = activeSeasonKey,
	updatedAt = 0,
	cutoffRp = SeasonRankConfig.GetNetmasterMinRp(activeRpScale),
	entries = {},
}
local globalRankByUserId: { [number]: number } = {}
local nameCache: { [number]: string } = {}

local prevMonthSettlementCache: { [string]: { [number]: number } } = {}
local prevMonthSettlementLoaded: { [string]: boolean } = {}

local dirtyOrderedScores: { [number]: number } = {}
local lastOrderedPushAt: { [number]: number } = {}
local lastSyncRequestAt: { [Player]: number } = {}
local lastRecapAckAt: { [Player]: number } = {}
local lastClaimAt: { [Player]: number } = {}
local claimInProgress: { [Player]: boolean } = {}
local rolloverInProgress: { [Player]: boolean } = {}
local playerAutoCastMode: { [Player]: boolean } = {}
local lastAutoFrozenToastAt: { [Player]: number } = {}
local lastGoldClampToastAt: { [Player]: number } = {}

local pollThread: thread? = nil
local flushThread: thread? = nil
local studioChattedConns: { [Player]: RBXScriptConnection } = {}
local activeConns: { RBXScriptConnection } = {}

local function getCurrentRpScale(): number
	if RunService:IsStudio() and studioScaleOverride ~= nil then
		return studioScaleOverride
	end
	return activeRpScale
end

local function isStudioApiDisabledError(errText: string): boolean
	if not RunService:IsStudio() then
		return false
	end
	local lower = string.lower(errText)
	return string.find(lower, "studio access to api services", 1, true) ~= nil
		or string.find(lower, "api services rejected", 1, true) ~= nil
		or string.find(lower, "must be published", 1, true) ~= nil
		or string.find(lower, "502", 1, true) ~= nil
		or string.find(lower, "403", 1, true) ~= nil
end

local function enableOrderedMemoryOnly()
	orderedMemoryOnly = true
	if not warnedOrderedMemoryOnly then
		warnedOrderedMemoryOnly = true
		warn(
			"[SeasonRankService] OrderedDataStore unavailable in Studio — running SeasonRank Global Top 100 in Memory-Only Studio Mode."
		)
	end
end

local function ensureOrderedStore(monthKey: string): OrderedDataStore?
	if orderedMemoryOnly or DataStorePersistenceService.IsMemoryOnly() then
		orderedMemoryOnly = true
		return nil
	end
	if activeOrderedStore and activeSeasonKey == monthKey then
		return activeOrderedStore
	end
	local storeName = SeasonRankConfig.ORDERED_STORE_PREFIX .. monthKey
	local ok, storeOrErr = pcall(function()
		return DataStoreService:GetOrderedDataStore(storeName)
	end)
	if ok and storeOrErr then
		activeSeasonKey = monthKey
		activeOrderedStore = storeOrErr :: OrderedDataStore
		return activeOrderedStore
	end
	local errText = tostring(storeOrErr)
	if isStudioApiDisabledError(errText) then
		enableOrderedMemoryOnly()
	else
		warn(string.format("[SeasonRankService] GetOrderedDataStore(%s) failed: %s", storeName, errText))
	end
	return nil
end

local function cloneState(state: SeasonRankConfig.SeasonRankPersistenceState): SeasonRankConfig.SeasonRankPersistenceState
	return {
		seasonKey = state.seasonKey,
		rp = state.rp,
		peakDivisionId = state.peakDivisionId,
		missStreak = state.missStreak,
		shieldCharges = state.shieldCharges,
		claimedDivisions = table.clone(state.claimedDivisions),
		careerBestDivisionId = state.careerBestDivisionId,
		netmasterSeasons = state.netmasterSeasons,
		lastRewardedSeasonKey = state.lastRewardedSeasonKey,
		pendingResetRecap = if state.pendingResetRecap then table.clone(state.pendingResetRecap) else nil,
	}
end

local function updatePeakAndCareer(state: SeasonRankConfig.SeasonRankPersistenceState, divisionId: string)
	local curOrder = SeasonRankConfig.GetRankOrder(divisionId)
	if curOrder > SeasonRankConfig.GetRankOrder(state.peakDivisionId) then
		state.peakDivisionId = divisionId
	end
	if curOrder > SeasonRankConfig.GetRankOrder(state.careerBestDivisionId) then
		state.careerBestDivisionId = divisionId
	end
end

local function formatComma(n: number): string
	local absN = math.abs(math.floor(n))
	local s = tostring(absN)
	local formatted = string.reverse(string.gsub(string.reverse(s), "(%d%d%d)", "%1,"))
	formatted = string.gsub(formatted, "^,", "")
	return if n < 0 then ("-" .. formatted) else formatted
end

-- =========================================================================
-- Pure State Transition Functions (exported for isolated unit testing)
-- =========================================================================

function SeasonRankService.ApplyHaulToState(
	state: SeasonRankConfig.SeasonRankPersistenceState,
	catches: { SeasonRankConfig.HaulCatchInput },
	ctx: SeasonRankConfig.HaulRpContext,
	globalRank: number?,
	rpScale: number?
): (SeasonRankConfig.SeasonRankPersistenceState, MutationOutcome)
	local nextState = cloneState(state)
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local platFloor = SeasonRankConfig.GetPlatinumFloorRp(scale)
	local goldCap = SeasonRankConfig.GetGoldAutoCapRp(scale)

	local oldSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, globalRank, scale)
	local isAutoMode = (ctx.castMode ~= "Challenge")

	-- Platinum 1+ in Auto Mode freezes RP (0 gain, 0 loss).
	if isAutoMode and nextState.rp >= platFloor then
		local unlockedAuto: { string } = {}
		return nextState, {
			changed = #unlockedAuto > 0,
			deltaRp = 0,
			oldDivisionId = oldSpec.Id,
			newDivisionId = oldSpec.Id,
			feedbackKind = "AutoFrozen",
			feedbackMessage = "Auto Mode: Rank RP frozen at Platinum+",
			unlockedDivisions = unlockedAuto,
			shieldUsed = false,
			promoted = false,
			demoted = false,
		}
	end

	local rawDelta = SeasonRankConfig.ComputeHaulRp(catches, ctx)
	if rawDelta <= 0 then
		return nextState, {
			changed = false,
			deltaRp = 0,
			oldDivisionId = oldSpec.Id,
			newDivisionId = oldSpec.Id,
			unlockedDivisions = {},
			shieldUsed = false,
			promoted = false,
			demoted = false,
		}
	end

	local targetRp = nextState.rp + rawDelta
	local clampedAtGold = false

	-- Bronze 1 -> Gold 4 Auto Mode clamps at (12,000 * rpScale) - 1
	if isAutoMode and targetRp > goldCap then
		targetRp = goldCap
		clampedAtGold = true
	end

	local appliedDelta = math.max(0, targetRp - nextState.rp)
	nextState.rp = targetRp

	-- Clean Challenge Mode catch resets consecutive miss streak
	if not isAutoMode then
		nextState.missStreak = 0
	end

	local newSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, globalRank, scale)
	local promoted = newSpec.Order > oldSpec.Order

	-- Entering a shielded Tier 1 (Platinum 1, Diamond 1, Master 1) grants 3 Demotion Shield charges
	if newSpec.HasDemotionShield and (promoted and oldSpec.TierIndex < newSpec.TierIndex) then
		nextState.shieldCharges = SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE
	elseif not newSpec.HasDemotionShield then
		nextState.shieldCharges = 0
	end

	updatePeakAndCareer(nextState, newSpec.Id)
	local unlocked: { string } = {}

	local feedbackKind: string? = nil
	local feedbackMessage: string? = nil
	if promoted then
		feedbackKind = "Promote"
		feedbackMessage = string.format("Promoted to %s! (+%d RP)", newSpec.DisplayName, appliedDelta)
	elseif clampedAtGold then
		feedbackKind = "GoldCap"
		feedbackMessage = string.format(
			"Gold 4 cap (%s RP) — land a Challenge catch to reach Platinum 1!",
			formatComma(goldCap)
		)
	elseif appliedDelta > 0 then
		feedbackKind = "Gain"
		feedbackMessage = string.format("+%d RP (%s)", appliedDelta, newSpec.DisplayName)
	end

	return nextState, {
		changed = (appliedDelta ~= 0) or (not isAutoMode and state.missStreak ~= 0) or (#unlocked > 0) or clampedAtGold,
		deltaRp = appliedDelta,
		oldDivisionId = oldSpec.Id,
		newDivisionId = newSpec.Id,
		feedbackKind = feedbackKind,
		feedbackMessage = feedbackMessage,
		unlockedDivisions = unlocked,
		shieldUsed = false,
		promoted = promoted,
		demoted = false,
	}
end

function SeasonRankService.ApplyTaskBonusToState(
	state: SeasonRankConfig.SeasonRankPersistenceState,
	bonusRp: number,
	globalRank: number?,
	sourceLabel: string?,
	rpScale: number?
): (SeasonRankConfig.SeasonRankPersistenceState, MutationOutcome)
	local nextState = cloneState(state)
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local platFloor = SeasonRankConfig.GetPlatinumFloorRp(scale)
	local goldCap = SeasonRankConfig.GetGoldAutoCapRp(scale)

	local oldSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, globalRank, scale)
	local safeBonus = math.max(0, math.floor(bonusRp))
	if safeBonus <= 0 then
		return nextState, {
			changed = false,
			deltaRp = 0,
			oldDivisionId = oldSpec.Id,
			newDivisionId = oldSpec.Id,
			unlockedDivisions = {},
			shieldUsed = false,
			promoted = false,
			demoted = false,
		}
	end

	local targetRp = nextState.rp + safeBonus
	local clampedAtGold = false
	if nextState.rp < platFloor and targetRp > goldCap then
		targetRp = goldCap
		clampedAtGold = true
	end

	local appliedDelta = math.max(0, targetRp - nextState.rp)
	nextState.rp = targetRp

	local newSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, globalRank, scale)
	local promoted = newSpec.Order > oldSpec.Order
	if newSpec.HasDemotionShield and (promoted and oldSpec.TierIndex < newSpec.TierIndex) then
		nextState.shieldCharges = SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE
	elseif not newSpec.HasDemotionShield then
		nextState.shieldCharges = 0
	end

	updatePeakAndCareer(nextState, newSpec.Id)
	local unlocked: { string } = {}

	local label = sourceLabel or "Task Bonus"
	local feedbackKind = if promoted then "Promote" elseif clampedAtGold then "GoldCap" else "Gain"
	local feedbackMessage = if promoted
		then string.format("%s: Promoted to %s! (+%d RP)", label, newSpec.DisplayName, appliedDelta)
		elseif clampedAtGold then string.format(
			"%s capped at %s RP — land a Challenge catch for Platinum 1!",
			label,
			formatComma(goldCap)
		)
		else string.format("+%d RP (%s)", appliedDelta, label)

	return nextState, {
		changed = appliedDelta > 0 or #unlocked > 0,
		deltaRp = appliedDelta,
		oldDivisionId = oldSpec.Id,
		newDivisionId = newSpec.Id,
		feedbackKind = feedbackKind,
		feedbackMessage = feedbackMessage,
		unlockedDivisions = unlocked,
		shieldUsed = false,
		promoted = promoted,
		demoted = false,
	}
end

function SeasonRankService.ApplyChallengeMissToState(
	state: SeasonRankConfig.SeasonRankPersistenceState,
	isEscape: boolean,
	globalRank: number?,
	rpScale: number?
): (SeasonRankConfig.SeasonRankPersistenceState, MutationOutcome)
	local nextState = cloneState(state)
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local platFloor = SeasonRankConfig.GetPlatinumFloorRp(scale)
	local oldSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, globalRank, scale)

	-- Bronze, Silver, and Gold are 100% protected (0 RP loss, 0 demotions)
	if nextState.rp < platFloor then
		return nextState, {
			changed = false,
			deltaRp = 0,
			oldDivisionId = oldSpec.Id,
			newDivisionId = oldSpec.Id,
			unlockedDivisions = {},
			shieldUsed = false,
			promoted = false,
			demoted = false,
		}
	end

	nextState.missStreak = math.min(99, nextState.missStreak + 1)
	local penalty = SeasonRankConfig.ComputeChallengePenalty(oldSpec.TierId, isEscape, nextState.missStreak, scale)
	if penalty <= 0 then
		return nextState, {
			changed = true,
			deltaRp = 0,
			oldDivisionId = oldSpec.Id,
			newDivisionId = oldSpec.Id,
			unlockedDivisions = {},
			shieldUsed = false,
			promoted = false,
			demoted = false,
		}
	end

	local rawTargetRp = math.max(0, nextState.rp - penalty)
	local shieldUsed = false
	local oldFloor = SeasonRankConfig.GetScaledMinRp(oldSpec.Id, scale)

	-- Tier 1 Demotion Shield (Platinum 1, Diamond 1, Master 1 only; Legend & Netmaster have none)
	if oldSpec.HasDemotionShield and rawTargetRp < oldFloor then
		if nextState.shieldCharges > 0 then
			nextState.shieldCharges -= 1
			rawTargetRp = oldFloor
			shieldUsed = true
		end
	end

	local appliedDelta = rawTargetRp - nextState.rp
	nextState.rp = rawTargetRp

	local newSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, globalRank, scale)
	local demoted = newSpec.Order < oldSpec.Order

	if not newSpec.HasDemotionShield then
		nextState.shieldCharges = 0
	elseif demoted and newSpec.Id ~= oldSpec.Id then
		-- Dropping from Division 2 into Division 1 (not promoting from below) does not refill shields
		nextState.shieldCharges = math.min(nextState.shieldCharges, SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE)
	end

	local feedbackKind: string
	local feedbackMessage: string
	if shieldUsed then
		feedbackKind = "Shield"
		feedbackMessage = string.format(
			"Demotion Shield held %s! (%d/%d left)",
			oldSpec.DisplayName,
			nextState.shieldCharges,
			SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE
		)
	elseif demoted then
		feedbackKind = "Demote"
		feedbackMessage = string.format("Demoted to %s (%d RP)", newSpec.DisplayName, appliedDelta)
	else
		feedbackKind = "Loss"
		local streakNote = if nextState.missStreak >= 3
			then string.format(" • %dx miss streak", nextState.missStreak)
			else ""
		local kindNote = if isEscape then "Predator escaped" else "Challenge missed"
		feedbackMessage = string.format("%d RP (%s%s)", appliedDelta, kindNote, streakNote)
	end

	return nextState, {
		changed = true,
		deltaRp = appliedDelta,
		oldDivisionId = oldSpec.Id,
		newDivisionId = newSpec.Id,
		feedbackKind = feedbackKind,
		feedbackMessage = feedbackMessage,
		unlockedDivisions = {},
		shieldUsed = shieldUsed,
		promoted = false,
		demoted = demoted,
	}
end

function SeasonRankService.ApplyMonthlySoftResetToState(
	state: SeasonRankConfig.SeasonRankPersistenceState,
	newMonthKey: string,
	prevGlobalRank: number?,
	prevRpScale: number?,
	newRpScale: number?
): (SeasonRankConfig.SeasonRankPersistenceState, MutationOutcome)
	local nextState = cloneState(state)
	local oldKey = nextState.seasonKey
	local oldScale = if typeof(prevRpScale) == "number" and prevRpScale > 0
		then prevRpScale
		else SeasonRankConfig.ResolveSeasonRpScale(oldKey)
	local targetScale = if typeof(newRpScale) == "number" and newRpScale > 0
		then newRpScale
		else SeasonRankConfig.ResolveSeasonRpScale(newMonthKey)

	local monthsElapsed = math.max(1, SeasonRankConfig.MonthsBetween(oldKey, newMonthKey))
	local prevSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, prevGlobalRank, oldScale)

	-- Award Final Top 100 Netmaster Crown + 1M Coins if closing the immediately preceding month
	local awardedTop100 = false
	local crownCoins = 0
	if
		monthsElapsed == 1
		and prevSpec.Id == "Netmaster"
		and nextState.lastRewardedSeasonKey ~= oldKey
	then
		awardedTop100 = true
		crownCoins = SeasonRankConfig.NETMASTER_SEASON_REWARD.Coins
		nextState.lastRewardedSeasonKey = oldKey
		nextState.netmasterSeasons += 1
		updatePeakAndCareer(nextState, "Netmaster")
	end

	local prevFinalRp = nextState.rp
	local prevPeakId = nextState.peakDivisionId
	local targetDivId, targetRp = SeasonRankConfig.ComputeSoftResetTarget(prevSpec.Id, targetScale, monthsElapsed)
	local targetSpec = SeasonRankConfig.GetRankSpec(targetDivId)

	nextState.seasonKey = newMonthKey
	nextState.rp = targetRp
	nextState.peakDivisionId = targetSpec.Id
	nextState.missStreak = 0
	nextState.claimedDivisions = {}
	nextState.shieldCharges = if targetSpec.HasDemotionShield then SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE else 0
	nextState.pendingResetRecap = {
		prevSeasonKey = oldKey,
		prevPeakDivisionId = prevPeakId,
		prevFinalRp = prevFinalRp,
		prevGlobalRank = if awardedTop100 then prevGlobalRank else nil,
		newSeasonKey = newMonthKey,
		newStartDivisionId = targetSpec.Id,
		newStartRp = targetRp,
		newRpScale = targetScale,
		awardedNetmasterCrown = awardedTop100,
		crownCoinsAwarded = crownCoins,
	}

	return nextState, {
		changed = true,
		deltaRp = targetRp - prevFinalRp,
		oldDivisionId = prevSpec.Id,
		newDivisionId = targetSpec.Id,
		feedbackKind = if awardedTop100 then "Top100Reward" else "SoftReset",
		feedbackMessage = if awardedTop100
			then string.format(
				"Season %s Top 100 Netmaster (#%d)! Crown & %s C awarded. New Season starts at %s.",
				oldKey,
				prevGlobalRank or 1,
				formatComma(crownCoins),
				targetSpec.DisplayName
			)
			else string.format(
				"New Season (%s): soft reset to %s (%s RP).",
				newMonthKey,
				targetSpec.DisplayName,
				formatComma(targetRp)
			),
		unlockedDivisions = {},
		shieldUsed = false,
		promoted = false,
		demoted = targetSpec.Order < prevSpec.Order,
		awardedPrevTop100 = awardedTop100,
	}
end

-- =========================================================================
-- OrderedDataStore Sync & Top-100 Polling (Throttled Budget)
-- =========================================================================

local function resolveDisplayName(userId: number): string
	local cached = nameCache[userId]
	if cached then
		return cached
	end
	local online = Players:GetPlayerByUserId(userId)
	if online then
		local display = if online.DisplayName ~= "" then online.DisplayName else online.Name
		nameCache[userId] = display
		return display
	end
	local ok, name = pcall(function()
		return Players:GetNameFromUserIdAsync(userId)
	end)
	if ok and typeof(name) == "string" and name ~= "" then
		nameCache[userId] = name
		return name
	end
	return "Angler #" .. tostring(userId)
end

local function pushOrderedScore(userId: number, rp: number, force: boolean): boolean
	if rp <= 0 then
		dirtyOrderedScores[userId] = nil
		return false
	end
	if orderedMemoryOnly or DataStorePersistenceService.IsMemoryOnly() then
		orderedMemoryOnly = true
		dirtyOrderedScores[userId] = nil
		lastOrderedPushAt[userId] = os.clock()
		return true
	end
	local nowClock = os.clock()
	if not force and (nowClock - (lastOrderedPushAt[userId] or 0)) < SeasonRankConfig.AUTOSAVE_PUSH_MIN_INTERVAL_SECONDS then
		return false
	end
	local store = ensureOrderedStore(activeSeasonKey)
	if not store then
		return false
	end

	local key = tostring(userId)
	local intRp = math.max(1, math.floor(rp))
	for attempt = 1, #RETRY_DELAYS do
		local ok, err = pcall(function()
			store:SetAsync(key, intRp)
		end)
		if ok then
			dirtyOrderedScores[userId] = nil
			lastOrderedPushAt[userId] = os.clock()
			return true
		end
		local errText = tostring(err)
		if isStudioApiDisabledError(errText) then
			enableOrderedMemoryOnly()
			dirtyOrderedScores[userId] = nil
			return true
		end
		if attempt < #RETRY_DELAYS then
			task.wait(RETRY_DELAYS[attempt])
		else
			warn(string.format("[SeasonRankService] OrderedDataStore SetAsync failed for %s: %s", key, errText))
		end
	end
	return false
end

local function loadPreviousMonthTop100(prevMonthKey: string): { [number]: number }
	if prevMonthSettlementLoaded[prevMonthKey] then
		return prevMonthSettlementCache[prevMonthKey] or {}
	end
	prevMonthSettlementLoaded[prevMonthKey] = true
	local map: { [number]: number } = {}
	prevMonthSettlementCache[prevMonthKey] = map

	if orderedMemoryOnly or DataStorePersistenceService.IsMemoryOnly() then
		return map
	end

	local prevScale = SeasonRankConfig.ResolveSeasonRpScale(prevMonthKey)
	local prevNetmasterMin = SeasonRankConfig.GetNetmasterMinRp(prevScale)

	local storeName = SeasonRankConfig.ORDERED_STORE_PREFIX .. prevMonthKey
	local okStore, prevStore = pcall(function()
		return DataStoreService:GetOrderedDataStore(storeName)
	end)
	if not okStore or not prevStore then
		if isStudioApiDisabledError(tostring(prevStore)) then
			enableOrderedMemoryOnly()
		end
		return map
	end

	local okPages, pages = pcall(function()
		return (prevStore :: OrderedDataStore):GetSortedAsync(false, SeasonRankConfig.NETMASTER_TOP_COUNT)
	end)
	if not okPages or not pages then
		if isStudioApiDisabledError(tostring(pages)) then
			enableOrderedMemoryOnly()
		end
		return map
	end

	local okPage, page = pcall(function()
		return (pages :: DataStorePages):GetCurrentPage()
	end)
	if okPage and typeof(page) == "table" then
		for idx, item in ipairs(page) do
			local uid = tonumber(item.key)
			local val = tonumber(item.value)
			if uid and val and val >= prevNetmasterMin then
				map[uid] = idx
			end
		end
	end
	return map
end

local function buildStatePayload(player: Player, state: SeasonRankConfig.SeasonRankPersistenceState): { [string]: any }
	local scale = getCurrentRpScale()
	local theme = SeasonThemesConfig.Get(state.seasonKey)
	local platFloor = SeasonRankConfig.GetPlatinumFloorRp(scale)
	local goldCap = SeasonRankConfig.GetGoldAutoCapRp(scale)
	local netmasterMin = SeasonRankConfig.GetNetmasterMinRp(scale)

	local gRank = globalRankByUserId[player.UserId]
	local spec = SeasonRankConfig.ResolveRankFromRp(state.rp, gRank, scale)
	local minRankRp = SeasonRankConfig.GetScaledMinRp(spec.Id, scale)
	local nextRp: number? = if spec.Id == "Netmaster"
		then nil
		elseif spec.Id == "Legend4" then math.max(netmasterMin, cachedLeaderboard.cutoffRp)
		elseif spec.NextRankId then SeasonRankConfig.GetScaledMinRp(spec.NextRankId, scale)
		else nil

	local isAutoOn = playerAutoCastMode[player] == true
	local isAutoFrozen = isAutoOn and state.rp >= platFloor
	local isGoldClamped = state.rp == goldCap

	local recapPayload: { [string]: any }? = nil
	if state.pendingResetRecap then
		local r = state.pendingResetRecap
		recapPayload = {
			prevSeasonKey = r.prevSeasonKey,
			prevSeasonName = SeasonThemesConfig.Get(r.prevSeasonKey).SeasonName,
			prevPeakDivisionId = r.prevPeakDivisionId,
			prevPeakDivisionName = SeasonRankConfig.GetRankSpec(r.prevPeakDivisionId).DisplayName,
			prevFinalRp = r.prevFinalRp,
			prevGlobalRank = r.prevGlobalRank,
			newSeasonKey = r.newSeasonKey,
			newSeasonName = SeasonThemesConfig.Get(r.newSeasonKey).SeasonName,
			newStartDivisionId = r.newStartDivisionId,
			newStartDivisionName = SeasonRankConfig.GetRankSpec(r.newStartDivisionId).DisplayName,
			newStartRp = r.newStartRp,
			newRpScale = r.newRpScale,
			awardedNetmasterCrown = r.awardedNetmasterCrown,
			crownCoinsAwarded = r.crownCoinsAwarded,
		}
	end

	return {
		seasonKey = state.seasonKey,
		seasonName = theme.SeasonName,
		seasonBadgeLabel = theme.BadgeLabel,
		seasonCrownLabel = theme.CrownLabel,
		rpScale = scale,
		rp = state.rp,
		divisionId = spec.Id,
		rankId = spec.Id, -- compatibility alias
		tierId = spec.TierId,
		division = spec.Division,
		displayName = spec.DisplayName,
		colorRGB = { math.round(spec.Color.R * 255), math.round(spec.Color.G * 255), math.round(spec.Color.B * 255) },
		minRankRp = minRankRp,
		nextRankRp = nextRp,
		goldCapRp = goldCap,
		platinumFloorRp = platFloor,
		netmasterMinRp = netmasterMin,
		tierThresholds = SeasonRankConfig.BuildTierThresholdsSummary(scale),
		peakDivisionId = state.peakDivisionId,
		peakDivisionName = SeasonRankConfig.GetRankSpec(state.peakDivisionId).DisplayName,
		careerBestDivisionId = state.careerBestDivisionId,
		careerBestDivisionName = SeasonRankConfig.GetRankSpec(state.careerBestDivisionId).DisplayName,
		netmasterSeasons = state.netmasterSeasons,
		missStreak = state.missStreak,
		shieldCharges = state.shieldCharges,
		maxShieldCharges = if spec.HasDemotionShield then SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE else 0,
		isAutoFrozen = isAutoFrozen,
		isGoldClamped = isGoldClamped,
		globalRank = gRank,
		top100CutoffRp = cachedLeaderboard.cutoffRp,
		claimedDivisions = table.clone(state.claimedDivisions),
		pendingResetRecap = recapPayload,
	}
end

local function emitState(player: Player, state: SeasonRankConfig.SeasonRankPersistenceState)
	if not remotes then
		return
	end
	local payload = buildStatePayload(player, state)
	player:SetAttribute("SeasonRankId", payload.divisionId)
	player:SetAttribute("SeasonRankRp", payload.rp)
	remotes.SeasonRankStateChanged:FireClient(player, payload)
end

local function emitFeedback(
	player: Player,
	kind: string,
	deltaRp: number,
	newRp: number,
	rankName: string,
	message: string,
	reason: string?
)
	if not remotes then
		return
	end
	remotes.SeasonRankFeedback:FireClient(player, {
		kind = kind,
		deltaRp = deltaRp,
		newRp = newRp,
		rankName = rankName,
		message = message,
		reason = reason,
	})
end

local function grantDivisionRewardsBatch(
	player: Player,
	divisionIds: { string },
	newRp: number,
	rankName: string
): boolean
	if #divisionIds == 0 then
		return false
	end

	local totalCoins = 0
	local totalBaitMap: { [string]: number } = {}
	local allCosmetics: { string } = {}
	local seenCosmetic: { [string]: boolean } = {}
	local highestDivName = ""

	for _, divId in ipairs(divisionIds) do
		local reward = SeasonRankConfig.DIVISION_REWARDS[divId]
		if reward then
			totalCoins += reward.Coins
			for _, grant in ipairs(reward.Baits) do
				totalBaitMap[grant.baitId] = (totalBaitMap[grant.baitId] or 0) + grant.charges
			end
			for _, cid in ipairs(reward.CosmeticIds) do
				if not seenCosmetic[cid] then
					seenCosmetic[cid] = true
					table.insert(allCosmetics, cid)
				end
			end
			highestDivName = reward.DisplayName
		end
	end

	local baitGrants: { SeasonRankConfig.BaitGrant } = {}
	for baitId, charges in pairs(totalBaitMap) do
		table.insert(baitGrants, { baitId = baitId, charges = charges })
	end

	if not PlayerInventoryService.GrantSeasonMilestoneRewards(player, totalCoins, baitGrants, allCosmetics) then
		return false
	end

	if #divisionIds == 1 then
		local single = SeasonRankConfig.DIVISION_REWARDS[divisionIds[1]]
		if single then
			local extraNote = if #allCosmetics > 0 then " + Cosmetic" elseif #baitGrants > 0 then " + Bait" else ""
			emitFeedback(
				player,
				"Milestone",
				0,
				newRp,
				rankName,
				string.format("%s Reward: +%s C%s!", single.DisplayName, formatComma(totalCoins), extraNote),
				"DivisionMilestone"
			)
		end
	else
		emitFeedback(
			player,
			"Milestone",
			0,
			newRp,
			rankName,
			string.format(
				"Unlocked %d division rewards (up to %s): +%s C!",
				#divisionIds,
				highestDivName,
				formatComma(totalCoins)
			),
			"VeteranBackfill"
		)
	end
	return true
end

-- Commit claim markers and inventory together in the loaded profile without yielding.
local function grantClaimableDivisions(
	player: Player,
	state: SeasonRankConfig.SeasonRankPersistenceState,
	divisionIds: { string }
): SeasonRankConfig.SeasonRankPersistenceState?
	if not PlayerInventoryService.IsProfileLoaded(player) then
		return nil
	end
	local nextState = cloneState(state)
	local eligible: { string } = {}
	for _, id in ipairs(divisionIds) do
		if SeasonRankConfig.IsDivisionRewardClaimable(id, nextState.peakDivisionId, nextState.claimedDivisions) then
			nextState.claimedDivisions[id] = true
			table.insert(eligible, id)
		end
	end
	if #eligible == 0 then
		return state
	end
	if not PlayerInventoryService.SetSeasonRankState(player, nextState) then
		return nil
	end
	local rankName = SeasonRankConfig.GetRankSpec(nextState.peakDivisionId).DisplayName
	if not grantDivisionRewardsBatch(player, eligible, nextState.rp, rankName) then
		PlayerInventoryService.SetSeasonRankState(player, state)
		return nil
	end
	return nextState
end

local function rollSeasonForPlayer(player: Player): SeasonRankConfig.SeasonRankPersistenceState?
	local state = PlayerInventoryService.GetSeasonRankState(player)
	if not state then
		return nil
	end

	local currentMonthKey = activeSeasonKey
	if state.seasonKey == currentMonthKey then
		return state
	end

	local prevMonthKey = SeasonRankConfig.GetPreviousMonthKey(currentMonthKey)
	local prevScale = SeasonRankConfig.ResolveSeasonRpScale(state.seasonKey)
	local prevNetmasterMin = SeasonRankConfig.GetNetmasterMinRp(prevScale)
	local prevRank: number? = nil
	if state.seasonKey == prevMonthKey and state.rp >= prevNetmasterMin then
		local prevTopMap = loadPreviousMonthTop100(prevMonthKey)
		prevRank = prevTopMap[player.UserId]
	end

	-- Settle all earned, unclaimed division rewards before clearing the season ledger.
	local settled = grantClaimableDivisions(player, state, SeasonRankConfig.REWARD_DIVISION_ORDER)
	if not settled then
		return nil
	end
	state = settled

	local resetState, outcome = SeasonRankService.ApplyMonthlySoftResetToState(
		state,
		currentMonthKey,
		prevRank,
		prevScale,
		getCurrentRpScale()
	)
	PlayerInventoryService.SetSeasonRankState(player, resetState)

	if outcome.awardedPrevTop100 then
		local nm = SeasonRankConfig.NETMASTER_SEASON_REWARD
		PlayerInventoryService.GrantSeasonMilestoneRewards(player, nm.Coins, nm.Baits, nm.CosmeticIds)
	end

	if resetState.rp > 0 then
		dirtyOrderedScores[player.UserId] = resetState.rp
	end

	emitState(player, resetState)
	if outcome.feedbackKind and outcome.feedbackMessage then
		emitFeedback(
			player,
			outcome.feedbackKind,
			outcome.deltaRp,
			resetState.rp,
			SeasonRankConfig.GetRankSpec(outcome.newDivisionId).DisplayName,
			outcome.feedbackMessage,
			"MonthlyReset"
		)
	end

	return resetState
end

-- A rollover can yield while reading the previous leaderboard. Serialize it per player.
local function ensureSeasonCurrentForPlayer(player: Player): SeasonRankConfig.SeasonRankPersistenceState?
	if rolloverInProgress[player] then
		return nil
	end
	local state = PlayerInventoryService.GetSeasonRankState(player)
	if not state or state.seasonKey == activeSeasonKey then
		return state
	end
	if claimInProgress[player] then
		return nil
	end
	rolloverInProgress[player] = true
	local ok, result = pcall(rollSeasonForPlayer, player)
	rolloverInProgress[player] = nil
	if not ok then
		warn("[SeasonRankService] Rollover failed:", result)
		return nil
	end
	return result
end

-- Pure merge helper: combines OrderedDataStore standings with live connected-server RP
-- so all Top 100 leaders (> 0 RP, any division from Bronze 1 to Netmaster) show immediately.
function SeasonRankService.BuildMergedLeaderboard(
	orderedEntries: { LeaderboardEntry },
	liveEntries: { LeaderboardEntry },
	maxCount: number?
): ({ LeaderboardEntry }, { [number]: number })
	local limit = if typeof(maxCount) == "number" and maxCount >= 1
		then math.floor(maxCount)
		else SeasonRankConfig.NETMASTER_TOP_COUNT

	local byUserId: { [number]: LeaderboardEntry } = {}
	for _, row in ipairs(orderedEntries) do
		local uid = row.userId
		local rp = if typeof(row.rp) == "number" then math.floor(row.rp) else 0
		if typeof(uid) == "number" and rp > 0 then
			byUserId[uid] = {
				rank = 0,
				userId = uid,
				displayName = if typeof(row.displayName) == "string" and row.displayName ~= ""
					then row.displayName
					else ("Angler #" .. tostring(uid)),
				rp = rp,
			}
		end
	end

	-- Live connected players override stale OrderedDataStore values (including drops to 0 RP)
	for _, row in ipairs(liveEntries) do
		local uid = row.userId
		local rp = if typeof(row.rp) == "number" then math.floor(row.rp) else 0
		if typeof(uid) == "number" then
			if rp > 0 then
				byUserId[uid] = {
					rank = 0,
					userId = uid,
					displayName = if typeof(row.displayName) == "string" and row.displayName ~= ""
						then row.displayName
						else ("Angler #" .. tostring(uid)),
					rp = rp,
				}
			else
				byUserId[uid] = nil
			end
		end
	end

	local merged: { LeaderboardEntry } = {}
	for _, entry in pairs(byUserId) do
		table.insert(merged, entry)
	end

	table.sort(merged, function(a, b)
		if a.rp ~= b.rp then
			return a.rp > b.rp
		end
		return a.userId < b.userId
	end)

	local entries: { LeaderboardEntry } = {}
	local rankMap: { [number]: number } = {}
	local take = math.min(limit, #merged)
	for i = 1, take do
		local row = merged[i]
		row.rank = i
		table.insert(entries, row)
		rankMap[row.userId] = i
	end

	return entries, rankMap
end

local function rebuildMergedLeaderboard(broadcastAll: boolean, syncAffectedPlayers: boolean?, skipPlayer: Player?)
	local monthKey = activeSeasonKey
	local scale = getCurrentRpScale()
	local netmasterMin = SeasonRankConfig.GetNetmasterMinRp(scale)

	local liveEntries: { LeaderboardEntry } = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		local st = PlayerInventoryService.GetSeasonRankState(plr)
		if st and st.seasonKey == monthKey then
			table.insert(liveEntries, {
				rank = 0,
				userId = plr.UserId,
				displayName = if plr.DisplayName ~= "" then plr.DisplayName else plr.Name,
				rp = math.max(0, math.floor(st.rp)),
			})
		end
	end

	local entries, newRankMap = SeasonRankService.BuildMergedLeaderboard(
		orderedStoreSnapshot,
		liveEntries,
		SeasonRankConfig.NETMASTER_TOP_COUNT
	)

	local cutoffRp = netmasterMin
	if #entries >= SeasonRankConfig.NETMASTER_TOP_COUNT then
		cutoffRp = math.max(netmasterMin, entries[SeasonRankConfig.NETMASTER_TOP_COUNT].rp)
	end

	local prevRankMap = globalRankByUserId
	cachedLeaderboard = {
		seasonKey = monthKey,
		updatedAt = os.time(),
		cutoffRp = cutoffRp,
		entries = entries,
	}
	globalRankByUserId = newRankMap

	if broadcastAll and remotes then
		remotes.SeasonRankLeaderboardUpdated:FireAllClients(cachedLeaderboard)
	end

	if syncAffectedPlayers ~= false then
		for _, plr in ipairs(Players:GetPlayers()) do
			local st = PlayerInventoryService.GetSeasonRankState(plr)
			if st and st.seasonKey == monthKey then
				local oldRank = prevRankMap[plr.UserId]
				local newRank = newRankMap[plr.UserId]
				local isNetmasterEligible = st.rp >= netmasterMin
				if isNetmasterEligible and newRank then
					updatePeakAndCareer(st, "Netmaster")
					PlayerInventoryService.SetSeasonRankState(plr, st)
				end
				if plr ~= skipPlayer and (oldRank ~= newRank or isNetmasterEligible) then
					emitState(plr, st)
				end
			end
		end
	end
end

local function refreshGlobalLeaderboard()
	local monthKey = SeasonRankConfig.GetUtcMonthKey()
	local monthRolledOver = false
	if monthKey ~= activeSeasonKey then
		activeSeasonKey = monthKey
		activeRpScale = SeasonRankConfig.ResolveSeasonRpScale(monthKey)
		activeOrderedStore = nil
		orderedStoreSnapshot = {}
		globalRankByUserId = {}
		dirtyOrderedScores = {}
		monthRolledOver = true
	end

	-- Live 00:00 UTC rollover for connected players
	if monthRolledOver then
		for _, plr in ipairs(Players:GetPlayers()) do
			ensureSeasonCurrentForPlayer(plr)
		end
	end

	if orderedMemoryOnly or DataStorePersistenceService.IsMemoryOnly() then
		orderedMemoryOnly = true
		orderedStoreSnapshot = {}
	else
		local store = ensureOrderedStore(monthKey)
		if store then
			lastOrderedPollAt = os.clock()
			local okPages, pages = pcall(function()
				return store:GetSortedAsync(false, SeasonRankConfig.NETMASTER_TOP_COUNT)
			end)
			if okPages and pages then
				local okPage, page = pcall(function()
					return (pages :: DataStorePages):GetCurrentPage()
				end)
				if okPage and typeof(page) == "table" then
					local fetched: { LeaderboardEntry } = {}
					for idx, item in ipairs(page) do
						local uid = tonumber(item.key)
						local val = tonumber(item.value)
						if uid and val and val > 0 then
							table.insert(fetched, {
								rank = idx,
								userId = uid,
								displayName = resolveDisplayName(uid),
								rp = math.floor(val),
							})
						end
					end
					orderedStoreSnapshot = fetched
				end
			elseif not okPages and isStudioApiDisabledError(tostring(pages)) then
				enableOrderedMemoryOnly()
				orderedStoreSnapshot = {}
			end
		end
	end

	rebuildMergedLeaderboard(true, true)
end

-- =========================================================================
-- Public Gameplay Notification APIs
-- =========================================================================

function SeasonRankService.SetPlayerAutoCastState(player: Player, enabled: boolean)
	local nextFlag = enabled == true
	if playerAutoCastMode[player] == nextFlag then
		return
	end
	playerAutoCastMode[player] = nextFlag
	local state = PlayerInventoryService.GetSeasonRankState(player)
	if state then
		emitState(player, state)
		local platFloor = SeasonRankConfig.GetPlatinumFloorRp(getCurrentRpScale())
		if nextFlag and state.rp >= platFloor then
			local now = os.clock()
			if now - (lastAutoFrozenToastAt[player] or 0) >= 8 then
				lastAutoFrozenToastAt[player] = now
				local spec = SeasonRankConfig.ResolveRankFromRp(state.rp, globalRankByUserId[player.UserId], getCurrentRpScale())
				emitFeedback(
					player,
					"AutoFrozen",
					0,
					state.rp,
					spec.DisplayName,
					"Auto Mode enabled: Rank RP is frozen at Platinum+",
					"AutoToggle"
				)
			end
		end
	end
end

function SeasonRankService.NotifyHaulCompleted(
	player: Player,
	catches: { SeasonRankConfig.HaulCatchInput },
	ctx: SeasonRankConfig.HaulRpContext
)
	if not initialized or isShuttingDown then
		return
	end
	local state = ensureSeasonCurrentForPlayer(player)
	if not state then
		return
	end

	local scale = getCurrentRpScale()
	local gRank = globalRankByUserId[player.UserId]
	local nextState, outcome = SeasonRankService.ApplyHaulToState(state, catches, ctx, gRank, scale)

	if outcome.feedbackKind == "AutoFrozen" then
		if outcome.changed then
			PlayerInventoryService.SetSeasonRankState(player, nextState)
			emitState(player, nextState)
		end
			local now = os.clock()
			if now - (lastAutoFrozenToastAt[player] or 0) >= 25 then
				lastAutoFrozenToastAt[player] = now
				emitFeedback(
					player,
					"AutoFrozen",
					0,
					state.rp,
					SeasonRankConfig.GetRankSpec(outcome.newDivisionId).DisplayName,
					outcome.feedbackMessage or "Auto Mode: Rank RP frozen at Platinum+",
					"AutoHaul"
				)
			end
		return
	end

	if not outcome.changed then
		return
	end

	PlayerInventoryService.SetSeasonRankState(player, nextState)
	if outcome.deltaRp ~= 0 then
		dirtyOrderedScores[player.UserId] = nextState.rp
		rebuildMergedLeaderboard(true, true, player)
	end

	emitState(player, nextState)

	if outcome.feedbackKind and outcome.feedbackMessage then
		local shouldEmit = true
		if outcome.feedbackKind == "GoldCap" then
			local now = os.clock()
			if now - (lastGoldClampToastAt[player] or 0) < 12 then
				shouldEmit = false
			else
				lastGoldClampToastAt[player] = now
			end
		end
		if shouldEmit then
			emitFeedback(
				player,
				outcome.feedbackKind,
				outcome.deltaRp,
				nextState.rp,
				SeasonRankConfig.GetRankSpec(outcome.newDivisionId).DisplayName,
				outcome.feedbackMessage,
				"Haul"
			)
		end
	end

end

function SeasonRankService.NotifyChallengeMiss(player: Player, isEscape: boolean, reason: string?)
	if not initialized or isShuttingDown then
		return
	end
	-- Zero-penalty safe list guards (never penalize disconnects, PhotoMode, BoatDespawned, etc.)
	if
		reason == "BoatDespawned"
		or reason == "PhotoMode"
		or reason == "FastTravel"
		or reason == "TeleportShop"
		or reason == "Died"
		or reason == "CharacterRemoving"
		or reason == "NetSwapped"
		or reason == "ServerShutdown"
	then
		return
	end

	local state = ensureSeasonCurrentForPlayer(player)
	if not state then
		return
	end

	local scale = getCurrentRpScale()
	local gRank = globalRankByUserId[player.UserId]
	local nextState, outcome = SeasonRankService.ApplyChallengeMissToState(state, isEscape, gRank, scale)
	if not outcome.changed then
		return
	end

	PlayerInventoryService.SetSeasonRankState(player, nextState)
	if outcome.deltaRp ~= 0 then
		dirtyOrderedScores[player.UserId] = nextState.rp
		rebuildMergedLeaderboard(true, true, player)
	end

	emitState(player, nextState)
	if outcome.feedbackKind and outcome.feedbackMessage then
		emitFeedback(
			player,
			outcome.feedbackKind,
			outcome.deltaRp,
			nextState.rp,
			SeasonRankConfig.GetRankSpec(outcome.newDivisionId).DisplayName,
			outcome.feedbackMessage,
			reason or (if isEscape then "EscapeMiss" else "ChallengeMiss")
		)
	end
end

function SeasonRankService.NotifyTaskCompleted(player: Player, kind: "Daily" | "Weekly", isAllBonus: boolean)
	if not initialized or isShuttingDown then
		return
	end
	local state = ensureSeasonCurrentForPlayer(player)
	if not state then
		return
	end

	local scale = getCurrentRpScale()
	local bonusRp = SeasonRankConfig.ComputeTaskBonusRp(kind, isAllBonus, scale)
	local label = if kind == "Weekly"
		then (if isAllBonus then "Weekly 3/3 Bonus" else "Weekly Task")
		else (if isAllBonus then "Daily 3/3 Bonus" else "Daily Task")

	local gRank = globalRankByUserId[player.UserId]
	local nextState, outcome = SeasonRankService.ApplyTaskBonusToState(state, bonusRp, gRank, label, scale)
	if not outcome.changed then
		return
	end

	PlayerInventoryService.SetSeasonRankState(player, nextState)
	if outcome.deltaRp ~= 0 then
		dirtyOrderedScores[player.UserId] = nextState.rp
		rebuildMergedLeaderboard(true, true, player)
	end

	emitState(player, nextState)
	if outcome.feedbackKind and outcome.feedbackMessage then
		emitFeedback(
			player,
			outcome.feedbackKind,
			outcome.deltaRp,
			nextState.rp,
			SeasonRankConfig.GetRankSpec(outcome.newDivisionId).DisplayName,
			outcome.feedbackMessage,
			kind .. "Task"
		)
	end

end

-- =========================================================================
-- Studio-Only Debug Commands (/rank add|set|miss|reset|scale|status)
-- =========================================================================

local function runStudioRankCommand(player: Player, rawArgs: { string }): (boolean, string)
	if not RunService:IsStudio() then
		return false, "STUDIO_ONLY"
	end
	local state = ensureSeasonCurrentForPlayer(player)
	if not state then
		return false, "Profile not loaded yet."
	end

	local sub = string.lower(rawArgs[1] or "status")
	local scale = getCurrentRpScale()
	local gRank = globalRankByUserId[player.UserId]

	if sub == "status" then
		local spec = SeasonRankConfig.ResolveRankFromRp(state.rp, gRank, scale)
		local claimedCount = 0
		for _ in pairs(state.claimedDivisions) do
			claimedCount += 1
		end
		local msg = string.format(
			"[Rank] %s (%s RP) • scale=%.2fx • shields=%d • missStreak=%d • NM=%d • claimed=%d",
			spec.DisplayName,
			formatComma(state.rp),
			scale,
			state.shieldCharges,
			state.missStreak,
			state.netmasterSeasons,
			claimedCount
		)
		print("[SeasonRankDebug]", msg)
		emitFeedback(player, "Gain", 0, state.rp, spec.DisplayName, msg, "DebugStatus")
		return true, msg
	elseif sub == "add" then
		local delta = tonumber(rawArgs[2])
		if not delta or delta ~= delta or math.abs(delta) == math.huge then
			return false, "Usage: /rank add <amount>"
		end
		local nextState = cloneState(state)
		local oldSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, gRank, scale)
		nextState.rp = math.max(0, math.floor(nextState.rp + delta))
		local newSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, gRank, scale)
		if newSpec.HasDemotionShield and newSpec.TierIndex > oldSpec.TierIndex then
			nextState.shieldCharges = SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE
		elseif not newSpec.HasDemotionShield then
			nextState.shieldCharges = 0
		end
		updatePeakAndCareer(nextState, newSpec.Id)
		PlayerInventoryService.SetSeasonRankState(player, nextState)
		if nextState.rp > 0 then
			dirtyOrderedScores[player.UserId] = nextState.rp
		end
		rebuildMergedLeaderboard(true, true, player)
		emitState(player, nextState)
		local msg = string.format("Debug RP %+d -> %s (%s RP)", math.floor(delta), newSpec.DisplayName, formatComma(nextState.rp))
		emitFeedback(player, if delta >= 0 then "Gain" else "Loss", math.floor(delta), nextState.rp, newSpec.DisplayName, msg, "DebugAdd")
		return true, msg
	elseif sub == "set" then
		local targetRp = tonumber(rawArgs[2])
		if not targetRp or targetRp ~= targetRp or math.abs(targetRp) == math.huge then
			return false, "Usage: /rank set <rp>"
		end
		local nextState = cloneState(state)
		nextState.rp = math.max(0, math.floor(targetRp))
		local newSpec = SeasonRankConfig.ResolveRankFromRp(nextState.rp, gRank, scale)
		nextState.shieldCharges = if newSpec.HasDemotionShield then SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE else 0
		updatePeakAndCareer(nextState, newSpec.Id)
		PlayerInventoryService.SetSeasonRankState(player, nextState)
		if nextState.rp > 0 then
			dirtyOrderedScores[player.UserId] = nextState.rp
		end
		rebuildMergedLeaderboard(true, true, player)
		emitState(player, nextState)
		local msg = string.format("Debug set -> %s (%s RP)", newSpec.DisplayName, formatComma(nextState.rp))
		emitFeedback(player, "Gain", 0, nextState.rp, newSpec.DisplayName, msg, "DebugSet")
		return true, msg
	elseif sub == "miss" then
		local isEscape = string.lower(rawArgs[2] or "") == "escape"
		SeasonRankService.NotifyChallengeMiss(player, isEscape, "DebugMiss")
		return true, "Simulated Challenge " .. (if isEscape then "Escape Miss" else "Standard Miss")
	elseif sub == "reset" then
		local months = math.max(1, math.floor(tonumber(rawArgs[2]) or 1))
		local forceTop100 = string.lower(rawArgs[3] or "") == "top100" or string.lower(rawArgs[2] or "") == "top100"
		local simPrevKey = activeSeasonKey
		for _ = 1, months do
			simPrevKey = SeasonRankConfig.GetPreviousMonthKey(simPrevKey)
		end
		local simState = cloneState(state)
		simState.seasonKey = simPrevKey
		simState.lastRewardedSeasonKey = nil
		local simPrevGlobalRank: number? = if forceTop100 then 1 else nil
		if forceTop100 then
			simState.rp = math.max(simState.rp, SeasonRankConfig.GetNetmasterMinRp(scale))
		end
		local resetState, outcome = SeasonRankService.ApplyMonthlySoftResetToState(
			simState,
			activeSeasonKey,
			simPrevGlobalRank,
			scale,
			scale
		)
		PlayerInventoryService.SetSeasonRankState(player, resetState)
		if outcome.awardedPrevTop100 then
			local nm = SeasonRankConfig.NETMASTER_SEASON_REWARD
			PlayerInventoryService.GrantSeasonMilestoneRewards(player, nm.Coins, nm.Baits, nm.CosmeticIds)
		end
		emitState(player, resetState)
		if outcome.feedbackKind and outcome.feedbackMessage then
			emitFeedback(
				player,
				outcome.feedbackKind,
				outcome.deltaRp,
				resetState.rp,
				SeasonRankConfig.GetRankSpec(outcome.newDivisionId).DisplayName,
				outcome.feedbackMessage,
				"DebugReset"
			)
		end
		return true, outcome.feedbackMessage or "Simulated monthly reset."
	elseif sub == "scale" then
		local mult = tonumber(rawArgs[2])
		if not mult or mult ~= mult or mult <= 0 or mult > 10 then
			studioScaleOverride = nil
			emitState(player, state)
			return true, string.format("Cleared studio rpScale override (now %.2fx).", getCurrentRpScale())
		end
		studioScaleOverride = mult
		emitState(player, state)
		local msg = string.format("Studio rpScale override set to %.2fx.", mult)
		emitFeedback(player, "Gain", 0, state.rp, SeasonRankConfig.ResolveRankFromRp(state.rp, gRank, mult).DisplayName, msg, "DebugScale")
		return true, msg
	end

	return false, "Usage: /rank add <n> | set <rp> | miss [escape] | reset [months] [top100] | scale <mult> | status"
end

local function bindStudioChatCommands(player: Player)
	if not RunService:IsStudio() then
		return
	end
	if studioChattedConns[player] then
		studioChattedConns[player]:Disconnect()
	end
	studioChattedConns[player] = player.Chatted:Connect(function(message: string)
		if string.sub(message, 1, 5) ~= "/rank" then
			return
		end
		local tokens: { string } = {}
		for tok in string.gmatch(message, "%S+") do
			table.insert(tokens, tok)
		end
		if string.lower(tokens[1] or "") ~= "/rank" then
			return
		end
		table.remove(tokens, 1)
		local ok, msg = runStudioRankCommand(player, tokens)
		if not ok then
			warn("[SeasonRankDebug]", msg)
		end
	end)
end

-- =========================================================================
-- Lifecycle & Wiring
-- =========================================================================

local function onRequestSeasonRankSync(player: Player)
	local now = os.clock()
	if (now - (lastSyncRequestAt[player] or 0)) < SeasonRankConfig.SYNC_DEBOUNCE_SECONDS then
		return
	end
	lastSyncRequestAt[player] = now

	local state = ensureSeasonCurrentForPlayer(player)
	if not orderedMemoryOnly and #orderedStoreSnapshot == 0 and (now - lastOrderedPollAt) >= 15 then
		pcall(refreshGlobalLeaderboard)
	else
		rebuildMergedLeaderboard(false, false)
	end
	if state then
		emitState(player, state)
	end
	if remotes then
		remotes.SeasonRankLeaderboardUpdated:FireClient(player, cachedLeaderboard)
	end
end

local function onRequestSeasonRankRewardClaim(player: Player, divisionId: any)
	local now = os.clock()
	if now - (lastClaimAt[player] or -math.huge) < 0.5 then
		return
	end
	lastClaimAt[player] = now
	if isShuttingDown or claimInProgress[player] or rolloverInProgress[player]
		or not PlayerInventoryService.IsProfileLoaded(player)
		or typeof(divisionId) ~= "string" or #divisionId > 32 then
		return
	end
	local state = PlayerInventoryService.GetSeasonRankState(player)
	if not state or state.seasonKey ~= activeSeasonKey
		or state.seasonKey ~= SeasonRankConfig.GetUtcMonthKey()
		or not SeasonRankConfig.IsDivisionRewardClaimable(divisionId, state.peakDivisionId, state.claimedDivisions) then
		return
	end
	claimInProgress[player] = true
	local ok, result = pcall(grantClaimableDivisions, player, state, { divisionId })
	claimInProgress[player] = nil
	if not ok then
		warn("[SeasonRankService] Reward claim failed:", result)
	elseif result then
		emitState(player, result)
	end
end

local function onAcknowledgeSeasonRecap(player: Player)
	local now = os.clock()
	if (now - (lastRecapAckAt[player] or 0)) < RECAP_ACK_DEBOUNCE_SECONDS then
		return
	end
	lastRecapAckAt[player] = now

	local state = PlayerInventoryService.GetSeasonRankState(player)
	if not state or not state.pendingResetRecap then
		return
	end
	state.pendingResetRecap = nil
	PlayerInventoryService.SetSeasonRankState(player, state)
	emitState(player, state)
end

local function onProfileLoaded(player: Player)
	local state = ensureSeasonCurrentForPlayer(player)
	if state then
		if state.rp > 0 then
			dirtyOrderedScores[player.UserId] = state.rp
			rebuildMergedLeaderboard(true, true, player)
		end
		emitState(player, state)
	end
	if remotes then
		remotes.SeasonRankLeaderboardUpdated:FireClient(player, cachedLeaderboard)
	end
end

local function onProfileFlushed(player: Player, isLeaving: boolean)
	local pendingRp = dirtyOrderedScores[player.UserId]
	if pendingRp then
		pushOrderedScore(player.UserId, pendingRp, isLeaving)
	end
end

function SeasonRankService.Init(seasonRemotes: SeasonRankRemotes)
	if initialized then
		return
	end
	initialized = true
	remotes = seasonRemotes
	-- Create the new event here to preserve the existing bootstrap contracts.
	local folder = seasonRemotes.RequestSeasonRankSync.Parent
	assert(folder, "Season rank remotes must have a parent")
	local existingClaim = folder:FindFirstChild("RequestSeasonRankRewardClaim")
	local claimRemote: RemoteEvent
	if existingClaim then
		assert(existingClaim:IsA("RemoteEvent"), "Invalid reward claim remote")
		claimRemote = existingClaim
	else
		claimRemote = Instance.new("RemoteEvent")
		claimRemote.Name = "RequestSeasonRankRewardClaim"
		claimRemote.Parent = folder
	end
	table.insert(activeConns, claimRemote.OnServerEvent:Connect(onRequestSeasonRankRewardClaim))
	activeSeasonKey = SeasonRankConfig.GetUtcMonthKey()
	activeRpScale = SeasonRankConfig.ResolveSeasonRpScale(activeSeasonKey)

	table.insert(activeConns, seasonRemotes.RequestSeasonRankSync.OnServerEvent:Connect(onRequestSeasonRankSync))
	table.insert(activeConns, seasonRemotes.AcknowledgeSeasonRecap.OnServerEvent:Connect(onAcknowledgeSeasonRecap))

	PlayerInventoryService.SetSeasonRankHooks({
		onProfileLoaded = onProfileLoaded,
		onProfileFlushed = onProfileFlushed,
		onTaskCompleted = function(plr: Player, kind: "Daily" | "Weekly", isAllBonus: boolean)
			SeasonRankService.NotifyTaskCompleted(plr, kind, isAllBonus)
		end,
	})

	if RunService:IsStudio() then
		for _, plr in ipairs(Players:GetPlayers()) do
			bindStudioChatCommands(plr)
		end
		table.insert(activeConns, Players.PlayerAdded:Connect(bindStudioChatCommands))

		local existingDebug = script.Parent:FindFirstChild("SeasonRankDebug")
		if existingDebug and existingDebug:IsA("BindableFunction") then
			existingDebug:Destroy()
		end
		local debugFn = Instance.new("BindableFunction")
		debugFn.Name = "SeasonRankDebug"
		debugFn.OnInvoke = function(player: Player, command: string, arg1: any?, arg2: any?)
			if typeof(player) ~= "Instance" or not player:IsA("Player") then
				return false, "INVALID_PLAYER"
			end
			local args: { string } = { tostring(command or "status") }
			if arg1 ~= nil then
				table.insert(args, tostring(arg1))
			end
			if arg2 ~= nil then
				table.insert(args, tostring(arg2))
			end
			return runStudioRankCommand(player, args)
		end
		debugFn.Parent = script.Parent
	end

	table.insert(activeConns, Players.PlayerRemoving:Connect(function(player: Player)
		local pendingRp = dirtyOrderedScores[player.UserId]
		if pendingRp then
			pushOrderedScore(player.UserId, pendingRp, true)
		end
		lastSyncRequestAt[player] = nil
		lastRecapAckAt[player] = nil
		lastClaimAt[player] = nil
		claimInProgress[player] = nil
		rolloverInProgress[player] = nil
		playerAutoCastMode[player] = nil
		lastAutoFrozenToastAt[player] = nil
		lastGoldClampToastAt[player] = nil
		if studioChattedConns[player] then
			studioChattedConns[player]:Disconnect()
			studioChattedConns[player] = nil
		end
	end))

	-- Initial leaderboard refresh + periodic 105s poll (also checks live 00:00 UTC rollover)
	pollThread = task.spawn(function()
		task.wait(2)
		while not isShuttingDown do
			pcall(refreshGlobalLeaderboard)
			task.wait(SeasonRankConfig.LEADERBOARD_POLL_SECONDS)
		end
	end)

	-- Throttled 4-minute dirty OrderedDataStore score sweep
	flushThread = task.spawn(function()
		while not isShuttingDown do
			task.wait(SeasonRankConfig.DIRTY_PUSH_INTERVAL_SECONDS)
			if isShuttingDown then
				break
			end
			for uid, rp in pairs(table.clone(dirtyOrderedScores)) do
				pushOrderedScore(uid, rp, false)
				task.wait(0.15)
			end
		end
	end)

	game:BindToClose(function()
		isShuttingDown = true
		if pollThread then
			pcall(task.cancel, pollThread)
			pollThread = nil
		end
		if flushThread then
			pcall(task.cancel, flushThread)
			flushThread = nil
		end
		for uid, rp in pairs(table.clone(dirtyOrderedScores)) do
			pushOrderedScore(uid, rp, true)
		end
	end)

	-- Sync any players who finished profile load before Init ran
	for _, plr in ipairs(Players:GetPlayers()) do
		task.spawn(onProfileLoaded, plr)
	end
end

return SeasonRankService
