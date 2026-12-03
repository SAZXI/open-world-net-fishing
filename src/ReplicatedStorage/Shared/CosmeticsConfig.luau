--!strict
--[[
	Shared read-only configuration for Cosmetic Shop & Fair Robux Store Framework:
	- 100% cosmetic items only (zero stat boosts, no luck/XP/capacity changes).
	- 9 launch items across 3 slots (netSkin, boatTrim, title): 6 Coins + 3 Robux GamePasses.
	- Studio mock toggle for GamePassId == 0 placeholders during local Studio testing.
]]

export type CosmeticSlot = "netSkin" | "boatTrim" | "title"
export type CosmeticCurrency = "Coins" | "Robux"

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
}

local Order: { string } = table.freeze({
	"NetSkin_CoralWeave",
	"NetSkin_SeafoamGlow",
	"NetSkin_LanternGold",
	"BoatTrim_SunburstOak",
	"BoatTrim_HarborTeal",
	"BoatTrim_MidnightLantern",
	"Title_CoveRegular",
	"Title_TideWatcher",
	"Title_HarborSupporter",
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
