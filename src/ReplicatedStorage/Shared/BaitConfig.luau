--!strict
--[[
	Shared read-only configuration for Coin-purchased Bait & Chum consumables:
	- 4 consumable types with Coin cost, charge pack size, max stack (50), and fishing modifiers.
	- Consumes 1 charge per completed haul with catches in NetCastingService.
]]

export type BaitSpec = {
	Id: string,
	DisplayName: string,
	Price: number,
	ChargesPerPurchase: number,
	MaxStack: number,
	IntervalMultiplier: number?,
	BonusLuck: number?,
	MutationWeightMults: { [string]: number }?,
	ResistingWeightMult: number?,
	AccentColor: Color3,
	Description: string,
}

local MAX_STACK_CHARGES = 50

local Baits: { [string]: BaitSpec } = {
	QuickChum = table.freeze({
		Id = "QuickChum",
		DisplayName = "Quick Chum",
		Price = 4500,
		ChargesPerPurchase = 15,
		MaxStack = MAX_STACK_CHARGES,
		IntervalMultiplier = 0.90,
		BonusLuck = 0.06,
		MutationWeightMults = nil,
		ResistingWeightMult = nil,
		AccentColor = Color3.fromRGB(115, 224, 178),
		Description = "Lively chum mix (-10% bite interval & +0.06x luck • 15 hauls)",
	}),
	TideLure = table.freeze({
		Id = "TideLure",
		DisplayName = "Tide Lure",
		Price = 12000,
		ChargesPerPurchase = 12,
		MaxStack = MAX_STACK_CHARGES,
		IntervalMultiplier = nil,
		BonusLuck = 0.30,
		MutationWeightMults = table.freeze({ Coral = 2.0, Bubble = 2.0 }),
		ResistingWeightMult = nil,
		AccentColor = Color3.fromRGB(95, 198, 255),
		Description = "Scented tide lure (+0.30x luck & 2x Coral/Bubble boost • 12 hauls)",
	}),
	LanternOil = table.freeze({
		Id = "LanternOil",
		DisplayName = "Lantern Oil",
		Price = 35000,
		ChargesPerPurchase = 10,
		MaxStack = MAX_STACK_CHARGES,
		IntervalMultiplier = nil,
		BonusLuck = 0.25,
		MutationWeightMults = table.freeze({ Lantern = 2.2, Star = 1.8, Gold = 1.5 }),
		ResistingWeightMult = nil,
		AccentColor = Color3.fromRGB(255, 206, 98),
		Description = "Glowing lantern slick (+0.25x luck & Lantern/Star/Gold boost • 10 hauls)",
	}),
	PredatorChum = table.freeze({
		Id = "PredatorChum",
		DisplayName = "Predator Chum",
		Price = 85000,
		ChargesPerPurchase = 10,
		MaxStack = MAX_STACK_CHARGES,
		IntervalMultiplier = nil,
		BonusLuck = 0.28,
		MutationWeightMults = nil,
		ResistingWeightMult = 2.0,
		AccentColor = Color3.fromRGB(244, 118, 102),
		Description = "Heavy predator chum (+0.28x luck & 2x resisting species odds • 10 hauls)",
	}),
}

local Order: { string } = table.freeze({
	"QuickChum",
	"TideLure",
	"LanternOil",
	"PredatorChum",
})

local BaitConfig = {}

BaitConfig.MAX_STACK_CHARGES = MAX_STACK_CHARGES
BaitConfig.Baits = table.freeze(Baits)
BaitConfig.Order = Order

function BaitConfig.Get(baitId: string?): BaitSpec?
	if typeof(baitId) ~= "string" then
		return nil
	end
	return BaitConfig.Baits[baitId]
end

return table.freeze(BaitConfig)
