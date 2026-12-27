--!strict
--[[
	Shared read-only configuration for MVP nets (Twine, Rope, Reed)
	and legacy net ID migrations.
]]

export type NetSpec = {
	Id: string,
	DisplayName: string,
	ShopZoneId: string,
	ShopZoneLabel: string,
	Price: number,
	Description: string,
	RarityCap: string,
	RarityCapRank: number,
	Capacity: number,
	Reach: number,
	MaxSoakTime: number,
	CatchInterval: number,
	HaulDuration: number,
	Luck: number,
	Color: Color3,
	RingDiameter: number,
	IsSpecial: boolean?,
	SpecialPerk: string?,
}

local Nets: { [string]: NetSpec } = {
	Twine = table.freeze({
		Id = "Twine",
		DisplayName = "Twine Net",
		ShopZoneId = "SunnyIsland",
		ShopZoneLabel = "Sunny Island",
		Price = 0,
		Description = "Light starter net for calm shallows.",
		RarityCap = "Common",
		RarityCapRank = 1,
		Capacity = 5,
		Reach = 28,
		MaxSoakTime = 10,
		CatchInterval = 2.2,
		HaulDuration = 1.6,
		Luck = 1.0,
		Color = Color3.fromRGB(150, 139, 88),
		RingDiameter = 6.5,
	}),
	Rope = table.freeze({
		Id = "Rope",
		DisplayName = "Rope Net",
		ShopZoneId = "SunnyIsland",
		ShopZoneLabel = "Sunny Island",
		Price = 30000,
		Description = "Wider mesh that lands Uncommon catches.",
		RarityCap = "Uncommon",
		RarityCapRank = 2,
		Capacity = 8,
		Reach = 36,
		MaxSoakTime = 12,
		CatchInterval = 2.0,
		HaulDuration = 1.4,
		Luck = 1.15,
		Color = Color3.fromRGB(108, 124, 119),
		RingDiameter = 7.5,
	}),
	Reed = table.freeze({
		Id = "Reed",
		DisplayName = "Reed Net",
		ShopZoneId = "LanternHarbor",
		ShopZoneLabel = "Lantern Harbor",
		Price = 160000,
		Description = "Long-reach woven reed net with boosted luck.",
		RarityCap = "Unusual",
		RarityCapRank = 3,
		Capacity = 11,
		Reach = 44,
		MaxSoakTime = 14,
		CatchInterval = 1.8,
		HaulDuration = 1.2,
		Luck = 1.3,
		Color = Color3.fromRGB(134, 166, 92),
		RingDiameter = 8.5,
	}),
	Bamboo = table.freeze({
		Id = "Bamboo",
		DisplayName = "Bamboo Net",
		ShopZoneId = "LanternHarbor",
		ShopZoneLabel = "Lantern Harbor",
		Price = 950000,
		Description = "Supple split-bamboo weave that lands Fine catches.",
		RarityCap = "Fine",
		RarityCapRank = 4,
		Capacity = 14,
		Reach = 52,
		MaxSoakTime = 16,
		CatchInterval = 1.65,
		HaulDuration = 1.1,
		Luck = 1.48,
		Color = Color3.fromRGB(170, 185, 92),
		RingDiameter = 9.5,
	}),
	Iron = table.freeze({
		Id = "Iron",
		DisplayName = "Iron Net",
		ShopZoneId = "Driftshore",
		ShopZoneLabel = "Driftshore Market",
		Price = 4200000,
		Description = "Weighted iron-ring net built for Rare open-sea hauls.",
		RarityCap = "Rare",
		RarityCapRank = 5,
		Capacity = 18,
		Reach = 60,
		MaxSoakTime = 18,
		CatchInterval = 1.5,
		HaulDuration = 1.0,
		Luck = 1.68,
		Color = Color3.fromRGB(119, 107, 99),
		RingDiameter = 10.5,
	}),
	Steel = table.freeze({
		Id = "Steel",
		DisplayName = "Steel Net",
		ShopZoneId = "Bluewide",
		ShopZoneLabel = "Driftshore Market · Bluewide stock",
		Price = 16500000,
		Description = "Reinforced steel mesh built for Double Rare reef giants.",
		RarityCap = "DoubleRare",
		RarityCapRank = 6,
		Capacity = 23,
		Reach = 68,
		MaxSoakTime = 20,
		CatchInterval = 1.38,
		HaulDuration = 0.92,
		Luck = 1.9,
		Color = Color3.fromRGB(84, 155, 184),
		RingDiameter = 11.5,
	}),
	Silver = table.freeze({
		Id = "Silver",
		DisplayName = "Silver Net",
		ShopZoneId = "SunkenReach",
		ShopZoneLabel = "Sunken Reach Market",
		Price = 60000000,
		Description = "Luminous silver-spun net forged for Super Rare abyssal catches.",
		RarityCap = "SuperRare",
		RarityCapRank = 7,
		Capacity = 30,
		Reach = 78,
		MaxSoakTime = 22,
		CatchInterval = 1.25,
		HaulDuration = 0.85,
		Luck = 2.2,
		Color = Color3.fromRGB(169, 204, 216),
		RingDiameter = 12.5,
	}),
	LanternNet = table.freeze({
		Id = "LanternNet",
		DisplayName = "Lantern Net",
		ShopZoneId = "LanternHarbor",
		ShopZoneLabel = "Lantern Harbor",
		Price = 250000,
		Description = "Warm lantern weave: +3.0x Lantern mutation & +0.25x Night/Dusk luck.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 10,
		Reach = 46,
		MaxSoakTime = 14,
		CatchInterval = 1.75,
		HaulDuration = 1.15,
		Luck = 1.32,
		Color = Color3.fromRGB(193, 144, 84),
		RingDiameter = 8.5,
		IsSpecial = true,
		SpecialPerk = "Lantern",
	}),
	NightNet = table.freeze({
		Id = "NightNet",
		DisplayName = "Night Net",
		ShopZoneId = "DeepReef",
		ShopZoneLabel = "Deep Reef Market",
		Price = 10000000,
		Description = "Moonlit mesh: faster Night/Dusk bites (-20%) & +2.8x Star/Shadow odds.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 13,
		Reach = 50,
		MaxSoakTime = 15,
		CatchInterval = 1.65,
		HaulDuration = 1.1,
		Luck = 1.42,
		Color = Color3.fromRGB(122, 122, 147),
		RingDiameter = 9.0,
		IsSpecial = true,
		SpecialPerk = "Night",
	}),
	TideNet = table.freeze({
		Id = "TideNet",
		DisplayName = "Tide Net",
		ShopZoneId = "LanternHarbor",
		ShopZoneLabel = "Lantern Harbor",
		Price = 850000,
		Description = "Current-tuned weave: High/Low tide bonuses & +2.5x Coral/Bubble odds.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 14,
		Reach = 54,
		MaxSoakTime = 16,
		CatchInterval = 1.6,
		HaulDuration = 1.05,
		Luck = 1.45,
		Color = Color3.fromRGB(80, 173, 176),
		RingDiameter = 9.5,
		IsSpecial = true,
		SpecialPerk = "Tide",
	}),
	MagnetNet = table.freeze({
		Id = "MagnetNet",
		DisplayName = "Magnet Net",
		ShopZoneId = "Driftshore",
		ShopZoneLabel = "Driftshore Market",
		Price = 2800000,
		Description = "Magnetic rim: +2 haul capacity, full-speed open water & +2.0x Storm.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 18,
		Reach = 58,
		MaxSoakTime = 17,
		CatchInterval = 1.5,
		HaulDuration = 1.0,
		Luck = 1.55,
		Color = Color3.fromRGB(190, 105, 102),
		RingDiameter = 10.5,
		IsSpecial = true,
		SpecialPerk = "Magnet",
	}),
	StormNet = table.freeze({
		Id = "StormNet",
		DisplayName = "Storm Net",
		ShopZoneId = "Bluewide",
		ShopZoneLabel = "Driftshore Market · Bluewide stock",
		Price = 7500000,
		Description = "Storm-rigged weave: +4.0x Storm odds, faster bites & +0.30x luck in Squall/Rain.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 20,
		Reach = 62,
		MaxSoakTime = 18,
		CatchInterval = 1.45,
		HaulDuration = 0.96,
		Luck = 1.68,
		Color = Color3.fromRGB(110, 129, 142),
		RingDiameter = 10.8,
		IsSpecial = true,
		SpecialPerk = "Storm",
	}),
	BubbleNet = table.freeze({
		Id = "BubbleNet",
		DisplayName = "Bubble Net",
		ShopZoneId = "Driftshore",
		ShopZoneLabel = "Driftshore Market",
		Price = 1400000,
		Description = "Effervescent weave: +4.0x Bubble, +2.2x Coral, +25% mutation chance & -12% Clear/Day bites.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 15,
		Reach = 54,
		MaxSoakTime = 16,
		CatchInterval = 1.52,
		HaulDuration = 0.98,
		Luck = 1.5,
		Color = Color3.fromRGB(120, 207, 217),
		RingDiameter = 9.8,
		IsSpecial = true,
		SpecialPerk = "Bubble",
	}),
	ChainNet = table.freeze({
		Id = "ChainNet",
		DisplayName = "Chain Net",
		ShopZoneId = "DeepReef",
		ShopZoneLabel = "Deep Reef Market",
		Price = 22000000,
		Description = "Linked chain mesh: 28% chain-pull +1 fish, +2.2x Shadow/Frost & +0.15x Hotspot/Deep luck.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 21,
		Reach = 60,
		MaxSoakTime = 18,
		CatchInterval = 1.46,
		HaulDuration = 0.96,
		Luck = 1.72,
		Color = Color3.fromRGB(150, 132, 101),
		RingDiameter = 10.6,
		IsSpecial = true,
		SpecialPerk = "Chain",
	}),
	GoldenNet = table.freeze({
		Id = "GoldenNet",
		DisplayName = "Golden Net",
		ShopZoneId = "SunkenReach",
		ShopZoneLabel = "Sunken Reach Market",
		Price = 95000000,
		Description = "Gilded mesh: +3.5x Gold, +2.0x Rainbow mutation odds & +0.20x luck.",
		RarityCap = "Best Net",
		RarityCapRank = 1,
		Capacity = 22,
		Reach = 64,
		MaxSoakTime = 18,
		CatchInterval = 1.4,
		HaulDuration = 0.95,
		Luck = 1.85,
		Color = Color3.fromRGB(208, 169, 91),
		RingDiameter = 11.0,
		IsSpecial = true,
		SpecialPerk = "Golden",
	}),
}

local LegacyIdMigrations: { [string]: string } = table.freeze({})

local NetConfig = {}

NetConfig.RARITY_RANKS = table.freeze({
	Common = 1,
	Uncommon = 2,
	Unusual = 3,
	Fine = 4,
	Rare = 5,
	DoubleRare = 6,
	SuperRare = 7,
})

NetConfig.Nets = table.freeze(Nets)
NetConfig.Order = table.freeze({
	"Twine",
	"Rope",
	"Reed",
	"Bamboo",
	"Iron",
	"Steel",
	"Silver",
	"LanternNet",
	"NightNet",
	"TideNet",
	"BubbleNet",
	"MagnetNet",
	"StormNet",
	"ChainNet",
	"GoldenNet",
})
NetConfig.LegacyIdMigrations = LegacyIdMigrations
NetConfig.DefaultNetId = "Twine"

function NetConfig.ResolveId(netId: string?): string?
	if typeof(netId) ~= "string" then
		return nil
	end
	if NetConfig.Nets[netId] then
		return netId
	end
	local migratedId = NetConfig.LegacyIdMigrations[netId]
	if migratedId and NetConfig.Nets[migratedId] then
		return migratedId
	end
	return nil
end

function NetConfig.Get(netId: string?): NetSpec?
	local resolvedId = NetConfig.ResolveId(netId)
	if not resolvedId then
		return nil
	end
	return NetConfig.Nets[resolvedId]
end

NetConfig.GetNet = NetConfig.Get

function NetConfig.GetHighestMainNetRank(ownedNets: { [string]: boolean }?): (number, string)
	local bestRank = 1
	local bestLabel = "Common"
	if typeof(ownedNets) ~= "table" then
		return bestRank, bestLabel
	end
	for _, netId in ipairs(NetConfig.Order) do
		if ownedNets[netId] then
			local spec = NetConfig.Nets[netId]
			if spec and not spec.IsSpecial and spec.RarityCapRank > bestRank then
				bestRank = spec.RarityCapRank
				bestLabel = spec.RarityCap
			end
		end
	end
	return bestRank, bestLabel
end

function NetConfig.GetEffectiveRarityCapRank(netId: string?, ownedNets: { [string]: boolean }?): number
	local spec = NetConfig.Get(netId)
	if not spec then
		return 1
	end
	if spec.IsSpecial then
		local bestRank = NetConfig.GetHighestMainNetRank(ownedNets)
		return bestRank
	end
	return spec.RarityCapRank
end

function NetConfig.CanCatchRarity(netId: string?, fishRarity: string, ownedNets: { [string]: boolean }?): boolean
	local netSpec = NetConfig.Get(netId)
	local fishRank = NetConfig.RARITY_RANKS[fishRarity]
	if not netSpec or not fishRank then
		return false
	end
	local capRank = NetConfig.GetEffectiveRarityCapRank(netSpec.Id, ownedNets)
	return fishRank <= capRank
end

return table.freeze(NetConfig)
