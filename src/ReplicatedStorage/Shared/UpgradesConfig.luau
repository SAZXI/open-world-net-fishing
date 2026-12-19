--!strict
--[=[
	UpgradesConfig
	Shared read-only configuration for tier-capped Per-Net Stat Upgrades,
	tier-capped Per-Boat Upgrades, and Home Dock Showcase Pools (Upgrades.md).
]=]

export type UpgradeCategory = "Net" | "Boat" | "Showcase"
export type NetStatId = "Size" | "Reach" | "HaulSpeed" | "Luck"
export type BoatUpgradeId = "Engine" | "CargoHold" | "Cabin"

export type TierRule = {
	MaxLevel: number,
	CostMult: number,
	NextId: string?,
}

export type UpgradeStatSpec = {
	Id: string,
	Category: UpgradeCategory,
	DisplayName: string,
	Description: string,
	SortOrder: number,
	BasePrice: number,
	BonusPerLevel: number,
	SecondaryBonusPerLevel: number?,
}

local COST_SCALE = 1.5
local SHOWCASE_COST_SCALE = 3.5
local MIN_CATCH_INTERVAL = 0.8
local MIN_HAUL_DURATION = 0.6
local SHOWCASE_MAX_LEVEL = 5

local NET_TIERS: { [string]: TierRule } = {
	Twine = table.freeze({
		MaxLevel = 2,
		CostMult = 1.0,
		NextId = "Rope",
	}),
	Rope = table.freeze({
		MaxLevel = 3,
		CostMult = 2.5,
		NextId = "Reed",
	}),
	Reed = table.freeze({
		MaxLevel = 4,
		CostMult = 8.0,
		NextId = "Bamboo",
	}),
	Bamboo = table.freeze({
		MaxLevel = 5,
		CostMult = 25.0,
		NextId = "Iron",
	}),
	Iron = table.freeze({
		MaxLevel = 6,
		CostMult = 80.0,
		NextId = "Steel",
	}),
	Steel = table.freeze({
		MaxLevel = 7,
		CostMult = 240.0,
		NextId = "Silver",
	}),
	Silver = table.freeze({
		MaxLevel = 8,
		CostMult = 700.0,
		NextId = nil,
	}),
	LanternNet = table.freeze({
		MaxLevel = 4,
		CostMult = 10.0,
		NextId = nil,
	}),
	NightNet = table.freeze({
		MaxLevel = 5,
		CostMult = 160.0,
		NextId = nil,
	}),
	TideNet = table.freeze({
		MaxLevel = 5,
		CostMult = 22.0,
		NextId = nil,
	}),
	BubbleNet = table.freeze({
		MaxLevel = 5,
		CostMult = 36.0,
		NextId = nil,
	}),
	MagnetNet = table.freeze({
		MaxLevel = 6,
		CostMult = 60.0,
		NextId = nil,
	}),
	StormNet = table.freeze({
		MaxLevel = 6,
		CostMult = 120.0,
		NextId = nil,
	}),
	ChainNet = table.freeze({
		MaxLevel = 6,
		CostMult = 300.0,
		NextId = nil,
	}),
	GoldenNet = table.freeze({
		MaxLevel = 7,
		CostMult = 900.0,
		NextId = nil,
	}),
}

local BOAT_TIERS: { [string]: TierRule } = {
	Rowboat = table.freeze({
		MaxLevel = 2,
		CostMult = 1.0,
		NextId = "Dinghy",
	}),
	Dinghy = table.freeze({
		MaxLevel = 4,
		CostMult = 2.8,
		NextId = "Sailboat",
	}),
	Sailboat = table.freeze({
		MaxLevel = 5,
		CostMult = 10.0,
		NextId = "FishingSkiff",
	}),
	FishingSkiff = table.freeze({
		MaxLevel = 6,
		CostMult = 32.0,
		NextId = "Trawler",
	}),
	Trawler = table.freeze({
		MaxLevel = 7,
		CostMult = 110.0,
		NextId = "LanternGalleon",
	}),
	LanternGalleon = table.freeze({
		MaxLevel = 8,
		CostMult = 360.0,
		NextId = nil,
	}),
}

local NET_STATS: { [string]: UpgradeStatSpec } = {
	Size = table.freeze({
		Id = "Size",
		Category = "Net",
		DisplayName = "Net Size",
		Description = "Adds +1 fish capacity per haul on this net.",
		SortOrder = 1,
		BasePrice = 3500,
		BonusPerLevel = 1,
	}),
	Reach = table.freeze({
		Id = "Reach",
		Category = "Net",
		DisplayName = "Cast Reach",
		Description = "Extends maximum cast distance by +3 studs per level.",
		SortOrder = 2,
		BasePrice = 2500,
		BonusPerLevel = 3,
	}),
	HaulSpeed = table.freeze({
		Id = "HaulSpeed",
		Category = "Net",
		DisplayName = "Haul Speed",
		Description = "Faster bite intervals (-5%/lv) and haul speed (-6%/lv).",
		SortOrder = 3,
		BasePrice = 3250,
		BonusPerLevel = 0.05,
		SecondaryBonusPerLevel = 0.06,
	}),
	Luck = table.freeze({
		Id = "Luck",
		Category = "Net",
		DisplayName = "Net Luck",
		Description = "Boosts catch rarity, mutation, and size odds (+0.04x/lv).",
		SortOrder = 4,
		BasePrice = 3000,
		BonusPerLevel = 0.04,
	}),
}

local BOAT_UPGRADES: { [string]: UpgradeStatSpec } = {
	Engine = table.freeze({
		Id = "Engine",
		Category = "Boat",
		DisplayName = "Engine & Oars",
		Description = "Increases speed (+8%/lv) and turn responsiveness (+6%/lv).",
		SortOrder = 1,
		BasePrice = 6000,
		BonusPerLevel = 0.08,
		SecondaryBonusPerLevel = 0.06,
	}),
	CargoHold = table.freeze({
		Id = "CargoHold",
		Category = "Boat",
		DisplayName = "Cargo Hold",
		Description = "Expands fish bag capacity by +15 while this boat is equipped.",
		SortOrder = 2,
		BasePrice = 5000,
		BonusPerLevel = 15,
	}),
	Cabin = table.freeze({
		Id = "Cabin",
		Category = "Boat",
		DisplayName = "Cabin Comfort",
		Description = "Adds +0.04x Luck and -4% bite interval while boat-fishing.",
		SortOrder = 3,
		BasePrice = 5500,
		BonusPerLevel = 0.04,
		SecondaryBonusPerLevel = 0.04,
	}),
}

local SHOWCASE_UPGRADE: UpgradeStatSpec = table.freeze({
	Id = "ShowcasePools",
	Category = "Showcase",
	DisplayName = "Showcase Pools",
	Description = "Boosts all 3 Showcase Pools' passive Coins/sec & cap (+10%/lv).",
	SortOrder = 1,
	BasePrice = 20000,
	BonusPerLevel = 0.10,
})

local ORDERED_NET_STATS: { UpgradeStatSpec } = {}
for _, spec in pairs(NET_STATS) do
	table.insert(ORDERED_NET_STATS, spec)
end
table.sort(ORDERED_NET_STATS, function(a: UpgradeStatSpec, b: UpgradeStatSpec): boolean
	return a.SortOrder < b.SortOrder
end)

local ORDERED_BOAT_UPGRADES: { UpgradeStatSpec } = {}
for _, spec in pairs(BOAT_UPGRADES) do
	table.insert(ORDERED_BOAT_UPGRADES, spec)
end
table.sort(ORDERED_BOAT_UPGRADES, function(a: UpgradeStatSpec, b: UpgradeStatSpec): boolean
	return a.SortOrder < b.SortOrder
end)

local function sanitizeLevel(level: number?, maxLevel: number): number
	if typeof(level) ~= "number" or level ~= level or math.abs(level) == math.huge then
		return 0
	end
	return math.clamp(math.floor(level), 0, maxLevel)
end

local function computeScaledPrice(basePrice: number, costMult: number, currentLevel: number, scaleOverride: number?): number
	local scale = scaleOverride or COST_SCALE
	local raw = basePrice * costMult * (scale ^ currentLevel)
	return math.max(250, math.floor(raw / 250 + 0.5) * 250)
end

local UpgradesConfig = {
	COST_SCALE = COST_SCALE,
	SHOWCASE_COST_SCALE = SHOWCASE_COST_SCALE,
	MIN_CATCH_INTERVAL = MIN_CATCH_INTERVAL,
	MIN_HAUL_DURATION = MIN_HAUL_DURATION,
	SHOWCASE_MAX_LEVEL = SHOWCASE_MAX_LEVEL,
	NET_TIERS = table.freeze(NET_TIERS),
	BOAT_TIERS = table.freeze(BOAT_TIERS),
	NET_STATS = table.freeze(NET_STATS),
	BOAT_UPGRADES = table.freeze(BOAT_UPGRADES),
	ORDERED_NET_STATS = table.freeze(ORDERED_NET_STATS),
	ORDERED_BOAT_UPGRADES = table.freeze(ORDERED_BOAT_UPGRADES),
	SHOWCASE_UPGRADE = SHOWCASE_UPGRADE,
}

local function sanitizeExtraLevels(extraLevels: number?): number
	if typeof(extraLevels) ~= "number" or extraLevels ~= extraLevels or math.abs(extraLevels) == math.huge then
		return 0
	end
	return math.clamp(math.floor(extraLevels), 0, 20)
end

function UpgradesConfig.GetNetTierRule(netId: string?): TierRule?
	if typeof(netId) ~= "string" then
		return nil
	end
	return NET_TIERS[netId]
end

function UpgradesConfig.GetNetTierCap(netId: string?, extraLevels: number?): number
	local rule = UpgradesConfig.GetNetTierRule(netId)
	if not rule then
		return 0
	end
	return rule.MaxLevel + sanitizeExtraLevels(extraLevels)
end

function UpgradesConfig.GetNextNetId(netId: string?): string?
	local rule = UpgradesConfig.GetNetTierRule(netId)
	return if rule then rule.NextId else nil
end

function UpgradesConfig.GetNetStat(statId: string?): UpgradeStatSpec?
	if typeof(statId) ~= "string" then
		return nil
	end
	return NET_STATS[statId]
end

function UpgradesConfig.GetOrderedNetStats(): { UpgradeStatSpec }
	return ORDERED_NET_STATS
end

function UpgradesConfig.ClampNetStatLevel(netId: string?, level: number?, extraLevels: number?): number
	local cap = UpgradesConfig.GetNetTierCap(netId, extraLevels)
	return sanitizeLevel(level, cap)
end

function UpgradesConfig.GetNextNetStatPrice(
	netId: string,
	statId: string,
	currentLevel: number,
	extraLevels: number?
): number?
	local rule = UpgradesConfig.GetNetTierRule(netId)
	local spec = UpgradesConfig.GetNetStat(statId)
	if not rule or not spec then
		return nil
	end
	local cap = rule.MaxLevel + sanitizeExtraLevels(extraLevels)
	local clamped = sanitizeLevel(currentLevel, cap)
	if clamped >= cap then
		return nil
	end
	return computeScaledPrice(spec.BasePrice, rule.CostMult, clamped)
end

function UpgradesConfig.GetBoatTierRule(boatId: string?): TierRule?
	if typeof(boatId) ~= "string" then
		return nil
	end
	return BOAT_TIERS[boatId]
end

function UpgradesConfig.GetBoatTierCap(boatId: string?, extraLevels: number?): number
	local rule = UpgradesConfig.GetBoatTierRule(boatId)
	if not rule then
		return 0
	end
	return rule.MaxLevel + sanitizeExtraLevels(extraLevels)
end

function UpgradesConfig.GetNextBoatId(boatId: string?): string?
	local rule = UpgradesConfig.GetBoatTierRule(boatId)
	return if rule then rule.NextId else nil
end

function UpgradesConfig.GetBoatUpgrade(upgradeId: string?): UpgradeStatSpec?
	if typeof(upgradeId) ~= "string" then
		return nil
	end
	return BOAT_UPGRADES[upgradeId]
end

function UpgradesConfig.GetOrderedBoatUpgrades(): { UpgradeStatSpec }
	return ORDERED_BOAT_UPGRADES
end

function UpgradesConfig.ClampBoatUpgradeLevel(boatId: string?, level: number?, extraLevels: number?): number
	local cap = UpgradesConfig.GetBoatTierCap(boatId, extraLevels)
	return sanitizeLevel(level, cap)
end

function UpgradesConfig.GetNextBoatUpgradePrice(
	boatId: string,
	upgradeId: string,
	currentLevel: number,
	extraLevels: number?
): number?
	local rule = UpgradesConfig.GetBoatTierRule(boatId)
	local spec = UpgradesConfig.GetBoatUpgrade(upgradeId)
	if not rule or not spec then
		return nil
	end
	local cap = rule.MaxLevel + sanitizeExtraLevels(extraLevels)
	local clamped = sanitizeLevel(currentLevel, cap)
	if clamped >= cap then
		return nil
	end
	return computeScaledPrice(spec.BasePrice, rule.CostMult, clamped)
end

function UpgradesConfig.GetShowcaseMaxLevel(extraLevels: number?): number
	return SHOWCASE_MAX_LEVEL + sanitizeExtraLevels(extraLevels)
end

function UpgradesConfig.ClampShowcaseLevel(level: number?, extraLevels: number?): number
	return sanitizeLevel(level, UpgradesConfig.GetShowcaseMaxLevel(extraLevels))
end

function UpgradesConfig.GetNextShowcasePrice(currentLevel: number, extraLevels: number?): number?
	local maxLevel = UpgradesConfig.GetShowcaseMaxLevel(extraLevels)
	local clamped = sanitizeLevel(currentLevel, maxLevel)
	if clamped >= maxLevel then
		return nil
	end
	return computeScaledPrice(SHOWCASE_UPGRADE.BasePrice, 1.0, clamped, SHOWCASE_COST_SCALE)
end

function UpgradesConfig.GetNetSizeBonus(level: number?): number
	return sanitizeLevel(level, 30) * NET_STATS.Size.BonusPerLevel
end

function UpgradesConfig.GetNetReachBonus(level: number?): number
	return sanitizeLevel(level, 30) * NET_STATS.Reach.BonusPerLevel
end

function UpgradesConfig.GetNetCatchIntervalMultiplier(level: number?): number
	return math.max(0.4, 1 - (sanitizeLevel(level, 30) * NET_STATS.HaulSpeed.BonusPerLevel))
end

function UpgradesConfig.GetNetHaulDurationMultiplier(level: number?): number
	local sec = NET_STATS.HaulSpeed.SecondaryBonusPerLevel or 0.06
	return math.max(0.4, 1 - (sanitizeLevel(level, 30) * sec))
end

function UpgradesConfig.GetNetLuckBonus(level: number?): number
	return sanitizeLevel(level, 30) * NET_STATS.Luck.BonusPerLevel
end

function UpgradesConfig.GetBoatSpeedMultiplier(level: number?): number
	return 1 + (sanitizeLevel(level, 30) * BOAT_UPGRADES.Engine.BonusPerLevel)
end

function UpgradesConfig.GetBoatTurnMultiplier(level: number?): number
	local sec = BOAT_UPGRADES.Engine.SecondaryBonusPerLevel or 0.06
	return 1 + (sanitizeLevel(level, 30) * sec)
end

function UpgradesConfig.GetBoatCargoBonus(level: number?): number
	return sanitizeLevel(level, 30) * BOAT_UPGRADES.CargoHold.BonusPerLevel
end

function UpgradesConfig.GetBoatCabinLuckBonus(level: number?): number
	return sanitizeLevel(level, 30) * BOAT_UPGRADES.Cabin.BonusPerLevel
end

function UpgradesConfig.GetBoatCabinIntervalMultiplier(level: number?): number
	local sec = BOAT_UPGRADES.Cabin.SecondaryBonusPerLevel or 0.04
	return math.max(0.5, 1 - (sanitizeLevel(level, 30) * sec))
end

function UpgradesConfig.GetShowcaseYieldMultiplier(level: number?): number
	return 1 + (sanitizeLevel(level, 25) * SHOWCASE_UPGRADE.BonusPerLevel)
end

function UpgradesConfig.FormatNetStatBonus(statId: string, level: number): string
	local lv = math.max(0, math.floor(level))
	if statId == "Size" then
		return string.format("+%d Capacity", lv)
	elseif statId == "Reach" then
		return string.format("+%d studs Reach", lv * 3)
	elseif statId == "HaulSpeed" then
		return string.format("-%d%% Bite / -%d%% Haul", lv * 5, lv * 6)
	elseif statId == "Luck" then
		return string.format("+%.2fx Luck", lv * 0.04)
	end
	return string.format("Lv. %d", lv)
end

function UpgradesConfig.FormatBoatUpgradeBonus(upgradeId: string, level: number): string
	local lv = math.max(0, math.floor(level))
	if upgradeId == "Engine" then
		return string.format("+%d%% Speed / +%d%% Turn", lv * 8, lv * 6)
	elseif upgradeId == "CargoHold" then
		return string.format("+%d Bag Slots", lv * 15)
	elseif upgradeId == "Cabin" then
		return string.format("+%.2fx Luck / -%d%% Bite", lv * 0.04, lv * 4)
	end
	return string.format("Lv. %d", lv)
end

function UpgradesConfig.FormatShowcaseBonus(level: number, extraLevels: number?): string
	local lv = sanitizeLevel(level, UpgradesConfig.GetShowcaseMaxLevel(extraLevels or 20))
	return string.format("+%d%% Rate & Cap", lv * 10)
end

return table.freeze(UpgradesConfig)
