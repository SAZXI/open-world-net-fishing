--!strict
-- Shared shop availability for the redesigned island markets.
local zones: { [string]: { [string]: boolean } } = table.freeze({
 SunnyIsland = table.freeze({ SunnyIsland = true }),
 LanternHarbor = table.freeze({ LanternHarbor = true }),
 Driftshore = table.freeze({ Driftshore = true, Bluewide = true }),
 DeepReef = table.freeze({ DeepReef = true }),
 SunkenReach = table.freeze({ SunkenReach = true }),
})

local IslandShopConfig = {}

local displayNames: { [string]: string } = table.freeze({
 SunnyIsland = "Sunny Island",
 LanternHarbor = "Lantern Harbor",
 Driftshore = "Driftshore",
 DeepReef = "Deep Rift",
 SunkenReach = "Sunken Reach",
})

function IslandShopConfig.GetMarketTitle(id: string): string
 return (displayNames[id] or id) .. " Market"
end

function IslandShopConfig.IsZoneAvailable(shopId: string?, netZoneId: string): boolean
 if not shopId then return false end
 local available = zones[shopId]
 return available ~= nil and available[netZoneId] == true
end

function IslandShopConfig.IsShopId(id: string): boolean
 return zones[id] ~= nil
end

return table.freeze(IslandShopConfig)
