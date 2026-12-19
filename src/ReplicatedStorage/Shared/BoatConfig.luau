--!strict
--[[
	Shared read-only configuration for MVP Boats (Rowboat, Dinghy)
	and Boats remote names.
]]

export type BoatPassivePerk = {
	Id: string,
	Label: string,
	BonusLuck: number?,
	DuskNightBonusLuck: number?,
	IntervalMultiplier: number?,
	CapacityBonus: number?,
	LanternMutationWeightMult: number?,
}

export type BoatSpec = {
	Id: string,
	DisplayName: string,
	Price: number,
	TopSpeed: number,
	ReverseSpeed: number,
	TurnRate: number,
	SeatCount: number,
	HullLength: number,
	HullWidth: number,
	HullHeight: number,
	FloatHeight: number,
	AccentColor: Color3,
	Description: string,
	PassivePerk: BoatPassivePerk?,
}

export type WaypointSpec = {
	Id: string,
	DisplayName: string,
	ZoneLabel: string,
	Position: Vector3,
	Order: number,
}

export type DockSpec = {
	Id: string,
	DisplayName: string,
	ShortLabel: string,
	ArrivalFallbackPos: Vector3,
	ArrivalLookAt: Vector3,
}

export type ShopTeleportType = "Sell" | "Gear"

export type ShopTeleportSpec = {
	Id: string,
	DisplayName: string,
	ShortLabel: string,
	IslandId: string,
	SupportsSell: boolean,
	SupportsGear: boolean,
	PadPath: { string },
	ArrivalOffset: Vector3,
	ArrivalFallbackPos: Vector3,
	ArrivalLookAt: Vector3,
}

local REMOTE_NAMES = table.freeze({
	BuyBoat = "BuyBoat",
	EquipBoat = "EquipBoat",
	SpawnBoat = "SpawnBoat",
	DespawnBoat = "DespawnBoat",
	FastTravelDock = "FastTravelDock",
	TeleportNearestShop = "TeleportNearestShop",
	BoatActionResult = "BoatActionResult",
})

local Boats: { [string]: BoatSpec } = {
	Rowboat = table.freeze({
		Id = "Rowboat",
		DisplayName = "Rowboat",
		Price = 18000,
		TopSpeed = 22,
		ReverseSpeed = 10,
		TurnRate = 1.8,
		SeatCount = 2,
		HullLength = 11,
		HullWidth = 5.2,
		HullHeight = 1.2,
		FloatHeight = 0.25,
		AccentColor = Color3.fromRGB(168, 114, 68),
		Description = "Warm oak rowboat for calm cove fishing.",
	}),
	Dinghy = table.freeze({
		Id = "Dinghy",
		DisplayName = "Dinghy",
		Price = 95000,
		TopSpeed = 34,
		ReverseSpeed = 14,
		TurnRate = 2.3,
		SeatCount = 3,
		HullLength = 13.5,
		HullWidth = 6.2,
		HullHeight = 1.3,
		FloatHeight = 0.3,
		AccentColor = Color3.fromRGB(64, 134, 198),
		Description = "Fast cream & navy dinghy with extra seating.",
	}),
	Sailboat = table.freeze({
		Id = "Sailboat",
		DisplayName = "Coastal Sailboat",
		Price = 550000,
		TopSpeed = 44,
		ReverseSpeed = 16,
		TurnRate = 2.5,
		SeatCount = 4,
		HullLength = 16.5,
		HullWidth = 7.2,
		HullHeight = 1.5,
		FloatHeight = 0.35,
		AccentColor = Color3.fromRGB(235, 224, 196),
		Description = "Graceful coastal sailboat built for outer drift waters.",
		PassivePerk = table.freeze({
			Id = "SailboatLuck",
			Label = "Perk: +0.06x luck while boat-fishing",
			BonusLuck = 0.06,
		}),
	}),
	FishingSkiff = table.freeze({
		Id = "FishingSkiff",
		DisplayName = "Fishing Skiff",
		Price = 2500000,
		TopSpeed = 54,
		ReverseSpeed = 20,
		TurnRate = 2.7,
		SeatCount = 4,
		HullLength = 18.5,
		HullWidth = 8.0,
		HullHeight = 1.65,
		FloatHeight = 0.4,
		AccentColor = Color3.fromRGB(78, 152, 134),
		Description = "Sturdy wide-deck skiff built for deep Bluewide hauls.",
		PassivePerk = table.freeze({
			Id = "SkiffBiteSpeed",
			Label = "Perk: -8% bite interval while boat-fishing",
			IntervalMultiplier = 0.92,
		}),
	}),
	Trawler = table.freeze({
		Id = "Trawler",
		DisplayName = "Trawler",
		Price = 12000000,
		TopSpeed = 60,
		ReverseSpeed = 22,
		TurnRate = 2.6,
		SeatCount = 5,
		HullLength = 22.0,
		HullWidth = 9.2,
		HullHeight = 1.9,
		FloatHeight = 0.45,
		AccentColor = Color3.fromRGB(196, 86, 66),
		Description = "Heavy-duty trawler built for Deep Reef hauls and big crews.",
		PassivePerk = table.freeze({
			Id = "TrawlerHaul",
			Label = "Perk: +3 haul capacity while boat-fishing",
			CapacityBonus = 3,
		}),
	}),
	LanternGalleon = table.freeze({
		Id = "LanternGalleon",
		DisplayName = "Galleon",
		Price = 45000000,
		TopSpeed = 72,
		ReverseSpeed = 26,
		TurnRate = 2.8,
		SeatCount = 6,
		HullLength = 26.5,
		HullWidth = 10.6,
		HullHeight = 2.2,
		FloatHeight = 0.52,
		AccentColor = Color3.fromRGB(255, 208, 108),
		Description = "Grand lantern-lit galleon built to conquer the Sunken Reach.",
		PassivePerk = table.freeze({
			Id = "GalleonLanternBeacon",
			Label = "Perk: +0.12x Dusk/Night luck & +35% Lantern mutation",
			DuskNightBonusLuck = 0.12,
			LanternMutationWeightMult = 1.35,
		}),
	}),
}

local BoatConfig = {}

BoatConfig.REMOTES_ROOT = "Remotes"
BoatConfig.REMOTES_FOLDER = "Boats"
BoatConfig.REMOTE_NAMES = REMOTE_NAMES
BoatConfig.BOAT_DOCK_PROXIMITY_STUDS = 16
BoatConfig.FAST_TRAVEL_DEBOUNCE_SECONDS = 1.5
BoatConfig.SHOP_TELEPORT_COOLDOWN_SECONDS = 3.0
BoatConfig.SHOP_TELEPORT_ALREADY_NEAR_STUDS = 12
BoatConfig.AUTOPILOT_ARRIVAL_RADIUS = 14
BoatConfig.AUTOPILOT_SLOWDOWN_RADIUS = 55
BoatConfig.AUTOPILOT_LEG_RADIUS = 24
BoatConfig.WATER_SURFACE_Y = 0
BoatConfig.Boats = table.freeze(Boats)
BoatConfig.Order = table.freeze({ "Rowboat", "Dinghy", "Sailboat", "FishingSkiff", "Trawler", "LanternGalleon" })

local WAYPOINTS: { [string]: WaypointSpec } = table.freeze({
	RiftGate = table.freeze({
		Id = "RiftGate",
		DisplayName = "Rift Gate",
		ZoneLabel = "Pearl dive",
		Position = Vector3.new(-1420.5, 0, -1509),
		Order = 7,
	}),
	SunnyIsland = table.freeze({
		Id = "SunnyIsland",
		DisplayName = "Sunny Island",
		ZoneLabel = "Starter Cove",
		Position = Vector3.new(450, 0, -990),
		Order = 1,
	}),
	LanternHarbor = table.freeze({
		Id = "LanternHarbor",
		DisplayName = "Lantern Harbor",
		ZoneLabel = "Harbor Cove",
		Position = Vector3.new(-300, 0, -1395),
		Order = 2,
	}),
	Driftshore = table.freeze({
		Id = "Driftshore",
		DisplayName = "Driftshore",
		ZoneLabel = "Unusual–Fine",
		Position = Vector3.new(210, 0, -2430),
		Order = 3,
	}),
	Bluewide = table.freeze({
		Id = "Bluewide",
		DisplayName = "Bluewide",
		ZoneLabel = "Fine–Rare",
		Position = Vector3.new(2475, 0, -2925),
		Order = 4,
	}),
	DeepReef = table.freeze({
		Id = "DeepReef",
		DisplayName = "Deep Reef",
		ZoneLabel = "2x Rare Reef",
		Position = Vector3.new(-300, 0, -4050),
		Order = 5,
	}),
	SunkenReach = table.freeze({
		Id = "SunkenReach",
		DisplayName = "Sunken Reach",
		ZoneLabel = "Super Rare",
		Position = Vector3.new(1200, 0, -5040),
		Order = 6,
	}),
})

local WAYPOINT_ORDER = table.freeze({
	"SunnyIsland",
	"LanternHarbor",
	"Driftshore",
	"Bluewide",
	"DeepReef",
	"SunkenReach",
})

local FAST_TRAVEL_DOCKS: { [string]: DockSpec } = table.freeze({
	SunnyIsland = table.freeze({
		Id = "SunnyIsland",
		DisplayName = "Sunny Island Marina",
		ShortLabel = "Sunny Island",
		ArrivalFallbackPos = Vector3.new(605, 6.3, -634.5),
		ArrivalLookAt = Vector3.new(605, 6.3, -655),
	}),
	LanternHarbor = table.freeze({
		Id = "LanternHarbor",
		DisplayName = "Lantern Harbor Dock",
		ShortLabel = "Lantern Harbor",
		ArrivalFallbackPos = Vector3.new(-680, 6.3, -1365),
		ArrivalLookAt = Vector3.new(-660, 6.3, -1365),
	}),
})

local FAST_TRAVEL_DOCK_ORDER = table.freeze({ "SunnyIsland", "LanternHarbor" })

-- Island market teleport destinations.
local SHOP_TELEPORT_TARGETS: { [string]: ShopTeleportSpec } = table.freeze({
	SunnyIslandMarket = table.freeze({
		Id = "SunnyIslandMarket", DisplayName = "Sunny Island Market", ShortLabel = "Sunny Island", IslandId = "SunnyIsland",
		SupportsSell = true, SupportsGear = true,
		PadPath = table.freeze({ "IslandShops", "SunnyIsland", "InteractionAnchor" }),
		ArrivalOffset = Vector3.new(0, 1.5, -3.5), ArrivalFallbackPos = Vector3.new(357, 6.5, -433), ArrivalLookAt = Vector3.new(357, 5, -429.5),
	}),
	LanternHarborMarket = table.freeze({
		Id = "LanternHarborMarket", DisplayName = "Lantern Harbor Market", ShortLabel = "Lantern Harbor", IslandId = "LanternHarbor",
		SupportsSell = true, SupportsGear = true,
		PadPath = table.freeze({ "IslandShops", "LanternHarbor", "InteractionAnchor" }),
		ArrivalOffset = Vector3.new(0, 1.5, -4), ArrivalFallbackPos = Vector3.new(-485, 6.5, -894), ArrivalLookAt = Vector3.new(-485, 5, -890),
	}),
	DriftshoreMarket = table.freeze({
		Id = "DriftshoreMarket", DisplayName = "Driftshore Market", ShortLabel = "Driftshore", IslandId = "Driftshore",
		SupportsSell = true, SupportsGear = true,
		PadPath = table.freeze({ "IslandShops", "Driftshore", "InteractionAnchor" }),
		ArrivalOffset = Vector3.new(4, 1.5, 0), ArrivalFallbackPos = Vector3.new(511, 6.5, -1580), ArrivalLookAt = Vector3.new(507, 5, -1580),
	}),
	DeepReefMarket = table.freeze({
		Id = "DeepReefMarket", DisplayName = "Deep Rift Market", ShortLabel = "Deep Rift", IslandId = "DeepReef",
		SupportsSell = true, SupportsGear = true,
		PadPath = table.freeze({ "IslandShops", "DeepReef", "InteractionAnchor" }),
		ArrivalOffset = Vector3.new(-3.5, 1.5, 0), ArrivalFallbackPos = Vector3.new(-603, 6.5, -2700), ArrivalLookAt = Vector3.new(-599.5, 5, -2700),
	}),
	SunkenReachMarket = table.freeze({
		Id = "SunkenReachMarket", DisplayName = "Sunken Reach Market", ShortLabel = "Sunken Reach", IslandId = "SunkenReach",
		SupportsSell = true, SupportsGear = true,
		PadPath = table.freeze({ "IslandShops", "SunkenReach", "InteractionAnchor" }),
		ArrivalOffset = Vector3.new(-2.325, 1.5, -3.255), ArrivalFallbackPos = Vector3.new(812.787, 6.5, -3732.098), ArrivalLookAt = Vector3.new(815.112, 5, -3728.843),
	}),
})

local SHOP_TELEPORT_ORDER = table.freeze({ "SunnyIslandMarket", "LanternHarborMarket", "DriftshoreMarket", "DeepReefMarket", "SunkenReachMarket" })

BoatConfig.WAYPOINTS = WAYPOINTS
BoatConfig.WAYPOINT_ORDER = WAYPOINT_ORDER
BoatConfig.FAST_TRAVEL_DOCKS = FAST_TRAVEL_DOCKS
BoatConfig.FAST_TRAVEL_DOCK_ORDER = FAST_TRAVEL_DOCK_ORDER
BoatConfig.SHOP_TELEPORT_TARGETS = SHOP_TELEPORT_TARGETS
BoatConfig.SHOP_TELEPORT_ORDER = SHOP_TELEPORT_ORDER

function BoatConfig.Get(boatId: string?): BoatSpec?
	if typeof(boatId) ~= "string" then
		return nil
	end
	return BoatConfig.Boats[boatId]
end

function BoatConfig.GetPassivePerk(boatId: string?): BoatPassivePerk?
	local spec = BoatConfig.Get(boatId)
	if not spec then
		return nil
	end
	return spec.PassivePerk
end

function BoatConfig.GetWaypoint(waypointId: string?): WaypointSpec?
	if typeof(waypointId) ~= "string" then
		return nil
	end
	return BoatConfig.WAYPOINTS[waypointId]
end

function BoatConfig.GetFastTravelDock(dockId: string?): DockSpec?
	if typeof(dockId) ~= "string" then
		return nil
	end
	return BoatConfig.FAST_TRAVEL_DOCKS[dockId]
end

function BoatConfig.GetShopTeleportTarget(shopId: string?): ShopTeleportSpec?
	if typeof(shopId) ~= "string" then
		return nil
	end
	return BoatConfig.SHOP_TELEPORT_TARGETS[shopId]
end

function BoatConfig.IsValidShopTeleportType(shopType: any): boolean
	return shopType == "Sell" or shopType == "Gear"
end

return table.freeze(BoatConfig)
