--!strict
--[[
	Shared read-only configuration for the 65 launch fish species across all 7 active tiers
	(Common through SuperRare across SunnyIsland, LanternHarbor, Driftshore, Bluewide,
	DeepReef, and SunkenReach), +5x scaled ~2.5x tier pricing, 10 mutations, 5 size tiers
	(Small..Colossal) + 1-in-X catch odds helpers, shadow sizes, legacy ID migrations,
	and FishShadows remote names.
]]

export type FishSpec = {
	Id: string,
	DisplayName: string,
	Rarity: string,
	RarityRank: number,
	Zones: { string },
	BaseValue: number,
	MinWeight: number,
	MaxWeight: number,
	SpawnWeight: number,
	BaseOddsDenom: number,
	SizeClass: "S" | "M" | "L",
	Flavor: string,
	IsResisting: boolean?,
}

export type MutationSpec = {
	Id: string,
	Multiplier: number,
	Weight: number,
}

export type SizeTierId = "Small" | "Normal" | "Big" | "Huge" | "Colossal"

export type SizeTierSpec = {
	Id: SizeTierId,
	DisplayName: string,
	Weight: number,
	WeightMultMin: number,
	WeightMultMax: number,
	ValueMult: number,
	VisualScale: number,
	OddsDenom: number,
	AccentColor: Color3,
	SortOrder: number,
}

export type ShadowSizeSpec = {
	BodyLength: number,
	BodyWidth: number,
	BodyThickness: number,
	TailLength: number,
	TailWidth: number,
}

export type ShadowGroupId = "Oval" | "Slender" | "Disky" | "Bottom" | "Spear" | "Flat"

export type AggressionType = "Calm" | "Skittish" | "BottomDweller" | "Cautious"

export type FishVisualSpec = {
	HeroModelName: string,
	HeroFolder: string,
	ShadowGroup: ShadowGroupId,
	ShadowModelName: string,
	BaseAnimSpeed: number,
}

export type ArchetypeBehaviorSpec = {
	Id: ShadowGroupId,
	CruiseSpeed: number,
	BurstSpeed: number,
	TurnRate: number,
	WanderNoise: number,
	Cohesion: number,
	FleeRadius: number,
	AggressionType: AggressionType,
}

export type SizeScalarSpec = {
	ShadowSize: number,
	TurnMultiplier: number,
	StaminaMultiplier: number,
}

export type HotspotTypeId = "FeedingFrenzy" | "ShimmeringSchool"

export type HotspotTypeSpec = {
	Id: HotspotTypeId,
	Weight: number,
	IntervalMultiplier: number,
	BonusLuck: number,
	MutationChanceMult: number,
	MutationWeightMults: { [string]: number }?,
	ExtraShadowsMin: number,
	ExtraShadowsMax: number,
	VisualFishMin: number,
	VisualFishMax: number,
	BonusStock: number,
	MinRarityRankBias: number?,
	RingColor: Color3,
}

local REMOTE_NAMES = table.freeze({
	RequestShadowSnapshot = "RequestShadowSnapshot",
	ShadowSnapshot = "ShadowSnapshot",
	ShadowSpawned = "ShadowSpawned",
	ShadowUpdated = "ShadowUpdated",
	ShadowDespawned = "ShadowDespawned",
	HotspotSpawned = "HotspotSpawned",
	HotspotDespawned = "HotspotDespawned",
})

local TierBaseValues: { [string]: number } = table.freeze({
	Common = 500,
	Uncommon = 1250,
	Unusual = 3000,
	Fine = 7500,
	Rare = 20000,
	DoubleRare = 50000,
	SuperRare = 120000,
})

local DEFAULT_SIZE_TIER: SizeTierId = "Normal"

local SizeTierOrder: { SizeTierId } = table.freeze({
	"Small",
	"Normal",
	"Big",
	"Huge",
	"Colossal",
})

local SizeTiers: { [SizeTierId]: SizeTierSpec } = table.freeze({
	Small = table.freeze({
		Id = "Small",
		DisplayName = "Small",
		Weight = 200,
		WeightMultMin = 0.65,
		WeightMultMax = 0.85,
		ValueMult = 0.85,
		VisualScale = 0.80,
		OddsDenom = 0.85,
		AccentColor = Color3.fromRGB(170, 190, 210),
		SortOrder = 1,
	}),
	Normal = table.freeze({
		Id = "Normal",
		DisplayName = "Normal",
		Weight = 640,
		WeightMultMin = 0.85,
		WeightMultMax = 1.15,
		ValueMult = 1.00,
		VisualScale = 1.00,
		OddsDenom = 1,
		AccentColor = Color3.fromRGB(230, 238, 248),
		SortOrder = 2,
	}),
	Big = table.freeze({
		Id = "Big",
		DisplayName = "Big",
		Weight = 120,
		WeightMultMin = 1.15,
		WeightMultMax = 1.55,
		ValueMult = 1.35,
		VisualScale = 1.22,
		OddsDenom = 8.33,
		AccentColor = Color3.fromRGB(112, 234, 178),
		SortOrder = 3,
	}),
	Huge = table.freeze({
		Id = "Huge",
		DisplayName = "Huge",
		Weight = 35,
		WeightMultMin = 1.55,
		WeightMultMax = 2.15,
		ValueMult = 2.00,
		VisualScale = 1.50,
		OddsDenom = 28.57,
		AccentColor = Color3.fromRGB(255, 206, 92),
		SortOrder = 4,
	}),
	Colossal = table.freeze({
		Id = "Colossal",
		DisplayName = "Colossal",
		Weight = 5,
		WeightMultMin = 2.15,
		WeightMultMax = 3.00,
		ValueMult = 3.50,
		VisualScale = 1.85,
		OddsDenom = 200,
		AccentColor = Color3.fromRGB(255, 118, 178),
		SortOrder = 5,
	}),
})

local RARITY_ODDS_DENOM: { [string]: number } = table.freeze({
	Common = 2,
	Uncommon = 5,
	Unusual = 15,
	Fine = 40,
	Rare = 120,
	DoubleRare = 400,
	SuperRare = 1500,
})

local Fish: { [string]: FishSpec } = {
	-- Common (10) — Net: Twine, mean BaseValue = 500.0
	Minnow = table.freeze({
		Id = "Minnow",
		DisplayName = "Minnow",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 400,
		MinWeight = 0.2,
		MaxWeight = 0.6,
		SpawnWeight = 24,
		BaseOddsDenom = 2,
		SizeClass = "S",
		Flavor = "Tiny darting swimmers that gather in shimmering schools by the dock.",
	}),
	Sardine = table.freeze({
		Id = "Sardine",
		DisplayName = "Sardine",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 450,
		MinWeight = 0.3,
		MaxWeight = 0.8,
		SpawnWeight = 22,
		BaseOddsDenom = 4,
		SizeClass = "S",
		Flavor = "Silver and swift, flashing like dropped coins in the afternoon surf.",
	}),
	Goby = table.freeze({
		Id = "Goby",
		DisplayName = "Goby",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 450,
		MinWeight = 0.3,
		MaxWeight = 0.9,
		SpawnWeight = 20,
		BaseOddsDenom = 6,
		SizeClass = "S",
		Flavor = "A curious little bottom-dweller that peeks from sandy cove pebbles.",
	}),
	Sunfish = table.freeze({
		Id = "Sunfish",
		DisplayName = "Sunfish",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 500,
		MinWeight = 0.5,
		MaxWeight = 1.4,
		SpawnWeight = 18,
		BaseOddsDenom = 8,
		SizeClass = "S",
		Flavor = "Warms its rounded sides right beneath the sunlit surface of the cove.",
	}),
	Perch = table.freeze({
		Id = "Perch",
		DisplayName = "Perch",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 600,
		MinWeight = 0.7,
		MaxWeight = 2.0,
		SpawnWeight = 16,
		BaseOddsDenom = 10,
		SizeClass = "M",
		Flavor = "A cheerful little fish that loves the warm shallows.",
	}),
	Bluegill = table.freeze({
		Id = "Bluegill",
		DisplayName = "Bluegill",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland", "LanternHarbor" }),
		BaseValue = 500,
		MinWeight = 0.4,
		MaxWeight = 1.3,
		SpawnWeight = 18,
		BaseOddsDenom = 7,
		SizeClass = "S",
		Flavor = "Playful and bold, nibbling near every wooden pier from cove to harbor.",
	}),
	Carp = table.freeze({
		Id = "Carp",
		DisplayName = "Carp",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "SunnyIsland", "LanternHarbor" }),
		BaseValue = 600,
		MinWeight = 1.2,
		MaxWeight = 3.2,
		SpawnWeight = 14,
		BaseOddsDenom = 11,
		SizeClass = "M",
		Flavor = "A calm, sturdy cruiser that drifts unhurried through coastal shallows.",
	}),
	Anchovy = table.freeze({
		Id = "Anchovy",
		DisplayName = "Anchovy",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 450,
		MinWeight = 0.2,
		MaxWeight = 0.6,
		SpawnWeight = 24,
		BaseOddsDenom = 3,
		SizeClass = "S",
		Flavor = "Zippy harbor swimmers that school tightly around the stone quay.",
	}),
	Smelt = table.freeze({
		Id = "Smelt",
		DisplayName = "Smelt",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 500,
		MinWeight = 0.3,
		MaxWeight = 0.9,
		SpawnWeight = 22,
		BaseOddsDenom = 5,
		SizeClass = "S",
		Flavor = "Slender and bright, riding the cool evening tide into Lantern Harbor.",
	}),
	Herring = table.freeze({
		Id = "Herring",
		DisplayName = "Herring",
		Rarity = "Common",
		RarityRank = 1,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 550,
		MinWeight = 0.6,
		MaxWeight = 1.8,
		SpawnWeight = 18,
		BaseOddsDenom = 9,
		SizeClass = "M",
		Flavor = "Travels in steady silver ribbons along the outer harbor wall.",
	}),

	-- Uncommon (10) — Net: Rope, mean BaseValue = 1250.0 (2.5x Common)
	Mullet = table.freeze({
		Id = "Mullet",
		DisplayName = "Mullet",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "SunnyIsland", "LanternHarbor" }),
		BaseValue = 1100,
		MinWeight = 1.0,
		MaxWeight = 2.6,
		SpawnWeight = 9,
		BaseOddsDenom = 12,
		SizeClass = "M",
		Flavor = "Known for joyful leaps across calm cove water at golden hour.",
	}),
	Butterfish = table.freeze({
		Id = "Butterfish",
		DisplayName = "Butterfish",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "SunnyIsland", "LanternHarbor" }),
		BaseValue = 1150,
		MinWeight = 0.8,
		MaxWeight = 2.2,
		SpawnWeight = 9,
		BaseOddsDenom = 14,
		SizeClass = "M",
		Flavor = "Smooth, gleaming scales that catch the soft glow of dock lanterns.",
	}),
	Bass = table.freeze({
		Id = "Bass",
		DisplayName = "Bass",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 1200,
		MinWeight = 1.4,
		MaxWeight = 3.8,
		SpawnWeight = 8,
		BaseOddsDenom = 16,
		SizeClass = "M",
		Flavor = "A proud cove hunter that lurks in the deeper shadows past the pier.",
	}),
	Trout = table.freeze({
		Id = "Trout",
		DisplayName = "Trout",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 1250,
		MinWeight = 1.3,
		MaxWeight = 3.5,
		SpawnWeight = 8,
		BaseOddsDenom = 22,
		SizeClass = "M",
		Flavor = "Sleek and speckled, preferring the clearest currents off Sunny Island.",
	}),
	Catfish = table.freeze({
		Id = "Catfish",
		DisplayName = "Catfish",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 1350,
		MinWeight = 2.2,
		MaxWeight = 5.6,
		SpawnWeight = 6,
		BaseOddsDenom = 28,
		SizeClass = "L",
		Flavor = "Whiskered and mellow, resting peacefully along the sandy floor.",
	}),
	SunCarp = table.freeze({
		Id = "SunCarp",
		DisplayName = "Sun Carp",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "SunnyIsland" }),
		BaseValue = 1400,
		MinWeight = 1.8,
		MaxWeight = 4.6,
		SpawnWeight = 6,
		BaseOddsDenom = 30,
		SizeClass = "L",
		Flavor = "Its scales shine brighter on sunny days.",
	}),
	Mackerel = table.freeze({
		Id = "Mackerel",
		DisplayName = "Mackerel",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 1200,
		MinWeight = 1.4,
		MaxWeight = 3.8,
		SpawnWeight = 8,
		BaseOddsDenom = 18,
		SizeClass = "M",
		Flavor = "Fast blue-green stripes built for cruising the breezy harbor channel.",
	}),
	Garfish = table.freeze({
		Id = "Garfish",
		DisplayName = "Garfish",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 1250,
		MinWeight = 1.2,
		MaxWeight = 3.4,
		SpawnWeight = 8,
		BaseOddsDenom = 20,
		SizeClass = "M",
		Flavor = "Long and needle-quick, gliding just beneath the harbor ripples.",
	}),
	Snapper = table.freeze({
		Id = "Snapper",
		DisplayName = "Snapper",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 1300,
		MinWeight = 2.0,
		MaxWeight = 5.0,
		SpawnWeight = 7,
		BaseOddsDenom = 24,
		SizeClass = "L",
		Flavor = "A rosy-finned harbor prize loved by quay cooks and collectors alike.",
	}),
	LanternFish = table.freeze({
		Id = "LanternFish",
		DisplayName = "Lantern Fish",
		Rarity = "Uncommon",
		RarityRank = 2,
		Zones = table.freeze({ "LanternHarbor" }),
		BaseValue = 1300,
		MinWeight = 1.5,
		MaxWeight = 4.0,
		SpawnWeight = 6,
		BaseOddsDenom = 26,
		SizeClass = "M",
		Flavor = "Follows the harbor lights home at night.",
	}),

	-- Unusual (9) — Net: Reed, Zone: Driftshore, mean BaseValue = 3000.0
	Tilapia = table.freeze({
		Id = "Tilapia",
		DisplayName = "Tilapia",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 2750,
		MinWeight = 0.9,
		MaxWeight = 2.6,
		SpawnWeight = 15,
		BaseOddsDenom = 40,
		SizeClass = "M",
		Flavor = "Warm-water coastal cousin cruising the sheltered inlets of Driftshore.",
	}),
	Crappie = table.freeze({
		Id = "Crappie",
		DisplayName = "Crappie",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 2850,
		MinWeight = 0.7,
		MaxWeight = 2.1,
		SpawnWeight = 15,
		BaseOddsDenom = 45,
		SizeClass = "S",
		Flavor = "Dappled little schooler hovering quietly beneath drifting foam lines.",
	}),
	Whitefish = table.freeze({
		Id = "Whitefish",
		DisplayName = "Whitefish",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 3000,
		MinWeight = 1.4,
		MaxWeight = 3.8,
		SpawnWeight = 14,
		BaseOddsDenom = 55,
		SizeClass = "M",
		Flavor = "Clean, silver-flanked swimmer favoring the crisp outer Driftshore currents.",
	}),
	Grayling = table.freeze({
		Id = "Grayling",
		DisplayName = "Grayling",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 3150,
		MinWeight = 1.2,
		MaxWeight = 3.4,
		SpawnWeight = 13,
		BaseOddsDenom = 66,
		SizeClass = "M",
		Flavor = "Carries a sailboat dorsal fin that glints sapphire when breaking the surface.",
	}),
	Pickerel = table.freeze({
		Id = "Pickerel",
		DisplayName = "Pickerel",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 3300,
		MinWeight = 1.8,
		MaxWeight = 4.8,
		SpawnWeight = 12,
		BaseOddsDenom = 80,
		SizeClass = "M",
		Flavor = "Patient ambush swimmer tucked along the sunlit sandbar drop-offs.",
	}),
	Shad = table.freeze({
		Id = "Shad",
		DisplayName = "Shad",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 2700,
		MinWeight = 1.8,
		MaxWeight = 4.5,
		SpawnWeight = 16,
		BaseOddsDenom = 35,
		SizeClass = "M",
		Flavor = "Silver coastal runners that ride the breezy Driftshore swells.",
	}),
	Flounder = table.freeze({
		Id = "Flounder",
		DisplayName = "Flounder",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 2900,
		MinWeight = 2.0,
		MaxWeight = 5.2,
		SpawnWeight = 15,
		BaseOddsDenom = 50,
		SizeClass = "M",
		Flavor = "Rests flat along sunlit sandbars until a net drifts overhead.",
	}),
	Cod = table.freeze({
		Id = "Cod",
		DisplayName = "Cod",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 3100,
		MinWeight = 3.2,
		MaxWeight = 7.8,
		SpawnWeight = 14,
		BaseOddsDenom = 60,
		SizeClass = "L",
		Flavor = "A hearty cold-current traveler prized by harbor kitchens.",
	}),
	Sole = table.freeze({
		Id = "Sole",
		DisplayName = "Sole",
		Rarity = "Unusual",
		RarityRank = 3,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 3250,
		MinWeight = 2.4,
		MaxWeight = 6.0,
		SpawnWeight = 13,
		BaseOddsDenom = 72,
		SizeClass = "M",
		Flavor = "Glides silently across the outer shelf with ribbon-smooth fins.",
	}),

	-- Fine (9) — Net: Bamboo, Zones: Driftshore / Bluewide, mean BaseValue = 7500.0
	Pike = table.freeze({
		Id = "Pike",
		DisplayName = "Pike",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 7500,
		MinWeight = 3.5,
		MaxWeight = 9.5,
		SpawnWeight = 7,
		BaseOddsDenom = 155,
		SizeClass = "L",
		Flavor = "A sharp-snouted predator that strikes fast and tests every net weave.",
		IsResisting = true,
	}),
	Salmon = table.freeze({
		Id = "Salmon",
		DisplayName = "Salmon",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore", "Bluewide" }),
		BaseValue = 7250,
		MinWeight = 3.0,
		MaxWeight = 8.5,
		SpawnWeight = 8,
		BaseOddsDenom = 140,
		SizeClass = "L",
		Flavor = "Strong silvery migratory swimmer bounding cleanly over open swells.",
	}),
	Walleye = table.freeze({
		Id = "Walleye",
		DisplayName = "Walleye",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 7000,
		MinWeight = 2.2,
		MaxWeight = 6.0,
		SpawnWeight = 8,
		BaseOddsDenom = 110,
		SizeClass = "M",
		Flavor = "Pale-eyed twilight hunter drifting along the deeper Driftshore ledges.",
	}),
	Clownfish = table.freeze({
		Id = "Clownfish",
		DisplayName = "Clownfish",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 6750,
		MinWeight = 0.5,
		MaxWeight = 1.4,
		SpawnWeight = 9,
		BaseOddsDenom = 95,
		SizeClass = "S",
		Flavor = "Bright orange bands darting playfully around outer shelf currents.",
	}),
	Angelfish = table.freeze({
		Id = "Angelfish",
		DisplayName = "Angelfish",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore" }),
		BaseValue = 7250,
		MinWeight = 1.2,
		MaxWeight = 3.0,
		SpawnWeight = 8,
		BaseOddsDenom = 125,
		SizeClass = "M",
		Flavor = "Graceful tall fins that shimmer like stained glass in clear water.",
	}),
	ReefRay = table.freeze({
		Id = "ReefRay",
		DisplayName = "Reef Ray",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore", "Bluewide" }),
		BaseValue = 7750,
		MinWeight = 4.5,
		MaxWeight = 11.0,
		SpawnWeight = 7,
		BaseOddsDenom = 185,
		SizeClass = "L",
		Flavor = "Sweeps wide turquoise circles where the coastal shelf drops away.",
	}),
	KelpEel = table.freeze({
		Id = "KelpEel",
		DisplayName = "Kelp Eel",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore", "Bluewide" }),
		BaseValue = 7750,
		MinWeight = 2.5,
		MaxWeight = 6.8,
		SpawnWeight = 7,
		BaseOddsDenom = 170,
		SizeClass = "M",
		Flavor = "Olive-green ribbon winding gracefully between swaying current lines.",
	}),
	Pufferfish = table.freeze({
		Id = "Pufferfish",
		DisplayName = "Pufferfish",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore", "Bluewide" }),
		BaseValue = 8000,
		MinWeight = 1.0,
		MaxWeight = 2.8,
		SpawnWeight = 7,
		BaseOddsDenom = 200,
		SizeClass = "S",
		Flavor = "Plump and spiky-sweet, bobbing along calmly like a floating lantern.",
	}),
	Barracuda = table.freeze({
		Id = "Barracuda",
		DisplayName = "Barracuda",
		Rarity = "Fine",
		RarityRank = 4,
		Zones = table.freeze({ "Driftshore", "Bluewide" }),
		BaseValue = 8250,
		MinWeight = 5.0,
		MaxWeight = 12.5,
		SpawnWeight = 6,
		BaseOddsDenom = 220,
		SizeClass = "L",
		Flavor = "A sleek silver arrow that flashes past boats in open water.",
		IsResisting = true,
	}),

	-- Rare (9) — Net: Iron, Zones: Bluewide / DeepReef, mean BaseValue = 20000.0
	Tuna = table.freeze({
		Id = "Tuna",
		DisplayName = "Tuna",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide" }),
		BaseValue = 18500,
		MinWeight = 18.0,
		MaxWeight = 46.0,
		SpawnWeight = 8,
		BaseOddsDenom = 260,
		SizeClass = "L",
		Flavor = "A tireless deep-sea sprinter built for the wide blue expanse.",
	}),
	MahiMahi = table.freeze({
		Id = "MahiMahi",
		DisplayName = "Mahi Mahi",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide" }),
		BaseValue = 19500,
		MinWeight = 10.0,
		MaxWeight = 26.0,
		SpawnWeight = 7,
		BaseOddsDenom = 340,
		SizeClass = "L",
		Flavor = "Dazzling emerald and gold flanks leaping across sunny Bluewide waves.",
	}),
	Swordfish = table.freeze({
		Id = "Swordfish",
		DisplayName = "Swordfish",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide" }),
		BaseValue = 20750,
		MinWeight = 25.0,
		MaxWeight = 65.0,
		SpawnWeight = 6,
		BaseOddsDenom = 560,
		SizeClass = "L",
		Flavor = "Cuts the deep horizon with a gleaming blade and fearless grace.",
		IsResisting = true,
	}),
	Sturgeon = table.freeze({
		Id = "Sturgeon",
		DisplayName = "Sturgeon",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide" }),
		BaseValue = 21250,
		MinWeight = 22.0,
		MaxWeight = 58.0,
		SpawnWeight = 5,
		BaseOddsDenom = 620,
		SizeClass = "L",
		Flavor = "An armored ocean elder said to remember every lighthouse beam.",
	}),
	MoonCarp = table.freeze({
		Id = "MoonCarp",
		DisplayName = "Moon Carp",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide" }),
		BaseValue = 19000,
		MinWeight = 6.0,
		MaxWeight = 16.0,
		SpawnWeight = 7,
		BaseOddsDenom = 300,
		SizeClass = "M",
		Flavor = "Pale crescent scales that mirror moonlight across calm Bluewide waves.",
	}),
	MorayEel = table.freeze({
		Id = "MorayEel",
		DisplayName = "Moray Eel",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide", "DeepReef" }),
		BaseValue = 19750,
		MinWeight = 8.0,
		MaxWeight = 22.0,
		SpawnWeight = 7,
		BaseOddsDenom = 380,
		SizeClass = "L",
		Flavor = "Long emerald serpent gliding effortlessly between deep sea ledges.",
	}),
	Stingray = table.freeze({
		Id = "Stingray",
		DisplayName = "Stingray",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide", "DeepReef" }),
		BaseValue = 20000,
		MinWeight = 14.0,
		MaxWeight = 36.0,
		SpawnWeight = 6,
		BaseOddsDenom = 420,
		SizeClass = "L",
		Flavor = "Broad velvet-winged glider sweeping the dark sandy channels.",
	}),
	Halibut = table.freeze({
		Id = "Halibut",
		DisplayName = "Halibut",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide", "DeepReef" }),
		BaseValue = 20500,
		MinWeight = 20.0,
		MaxWeight = 52.0,
		SpawnWeight = 6,
		BaseOddsDenom = 460,
		SizeClass = "L",
		Flavor = "Heavy flatfish giant resting motionless over deep cold shelves.",
	}),
	ArcticChar = table.freeze({
		Id = "ArcticChar",
		DisplayName = "Arctic Char",
		Rarity = "Rare",
		RarityRank = 5,
		Zones = table.freeze({ "Bluewide" }),
		BaseValue = 20750,
		MinWeight = 5.5,
		MaxWeight = 14.5,
		SpawnWeight = 6,
		BaseOddsDenom = 510,
		SizeClass = "M",
		Flavor = "Flame-bellied northern wanderer thriving where icy offshore currents meet.",
	}),

	-- DoubleRare (9) — Net: Steel, Zones: DeepReef / SunkenReach, mean BaseValue = 50000.0
	Marlin = table.freeze({
		Id = "Marlin",
		DisplayName = "Marlin",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef" }),
		BaseValue = 46000,
		MinWeight = 45.0,
		MaxWeight = 120.0,
		SpawnWeight = 8,
		BaseOddsDenom = 750,
		SizeClass = "L",
		Flavor = "Slices through Deep Reef swells with a cobalt crest and dazzling speed.",
		IsResisting = true,
	}),
	Sailfish = table.freeze({
		Id = "Sailfish",
		DisplayName = "Sailfish",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef" }),
		BaseValue = 47000,
		MinWeight = 35.0,
		MaxWeight = 95.0,
		SpawnWeight = 8,
		BaseOddsDenom = 850,
		SizeClass = "L",
		Flavor = "Unfurls a tall sapphire sail as it dances across the outer currents.",
	}),
	MantaRay = table.freeze({
		Id = "MantaRay",
		DisplayName = "Manta Ray",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef" }),
		BaseValue = 50000,
		MinWeight = 80.0,
		MaxWeight = 210.0,
		SpawnWeight = 7,
		BaseOddsDenom = 1200,
		SizeClass = "L",
		Flavor = "Glides like a gentle sea kite above the glowing Deep Reef drop-off.",
	}),
	Hammerhead = table.freeze({
		Id = "Hammerhead",
		DisplayName = "Hammerhead",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef", "SunkenReach" }),
		BaseValue = 52000,
		MinWeight = 90.0,
		MaxWeight = 240.0,
		SpawnWeight = 6,
		BaseOddsDenom = 1500,
		SizeClass = "L",
		Flavor = "Patrols the twilight ridge between Deep Reef and the Sunken Reach.",
		IsResisting = true,
	}),
	Oarfish = table.freeze({
		Id = "Oarfish",
		DisplayName = "Oarfish",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef", "SunkenReach" }),
		BaseValue = 54000,
		MinWeight = 65.0,
		MaxWeight = 180.0,
		SpawnWeight = 5,
		BaseOddsDenom = 1800,
		SizeClass = "L",
		Flavor = "A shimmering silver ribbon that rises from abyssal trenches at dusk.",
	}),
	StormEel = table.freeze({
		Id = "StormEel",
		DisplayName = "Storm Eel",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef" }),
		BaseValue = 48000,
		MinWeight = 24.0,
		MaxWeight = 65.0,
		SpawnWeight = 7,
		BaseOddsDenom = 950,
		SizeClass = "L",
		Flavor = "Crackles across whitecap swells like a lightning streak beneath the foam.",
	}),
	PearlShark = table.freeze({
		Id = "PearlShark",
		DisplayName = "Pearl Shark",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef" }),
		BaseValue = 49000,
		MinWeight = 55.0,
		MaxWeight = 145.0,
		SpawnWeight = 7,
		BaseOddsDenom = 1050,
		SizeClass = "L",
		Flavor = "Iridescent nacre-grey prowler circling the glowing spires of Deep Reef.",
		IsResisting = true,
	}),
	GiantGrouper = table.freeze({
		Id = "GiantGrouper",
		DisplayName = "Giant Grouper",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef", "SunkenReach" }),
		BaseValue = 51000,
		MinWeight = 70.0,
		MaxWeight = 185.0,
		SpawnWeight = 6,
		BaseOddsDenom = 1350,
		SizeClass = "L",
		Flavor = "Broad, mossy sea boulder of a fish guarding sunken coral arches.",
	}),
	Anglerfish = table.freeze({
		Id = "Anglerfish",
		DisplayName = "Anglerfish",
		Rarity = "DoubleRare",
		RarityRank = 6,
		Zones = table.freeze({ "DeepReef", "SunkenReach" }),
		BaseValue = 53000,
		MinWeight = 18.0,
		MaxWeight = 48.0,
		SpawnWeight = 5,
		BaseOddsDenom = 1650,
		SizeClass = "M",
		Flavor = "Bobs a tiny warm lure above the pitch-black abyssal shelf.",
	}),

	-- SuperRare (9) — Net: Silver, Zones: DeepReef / SunkenReach, mean BaseValue = 120000.0
	BluefinTuna = table.freeze({
		Id = "BluefinTuna",
		DisplayName = "Bluefin Tuna",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 110000,
		MinWeight = 110.0,
		MaxWeight = 290.0,
		SpawnWeight = 6,
		BaseOddsDenom = 2200,
		SizeClass = "L",
		Flavor = "A legendary deep-sea monarch prized across every harbor in the archipelago.",
	}),
	MolaMola = table.freeze({
		Id = "MolaMola",
		DisplayName = "Mola Mola",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 115000,
		MinWeight = 140.0,
		MaxWeight = 360.0,
		SpawnWeight = 6,
		BaseOddsDenom = 2500,
		SizeClass = "L",
		Flavor = "A colossal sun-basking gentle giant drifting peacefully over the trench.",
	}),
	GreatWhite = table.freeze({
		Id = "GreatWhite",
		DisplayName = "Great White",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 122500,
		MinWeight = 220.0,
		MaxWeight = 540.0,
		SpawnWeight = 5,
		BaseOddsDenom = 3500,
		SizeClass = "L",
		Flavor = "An apex silhouette that turns the deepest waters dead silent as it passes.",
		IsResisting = true,
	}),
	WhaleShark = table.freeze({
		Id = "WhaleShark",
		DisplayName = "Whale Shark",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 125000,
		MinWeight = 320.0,
		MaxWeight = 780.0,
		SpawnWeight = 4,
		BaseOddsDenom = 4600,
		SizeClass = "L",
		Flavor = "Star-speckled and serene, swimming like a living constellation beneath the waves.",
		IsResisting = true,
	}),
	Coelacanth = table.freeze({
		Id = "Coelacanth",
		DisplayName = "Coelacanth",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 127500,
		MinWeight = 55.0,
		MaxWeight = 140.0,
		SpawnWeight = 4,
		BaseOddsDenom = 5000,
		SizeClass = "L",
		Flavor = "An ancient lantern-eyed relic from the oldest floor of the Sunken Reach.",
	}),
	TigerShark = table.freeze({
		Id = "TigerShark",
		DisplayName = "Tiger Shark",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 115000,
		MinWeight = 180.0,
		MaxWeight = 440.0,
		SpawnWeight = 5,
		BaseOddsDenom = 2800,
		SizeClass = "L",
		Flavor = "Bold dark stripes prowling the outer storm border above the trench.",
		IsResisting = true,
	}),
	MakoShark = table.freeze({
		Id = "MakoShark",
		DisplayName = "Mako Shark",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 117500,
		MinWeight = 150.0,
		MaxWeight = 370.0,
		SpawnWeight = 5,
		BaseOddsDenom = 3100,
		SizeClass = "L",
		Flavor = "Blue-torpedo predator built for breathtaking bursts across open trench water.",
		IsResisting = true,
	}),
	ThresherShark = table.freeze({
		Id = "ThresherShark",
		DisplayName = "Thresher Shark",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "DeepReef", "SunkenReach" }),
		BaseValue = 122500,
		MinWeight = 130.0,
		MaxWeight = 320.0,
		SpawnWeight = 5,
		BaseOddsDenom = 3800,
		SizeClass = "L",
		Flavor = "Whips its long scythe tail through shimmering schools over the abyss.",
		IsResisting = true,
	}),
	Sawfish = table.freeze({
		Id = "Sawfish",
		DisplayName = "Sawfish",
		Rarity = "SuperRare",
		RarityRank = 7,
		Zones = table.freeze({ "SunkenReach" }),
		BaseValue = 125000,
		MinWeight = 160.0,
		MaxWeight = 400.0,
		SpawnWeight = 4,
		BaseOddsDenom = 4200,
		SizeClass = "L",
		Flavor = "Sweeps a toothed bronze blade just above ancient sunken wrecks.",
		IsResisting = true,
	}),
}

local Order: { string } = table.freeze({
	"Minnow",
	"Sardine",
	"Goby",
	"Sunfish",
	"Perch",
	"Bluegill",
	"Carp",
	"Anchovy",
	"Smelt",
	"Herring",
	"Mullet",
	"Butterfish",
	"Bass",
	"Trout",
	"Catfish",
	"SunCarp",
	"Mackerel",
	"Garfish",
	"Snapper",
	"LanternFish",
	"Tilapia",
	"Crappie",
	"Whitefish",
	"Grayling",
	"Pickerel",
	"Shad",
	"Flounder",
	"Cod",
	"Sole",
	"Pike",
	"Salmon",
	"Walleye",
	"Clownfish",
	"Angelfish",
	"ReefRay",
	"KelpEel",
	"Pufferfish",
	"Barracuda",
	"Tuna",
	"MahiMahi",
	"Swordfish",
	"Sturgeon",
	"MoonCarp",
	"MorayEel",
	"Stingray",
	"Halibut",
	"ArcticChar",
	"Marlin",
	"Sailfish",
	"MantaRay",
	"Hammerhead",
	"Oarfish",
	"StormEel",
	"PearlShark",
	"GiantGrouper",
	"Anglerfish",
	"BluefinTuna",
	"MolaMola",
	"GreatWhite",
	"WhaleShark",
	"Coelacanth",
	"TigerShark",
	"MakoShark",
	"ThresherShark",
	"Sawfish",
})

local LegacyIdMigrations: { [string]: string } = table.freeze({
	SunnyMinnow = "Minnow",
	HarborSardine = "Sardine",
	BreezeAnchovy = "Anchovy",
	PebbleGoby = "Goby",
	DriftwoodPerch = "Perch",
	LanternBream = "LanternFish",
	AmberFlounder = "SunCarp",
	TidepoolSnapper = "Snapper",
	CoralMackerel = "Mackerel",
})

local Mutations: { MutationSpec } = table.freeze({
	table.freeze({ Id = "Gold", Multiplier = 2.5, Weight = 22 }),
	table.freeze({ Id = "Bubble", Multiplier = 1.75, Weight = 34 }),
	table.freeze({ Id = "Moss", Multiplier = 1.5, Weight = 40 }),
	table.freeze({ Id = "Frost", Multiplier = 2.0, Weight = 26 }),
	table.freeze({ Id = "Lantern", Multiplier = 2.25, Weight = 24 }),
	table.freeze({ Id = "Coral", Multiplier = 2.0, Weight = 26 }),
	table.freeze({ Id = "Storm", Multiplier = 3.0, Weight = 16 }),
	table.freeze({ Id = "Star", Multiplier = 3.5, Weight = 12 }),
	table.freeze({ Id = "Shadow", Multiplier = 4.0, Weight = 10 }),
	table.freeze({ Id = "Rainbow", Multiplier = 10.0, Weight = 2 }),
})

local ShadowSizes: { [string]: ShadowSizeSpec } = table.freeze({
	S = table.freeze({
		BodyLength = 2.9,
		BodyWidth = 1.15,
		BodyThickness = 0.28,
		TailLength = 0.95,
		TailWidth = 0.9,
	}),
	M = table.freeze({
		BodyLength = 4.0,
		BodyWidth = 1.55,
		BodyThickness = 0.34,
		TailLength = 1.25,
		TailWidth = 1.15,
	}),
	L = table.freeze({
		BodyLength = 5.2,
		BodyWidth = 2.05,
		BodyThickness = 0.4,
		TailLength = 1.55,
		TailWidth = 1.45,
	}),
})

local HotspotTypes: { [HotspotTypeId]: HotspotTypeSpec } = table.freeze({
	FeedingFrenzy = table.freeze({
		Id = "FeedingFrenzy",
		Weight = 65,
		IntervalMultiplier = 0.80,
		BonusLuck = 0.30,
		MutationChanceMult = 1.20,
		MutationWeightMults = nil,
		ExtraShadowsMin = 30,
		ExtraShadowsMax = 40,
		VisualFishMin = 20,
		VisualFishMax = 28,
		BonusStock = 1,
		MinRarityRankBias = nil,
		RingColor = Color3.fromRGB(255, 206, 78),
	}),
	ShimmeringSchool = table.freeze({
		Id = "ShimmeringSchool",
		Weight = 35,
		IntervalMultiplier = 0.90,
		BonusLuck = 0.45,
		MutationChanceMult = 1.50,
		MutationWeightMults = table.freeze({
			Gold = 2.0,
			Bubble = 2.0,
			Star = 2.0,
			Rainbow = 1.35,
		}),
		ExtraShadowsMin = 16,
		ExtraShadowsMax = 24,
		VisualFishMin = 28,
		VisualFishMax = 36,
		BonusStock = 0,
		MinRarityRankBias = 2,
		RingColor = Color3.fromRGB(92, 234, 255),
	}),
})

local HotspotSettings = table.freeze({
	MAX_ACTIVE = 4,
	INITIAL_SPAWN_MIN = 15,
	INITIAL_SPAWN_MAX = 25,
	SPAWN_INTERVAL_MIN = 35,
	SPAWN_INTERVAL_MAX = 55,
	DURATION_SECONDS = 90,
	STARTER_RADIUS = 14,
	OUTER_RADIUS = 16,
	MIN_HOTSPOT_SEPARATION = 40,
	PLAYER_NEAR_RADIUS = 220,
	PLAYER_NEAR_WEIGHT = 3,
	BASE_ZONE_WEIGHT = 1,
	EXTRA_STOCK_CAP = 6,
})

local TrophySettings = table.freeze({
	MAX_ACTIVE = 1,
	INITIAL_SPAWN_MIN = 45,
	INITIAL_SPAWN_MAX = 65,
	RESPAWN_MIN = 120,
	RESPAWN_MAX = 165,
	LIFETIME_SECONDS = 120,
	STOCK = 1,
	LEG_MIN = 22,
	LEG_MAX = 42,
	SPEED_MIN = 2.6,
	SPEED_MAX = 3.4,
	PAUSE_MIN = 0.8,
	PAUSE_MAX = 1.4,
	BITE_CHANCE = 0.95,
	BONUS_LUCK = 0.60,
	MUTATION_CHANCE_MULT = 1.65,
	WEIGHT_MIN_T = 0.65,
	VISUAL_SCALE = 1.45,
	LOCK_CATCH_GRACE_STUDS = 4.5,
})

local AssetPaths = table.freeze({
	Root = "Assets",
	FishModels = "FishModels",
	ShadowModels = "ShadowModels",
	CommonFolder = "Common",
	UncommonFolder = "Uncommon",
	UnusualFolder = "Unusual",
	FineFolder = "Fine",
	RareFolder = "Rare",
	DoubleRareFolder = "DoubleRare",
	SuperRareFolder = "SuperRare",
})

local Animations = table.freeze({
	SwimLoop = "rbxassetid://PASTE_SWIM_LOOP_ID",
	FlopLoop = "rbxassetid://PASTE_FLOP_LOOP_ID",
})

local CommonVisuals: { [string]: FishVisualSpec } = table.freeze({
	-- Oval Swimmers
	Sardine = table.freeze({
		HeroModelName = "Fish_Sardine",
		HeroFolder = "Common",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.12,
	}),
	Herring = table.freeze({
		HeroModelName = "Fish_Herring",
		HeroFolder = "Common",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.02,
	}),
	-- Slender Darters
	Minnow = table.freeze({
		HeroModelName = "Fish_Minnow",
		HeroFolder = "Common",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.28,
	}),
	Anchovy = table.freeze({
		HeroModelName = "Fish_Anchovy",
		HeroFolder = "Common",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.32,
	}),
	Smelt = table.freeze({
		HeroModelName = "Fish_Smelt",
		HeroFolder = "Common",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.18,
	}),
	-- Deeper / Arched / Disky
	Perch = table.freeze({
		HeroModelName = "Fish_Perch",
		HeroFolder = "Common",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.96,
	}),
	Carp = table.freeze({
		HeroModelName = "Fish_Carp",
		HeroFolder = "Common",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.84,
	}),
	Sunfish = table.freeze({
		HeroModelName = "Fish_Sunfish",
		HeroFolder = "Common",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 1.00,
	}),
	Bluegill = table.freeze({
		HeroModelName = "Fish_Bluegill",
		HeroFolder = "Common",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 1.02,
	}),
	-- Bottom / Broad-Pectoral
	Goby = table.freeze({
		HeroModelName = "Fish_Goby",
		HeroFolder = "Common",
		ShadowGroup = "Bottom",
		ShadowModelName = "Shadow_Bottom",
		BaseAnimSpeed = 0.90,
	}),
	-- Uncommon (10) — Batch 2
	Mullet = table.freeze({
		HeroModelName = "Fish_Mullet",
		HeroFolder = "Uncommon",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.15,
	}),
	Trout = table.freeze({
		HeroModelName = "Fish_Trout",
		HeroFolder = "Uncommon",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.05,
	}),
	Mackerel = table.freeze({
		HeroModelName = "Fish_Mackerel",
		HeroFolder = "Uncommon",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.25,
	}),
	Bass = table.freeze({
		HeroModelName = "Fish_Bass",
		HeroFolder = "Uncommon",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 1.00,
	}),
	Snapper = table.freeze({
		HeroModelName = "Fish_Snapper",
		HeroFolder = "Uncommon",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 1.00,
	}),
	Butterfish = table.freeze({
		HeroModelName = "Fish_Butterfish",
		HeroFolder = "Uncommon",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 1.10,
	}),
	SunCarp = table.freeze({
		HeroModelName = "Fish_SunCarp",
		HeroFolder = "Uncommon",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.88,
	}),
	Catfish = table.freeze({
		HeroModelName = "Fish_Catfish",
		HeroFolder = "Uncommon",
		ShadowGroup = "Bottom",
		ShadowModelName = "Shadow_Bottom",
		BaseAnimSpeed = 0.82,
	}),
	Garfish = table.freeze({
		HeroModelName = "Fish_Garfish",
		HeroFolder = "Uncommon",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 0.95,
	}),
	LanternFish = table.freeze({
		HeroModelName = "Fish_LanternFish",
		HeroFolder = "Uncommon",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.05,
	}),
	-- Unusual (9) — Batch 3 (Driftshore)
	Tilapia = table.freeze({
		HeroModelName = "Fish_Tilapia",
		HeroFolder = "Unusual",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.98,
	}),
	Crappie = table.freeze({
		HeroModelName = "Fish_Crappie",
		HeroFolder = "Unusual",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.92,
	}),
	Whitefish = table.freeze({
		HeroModelName = "Fish_Whitefish",
		HeroFolder = "Unusual",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.05,
	}),
	Grayling = table.freeze({
		HeroModelName = "Fish_Grayling",
		HeroFolder = "Unusual",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.22,
	}),
	Pickerel = table.freeze({
		HeroModelName = "Fish_Pickerel",
		HeroFolder = "Unusual",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 0.90,
	}),
	Shad = table.freeze({
		HeroModelName = "Fish_Shad",
		HeroFolder = "Unusual",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.15,
	}),
	Flounder = table.freeze({
		HeroModelName = "Fish_Flounder",
		HeroFolder = "Unusual",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.88,
	}),
	Cod = table.freeze({
		HeroModelName = "Fish_Cod",
		HeroFolder = "Unusual",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 0.86,
	}),
	Sole = table.freeze({
		HeroModelName = "Fish_Sole",
		HeroFolder = "Unusual",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.92,
	}),
	-- Fine (9) — Batch 4 (Driftshore / Bluewide)
	Pike = table.freeze({
		HeroModelName = "Fish_Pike",
		HeroFolder = "Fine",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.05,
	}),
	Salmon = table.freeze({
		HeroModelName = "Fish_Salmon",
		HeroFolder = "Fine",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.12,
	}),
	Walleye = table.freeze({
		HeroModelName = "Fish_Walleye",
		HeroFolder = "Fine",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 0.96,
	}),
	Clownfish = table.freeze({
		HeroModelName = "Fish_Clownfish",
		HeroFolder = "Fine",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 1.18,
	}),
	Angelfish = table.freeze({
		HeroModelName = "Fish_Angelfish",
		HeroFolder = "Fine",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.90,
	}),
	ReefRay = table.freeze({
		HeroModelName = "Fish_ReefRay",
		HeroFolder = "Fine",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.88,
	}),
	KelpEel = table.freeze({
		HeroModelName = "Fish_KelpEel",
		HeroFolder = "Fine",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 0.95,
	}),
	Pufferfish = table.freeze({
		HeroModelName = "Fish_Pufferfish",
		HeroFolder = "Fine",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.92,
	}),
	Barracuda = table.freeze({
		HeroModelName = "Fish_Barracuda",
		HeroFolder = "Fine",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.16,
	}),
	-- Rare (9) — Batch 5 (Bluewide / DeepReef)
	Tuna = table.freeze({
		HeroModelName = "Fish_Tuna",
		HeroFolder = "Rare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.15,
	}),
	MahiMahi = table.freeze({
		HeroModelName = "Fish_MahiMahi",
		HeroFolder = "Rare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.18,
	}),
	Swordfish = table.freeze({
		HeroModelName = "Fish_Swordfish",
		HeroFolder = "Rare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.12,
	}),
	Sturgeon = table.freeze({
		HeroModelName = "Fish_Sturgeon",
		HeroFolder = "Rare",
		ShadowGroup = "Bottom",
		ShadowModelName = "Shadow_Bottom",
		BaseAnimSpeed = 0.80,
	}),
	MoonCarp = table.freeze({
		HeroModelName = "Fish_MoonCarp",
		HeroFolder = "Rare",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 0.88,
	}),
	MorayEel = table.freeze({
		HeroModelName = "Fish_MorayEel",
		HeroFolder = "Rare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 0.94,
	}),
	Stingray = table.freeze({
		HeroModelName = "Fish_Stingray",
		HeroFolder = "Rare",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.86,
	}),
	Halibut = table.freeze({
		HeroModelName = "Fish_Halibut",
		HeroFolder = "Rare",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.84,
	}),
	ArcticChar = table.freeze({
		HeroModelName = "Fish_ArcticChar",
		HeroFolder = "Rare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.05,
	}),
	-- DoubleRare (9) — Batch 6 (DeepReef / SunkenReach)
	Marlin = table.freeze({
		HeroModelName = "Fish_Marlin",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.15,
	}),
	Sailfish = table.freeze({
		HeroModelName = "Fish_Sailfish",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.12,
	}),
	MantaRay = table.freeze({
		HeroModelName = "Fish_MantaRay",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.84,
	}),
	Hammerhead = table.freeze({
		HeroModelName = "Fish_Hammerhead",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.02,
	}),
	Oarfish = table.freeze({
		HeroModelName = "Fish_Oarfish",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 0.88,
	}),
	StormEel = table.freeze({
		HeroModelName = "Fish_StormEel",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.08,
	}),
	PearlShark = table.freeze({
		HeroModelName = "Fish_PearlShark",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.04,
	}),
	GiantGrouper = table.freeze({
		HeroModelName = "Fish_GiantGrouper",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Oval",
		ShadowModelName = "Shadow_Oval",
		BaseAnimSpeed = 0.78,
	}),
	Anglerfish = table.freeze({
		HeroModelName = "Fish_Anglerfish",
		HeroFolder = "DoubleRare",
		ShadowGroup = "Bottom",
		ShadowModelName = "Shadow_Bottom",
		BaseAnimSpeed = 0.82,
	}),
	-- SuperRare (9) — Batch 7 (DeepReef / SunkenReach)
	BluefinTuna = table.freeze({
		HeroModelName = "Fish_BluefinTuna",
		HeroFolder = "SuperRare",
		ShadowGroup = "Slender",
		ShadowModelName = "Shadow_Slender",
		BaseAnimSpeed = 1.12,
	}),
	MolaMola = table.freeze({
		HeroModelName = "Fish_MolaMola",
		HeroFolder = "SuperRare",
		ShadowGroup = "Disky",
		ShadowModelName = "Shadow_Disky",
		BaseAnimSpeed = 0.76,
	}),
	GreatWhite = table.freeze({
		HeroModelName = "Fish_GreatWhite",
		HeroFolder = "SuperRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 0.96,
	}),
	WhaleShark = table.freeze({
		HeroModelName = "Fish_WhaleShark",
		HeroFolder = "SuperRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 0.78,
	}),
	Coelacanth = table.freeze({
		HeroModelName = "Fish_Coelacanth",
		HeroFolder = "SuperRare",
		ShadowGroup = "Bottom",
		ShadowModelName = "Shadow_Bottom",
		BaseAnimSpeed = 0.80,
	}),
	TigerShark = table.freeze({
		HeroModelName = "Fish_TigerShark",
		HeroFolder = "SuperRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 0.98,
	}),
	MakoShark = table.freeze({
		HeroModelName = "Fish_MakoShark",
		HeroFolder = "SuperRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.18,
	}),
	ThresherShark = table.freeze({
		HeroModelName = "Fish_ThresherShark",
		HeroFolder = "SuperRare",
		ShadowGroup = "Spear",
		ShadowModelName = "Shadow_Spear",
		BaseAnimSpeed = 1.06,
	}),
	Sawfish = table.freeze({
		HeroModelName = "Fish_Sawfish",
		HeroFolder = "SuperRare",
		ShadowGroup = "Flat",
		ShadowModelName = "Shadow_Flat",
		BaseAnimSpeed = 0.86,
	}),
})

-- All 65 launch species now have hero models; keep fallback table for future tiers.
local ShadowOnlyGroups: { [string]: ShadowGroupId } = table.freeze({})

local ShadowModelNames: { [ShadowGroupId]: string } = table.freeze({
	Oval = "Shadow_Oval",
	Slender = "Shadow_Slender",
	Disky = "Shadow_Disky",
	Bottom = "Shadow_Bottom",
	Spear = "Shadow_Spear",
	Flat = "Shadow_Flat",
})

local ArchetypeBehaviors: { [ShadowGroupId]: ArchetypeBehaviorSpec } = table.freeze({
	Oval = table.freeze({
		Id = "Oval",
		CruiseSpeed = 2.6,
		BurstSpeed = 5.4,
		TurnRate = 3.8,
		WanderNoise = 0.28,
		Cohesion = 0.72,
		FleeRadius = 8.5,
		AggressionType = "Calm",
	}),
	Slender = table.freeze({
		Id = "Slender",
		CruiseSpeed = 3.2,
		BurstSpeed = 6.8,
		TurnRate = 5.2,
		WanderNoise = 0.42,
		Cohesion = 0.85,
		FleeRadius = 10.5,
		AggressionType = "Skittish",
	}),
	Disky = table.freeze({
		Id = "Disky",
		CruiseSpeed = 2.0,
		BurstSpeed = 4.4,
		TurnRate = 3.0,
		WanderNoise = 0.22,
		Cohesion = 0.55,
		FleeRadius = 7.5,
		AggressionType = "Cautious",
	}),
	Bottom = table.freeze({
		Id = "Bottom",
		CruiseSpeed = 1.6,
		BurstSpeed = 4.8,
		TurnRate = 2.6,
		WanderNoise = 0.18,
		Cohesion = 0.30,
		FleeRadius = 6.5,
		AggressionType = "BottomDweller",
	}),
	Spear = table.freeze({
		Id = "Spear",
		CruiseSpeed = 3.1,
		BurstSpeed = 6.9,
		TurnRate = 4.6,
		WanderNoise = 0.24,
		Cohesion = 0.35,
		FleeRadius = 10.0,
		AggressionType = "Skittish",
	}),
	Flat = table.freeze({
		Id = "Flat",
		CruiseSpeed = 1.75,
		BurstSpeed = 4.6,
		TurnRate = 2.8,
		WanderNoise = 0.20,
		Cohesion = 0.28,
		FleeRadius = 6.5,
		AggressionType = "BottomDweller",
	}),
})

local SizeClassScalars: { [string]: SizeScalarSpec } = table.freeze({
	S = table.freeze({
		ShadowSize = 0.90,
		TurnMultiplier = 1.18,
		StaminaMultiplier = 0.85,
	}),
	M = table.freeze({
		ShadowSize = 1.12,
		TurnMultiplier = 1.00,
		StaminaMultiplier = 1.05,
	}),
	L = table.freeze({
		ShadowSize = 1.38,
		TurnMultiplier = 0.82,
		StaminaMultiplier = 1.30,
	}),
})

local SizeTierScalars: { [SizeTierId]: SizeScalarSpec } = table.freeze({
	Small = table.freeze({
		ShadowSize = 0.82,
		TurnMultiplier = 1.14,
		StaminaMultiplier = 0.85,
	}),
	Normal = table.freeze({
		ShadowSize = 1.00,
		TurnMultiplier = 1.00,
		StaminaMultiplier = 1.00,
	}),
	Big = table.freeze({
		ShadowSize = 1.18,
		TurnMultiplier = 0.92,
		StaminaMultiplier = 1.20,
	}),
	Huge = table.freeze({
		ShadowSize = 1.38,
		TurnMultiplier = 0.84,
		StaminaMultiplier = 1.45,
	}),
	Colossal = table.freeze({
		ShadowSize = 1.65,
		TurnMultiplier = 0.74,
		StaminaMultiplier = 1.80,
	}),
})

local FishConfig = {}

FishConfig.REMOTES_FOLDER = "FishShadows"
FishConfig.REMOTE_NAMES = REMOTE_NAMES
FishConfig.TierBaseValues = TierBaseValues
FishConfig.Fish = table.freeze(Fish)
FishConfig.Order = Order
FishConfig.LegacyIdMigrations = LegacyIdMigrations
FishConfig.Mutations = Mutations
FishConfig.ShadowSizes = ShadowSizes
FishConfig.DEFAULT_SIZE_TIER = DEFAULT_SIZE_TIER
FishConfig.SizeTierOrder = SizeTierOrder
FishConfig.SizeTiers = SizeTiers
FishConfig.RARITY_ODDS_DENOM = RARITY_ODDS_DENOM
FishConfig.HotspotTypes = HotspotTypes
FishConfig.HotspotSettings = HotspotSettings
FishConfig.TrophySettings = TrophySettings
FishConfig.AssetPaths = AssetPaths
FishConfig.Animations = Animations
FishConfig.CommonVisuals = CommonVisuals
FishConfig.ShadowModelNames = ShadowModelNames
FishConfig.ArchetypeBehaviors = ArchetypeBehaviors
FishConfig.SizeClassScalars = SizeClassScalars
FishConfig.SizeTierScalars = SizeTierScalars

local function fishBelongsToZone(fishSpec: FishSpec, zoneId: string): boolean
	for _, z in ipairs(fishSpec.Zones) do
		if z == zoneId then
			return true
		end
	end
	return false
end

function FishConfig.ResolveId(fishId: string?): string?
	if typeof(fishId) ~= "string" then
		return nil
	end
	if FishConfig.Fish[fishId] then
		return fishId
	end
	local migratedId = FishConfig.LegacyIdMigrations[fishId]
	if migratedId and FishConfig.Fish[migratedId] then
		return migratedId
	end
	return nil
end

function FishConfig.Get(fishId: string?): FishSpec?
	local resolvedId = FishConfig.ResolveId(fishId)
	if not resolvedId then
		return nil
	end
	return FishConfig.Fish[resolvedId]
end

FishConfig.GetSpecies = FishConfig.Get

function FishConfig.IsResistingSpecies(fishId: string?): boolean
	local spec = FishConfig.Get(fishId)
	return spec ~= nil and spec.IsResisting == true
end

function FishConfig.IsValidAnimationId(assetId: string?): boolean
	if typeof(assetId) ~= "string" then
		return false
	end
	return string.match(assetId, "^rbxassetid://%d+$") ~= nil
end

function FishConfig.GetVisualSpec(fishId: string?): FishVisualSpec?
	local resolvedId = FishConfig.ResolveId(fishId)
	if not resolvedId then
		return nil
	end
	return CommonVisuals[resolvedId]
end

function FishConfig.GetShadowGroup(fishId: string?): ShadowGroupId?
	local resolvedId = FishConfig.ResolveId(fishId)
	if not resolvedId then return nil end
	local visual = FishConfig.GetVisualSpec(fishId)
	return if visual then visual.ShadowGroup else ShadowOnlyGroups[resolvedId]
end

function FishConfig.GetShadowModelName(shadowGroup: string?): string?
	if typeof(shadowGroup) ~= "string" then
		return nil
	end
	return (ShadowModelNames :: { [string]: string })[shadowGroup]
end

function FishConfig.GetArchetypeBehavior(shadowGroup: string?): ArchetypeBehaviorSpec
	if typeof(shadowGroup) == "string" then
		local spec = (ArchetypeBehaviors :: { [string]: ArchetypeBehaviorSpec })[shadowGroup]
		if spec then
			return spec
		end
	end
	return ArchetypeBehaviors.Oval
end

function FishConfig.GetSizeClassScalar(sizeClass: string?): SizeScalarSpec
	if typeof(sizeClass) == "string" then
		local spec = SizeClassScalars[sizeClass]
		if spec then
			return spec
		end
	end
	return SizeClassScalars.M
end

function FishConfig.GetSizeTierScalar(sizeTier: string?): SizeScalarSpec
	local resolved = FishConfig.ResolveSizeTier(sizeTier)
	return SizeTierScalars[resolved.Id] or SizeTierScalars.Normal
end

function FishConfig.PickDisplaySpeciesForShadow(zoneId: string, shadowGroup: string?, seed: number, rarity: string?): string?
	if typeof(shadowGroup) ~= "string" then
		return nil
	end
	local candidates: { string } = {}
	if typeof(rarity) == "string" and rarity ~= "" then
		for _, fishId in ipairs(FishConfig.Order) do
			local visual = CommonVisuals[fishId]
			if visual and visual.ShadowGroup == shadowGroup then
				local spec = FishConfig.Fish[fishId]
				if spec and spec.Rarity == rarity and fishBelongsToZone(spec, zoneId) then
					table.insert(candidates, fishId)
				end
			end
		end
	end
	if #candidates == 0 then
		for _, fishId in ipairs(FishConfig.Order) do
			local visual = CommonVisuals[fishId]
			if visual and visual.ShadowGroup == shadowGroup then
				local spec = FishConfig.Fish[fishId]
				if spec and fishBelongsToZone(spec, zoneId) then
					table.insert(candidates, fishId)
				end
			end
		end
	end
	if #candidates == 0 then
		for _, fishId in ipairs(FishConfig.Order) do
			local visual = CommonVisuals[fishId]
			if visual and visual.ShadowGroup == shadowGroup then
				table.insert(candidates, fishId)
			end
		end
	end
	if #candidates == 0 then
		return nil
	end
	local idx = (math.floor(math.abs(seed) * 97) % #candidates) + 1
	return candidates[idx]
end

function FishConfig.GetZoneFish(zoneId: string, maxRarityRank: number?): { FishSpec }
	local result: { FishSpec } = {}
	for _, fishId in ipairs(FishConfig.Order) do
		local spec = FishConfig.Fish[fishId]
		if spec and fishBelongsToZone(spec, zoneId) then
			if maxRarityRank == nil or spec.RarityRank <= maxRarityRank then
				table.insert(result, spec)
			end
		end
	end
	if #result == 0 and zoneId ~= "SunnyIsland" then
		return FishConfig.GetZoneFish("SunnyIsland", maxRarityRank)
	end
	return result
end

function FishConfig.GetZoneFishByRarity(zoneId: string, rarity: string): { FishSpec }
	local result: { FishSpec } = {}
	for _, fishId in ipairs(FishConfig.Order) do
		local spec = FishConfig.Fish[fishId]
		if spec and fishBelongsToZone(spec, zoneId) and spec.Rarity == rarity then
			table.insert(result, spec)
		end
	end
	if #result == 0 and zoneId ~= "SunnyIsland" then
		return FishConfig.GetZoneFishByRarity("SunnyIsland", rarity)
	end
	return result
end

function FishConfig.ResolveSizeTier(sizeTier: string?): SizeTierSpec
	if typeof(sizeTier) == "string" then
		local spec = (SizeTiers :: { [string]: SizeTierSpec })[sizeTier]
		if spec then
			return spec
		end
	end
	return SizeTiers.Normal
end

function FishConfig.GetSizeTierRank(sizeTier: string?): number
	return FishConfig.ResolveSizeTier(sizeTier).SortOrder
end

function FishConfig.ComputeEstimatedValue(
	fishSpec: FishSpec,
	weight: number,
	mutationMultiplier: number,
	sizeTier: string?
): number
	local sizeSpec = FishConfig.ResolveSizeTier(sizeTier)
	local tierMin = fishSpec.MinWeight * sizeSpec.WeightMultMin
	local tierMax = math.max(tierMin + 0.01, fishSpec.MaxWeight * sizeSpec.WeightMultMax)
	local ratio = math.clamp((weight - tierMin) / (tierMax - tierMin), 0, 1)
	local withinTierMult = 0.90 + 0.20 * ratio
	return math.max(1, math.round(fishSpec.BaseValue * withinTierMult * sizeSpec.ValueMult * mutationMultiplier))
end

function FishConfig.GetValue(speciesId: string, weight: number, mutations: { string }?, sizeTier: string?): number
	local fishSpec = FishConfig.Get(speciesId)
	if not fishSpec then
		return 0
	end
	local mutationMultiplier = 1.0
	if mutations then
		for _, mutId in ipairs(mutations) do
			for _, mutSpec in ipairs(FishConfig.Mutations) do
				if mutSpec.Id == mutId then
					mutationMultiplier *= mutSpec.Multiplier
					break
				end
			end
		end
	end
	return FishConfig.ComputeEstimatedValue(fishSpec, weight, mutationMultiplier, sizeTier)
end

function FishConfig.GetSpeciesBaseOdds(fishId: string?, fallbackRarity: string?): number
	if typeof(fishId) == "string" and fishId ~= "" then
		local spec = FishConfig.Get(fishId)
		if spec and typeof(spec.BaseOddsDenom) == "number" and spec.BaseOddsDenom >= 1 then
			return spec.BaseOddsDenom
		end
	end
	return RARITY_ODDS_DENOM[fallbackRarity or "Common"] or 2
end

function FishConfig.ComputeCatchOdds(
	rarity: string,
	mutations: { string }?,
	sizeTier: string?,
	fishId: string?
): number
	local rarityDenom = FishConfig.GetSpeciesBaseOdds(fishId, rarity)
	local sizeDenom = FishConfig.ResolveSizeTier(sizeTier).OddsDenom

	local totalMutWeight = 0
	for _, mutSpec in ipairs(FishConfig.Mutations) do
		totalMutWeight += mutSpec.Weight
	end
	if totalMutWeight <= 0 then
		totalMutWeight = 220
	end

	local mutDenom = 1
	if typeof(mutations) == "table" and #mutations > 0 then
		local w1: number? = nil
		local w2: number? = nil
		for _, mutSpec in ipairs(FishConfig.Mutations) do
			if mutSpec.Id == mutations[1] then
				w1 = mutSpec.Weight
			elseif #mutations >= 2 and mutSpec.Id == mutations[2] then
				w2 = mutSpec.Weight
			end
		end
		if w1 and w1 > 0 then
			local p = 0.14 * (w1 / totalMutWeight)
			if w2 and w2 > 0 then
				p *= 0.04 * (w2 / math.max(1, totalMutWeight - w1))
			end
			mutDenom = 1 / math.max(1e-9, p)
		end
	end

	return math.max(1, math.round(rarityDenom * mutDenom * sizeDenom))
end

function FishConfig.FormatOdds(oddsDenom: number?): string
	local n = if typeof(oddsDenom) == "number" and oddsDenom == oddsDenom and math.abs(oddsDenom) < math.huge
		then math.max(1, math.round(oddsDenom))
		else 1
	if n >= 1000000000 then
		return string.format("1 in %.2fB", n / 1000000000)
	elseif n >= 1000000 then
		return string.format("1 in %.2fM", n / 1000000)
	elseif n >= 10000 then
		return string.format("1 in %.1fK", n / 1000)
	end
	local s = tostring(n)
	local formatted = string.reverse(string.gsub(string.reverse(s), "(%d%d%d)", "%1,"))
	formatted = string.gsub(formatted, "^,", "")
	return "1 in " .. formatted
end

return table.freeze(FishConfig)
