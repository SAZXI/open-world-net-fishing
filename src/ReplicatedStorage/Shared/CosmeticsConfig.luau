--!strict
--[[
	Shared read-only configuration for Cosmetic Shop & Fair Robux Store Framework:
	- 100% cosmetic items only (zero stat boosts, no luck/XP/capacity changes).
	- 9 launch items across 3 slots (netSkin, boatTrim, title): 6 Coins + 3 Robux GamePasses.
	- Studio mock toggle for GamePassId == 0 placeholders during local Studio testing.
]]

export type CosmeticSlot = "netSkin" | "boatTrim" | "title"
export type CosmeticCurrency = "Coins" | "Robux" | "Reward"

export type CosmeticSpec = {
	Id: string,
	Slot: CosmeticSlot,
	DisplayName: string,
	Description: string,
	Currency: CosmeticCurrency,
	CoinPrice: number,
	RobuxPrice: number,
	GamePassId: number,
	PrimaryColor: Color3,
	AccentColor: Color3?,
	UseNeonRim: boolean?,
	HasBowLantern: boolean?,
	HasGlowingCrown: boolean?,
	TitleText: string?,
}

local SLOTS: { CosmeticSlot } = table.freeze({
	"netSkin",
	"boatTrim",
	"title",
})

local SLOT_LABELS: { [CosmeticSlot]: string } = table.freeze({
	netSkin = "Net Skins",
	boatTrim = "Boat Trims",
	title = "Titles",
})

local SLOT_ATTRIBUTES: { [CosmeticSlot]: string } = table.freeze({
	netSkin = "EquippedNetSkin",
	boatTrim = "EquippedBoatTrim",
	title = "EquippedTitle",
})

local Items: { [string]: CosmeticSpec } = {
	-- Net Skins
	NetSkin_CoralWeave = table.freeze({
		Id = "NetSkin_CoralWeave",
		Slot = "netSkin" :: CosmeticSlot,
		DisplayName = "Coral Weave Net",
		Description = "Warm coral-pink woven ring and gentle splash tint.",
		Currency = "Coins" :: CosmeticCurrency,
		CoinPrice = 12500,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(246, 134, 118),
		AccentColor = Color3.fromRGB(255, 206, 194),
		UseNeonRim = false,
	}),
	NetSkin_SeafoamGlow = table.freeze({
		Id = "NetSkin_SeafoamGlow",
		Slot = "netSkin" :: CosmeticSlot,
		DisplayName = "Seafoam Glow Net",
		Description = "Coastal seafoam ring with a soft luminous mesh rim.",
		Currency = "Coins" :: CosmeticCurrency,
		CoinPrice = 22500,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(108, 232, 198),
		AccentColor = Color3.fromRGB(194, 255, 238),
		UseNeonRim = true,
	}),
	NetSkin_LanternGold = table.freeze({
		Id = "NetSkin_LanternGold",
		Slot = "netSkin" :: CosmeticSlot,
		DisplayName = "Lantern Gold Net",
		Description = "Golden harbor-lantern shimmer across ring and tether.",
		Currency = "Robux" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 149,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(255, 212, 102),
		AccentColor = Color3.fromRGB(255, 240, 186),
		UseNeonRim = true,
	}),

	-- Boat Trims
	BoatTrim_SunburstOak = table.freeze({
		Id = "BoatTrim_SunburstOak",
		Slot = "boatTrim" :: CosmeticSlot,
		DisplayName = "Sunburst Oak Trim",
		Description = "Warm golden-oak hull paint and crisp cream rails.",
		Currency = "Coins" :: CosmeticCurrency,
		CoinPrice = 17500,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(196, 140, 74),
		AccentColor = Color3.fromRGB(246, 224, 178),
		HasBowLantern = false,
	}),
	BoatTrim_HarborTeal = table.freeze({
		Id = "BoatTrim_HarborTeal",
		Slot = "boatTrim" :: CosmeticSlot,
		DisplayName = "Harbor Teal Trim",
		Description = "Deep harbor teal hull accented with brushed brass rails.",
		Currency = "Coins" :: CosmeticCurrency,
		CoinPrice = 30000,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(42, 124, 136),
		AccentColor = Color3.fromRGB(214, 174, 96),
		HasBowLantern = false,
	}),
	BoatTrim_MidnightLantern = table.freeze({
		Id = "BoatTrim_MidnightLantern",
		Slot = "boatTrim" :: CosmeticSlot,
		DisplayName = "Midnight Lantern Trim",
		Description = "Midnight navy hull with a warm glowing bow lantern.",
		Currency = "Robux" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 199,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(36, 56, 94),
		AccentColor = Color3.fromRGB(255, 204, 102),
		HasBowLantern = true,
	}),

	-- Titles
	Title_CoveRegular = table.freeze({
		Id = "Title_CoveRegular",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Cove Regular",
		Description = "Overhead tag showing your sunny cove roots.",
		Currency = "Coins" :: CosmeticCurrency,
		CoinPrice = 10000,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(136, 206, 255),
		TitleText = "Cove Regular",
	}),
	Title_TideWatcher = table.freeze({
		Id = "Title_TideWatcher",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Tide Watcher",
		Description = "Overhead tag for calm dusk and dawn casters.",
		Currency = "Coins" :: CosmeticCurrency,
		CoinPrice = 25000,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(108, 232, 198),
		TitleText = "Tide Watcher",
	}),
	Title_HarborSupporter = table.freeze({
		Id = "Title_HarborSupporter",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Harbor Supporter",
		Description = "Warm golden supporter tag above your angler.",
		Currency = "Robux" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 99,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(255, 214, 98),
		TitleText = "Harbor Supporter",
	}),

	-- Seasonal Ranked Fishing Rewards (permanently unlocked on milestone / Top 100 finish)
	NetSkin_PlatinumTide = table.freeze({
		Id = "NetSkin_PlatinumTide",
		Slot = "netSkin" :: CosmeticSlot,
		DisplayName = "Platinum Tide Net",
		Description = "Seasonal Rank reward: crystalline teal-platinum woven rim.",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(108, 224, 214),
		AccentColor = Color3.fromRGB(206, 252, 248),
		UseNeonRim = true,
	}),
	NetSkin_LegendPrism = table.freeze({
		Id = "NetSkin_LegendPrism",
		Slot = "netSkin" :: CosmeticSlot,
		DisplayName = "Legend Prism Net",
		Description = "Seasonal Rank reward: luminous coral-gold Legend weave.",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(255, 146, 122),
		AccentColor = Color3.fromRGB(255, 228, 152),
		UseNeonRim = true,
	}),
	NetSkin_MasterWeave = table.freeze({
		Id = "NetSkin_MasterWeave",
		Slot = "netSkin" :: CosmeticSlot,
		DisplayName = "Master Amethyst Net",
		Description = "Seasonal Rank reward: royal amethyst Master weave.",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(194, 138, 255),
		AccentColor = Color3.fromRGB(234, 212, 255),
		UseNeonRim = true,
	}),
	Title_SeasonBronze = table.freeze({
		Id = "Title_SeasonBronze",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Bronze Netter",
		Description = "Seasonal Ranked milestone title (Bronze Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(196, 134, 86),
		TitleText = "Bronze Netter",
	}),
	Title_SeasonSilver = table.freeze({
		Id = "Title_SeasonSilver",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Silver Caster",
		Description = "Seasonal Ranked milestone title (Silver Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(186, 204, 222),
		TitleText = "Silver Caster",
	}),
	Title_SeasonGold = table.freeze({
		Id = "Title_SeasonGold",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Gold Tidehand",
		Description = "Seasonal Ranked milestone title (Gold Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(246, 204, 92),
		TitleText = "Gold Tidehand",
	}),
	Title_SeasonPlatinum = table.freeze({
		Id = "Title_SeasonPlatinum",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Platinum Angler",
		Description = "Seasonal Ranked milestone title (Platinum Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(108, 224, 214),
		TitleText = "Platinum Angler",
	}),
	Title_SeasonDiamond = table.freeze({
		Id = "Title_SeasonDiamond",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Diamond Seacaster",
		Description = "Seasonal Ranked milestone badge & title (Diamond Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(116, 178, 255),
		TitleText = "◆ Diamond Seacaster",
	}),
	Title_SeasonMaster = table.freeze({
		Id = "Title_SeasonMaster",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Master Weaver",
		Description = "Seasonal Ranked milestone title (Master Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(194, 138, 255),
		TitleText = "Master Weaver",
	}),
	Title_SeasonLegend = table.freeze({
		Id = "Title_SeasonLegend",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Drift Legend",
		Description = "Seasonal Ranked milestone title (Legend Tier).",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(255, 132, 118),
		TitleText = "Drift Legend",
	}),
	Title_NetmasterCrown = table.freeze({
		Id = "Title_NetmasterCrown",
		Slot = "title" :: CosmeticSlot,
		DisplayName = "Netmaster",
		Description = "Global Top 100 seasonal finish reward with a glowing crown.",
		Currency = "Reward" :: CosmeticCurrency,
		CoinPrice = 0,
		RobuxPrice = 0,
		GamePassId = 0,
		PrimaryColor = Color3.fromRGB(255, 228, 128),
		AccentColor = Color3.fromRGB(255, 246, 198),
		HasGlowingCrown = true,
		TitleText = "Netmaster",
	}),
}

local Order: { string } = table.freeze({
	"NetSkin_CoralWeave",
	"NetSkin_SeafoamGlow",
	"NetSkin_LanternGold",
	"NetSkin_PlatinumTide",
	"NetSkin_MasterWeave",
	"NetSkin_LegendPrism",
	"BoatTrim_SunburstOak",
	"BoatTrim_HarborTeal",
	"BoatTrim_MidnightLantern",
	"Title_CoveRegular",
	"Title_TideWatcher",
	"Title_HarborSupporter",
	"Title_SeasonBronze",
	"Title_SeasonSilver",
	"Title_SeasonGold",
	"Title_SeasonPlatinum",
	"Title_SeasonDiamond",
	"Title_SeasonMaster",
	"Title_SeasonLegend",
	"Title_NetmasterCrown",
})

local CosmeticsConfig = {}

CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX = true
CosmeticsConfig.SLOTS = SLOTS
CosmeticsConfig.SLOT_LABELS = SLOT_LABELS
CosmeticsConfig.SLOT_ATTRIBUTES = SLOT_ATTRIBUTES
CosmeticsConfig.Items = table.freeze(Items)
CosmeticsConfig.Order = Order

function CosmeticsConfig.Get(cosmeticId: string?): CosmeticSpec?
	if typeof(cosmeticId) ~= "string" then
		return nil
	end
	return CosmeticsConfig.Items[cosmeticId]
end

function CosmeticsConfig.IsValidSlot(slot: any): boolean
	if typeof(slot) ~= "string" then
		return false
	end
	return SLOT_ATTRIBUTES[slot :: CosmeticSlot] ~= nil
end

function CosmeticsConfig.GetAttributeName(slot: CosmeticSlot): string?
	return SLOT_ATTRIBUTES[slot]
end

function CosmeticsConfig.GetItemsBySlot(slot: CosmeticSlot): { CosmeticSpec }
	local out: { CosmeticSpec } = {}
	for _, id in ipairs(CosmeticsConfig.Order) do
		local spec = CosmeticsConfig.Items[id]
		if spec and spec.Slot == slot then
			table.insert(out, spec)
		end
	end
	return out
end

function CosmeticsConfig.GetByGamePassId(gamePassId: number): CosmeticSpec?
	if typeof(gamePassId) ~= "number" or gamePassId <= 0 then
		return nil
	end
	for _, id in ipairs(CosmeticsConfig.Order) do
		local spec = CosmeticsConfig.Items[id]
		if spec and spec.GamePassId == gamePassId then
			return spec
		end
	end
	return nil
end

return table.freeze(CosmeticsConfig)
