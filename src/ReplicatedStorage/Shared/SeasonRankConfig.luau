--!strict
--[[
	Shared read-only configuration and pure math helpers for Monthly Seasonal Ranked Fishing
	(Bronze 1 -> Netmaster):
	- Monthly UTC cadence (YYYY-MM) + SeasonThemesConfig metadata
	- Adaptive per-season rpScale (1.00x at 7 rarities, +0.25x per extra rarity beyond 7,
	  with optional manual override in SeasonThemesConfig; locked at 00:00 UTC on the 1st)
	- 8 Ranks (Bronze..Legend Divisions 1..4 + live Global Top 100 Netmaster at 80,000+ * rpScale)
	- Base Fish RP (12..520 + Rank 8+ diminishing formula), Size/Mutation mults,
	  Best + 20% additional fish haul rule, and Additive Active Bonuses
	- Option A Challenge penalties (Platinum 1+ only, scaled by rpScale), +25% 3+ miss escalation
	  up to 2.00x, and 3-charge Tier-1 Demotion Shields (Platinum 1, Diamond 1, Master 1)
	- Division-granular milestone rewards (including 20% sub-tier 2..4 mini Coins) &
	  Multi-Month Soft Reset (-1 full rank per missed month)
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local SeasonThemesConfig = require(Shared:WaitForChild("SeasonThemesConfig"))

export type TierId = "Bronze" | "Silver" | "Gold" | "Platinum" | "Diamond" | "Master" | "Legend" | "Netmaster"

export type RankSpec = {
	Id: string,
	TierId: TierId,
	TierIndex: number, -- 1..8
	Division: number?, -- 1..4 for Bronze..Legend, nil for Netmaster
	Order: number, -- 1..29
	DisplayName: string,
	MinRp: number, -- 1.00x baseline floor
	MaxRp: number?, -- 1.00x baseline inclusive upper bound, nil for Legend4/Netmaster
	NextRankId: string?,
	Color: Color3,
	HasDemotionShield: boolean,
	IsAutoFrozen: boolean,
}

export type PenaltySpec = {
	StandardMiss: number,
	EscapeMiss: number,
}

export type BaitGrant = {
	baitId: string,
	charges: number,
}

export type DivisionRewardSpec = {
	DivisionId: string,
	TierId: TierId,
	DisplayName: string,
	Coins: number,
	Baits: { BaitGrant },
	CosmeticIds: { string },
	IsMiniReward: boolean,
}

export type SeasonResetRecap = {
	prevSeasonKey: string,
	prevPeakDivisionId: string,
	prevFinalRp: number,
	prevGlobalRank: number?,
	newSeasonKey: string,
	newStartDivisionId: string,
	newStartRp: number,
	newRpScale: number,
	awardedNetmasterCrown: boolean,
	crownCoinsAwarded: number,
}

export type SeasonRankPersistenceState = {
	seasonKey: string,
	rp: number,
	peakDivisionId: string,
	missStreak: number,
	shieldCharges: number,
	claimedDivisions: { [string]: boolean },
	careerBestDivisionId: string,
	netmasterSeasons: number,
	lastRewardedSeasonKey: string?,
	pendingResetRecap: SeasonResetRecap?,
}

export type HaulCatchInput = {
	fishId: string?,
	rarity: string,
	rarityRank: number?,
	sizeTier: string?,
	mutations: { string }?,
}

export type HaulRpContext = {
	castMode: string,
	challengeGrade: string?,
	isResisting: boolean?,
	isHotspot: boolean?,
	isTrophy: boolean?,
	isGlowtideSurge: boolean?,
}

local TIER_COLORS: { [TierId]: Color3 } = table.freeze({
	Bronze = Color3.fromRGB(196, 134, 86),
	Silver = Color3.fromRGB(186, 204, 222),
	Gold = Color3.fromRGB(246, 204, 92),
	Platinum = Color3.fromRGB(108, 224, 214),
	Diamond = Color3.fromRGB(116, 178, 255),
	Master = Color3.fromRGB(194, 138, 255),
	Legend = Color3.fromRGB(255, 132, 118),
	Netmaster = Color3.fromRGB(255, 228, 128),
})

local TIER_DEFINITIONS: { { id: TierId, startRp: number, stepRp: number, shieldDiv1: boolean, autoFrozen: boolean } } = {
	{ id = "Bronze", startRp = 0, stepRp = 500, shieldDiv1 = false, autoFrozen = false },
	{ id = "Silver", startRp = 2000, stepRp = 1000, shieldDiv1 = false, autoFrozen = false },
	{ id = "Gold", startRp = 6000, stepRp = 1500, shieldDiv1 = false, autoFrozen = false },
	{ id = "Platinum", startRp = 12000, stepRp = 2000, shieldDiv1 = true, autoFrozen = true },
	{ id = "Diamond", startRp = 20000, stepRp = 3000, shieldDiv1 = true, autoFrozen = true },
	{ id = "Master", startRp = 32000, stepRp = 5000, shieldDiv1 = true, autoFrozen = true },
	{ id = "Legend", startRp = 52000, stepRp = 7000, shieldDiv1 = false, autoFrozen = true },
}

local RANKS_ORDERED: { RankSpec } = {}
local RANKS_BY_ID: { [string]: RankSpec } = {}

local orderCounter = 0
for tierIdx, def in ipairs(TIER_DEFINITIONS) do
	for div = 1, 4 do
		orderCounter += 1
		local id = def.id .. tostring(div)
		local minRp = def.startRp + (div - 1) * def.stepRp
		local isLastLegend = (def.id == "Legend" and div == 4)
		local maxRp: number? = if isLastLegend then nil else (minRp + def.stepRp - 1)
		local nextId: string? = nil
		if div < 4 then
			nextId = def.id .. tostring(div + 1)
		elseif tierIdx < #TIER_DEFINITIONS then
			nextId = TIER_DEFINITIONS[tierIdx + 1].id .. "1"
		else
			nextId = "Netmaster"
		end

		local spec: RankSpec = table.freeze({
			Id = id,
			TierId = def.id,
			TierIndex = tierIdx,
			Division = div,
			Order = orderCounter,
			DisplayName = string.format("%s %d", def.id, div),
			MinRp = minRp,
			MaxRp = maxRp,
			NextRankId = nextId,
			Color = TIER_COLORS[def.id],
			HasDemotionShield = def.shieldDiv1 and div == 1,
			IsAutoFrozen = def.autoFrozen,
		})
		table.insert(RANKS_ORDERED, spec)
		RANKS_BY_ID[id] = spec
	end
end

orderCounter += 1
local NETMASTER_SPEC: RankSpec = table.freeze({
	Id = "Netmaster",
	TierId = "Netmaster" :: TierId,
	TierIndex = 8,
	Division = nil,
	Order = orderCounter,
	DisplayName = "Netmaster",
	MinRp = 80000,
	MaxRp = nil,
	NextRankId = nil,
	Color = TIER_COLORS.Netmaster,
	HasDemotionShield = false,
	IsAutoFrozen = true,
})
table.insert(RANKS_ORDERED, NETMASTER_SPEC)
RANKS_BY_ID.Netmaster = NETMASTER_SPEC

local RARITY_BASE_RP: { [string]: number } = table.freeze({
	Common = 12,
	Uncommon = 24,
	Unusual = 48,
	Fine = 90,
	Rare = 165,
	DoubleRare = 300,
	SuperRare = 520,
})

local SIZE_TIER_RP_MULT: { [string]: number } = table.freeze({
	Small = 0.85,
	Normal = 1.00,
	Big = 1.25,
	Huge = 1.65,
	Colossal = 2.25,
})

local PENALTIES_BY_TIER: { [TierId]: PenaltySpec } = table.freeze({
	Bronze = table.freeze({ StandardMiss = 0, EscapeMiss = 0 }),
	Silver = table.freeze({ StandardMiss = 0, EscapeMiss = 0 }),
	Gold = table.freeze({ StandardMiss = 0, EscapeMiss = 0 }),
	Platinum = table.freeze({ StandardMiss = 35, EscapeMiss = 55 }),
	Diamond = table.freeze({ StandardMiss = 55, EscapeMiss = 85 }),
	Master = table.freeze({ StandardMiss = 80, EscapeMiss = 120 }),
	Legend = table.freeze({ StandardMiss = 110, EscapeMiss = 165 }),
	Netmaster = table.freeze({ StandardMiss = 135, EscapeMiss = 200 }),
})

-- Division-granular rewards (Silver1..Legend4 + Netmaster); sub-tiers 2..4 grant 20% mini Coin rewards
local TIER_MAIN_REWARDS: { [TierId]: { coins: number, baits: { BaitGrant }, cosmetics: { string } } } = {
	Silver = {
		coins = 15000,
		baits = table.freeze({ table.freeze({ baitId = "QuickChum", charges = 5 }) }),
		cosmetics = table.freeze({}),
	},
	Gold = {
		coins = 40000,
		baits = table.freeze({ table.freeze({ baitId = "TideLure", charges = 5 }) }),
		cosmetics = table.freeze({}),
	},
	Platinum = {
		coins = 90000,
		baits = table.freeze({ table.freeze({ baitId = "LanternOil", charges = 6 }) }),
		cosmetics = table.freeze({ "Title_SeasonPlatinum" }),
	},
	Diamond = {
		coins = 180000,
		baits = table.freeze({ table.freeze({ baitId = "PredatorChum", charges = 8 }) }),
		cosmetics = table.freeze({ "Title_SeasonDiamond" }),
	},
	Master = {
		coins = 1200000,
		baits = table.freeze({
			table.freeze({ baitId = "TideLure", charges = 10 }),
			table.freeze({ baitId = "PredatorChum", charges = 5 }),
		}),
		cosmetics = table.freeze({ "NetSkin_MasterWeave", "Title_SeasonMaster" }),
	},
	Legend = {
		coins = 3000000,
		baits = table.freeze({ table.freeze({ baitId = "PredatorChum", charges = 12 }) }),
		cosmetics = table.freeze({ "Title_SeasonLegend", "NetSkin_LegendPrism" }),
	},
}

local DIVISION_REWARDS: { [string]: DivisionRewardSpec } = {}
local REWARD_DIVISION_ORDER: { string } = {}
local EMPTY_BAITS: { BaitGrant } = table.freeze({})
local EMPTY_COSMETICS: { string } = table.freeze({})

for _, spec in ipairs(RANKS_ORDERED) do
	local tierMain = TIER_MAIN_REWARDS[spec.TierId]
	if tierMain and spec.Division ~= nil then
		if spec.Division == 1 then
			DIVISION_REWARDS[spec.Id] = table.freeze({
				DivisionId = spec.Id,
				TierId = spec.TierId,
				DisplayName = spec.DisplayName,
				Coins = tierMain.coins,
				Baits = tierMain.baits,
				CosmeticIds = tierMain.cosmetics,
				IsMiniReward = false,
			})
		else
			DIVISION_REWARDS[spec.Id] = table.freeze({
				DivisionId = spec.Id,
				TierId = spec.TierId,
				DisplayName = spec.DisplayName,
				Coins = math.round(tierMain.coins * 0.20),
				Baits = EMPTY_BAITS,
				CosmeticIds = EMPTY_COSMETICS,
				IsMiniReward = true,
			})
		end
		table.insert(REWARD_DIVISION_ORDER, spec.Id)
	end
end

local NETMASTER_SEASON_REWARD: DivisionRewardSpec = table.freeze({
	DivisionId = "Netmaster",
	TierId = "Netmaster" :: TierId,
	DisplayName = "Top 100 Netmaster",
	Coins = 10000000,
	Baits = EMPTY_BAITS,
	CosmeticIds = table.freeze({ "Title_NetmasterCrown" }),
	IsMiniReward = false,
})
DIVISION_REWARDS.Netmaster = NETMASTER_SEASON_REWARD

local SeasonRankConfig = {}

SeasonRankConfig.ORDERED_STORE_PREFIX = "SeasonRank_"
SeasonRankConfig.LAUNCH_RARITY_COUNT = 7
SeasonRankConfig.EXTRA_RARITY_RP_SCALE_STEP = 0.25
SeasonRankConfig.BASE_PLATINUM_FLOOR_RP = 12000
SeasonRankConfig.BASE_NETMASTER_MIN_RP = 80000
SeasonRankConfig.NETMASTER_TOP_COUNT = 100
SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE = 3
SeasonRankConfig.EXTRA_FISH_RP_WEIGHT = 0.20
SeasonRankConfig.MUTATION_SINGLE_MULT = 1.35
SeasonRankConfig.MUTATION_DUAL_MULT = 1.85

-- Additive active bonuses
SeasonRankConfig.CHALLENGE_GOOD_BONUS = 0.25
SeasonRankConfig.CHALLENGE_PERFECT_BONUS = 0.55
SeasonRankConfig.RESISTING_BONUS = 0.35
SeasonRankConfig.HOTSPOT_OR_TROPHY_BONUS = 0.30
SeasonRankConfig.GLOWTIDE_SURGE_BONUS = 0.25

-- Task bonus RP (1.00x baseline; multiplied by active month rpScale)
SeasonRankConfig.DAILY_TASK_BONUS_RP = 200
SeasonRankConfig.DAILY_ALL_BONUS_RP = 500
SeasonRankConfig.WEEKLY_TASK_BONUS_RP = 800
SeasonRankConfig.WEEKLY_ALL_BONUS_RP = 2000

-- Miss streak escalation (+25% per extra miss starting at 3rd consecutive miss, cap 2.00x)
SeasonRankConfig.MISS_ESCALATION_STEP = 0.25
SeasonRankConfig.MISS_ESCALATION_MAX_MULT = 2.00

-- OrderedDataStore cadence
SeasonRankConfig.LEADERBOARD_POLL_SECONDS = 105
SeasonRankConfig.DIRTY_PUSH_INTERVAL_SECONDS = 240
SeasonRankConfig.AUTOSAVE_PUSH_MIN_INTERVAL_SECONDS = 180
SeasonRankConfig.SYNC_DEBOUNCE_SECONDS = 2.0

SeasonRankConfig.TIER_COLORS = TIER_COLORS
SeasonRankConfig.RANKS_ORDERED = table.freeze(RANKS_ORDERED)
SeasonRankConfig.RANKS_BY_ID = table.freeze(RANKS_BY_ID)
SeasonRankConfig.RARITY_BASE_RP = RARITY_BASE_RP
SeasonRankConfig.SIZE_TIER_RP_MULT = SIZE_TIER_RP_MULT
SeasonRankConfig.PENALTIES_BY_TIER = PENALTIES_BY_TIER
SeasonRankConfig.DIVISION_REWARDS = table.freeze(DIVISION_REWARDS)
SeasonRankConfig.REWARD_DIVISION_ORDER = table.freeze(REWARD_DIVISION_ORDER)
SeasonRankConfig.NETMASTER_SEASON_REWARD = NETMASTER_SEASON_REWARD

function SeasonRankConfig.RoundNearest100(value: number): number
	if typeof(value) ~= "number" or value ~= value or math.abs(value) == math.huge or value <= 0 then
		return 0
	end
	return math.floor((value + 50) / 100) * 100
end

function SeasonRankConfig.GetMaxRarityRank(): number
	local maxRank = SeasonRankConfig.LAUNCH_RARITY_COUNT
	for _, spec in pairs(FishConfig.Fish) do
		if typeof(spec.RarityRank) == "number" and spec.RarityRank > maxRank then
			maxRank = spec.RarityRank
		end
	end
	return maxRank
end

function SeasonRankConfig.ResolveSeasonRpScale(monthKey: string, maxRarityRankOverride: number?): number
	local theme = SeasonThemesConfig.Get(monthKey)
	if
		typeof(theme.RpScaleOverride) == "number"
		and theme.RpScaleOverride == theme.RpScaleOverride
		and theme.RpScaleOverride > 0
		and math.abs(theme.RpScaleOverride) < math.huge
	then
		return theme.RpScaleOverride
	end

	local maxRank = if typeof(maxRarityRankOverride) == "number" and maxRarityRankOverride >= 1
		then math.floor(maxRarityRankOverride)
		else SeasonRankConfig.GetMaxRarityRank()
	local extraRarities = math.max(0, maxRank - SeasonRankConfig.LAUNCH_RARITY_COUNT)
	return 1.00 + extraRarities * SeasonRankConfig.EXTRA_RARITY_RP_SCALE_STEP
end

function SeasonRankConfig.GetUtcMonthKey(unixTime: number?): string
	local t = if typeof(unixTime) == "number" and unixTime == unixTime and math.abs(unixTime) < math.huge
		then math.floor(unixTime)
		else os.time()
	return os.date("!%Y-%m", t)
end

function SeasonRankConfig.ParseMonthKey(monthKey: string): (number?, number?)
	local yStr, mStr = string.match(monthKey, "^(%d%d%d%d)%-(%d%d)$")
	local year = tonumber(yStr)
	local month = tonumber(mStr)
	if not year or not month or month < 1 or month > 12 then
		return nil, nil
	end
	return year, month
end

function SeasonRankConfig.MonthsBetween(fromMonthKey: string, toMonthKey: string): number
	local y1, m1 = SeasonRankConfig.ParseMonthKey(fromMonthKey)
	local y2, m2 = SeasonRankConfig.ParseMonthKey(toMonthKey)
	if not y1 or not m1 or not y2 or not m2 then
		return 1
	end
	return (y2 - y1) * 12 + (m2 - m1)
end

function SeasonRankConfig.GetPreviousMonthKey(monthKey: string): string
	local year, month = SeasonRankConfig.ParseMonthKey(monthKey)
	if not year or not month then
		return SeasonRankConfig.GetUtcMonthKey(os.time() - 86400 * 31)
	end
	month -= 1
	if month < 1 then
		month = 12
		year -= 1
	end
	return string.format("%04d-%02d", year, month)
end

function SeasonRankConfig.GetRankSpec(divisionId: string?): RankSpec
	if typeof(divisionId) == "string" then
		local found = RANKS_BY_ID[divisionId]
		if found then
			return found
		end
	end
	return RANKS_BY_ID.Bronze1
end

function SeasonRankConfig.GetRankOrder(divisionId: string?): number
	return SeasonRankConfig.GetRankSpec(divisionId).Order
end

-- Division rewards remain earned after a demotion. Netmaster is settled at season end.
function SeasonRankConfig.IsDivisionRewardClaimable(
	divisionId: string,
	peakDivisionId: string,
	claimedDivisions: { [string]: boolean }
): boolean
	return divisionId ~= "Netmaster"
		and DIVISION_REWARDS[divisionId] ~= nil
		and claimedDivisions[divisionId] ~= true
		and SeasonRankConfig.GetRankOrder(peakDivisionId) >= SeasonRankConfig.GetRankOrder(divisionId)
end

function SeasonRankConfig.GetScaledMinRp(divisionId: string, rpScale: number?): number
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local spec = SeasonRankConfig.GetRankSpec(divisionId)
	if spec.MinRp <= 0 then
		return 0
	end
	return SeasonRankConfig.RoundNearest100(spec.MinRp * scale)
end

function SeasonRankConfig.GetScaledMaxRp(divisionId: string, rpScale: number?): number?
	local spec = SeasonRankConfig.GetRankSpec(divisionId)
	if not spec.MaxRp or not spec.NextRankId then
		return nil
	end
	return math.max(0, SeasonRankConfig.GetScaledMinRp(spec.NextRankId, rpScale) - 1)
end

function SeasonRankConfig.GetPlatinumFloorRp(rpScale: number?): number
	return SeasonRankConfig.GetScaledMinRp("Platinum1", rpScale)
end

function SeasonRankConfig.GetGoldAutoCapRp(rpScale: number?): number
	return math.max(0, SeasonRankConfig.GetPlatinumFloorRp(rpScale) - 1)
end

function SeasonRankConfig.GetNetmasterMinRp(rpScale: number?): number
	return SeasonRankConfig.GetScaledMinRp("Netmaster", rpScale)
end

function SeasonRankConfig.BuildTierThresholdsSummary(rpScale: number?): { { tierId: TierId, minRp: number } }
	local out: { { tierId: TierId, minRp: number } } = {}
	for _, def in ipairs(TIER_DEFINITIONS) do
		table.insert(out, {
			tierId = def.id,
			minRp = SeasonRankConfig.GetScaledMinRp(def.id .. "1", rpScale),
		})
	end
	table.insert(out, {
		tierId = "Netmaster" :: TierId,
		minRp = SeasonRankConfig.GetNetmasterMinRp(rpScale),
	})
	return out
end

function SeasonRankConfig.ResolveRankFromRp(rp: number, globalRank: number?, rpScale: number?): RankSpec
	local safeRp = if typeof(rp) == "number" and rp == rp and math.abs(rp) < math.huge
		then math.max(0, math.floor(rp))
		else 0
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local netmasterMin = SeasonRankConfig.GetNetmasterMinRp(scale)

	if
		safeRp >= netmasterMin
		and typeof(globalRank) == "number"
		and globalRank >= 1
		and globalRank <= SeasonRankConfig.NETMASTER_TOP_COUNT
	then
		return NETMASTER_SPEC
	end

	local chosen = RANKS_ORDERED[1]
	for i = 1, #RANKS_ORDERED - 1 do
		local spec = RANKS_ORDERED[i]
		if safeRp >= SeasonRankConfig.GetScaledMinRp(spec.Id, scale) then
			chosen = spec
		else
			break
		end
	end
	return chosen
end

function SeasonRankConfig.GetRarityBaseRp(rarity: string, rarityRank: number?): number
	local known = RARITY_BASE_RP[rarity]
	if known then
		return known
	end
	if typeof(rarityRank) == "number" and rarityRank >= 8 then
		return math.round(520 * (1.20 ^ (rarityRank - 7)))
	end
	return RARITY_BASE_RP.Common
end

function SeasonRankConfig.ComputeFishMutationRpMult(mutations: { string }?): number
	if typeof(mutations) ~= "table" or #mutations == 0 then
		return 1.00
	end
	if #mutations >= 2 then
		return SeasonRankConfig.MUTATION_DUAL_MULT
	end
	return SeasonRankConfig.MUTATION_SINGLE_MULT
end

function SeasonRankConfig.ComputeFishBaseRp(catchItem: HaulCatchInput): number
	local rank = catchItem.rarityRank
	if rank == nil and typeof(catchItem.fishId) == "string" then
		local spec = FishConfig.Get(catchItem.fishId)
		if spec then
			rank = spec.RarityRank
		end
	end
	local base = SeasonRankConfig.GetRarityBaseRp(catchItem.rarity, rank)
	local sizeMult = SIZE_TIER_RP_MULT[catchItem.sizeTier or "Normal"] or 1.00
	local mutMult = SeasonRankConfig.ComputeFishMutationRpMult(catchItem.mutations)
	return base * sizeMult * mutMult
end

function SeasonRankConfig.ComputeHaulRp(catches: { HaulCatchInput }, ctx: HaulRpContext): number
	if typeof(catches) ~= "table" or #catches == 0 then
		return 0
	end

	local bestRp = 0
	local totalAll = 0
	for _, c in ipairs(catches) do
		local fishRp = SeasonRankConfig.ComputeFishBaseRp(c)
		totalAll += fishRp
		if fishRp > bestRp then
			bestRp = fishRp
		end
	end
	if bestRp <= 0 then
		return 0
	end

	local extraSum = math.max(0, totalAll - bestRp)
	local haulBase = bestRp + extraSum * SeasonRankConfig.EXTRA_FISH_RP_WEIGHT

	local additiveBonus = 0
	if ctx.castMode == "Challenge" then
		if ctx.challengeGrade == "Perfect" then
			additiveBonus += SeasonRankConfig.CHALLENGE_PERFECT_BONUS
		elseif ctx.challengeGrade == "Good" then
			additiveBonus += SeasonRankConfig.CHALLENGE_GOOD_BONUS
		end
	end
	if ctx.isResisting then
		additiveBonus += SeasonRankConfig.RESISTING_BONUS
	end
	if ctx.isHotspot or ctx.isTrophy then
		additiveBonus += SeasonRankConfig.HOTSPOT_OR_TROPHY_BONUS
	end
	if ctx.isGlowtideSurge then
		additiveBonus += SeasonRankConfig.GLOWTIDE_SURGE_BONUS
	end

	return math.max(1, math.round(haulBase * (1.0 + additiveBonus)))
end

function SeasonRankConfig.ComputeTaskBonusRp(kind: "Daily" | "Weekly", isAllBonus: boolean, rpScale: number?): number
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local base = if kind == "Weekly"
		then (if isAllBonus then SeasonRankConfig.WEEKLY_ALL_BONUS_RP else SeasonRankConfig.WEEKLY_TASK_BONUS_RP)
		else (if isAllBonus then SeasonRankConfig.DAILY_ALL_BONUS_RP else SeasonRankConfig.DAILY_TASK_BONUS_RP)
	return math.max(1, math.round(base * scale))
end

function SeasonRankConfig.GetMissEscalationMultiplier(nextMissStreak: number): number
	if nextMissStreak <= 2 then
		return 1.00
	end
	local mult = 1.00 + (nextMissStreak - 2) * SeasonRankConfig.MISS_ESCALATION_STEP
	return math.min(SeasonRankConfig.MISS_ESCALATION_MAX_MULT, mult)
end

function SeasonRankConfig.ComputeChallengePenalty(
	tierId: TierId,
	isEscape: boolean,
	nextMissStreak: number,
	rpScale: number?
): number
	local pSpec = PENALTIES_BY_TIER[tierId]
	if not pSpec then
		return 0
	end
	local base = if isEscape then pSpec.EscapeMiss else pSpec.StandardMiss
	if base <= 0 then
		return 0
	end
	local scale = if typeof(rpScale) == "number" and rpScale > 0 then rpScale else 1.00
	local mult = SeasonRankConfig.GetMissEscalationMultiplier(nextMissStreak)
	return math.round(base * mult * scale)
end

local function stepOneSoftResetRank(divisionId: string): string
	local spec = SeasonRankConfig.GetRankSpec(divisionId)
	if spec.Id == "Netmaster" then
		return "Legend1"
	end
	if spec.TierIndex <= 1 then
		return "Bronze1"
	end
	local targetTierDef = TIER_DEFINITIONS[spec.TierIndex - 1]
	local div = spec.Division or 1
	return targetTierDef.id .. tostring(div)
end

function SeasonRankConfig.ComputeSoftResetTarget(
	divisionId: string,
	newRpScale: number?,
	monthsElapsed: number?
): (string, number)
	local steps = if typeof(monthsElapsed) == "number" and monthsElapsed >= 1 then math.floor(monthsElapsed) else 1
	local currentId = SeasonRankConfig.GetRankSpec(divisionId).Id
	for _ = 1, math.min(steps, 12) do
		currentId = stepOneSoftResetRank(currentId)
		if currentId == "Bronze1" then
			break
		end
	end
	return currentId, SeasonRankConfig.GetScaledMinRp(currentId, newRpScale)
end

function SeasonRankConfig.CreateDefaultState(monthKey: string?): SeasonRankPersistenceState
	local key = if typeof(monthKey) == "string" and #monthKey == 7 then monthKey else SeasonRankConfig.GetUtcMonthKey()
	return {
		seasonKey = key,
		rp = 0,
		peakDivisionId = "Bronze1",
		missStreak = 0,
		shieldCharges = 0,
		claimedDivisions = {},
		careerBestDivisionId = "Bronze1",
		netmasterSeasons = 0,
		lastRewardedSeasonKey = nil,
		pendingResetRecap = nil,
	}
end

return table.freeze(SeasonRankConfig)
