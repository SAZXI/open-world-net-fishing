--!strict
--[[
	Shared read-only configuration for per-net Enchant Slots (1–3)
	and passive enchant perks (including AutoSellWeave).
]]

export type EnchantSpec = {
	Id: string,
	DisplayName: string,
	Description: string,
	Weight: number,
	AccentColor: Color3,
	IntervalMultiplier: number?,
	ReachBonus: number?,
	DeepZoneLuckBonus: number?,
	MutationChanceMultiplier: number?,
	CapacityBonus: number?,
	AutoSellCommonUncommon: boolean?,
}

local MAX_SLOTS = 3

local SLOT_UNLOCK_COSTS: { [number]: number } = table.freeze({
	[1] = 15000,
	[2] = 200000,
	[3] = 2500000,
})

local MAX_SLOTS_BY_NET: { [string]: number } = table.freeze({
	Twine = 1,
	Rope = 1,
	Reed = 2,
	Bamboo = 2,
	LanternNet = 2,
	NightNet = 2,
	TideNet = 2,
	BubbleNet = 2,
	MagnetNet = 2,
	StormNet = 2,
	ChainNet = 2,
	GoldenNet = 2,
	Iron = 3,
	Steel = 3,
	Silver = 3,
})

local ROLL_COST_BY_NET: { [string]: number } = table.freeze({
	Twine = 5000,
	Rope = 12000,
	Reed = 40000,
	Bamboo = 175000,
	Iron = 600000,
	Steel = 1800000,
	Silver = 5000000,
	LanternNet = 45000,
	NightNet = 1200000,
	TideNet = 120000,
	BubbleNet = 200000,
	MagnetNet = 350000,
	StormNet = 900000,
	ChainNet = 2400000,
	GoldenNet = 7500000,
})

local DEEP_ZONES: { [string]: boolean } = table.freeze({
	Bluewide = true,
	DeepReef = true,
	SunkenReach = true,
})

local Enchants: { [string]: EnchantSpec } = table.freeze({
	SwiftMesh = table.freeze({
		Id = "SwiftMesh",
		DisplayName = "Swift Mesh",
		Description = "-6% bite interval during soaking",
		Weight = 20,
		AccentColor = Color3.fromRGB(96, 224, 212),
		IntervalMultiplier = 0.94,
	}),
	LongLine = table.freeze({
		Id = "LongLine",
		DisplayName = "Long Line",
		Description = "+4 studs cast reach",
		Weight = 20,
		AccentColor = Color3.fromRGB(110, 186, 255),
		ReachBonus = 4,
	}),
	DeepSinker = table.freeze({
		Id = "DeepSinker",
		DisplayName = "Deep Sinker",
		Description = "+0.08x luck in Bluewide/DeepReef/SunkenReach",
		Weight = 16,
		AccentColor = Color3.fromRGB(128, 152, 255),
		DeepZoneLuckBonus = 0.08,
	}),
	GildedThread = table.freeze({
		Id = "GildedThread",
		DisplayName = "Gilded Thread",
		Description = "+20% mutation roll chance",
		Weight = 16,
		AccentColor = Color3.fromRGB(255, 212, 92),
		MutationChanceMultiplier = 1.20,
	}),
	HeavyHaul = table.freeze({
		Id = "HeavyHaul",
		DisplayName = "Heavy Haul",
		Description = "+2 net haul capacity",
		Weight = 16,
		AccentColor = Color3.fromRGB(145, 232, 138),
		CapacityBonus = 2,
	}),
	AutoSellWeave = table.freeze({
		Id = "AutoSellWeave",
		DisplayName = "Auto-Sell Weave",
		Description = "Auto-sells unmutated Common/Uncommon catches on haul",
		Weight = 12,
		AccentColor = Color3.fromRGB(255, 168, 108),
		AutoSellCommonUncommon = true,
	}),
})

local Order: { string } = table.freeze({
	"SwiftMesh",
	"LongLine",
	"DeepSinker",
	"GildedThread",
	"HeavyHaul",
	"AutoSellWeave",
})

local EnchantsConfig = {}

EnchantsConfig.MAX_SLOTS = MAX_SLOTS
EnchantsConfig.SLOT_UNLOCK_COSTS = SLOT_UNLOCK_COSTS
EnchantsConfig.MAX_SLOTS_BY_NET = MAX_SLOTS_BY_NET
EnchantsConfig.ROLL_COST_BY_NET = ROLL_COST_BY_NET
EnchantsConfig.DEEP_ZONES = DEEP_ZONES
EnchantsConfig.Enchants = Enchants
EnchantsConfig.Order = Order

function EnchantsConfig.Get(enchantId: string?): EnchantSpec?
	if typeof(enchantId) ~= "string" then
		return nil
	end
	return Enchants[enchantId]
end

function EnchantsConfig.GetMaxSlotsForNet(netId: string?): number
	if typeof(netId) ~= "string" then
		return 0
	end
	return MAX_SLOTS_BY_NET[netId] or 0
end

function EnchantsConfig.GetSlotUnlockCost(slotIndex: number): number?
	if typeof(slotIndex) ~= "number" or slotIndex ~= math.floor(slotIndex) then
		return nil
	end
	return SLOT_UNLOCK_COSTS[slotIndex]
end

function EnchantsConfig.GetRollCost(netId: string?): number
	if typeof(netId) ~= "string" then
		return 5000
	end
	return ROLL_COST_BY_NET[netId] or 5000
end

function EnchantsConfig.IsDeepZone(zoneId: string?): boolean
	if typeof(zoneId) ~= "string" then
		return false
	end
	return DEEP_ZONES[zoneId] == true
end

function EnchantsConfig.ShouldAutoSellFish(rarity: string, mutations: { string }?): boolean
	if rarity ~= "Common" and rarity ~= "Uncommon" then
		return false
	end
	if typeof(mutations) == "table" and #mutations > 0 then
		return false
	end
	return true
end

function EnchantsConfig.RollRandomEnchant(excludeSet: { [string]: boolean }?, rng: Random?): EnchantSpec?
	local totalWeight = 0
	local candidates: { EnchantSpec } = {}

	for _, id in ipairs(Order) do
		if not excludeSet or not excludeSet[id] then
			local spec = Enchants[id]
			if spec and spec.Weight > 0 then
				table.insert(candidates, spec)
				totalWeight += spec.Weight
			end
		end
	end

	if #candidates == 0 then
		for _, id in ipairs(Order) do
			local spec = Enchants[id]
			if spec and spec.Weight > 0 then
				table.insert(candidates, spec)
				totalWeight += spec.Weight
			end
		end
	end

	if #candidates == 0 or totalWeight <= 0 then
		return nil
	end

	local roll = if rng then rng:NextNumber(0, totalWeight) else math.random() * totalWeight
	local running = 0
	for _, spec in ipairs(candidates) do
		running += spec.Weight
		if roll <= running then
			return spec
		end
	end

	return candidates[#candidates]
end

return table.freeze(EnchantsConfig)
