--!strict
--[[
	Shared read-only constants for player inventory, Selling NPC,
	Showcase Slots, Fish Book rewards/milestones, and Fishing License progression.
]]

export type FishBookMilestoneSpec = {
	Id: string,
	Label: string,
	ZoneId: string?,
	Zones: { string }?,
	Reward: number,
	LanternTitle: string,
	LanternFlavor: string,
	CardHint: string,
}

export type LicenseRankSpec = {
	MinLevel: number,
	Title: string,
	Color: Color3,
}

local LICENSE_RANKS: { LicenseRankSpec } = table.freeze({
	table.freeze({ MinLevel = 1, Title = "Deckhand", Color = Color3.fromRGB(165, 205, 238) }),
	table.freeze({ MinLevel = 3, Title = "Netter", Color = Color3.fromRGB(130, 222, 188) }),
	table.freeze({ MinLevel = 6, Title = "Skiffhand", Color = Color3.fromRGB(108, 224, 178) }),
	table.freeze({ MinLevel = 9, Title = "Tidecaster", Color = Color3.fromRGB(95, 198, 255) }),
	table.freeze({ MinLevel = 13, Title = "Seaweaver", Color = Color3.fromRGB(118, 182, 255) }),
	table.freeze({ MinLevel = 17, Title = "Driftfarer", Color = Color3.fromRGB(172, 168, 255) }),
	table.freeze({ MinLevel = 21, Title = "Current Runner", Color = Color3.fromRGB(224, 174, 245) }),
	table.freeze({ MinLevel = 26, Title = "Squallhand", Color = Color3.fromRGB(255, 196, 98) }),
	table.freeze({ MinLevel = 33, Title = "Wayfinder", Color = Color3.fromRGB(255, 212, 108) }),
	table.freeze({ MinLevel = 41, Title = "Open-Sea Hand", Color = Color3.fromRGB(255, 230, 128) }),
})

local EconomyConstants = {
	REMOTES_ROOT = "Remotes",
	REMOTES_FOLDER = "Economy",

	REMOTE_NAMES = table.freeze({
		RequestEconomySync = "RequestEconomySync",
		EconomyStateChanged = "EconomyStateChanged",
		SellFish = "SellFish",
		SellCompleted = "SellCompleted",
		SetShowcaseSlot = "SetShowcaseSlot",
		ClaimShowcaseCoins = "ClaimShowcaseCoins",
		BuyNet = "BuyNet",
		EquipNet = "EquipNet",
		NetShopResult = "NetShopResult",
		ClaimFishBookReward = "ClaimFishBookReward",
		FishBookRewardResult = "FishBookRewardResult",
		LicenseLevelUp = "LicenseLevelUp",
		ClaimDailyTaskReward = "ClaimDailyTaskReward",
		DailyTaskRewardResult = "DailyTaskRewardResult",
		AcceptNpcQuest = "AcceptNpcQuest",
		TurnInNpcQuest = "TurnInNpcQuest",
		NpcQuestActionResult = "NpcQuestActionResult",
		BuyCosmetic = "BuyCosmetic",
		EquipCosmetic = "EquipCosmetic",
		CosmeticActionResult = "CosmeticActionResult",
		BuyNetUpgrade = "BuyNetUpgrade",
		BuyBoatUpgrade = "BuyBoatUpgrade",
		BuyShowcaseUpgrade = "BuyShowcaseUpgrade",
		UpgradeActionResult = "UpgradeActionResult",
		BuyBait = "BuyBait",
		EquipBait = "EquipBait",
		BaitActionResult = "BaitActionResult",
		ClaimWeeklyTaskReward = "ClaimWeeklyTaskReward",
		WeeklyTaskRewardResult = "WeeklyTaskRewardResult",
		UnlockNetEnchantSlot = "UnlockNetEnchantSlot",
		RollNetEnchant = "RollNetEnchant",
		EnchantActionResult = "EnchantActionResult",
		RequestRebirth = "RequestRebirth",
		RebirthResult = "RebirthResult",
		RequestRecordBoardSync = "RequestRecordBoardSync",
		RecordBoardUpdated = "RecordBoardUpdated",
		RequestSeasonRankSync = "RequestSeasonRankSync",
		AcknowledgeSeasonRecap = "AcknowledgeSeasonRecap",
		SeasonRankStateChanged = "SeasonRankStateChanged",
		SeasonRankLeaderboardUpdated = "SeasonRankLeaderboardUpdated",
		SeasonRankFeedback = "SeasonRankFeedback",
	}),

	MAX_BAG_CAPACITY = 100,
	SHOWCASE_SLOT_COUNT = 3,
	SHOWCASE_CAP_SECONDS = 2400,
	SHOWCASE_MAX_OFFLINE_SECONDS = 86400,
	PASSIVE_TICK_SECONDS = 2,
	SHOP_PROXIMITY_STUDS = 16,
	SELL_PROXIMITY_STUDS = 16,
	SHOWCASE_PROXIMITY_STUDS = 14,
	QUEST_PROXIMITY_STUDS = 16,
	RECORD_BOARD_PROXIMITY_STUDS = 16,
	FISH_BUYER_TAG = "FishBuyer",
	GEAR_STALL_TAG = "GearStall",
	NET_SHOP_ANCHOR_TAG = "NetShopAnchor",
	QUEST_NPC_TAG = "QuestNpc",
	RECORD_BOARD_TAG = "RecordBoardAnchor",
	DEBOUNCE_SECONDS = 0.3,
	SYNC_DEBOUNCE_SECONDS = 2.0,

	FISH_BOOK_DISCOVERY_REWARDS = table.freeze({
		Common = 625,
		Uncommon = 1750,
		Unusual = 6000,
		Fine = 20000,
		Rare = 75000,
		DoubleRare = 250000,
		SuperRare = 750000,
	}),
	FISH_BOOK_MILESTONE_ORDER = table.freeze({ "SunnyIsland", "LanternHarbor", "AllStarter" }),
	FISH_BOOK_MILESTONES = table.freeze({
		SunnyIsland = table.freeze({
			Id = "SunnyIsland",
			Label = "Sunny Island Explorer",
			ZoneId = "SunnyIsland",
			Reward = 10000,
			LanternTitle = "Cove Light Lit",
			LanternFlavor = "Sunny Dock's beacon burns warm, answering your first Fish Book discoveries.",
			CardHint = "Warms Sunny Dock's harbor light",
		}),
		LanternHarbor = table.freeze({
			Id = "LanternHarbor",
			Label = "Lantern Harbor Explorer",
			ZoneId = "LanternHarbor",
			Reward = 20000,
			LanternTitle = "Harbor Beacon Lit",
			LanternFlavor = "Mira's Lighthouse flares brightly and sweeps across Horizon.",
			CardHint = "Flares & sweeps Mira's Lighthouse",
		}),
		AllStarter = table.freeze({
			Id = "AllStarter",
			Label = "Starter Master",
			ZoneId = nil,
			Zones = table.freeze({ "SunnyIsland", "LanternHarbor" }),
			Reward = 45000,
			LanternTitle = "Glowtide Horizon",
			LanternFlavor = "The Lighthouse beam sweeps far out to sea, calling toward the distant Glowtide.",
			CardHint = "Sweeps beam toward the Glowtide",
		}),
	}),

	MAX_LICENSE_LEVEL = 50,
	LICENSE_BAG_BONUS_PER_LEVEL = 2,
	LICENSE_LEVEL_UP_COIN_MULT = 750,
	REBIRTH_LUCK_BONUS_PER_REBIRTH = 0.03,
	REBIRTH_EXTRA_UPGRADE_LEVELS_PER_REBIRTH = 1,
	REBIRTH_BASE_LICENSE_LEVEL = 10,
	REBIRTH_LICENSE_LEVEL_STEP = 5,
	REBIRTH_CATCH_MILESTONES = table.freeze({ 120, 350, 750, 1350, 2200 }),
	LICENSE_CATCH_XP_BY_RARITY = table.freeze({
		Common = 10,
		Uncommon = 25,
		Unusual = 55,
		Fine = 110,
		Rare = 220,
		DoubleRare = 450,
		SuperRare = 900,
	}),
	LICENSE_DISCOVERY_XP_BY_RARITY = table.freeze({
		Common = 15,
		Uncommon = 35,
		Unusual = 65,
		Fine = 110,
		Rare = 180,
		DoubleRare = 300,
		SuperRare = 500,
	}),
	LICENSE_MILESTONE_XP = table.freeze({
		SunnyIsland = 100,
		LanternHarbor = 150,
		AllStarter = 300,
	}),
	LICENSE_RANKS = LICENSE_RANKS,
}

function EconomyConstants.CalculateFishValue(basePrice: number, scaleMult: number, mutationMult: number): number
	return math.max(1, math.round(basePrice * scaleMult * mutationMult))
end

function EconomyConstants.ComputeCoinsPerSecondFromOdds(oddsDenom: number): number
	local safeOdds = if typeof(oddsDenom) == "number" and oddsDenom == oddsDenom and math.abs(oddsDenom) < math.huge
		then math.max(1, oddsDenom)
		else 1
	-- Value-proportional Showcase curve (~3-5% of active tier EPM per slot) that scales
	-- cleanly with species base odds, size tier, and mutations, with a gentle taper above
	-- 1 in 5,000 so rare mutated trophies feel rewarding without breaking endgame pacing.
	if safeOdds <= 5000 then
		return math.max(1, math.floor(2.0 * (safeOdds ^ 0.885) + 0.5))
	end
	local baseAt5k = 2.0 * (5000 ^ 0.885)
	return math.max(1, math.floor(baseAt5k * ((safeOdds / 5000) ^ 0.45) + 0.5))
end

function EconomyConstants.ComputeCoinsPerSecond(oddsDenom: number): number
	return EconomyConstants.ComputeCoinsPerSecondFromOdds(oddsDenom)
end

function EconomyConstants.ComputeCoinsPerMinute(oddsDenom: number): number
	return EconomyConstants.ComputeCoinsPerSecond(oddsDenom) * 60
end

function EconomyConstants.ComputeMaxStoredCoinsFromRate(coinsPerSecond: number): number
	local safeRate = if typeof(coinsPerSecond) == "number" and coinsPerSecond == coinsPerSecond and math.abs(coinsPerSecond) < math.huge
		then math.max(1, math.floor(coinsPerSecond + 0.5))
		else 1
	return math.max(500, safeRate * EconomyConstants.SHOWCASE_CAP_SECONDS)
end

function EconomyConstants.ComputeMaxStoredCoins(oddsDenom: number): number
	return EconomyConstants.ComputeMaxStoredCoinsFromRate(EconomyConstants.ComputeCoinsPerSecond(oddsDenom))
end

function EconomyConstants.GetFishBookDiscoveryReward(rarity: string): number
	return EconomyConstants.FISH_BOOK_DISCOVERY_REWARDS[rarity] or 625
end

function EconomyConstants.GetLicenseXpToNext(level: number): number
	local lv = math.clamp(math.floor(level), 1, EconomyConstants.MAX_LICENSE_LEVEL)
	if lv >= EconomyConstants.MAX_LICENSE_LEVEL then
		return 0
	end
	local offset = lv - 1
	return math.floor(240 + offset * 120 + offset * offset * 18)
end

function EconomyConstants.GetLicenseRank(level: number): LicenseRankSpec
	local lv = math.clamp(math.floor(level), 1, EconomyConstants.MAX_LICENSE_LEVEL)
	local chosen = LICENSE_RANKS[1]
	for _, rank in ipairs(LICENSE_RANKS) do
		if lv >= rank.MinLevel then
			chosen = rank
		end
	end
	return chosen
end

function EconomyConstants.GetNextLicenseRank(level: number): LicenseRankSpec?
	local lv = math.clamp(math.floor(level), 1, EconomyConstants.MAX_LICENSE_LEVEL)
	for _, rank in ipairs(LICENSE_RANKS) do
		if rank.MinLevel > lv then
			return rank
		end
	end
	return nil
end

function EconomyConstants.ComputeBagCapacity(level: number): number
	local lv = math.clamp(math.floor(level), 1, EconomyConstants.MAX_LICENSE_LEVEL)
	return EconomyConstants.MAX_BAG_CAPACITY + (lv - 1) * EconomyConstants.LICENSE_BAG_BONUS_PER_LEVEL
end

function EconomyConstants.ComputeLicenseLuckBonus(level: number): number
	local lv = math.clamp(math.floor(level), 1, EconomyConstants.MAX_LICENSE_LEVEL)
	return math.floor((lv - 1) / 2) * 0.01
end

function EconomyConstants.ComputeLicenseLevelUpCoins(newLevel: number): number
	return EconomyConstants.LICENSE_LEVEL_UP_COIN_MULT * math.max(1, math.floor(newLevel))
end

function EconomyConstants.ComputeCatchXp(rarity: string, mutationCount: number): number
	local base = EconomyConstants.LICENSE_CATCH_XP_BY_RARITY[rarity] or 10
	local clampedMuts = math.clamp(math.floor(mutationCount), 0, 2)
	return math.max(1, math.round(base * (1 + 0.5 * clampedMuts)))
end

function EconomyConstants.GetDiscoveryXp(rarity: string): number
	return EconomyConstants.LICENSE_DISCOVERY_XP_BY_RARITY[rarity] or 30
end

function EconomyConstants.GetRebirthRequiredLicenseLevel(currentRebirths: number): number
	local r = math.max(0, math.floor(currentRebirths))
	return math.min(
		EconomyConstants.MAX_LICENSE_LEVEL,
		EconomyConstants.REBIRTH_BASE_LICENSE_LEVEL + r * EconomyConstants.REBIRTH_LICENSE_LEVEL_STEP
	)
end

function EconomyConstants.GetRebirthRequiredTotalCatches(currentRebirths: number): number
	local r = math.max(0, math.floor(currentRebirths))
	local nextIdx = r + 1
	local milestones = EconomyConstants.REBIRTH_CATCH_MILESTONES
	if nextIdx <= #milestones then
		return milestones[nextIdx]
	end
	local total = milestones[#milestones]
	local step = total - milestones[#milestones - 1]
	for k = 1, (nextIdx - #milestones) do
		step += 300
		total += step
	end
	return total
end

function EconomyConstants.ComputeRebirthLuckBonus(rebirths: number): number
	local r = math.max(0, math.floor(rebirths))
	return r * EconomyConstants.REBIRTH_LUCK_BONUS_PER_REBIRTH
end

function EconomyConstants.ComputeRebirthExtraUpgradeLevels(rebirths: number): number
	local r = math.max(0, math.floor(rebirths))
	return r * EconomyConstants.REBIRTH_EXTRA_UPGRADE_LEVELS_PER_REBIRTH
end

return table.freeze(EconomyConstants)
