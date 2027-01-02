--!strict
local RiftIslandCoasts = require(script.Parent:WaitForChild("RiftIslandCoasts"))
-- Proposed Step 10.1 layout. Review before replacing the live ZoneMapConfig.

export type Point2D = {
	X: number,
	Z: number,
}

export type LandCutout = {
	Id: string,
	Shape: "Box" | "Circle" | "Polygon",
	Polygon: { Point2D }?,
	MinX: number?,
	MaxX: number?,
	MinZ: number?,
	MaxZ: number?,
	CenterX: number?,
	CenterZ: number?,
	Radius: number?,
}

export type CoveBiasBox = {
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
	Chance: number,
}

export type ZoneDepthProfile = {
	SeafloorY: number,
	SurfaceTint: Color3,
	UnderwaterTint: Color3,
	UnderwaterBrightness: number,
	UnderwaterBlurSize: number,
	UnderwaterAtmoColor: Color3,
	UnderwaterAtmoDecay: Color3,
	UnderwaterAtmoDensity: number,
	UnderwaterAtmoHaze: number,
}

export type RegionAtmosphereProfile = {
	ColorTint: Color3,
	ColorBlend: number,
	DecayTint: Color3,
	DecayBlend: number,
	AmbientTint: Color3,
	AmbientBlend: number,
	OutdoorAmbientTint: Color3,
	OutdoorBlend: number,
	DensityDelta: number,
	HazeDelta: number,
	Glare: number,
	Offset: number,
	BrightnessMult: number,
	SaturationDelta: number,
	ContrastDelta: number,
	CcTint: Color3,
	CcTintBlend: number,
	WindRibbonColor: Color3,
	SparkleColor: Color3,
	MistTint: Color3,
}

export type ZoneSpec = {
	Id: string,
	DisplayName: string,
	Order: number,
	MaxShadows: number,
	GuideColor: Color3,
	AnchorPos: Vector3,
	MinX: number,
	MaxX: number,
	MinZ: number,
	MaxZ: number,
	Polygon: { Point2D },
	CoveBias: CoveBiasBox?,
	Depth: ZoneDepthProfile,
	Atmosphere: RegionAtmosphereProfile,
}

export type SeamSpec = {
	Id: string,
	Label: string,
	Color: Color3,
	Points: { Point2D },
}

local WORLD_MIN_X = -1950
local WORLD_MAX_X = 4050
local WORLD_MIN_Z = -6780
local WORLD_MAX_Z = 420
local WATER_SURFACE_Y = 0
local MAP_CENTER_X = (WORLD_MIN_X + WORLD_MAX_X) * 0.5
local MAP_CENTER_Z = (WORLD_MIN_Z + WORLD_MAX_Z) * 0.5

local function pt(x: number, z: number): Point2D
	return table.freeze({ X = x, Z = z })
end

local function appendChain(dest: { Point2D }, chain: { Point2D }, startIdx: number, endIdx: number)
	local step = if startIdx <= endIdx then 1 else -1
	local i = startIdx
	while true do
		local p = chain[i]
		local prev = dest[#dest]
		if not prev or prev.X ~= p.X or prev.Z ~= p.Z then
			table.insert(dest, p)
		end
		if i == endIdx then
			break
		end
		i += step
	end
end

local function computeBounds(poly: { Point2D }): (number, number, number, number)
	local minX, maxX = math.huge, -math.huge
	local minZ, maxZ = math.huge, -math.huge
	for _, p in ipairs(poly) do
		if p.X < minX then
			minX = p.X
		end
		if p.X > maxX then
			maxX = p.X
		end
		if p.Z < minZ then
			minZ = p.Z
		end
		if p.Z > maxZ then
			maxZ = p.Z
		end
	end
	return minX, maxX, minZ, maxZ
end

local SEAMS: { SeamSpec } = table.freeze({
	table.freeze({ Id = "S1", Label = "SunnyIsland_LanternHarbor", Color = Color3.fromRGB(120, 190, 210), Points = table.freeze({ pt(-1950, -930), pt(-1650, -930), pt(-750, -1050), pt(150, -1020), pt(900, -975), pt(1500, -1005) }) }),
	table.freeze({ Id = "S2", Label = "LanternHarbor_Driftshore", Color = Color3.fromRGB(120, 190, 210), Points = table.freeze({ pt(-1950, -1785), pt(-1650, -1785), pt(-750, -1860), pt(0, -1920), pt(750, -1845), pt(1500, -1875) }) }),
	table.freeze({ Id = "S3", Label = "Inner_OuterWaters", Color = Color3.fromRGB(120, 190, 210), Points = table.freeze({ pt(-1950, -3225), pt(-1650, -3225), pt(-750, -3315), pt(300, -3375), pt(1500, -3300), pt(2625, -3225), pt(3750, -3300), pt(4050, -3300) }) }),
	table.freeze({ Id = "S4", Label = "Bluewide_DeepReef", Color = Color3.fromRGB(120, 190, 210), Points = table.freeze({ pt(-1950, -4890), pt(-1650, -4890), pt(-600, -4980), pt(600, -4920), pt(1800, -5025), pt(2850, -4935), pt(3750, -4950), pt(4050, -4950) }) }),
	table.freeze({ Id = "S5", Label = "DeepReef_SunkenReach", Color = Color3.fromRGB(120, 190, 210), Points = table.freeze({ pt(1500, 420), pt(1500, -1005), pt(1500, -1875), pt(1500, -3300) }) }),
})

local function buildZoneSpec(
	id: string,
	displayName: string,
	order: number,
	maxShadows: number,
	guideColor: Color3,
	anchorPos: Vector3,
	poly: { Point2D },
	coveBias: CoveBiasBox?,
	depth: ZoneDepthProfile,
	atmosphere: RegionAtmosphereProfile
): ZoneSpec
	-- Remove duplicate closing vertex if equal to first vertex
	if #poly > 1 and poly[#poly].X == poly[1].X and poly[#poly].Z == poly[1].Z then
		table.remove(poly, #poly)
	end
	local minX, maxX, minZ, maxZ = computeBounds(poly)
	return table.freeze({
		Id = id,
		DisplayName = displayName,
		Order = order,
		MaxShadows = maxShadows,
		GuideColor = guideColor,
		AnchorPos = anchorPos,
		MinX = minX,
		MaxX = maxX,
		MinZ = minZ,
		MaxZ = maxZ,
		Polygon = table.freeze(poly),
		CoveBias = if coveBias then table.freeze(coveBias) else nil,
		Depth = table.freeze(depth),
		Atmosphere = table.freeze(atmosphere),
	})
end

local SunnyIslandPoly: { Point2D } = { pt(-1950, 420), pt(1500, 420), pt(1500, -1005), pt(900, -975), pt(150, -1020), pt(-750, -1050), pt(-1650, -930), pt(-1950, -930) }
local LanternHarborPoly: { Point2D } = { pt(-1950, -930), pt(-1650, -930), pt(-750, -1050), pt(150, -1020), pt(900, -975), pt(1500, -1005), pt(1500, -1875), pt(750, -1845), pt(0, -1920), pt(-750, -1860), pt(-1650, -1785), pt(-1950, -1785) }
local DriftshorePoly: { Point2D } = { pt(-1950, -1785), pt(-1650, -1785), pt(-750, -1860), pt(0, -1920), pt(750, -1845), pt(1500, -1875), pt(1500, -3300), pt(300, -3375), pt(-750, -3315), pt(-1650, -3225), pt(-1950, -3225) }
local BluewidePoly: { Point2D } = { pt(1500, 420), pt(4050, 420), pt(4050, -3300), pt(3750, -3300), pt(2625, -3225), pt(1500, -3300) }
local DeepReefPoly: { Point2D } = { pt(-1950, -3225), pt(-1650, -3225), pt(-750, -3315), pt(300, -3375), pt(1500, -3300), pt(2625, -3225), pt(3750, -3300), pt(4050, -3300), pt(4050, -4950), pt(3750, -4950), pt(2850, -4935), pt(1800, -5025), pt(600, -4920), pt(-600, -4980), pt(-1650, -4890), pt(-1950, -4890) }
local SunkenReachPoly: { Point2D } = { pt(-1950, -4890), pt(-1650, -4890), pt(-600, -4980), pt(600, -4920), pt(1800, -5025), pt(2850, -4935), pt(3750, -4950), pt(4050, -4950), pt(4050, -6780), pt(-1950, -6780) }

local ZONES_BY_ID: { [string]: ZoneSpec } = table.freeze({
	SunnyIsland = buildZoneSpec(
		"SunnyIsland",
		"Sunny Island",
		1,
		42,
		Color3.fromRGB(70, 198, 232),
		Vector3.new(375, 0, -405),
		SunnyIslandPoly,
		{
			MinX = 195,
			MaxX = 695,
			MinZ = -765,
			MaxZ = -675,
			Chance = 0.72,
		},
		{
			SeafloorY = -12,
			SurfaceTint = Color3.fromRGB(42, 168, 218),
			UnderwaterTint = Color3.fromRGB(152, 224, 238),
			UnderwaterBrightness = -0.02,
			UnderwaterBlurSize = 0.5,
			UnderwaterAtmoColor = Color3.fromRGB(52, 164, 198),
			UnderwaterAtmoDecay = Color3.fromRGB(20, 82, 122),
			UnderwaterAtmoDensity = 0.44,
			UnderwaterAtmoHaze = 2.2,
		},
		{
			ColorTint = Color3.fromRGB(248, 224, 190),
			ColorBlend = 0.36,
			DecayTint = Color3.fromRGB(118, 166, 206),
			DecayBlend = 0.44,
			AmbientTint = Color3.fromRGB(112, 102, 90),
			AmbientBlend = 0.16,
			OutdoorAmbientTint = Color3.fromRGB(122, 114, 102),
			OutdoorBlend = 0.18,
			DensityDelta = -0.02,
			HazeDelta = 0.0,
			Glare = 0.32,
			Offset = 0.28,
			BrightnessMult = 1.04,
			SaturationDelta = 0.04,
			ContrastDelta = 0.01,
			CcTint = Color3.fromRGB(255, 250, 240),
			CcTintBlend = 0.16,
			WindRibbonColor = Color3.fromRGB(255, 238, 186),
			SparkleColor = Color3.fromRGB(255, 232, 146),
			MistTint = Color3.fromRGB(238, 242, 246),
		}
	),
	LanternHarbor = buildZoneSpec(
		"LanternHarbor",
		"Lantern Harbor",
		2,
		42,
		Color3.fromRGB(255, 196, 108),
		Vector3.new(-840, 0, -1395),
		LanternHarborPoly,
		{
			MinX = -635,
			MaxX = -485,
			MinZ = -1435,
			MaxZ = -1295,
			Chance = 0.70,
		},
		{
			SeafloorY = -20,
			SurfaceTint = Color3.fromRGB(34, 148, 202),
			UnderwaterTint = Color3.fromRGB(134, 210, 230),
			UnderwaterBrightness = -0.03,
			UnderwaterBlurSize = 1.0,
			UnderwaterAtmoColor = Color3.fromRGB(46, 148, 186),
			UnderwaterAtmoDecay = Color3.fromRGB(18, 74, 114),
			UnderwaterAtmoDensity = 0.40,
			UnderwaterAtmoHaze = 1.9,
		},
		{
			ColorTint = Color3.fromRGB(246, 204, 158),
			ColorBlend = 0.42,
			DecayTint = Color3.fromRGB(132, 114, 128),
			DecayBlend = 0.50,
			AmbientTint = Color3.fromRGB(124, 98, 78),
			AmbientBlend = 0.22,
			OutdoorAmbientTint = Color3.fromRGB(134, 108, 86),
			OutdoorBlend = 0.24,
			DensityDelta = 0.02,
			HazeDelta = 0.25,
			Glare = 0.42,
			Offset = 0.24,
			BrightnessMult = 0.98,
			SaturationDelta = 0.03,
			ContrastDelta = 0.02,
			CcTint = Color3.fromRGB(255, 242, 224),
			CcTintBlend = 0.22,
			WindRibbonColor = Color3.fromRGB(255, 222, 162),
			SparkleColor = Color3.fromRGB(255, 214, 128),
			MistTint = Color3.fromRGB(242, 228, 212),
		}
	),
	Driftshore = buildZoneSpec(
		"Driftshore",
		"Driftshore",
		3,
		39,
		Color3.fromRGB(48, 174, 214),
		Vector3.new(675, 0, -2430),
		DriftshorePoly,
		nil,
		{
			SeafloorY = -30,
			SurfaceTint = Color3.fromRGB(28, 130, 188),
			UnderwaterTint = Color3.fromRGB(118, 198, 224),
			UnderwaterBrightness = -0.04,
			UnderwaterBlurSize = 1.2,
			UnderwaterAtmoColor = Color3.fromRGB(38, 134, 176),
			UnderwaterAtmoDecay = Color3.fromRGB(14, 62, 104),
			UnderwaterAtmoDensity = 0.43,
			UnderwaterAtmoHaze = 2.2,
		},
		{
			ColorTint = Color3.fromRGB(184, 232, 228),
			ColorBlend = 0.44,
			DecayTint = Color3.fromRGB(78, 138, 156),
			DecayBlend = 0.52,
			AmbientTint = Color3.fromRGB(82, 114, 118),
			AmbientBlend = 0.20,
			OutdoorAmbientTint = Color3.fromRGB(92, 128, 132),
			OutdoorBlend = 0.22,
			DensityDelta = 0.01,
			HazeDelta = 0.15,
			Glare = 0.24,
			Offset = 0.26,
			BrightnessMult = 1.00,
			SaturationDelta = 0.02,
			ContrastDelta = 0.01,
			CcTint = Color3.fromRGB(236, 252, 248),
			CcTintBlend = 0.18,
			WindRibbonColor = Color3.fromRGB(206, 248, 240),
			SparkleColor = Color3.fromRGB(216, 255, 234),
			MistTint = Color3.fromRGB(206, 236, 238),
		}
	),
	Bluewide = buildZoneSpec(
		"Bluewide",
		"Bluewide",
		4,
		45,
		Color3.fromRGB(28, 122, 196),
		Vector3.new(2475, 0, -2925),
		BluewidePoly,
		nil,
		{
			SeafloorY = -45,
			SurfaceTint = Color3.fromRGB(22, 104, 176),
			UnderwaterTint = Color3.fromRGB(102, 176, 218),
			UnderwaterBrightness = -0.06,
			UnderwaterBlurSize = 1.6,
			UnderwaterAtmoColor = Color3.fromRGB(28, 108, 164),
			UnderwaterAtmoDecay = Color3.fromRGB(10, 46, 92),
			UnderwaterAtmoDensity = 0.47,
			UnderwaterAtmoHaze = 2.6,
		},
		{
			ColorTint = Color3.fromRGB(164, 210, 250),
			ColorBlend = 0.46,
			DecayTint = Color3.fromRGB(62, 108, 174),
			DecayBlend = 0.56,
			AmbientTint = Color3.fromRGB(70, 96, 128),
			AmbientBlend = 0.20,
			OutdoorAmbientTint = Color3.fromRGB(78, 110, 146),
			OutdoorBlend = 0.24,
			DensityDelta = -0.03,
			HazeDelta = 0.0,
			Glare = 0.28,
			Offset = 0.34,
			BrightnessMult = 1.02,
			SaturationDelta = 0.04,
			ContrastDelta = 0.03,
			CcTint = Color3.fromRGB(236, 246, 255),
			CcTintBlend = 0.18,
			WindRibbonColor = Color3.fromRGB(228, 244, 255),
			SparkleColor = Color3.fromRGB(224, 242, 255),
			MistTint = Color3.fromRGB(198, 224, 248),
		}
	),
	DeepReef = buildZoneSpec(
		"DeepReef",
		"Deep Reef",
		5,
		39,
		Color3.fromRGB(36, 92, 172),
		Vector3.new(-810, 0, -4050),
		DeepReefPoly,
		nil,
		{
			SeafloorY = -65,
			SurfaceTint = Color3.fromRGB(18, 76, 148),
			UnderwaterTint = Color3.fromRGB(84, 148, 204),
			UnderwaterBrightness = -0.08,
			UnderwaterBlurSize = 2.2,
			UnderwaterAtmoColor = Color3.fromRGB(20, 82, 138),
			UnderwaterAtmoDecay = Color3.fromRGB(8, 32, 72),
			UnderwaterAtmoDensity = 0.53,
			UnderwaterAtmoHaze = 3.2,
		},
		{
			ColorTint = Color3.fromRGB(128, 176, 198),
			ColorBlend = 0.52,
			DecayTint = Color3.fromRGB(44, 74, 118),
			DecayBlend = 0.60,
			AmbientTint = Color3.fromRGB(58, 84, 108),
			AmbientBlend = 0.26,
			OutdoorAmbientTint = Color3.fromRGB(64, 96, 122),
			OutdoorBlend = 0.28,
			DensityDelta = 0.05,
			HazeDelta = 0.55,
			Glare = 0.16,
			Offset = 0.18,
			BrightnessMult = 0.94,
			SaturationDelta = -0.04,
			ContrastDelta = 0.03,
			CcTint = Color3.fromRGB(224, 240, 248),
			CcTintBlend = 0.24,
			WindRibbonColor = Color3.fromRGB(162, 224, 246),
			SparkleColor = Color3.fromRGB(174, 236, 250),
			MistTint = Color3.fromRGB(168, 204, 220),
		}
	),
	SunkenReach = buildZoneSpec(
		"SunkenReach",
		"Sunken Reach",
		6,
		39,
		Color3.fromRGB(24, 58, 128),
		Vector3.new(1200, 0, -5625),
		SunkenReachPoly,
		nil,
		{
			SeafloorY = -90,
			SurfaceTint = Color3.fromRGB(14, 52, 116),
			UnderwaterTint = Color3.fromRGB(68, 122, 184),
			UnderwaterBrightness = -0.10,
			UnderwaterBlurSize = 2.8,
			UnderwaterAtmoColor = Color3.fromRGB(14, 56, 108),
			UnderwaterAtmoDecay = Color3.fromRGB(5, 20, 52),
			UnderwaterAtmoDensity = 0.58,
			UnderwaterAtmoHaze = 3.8,
		},
		{
			ColorTint = Color3.fromRGB(136, 132, 184),
			ColorBlend = 0.56,
			DecayTint = Color3.fromRGB(36, 42, 84),
			DecayBlend = 0.66,
			AmbientTint = Color3.fromRGB(60, 62, 94),
			AmbientBlend = 0.30,
			OutdoorAmbientTint = Color3.fromRGB(68, 72, 108),
			OutdoorBlend = 0.32,
			DensityDelta = 0.07,
			HazeDelta = 0.85,
			Glare = 0.12,
			Offset = 0.14,
			BrightnessMult = 0.90,
			SaturationDelta = -0.08,
			ContrastDelta = 0.04,
			CcTint = Color3.fromRGB(224, 222, 248),
			CcTintBlend = 0.28,
			WindRibbonColor = Color3.fromRGB(194, 202, 255),
			SparkleColor = Color3.fromRGB(198, 212, 255),
			MistTint = Color3.fromRGB(174, 174, 216),
		}
	),
})

local ZONE_ORDER: { string } = table.freeze({
	"SunnyIsland",
	"LanternHarbor",
	"Driftshore",
	"Bluewide",
	"DeepReef",
	"SunkenReach",
})

local ORDERED_ZONES: { ZoneSpec } = table.freeze({
	ZONES_BY_ID.SunnyIsland,
	ZONES_BY_ID.LanternHarbor,
	ZONES_BY_ID.Driftshore,
	ZONES_BY_ID.Bluewide,
	ZONES_BY_ID.DeepReef,
	ZONES_BY_ID.SunkenReach,
})

local LAND_CUTOUTS: { LandCutout } = table.freeze({
	table.freeze({ Id = "ALand", Shape = "Polygon" :: "Polygon", Polygon = table.freeze({ pt(201.667, -691), pt(275, -636), pt(375, -619.5), pt(475, -636), pt(548.333, -691), pt(615, -658), pt(668.333, -603), pt(761.667, -564.5), pt(841.667, -520.5), pt(915, -465.5), pt(948.333, -405), pt(908.333, -273), pt(801.667, -234.5), pt(641.667, -229), pt(521.667, -240), pt(468.333, -251), pt(375, -212.5), pt(281.667, -251), pt(228.333, -240), pt(81.667, -229), pt(-51.667, -234.5), pt(-158.333, -273), pt(-198.333, -405), pt(-165, -465.5), pt(-51.667, -520.5), pt(81.667, -570), pt(135, -658) }) }),
	table.freeze({ Id = "BLand", Shape = "Polygon" :: "Polygon", Polygon = table.freeze({ pt(-1030, -1405), pt(-1002, -1495), pt(-930, -1555), pt(-840, -1575), pt(-745, -1535), pt(-680, -1495), pt(-630, -1465), pt(-610, -1440), pt(-680, -1435), pt(-750, -1425), pt(-770, -1395), pt(-750, -1370), pt(-725, -1365), pt(-700, -1345), pt(-630, -1340), pt(-670, -1290), pt(-760, -1230), pt(-880, -1215), pt(-980, -1255), pt(-1030, -1330) }) }),
	table.freeze({ Id = "CLand", Shape = "Polygon" :: "Polygon", Polygon = table.freeze({ pt(515, -2465), pt(565, -2540), pt(660, -2575), pt(755, -2545), pt(830, -2490), pt(845, -2410), pt(795, -2340), pt(695, -2290), pt(605, -2325), pt(550, -2370) }) }),
	table.freeze({ Id = "ELand", Shape = "Polygon" :: "Polygon", Polygon = table.freeze({ pt(1010, -5655), pt(1055, -5750), pt(1135, -5810), pt(1185, -5745), pt(1235, -5795), pt(1325, -5740), pt(1390, -5645), pt(1340, -5570), pt(1295, -5500), pt(1205, -5465), pt(1115, -5500), pt(1040, -5560) }) }),
})

local function pointInPolygon(x: number, z: number, poly: { Point2D }): boolean
	local inside = false
	local n = #poly
	local j = n
	for i = 1, n do
		local pi = poly[i]
		local pj = poly[j]
		local zi = pi.Z
		local zj = pj.Z
		if (zi > z) ~= (zj > z) then
			local xIntersect = (pj.X - pi.X) * (z - zi) / (zj - zi) + pi.X
			if x < xIntersect then
				inside = not inside
			end
		end
		j = i
	end
	return inside
end

local function distSqPointToSegment(px: number, pz: number, ax: number, az: number, bx: number, bz: number): number
	local dx = bx - ax
	local dz = bz - az
	local lenSq = dx * dx + dz * dz
	if lenSq <= 1e-9 then
		local ex = px - ax
		local ez = pz - az
		return ex * ex + ez * ez
	end
	local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / lenSq, 0, 1)
	local cx = ax + t * dx
	local cz = az + t * dz
	local ex = px - cx
	local ez = pz - cz
	return ex * ex + ez * ez
end

local function findPolygonContaining(x: number, z: number): string?
	for i = 1, #ORDERED_ZONES do
		local zone = ORDERED_ZONES[i]
		if x >= zone.MinX and x <= zone.MaxX and z >= zone.MinZ and z <= zone.MaxZ then
			if pointInPolygon(x, z, zone.Polygon) then
				return zone.Id
			end
		end
	end
	return nil
end

local ZoneMapConfig = {}

ZoneMapConfig.WORLD_MIN_X = WORLD_MIN_X
ZoneMapConfig.WORLD_MAX_X = WORLD_MAX_X
ZoneMapConfig.WORLD_MIN_Z = WORLD_MIN_Z
ZoneMapConfig.WORLD_MAX_Z = WORLD_MAX_Z
ZoneMapConfig.WATER_SURFACE_Y = WATER_SURFACE_Y
ZoneMapConfig.ZONES = ZONES_BY_ID
ZoneMapConfig.ZONE_ORDER = ZONE_ORDER
ZoneMapConfig.ORDERED_ZONES = ORDERED_ZONES
ZoneMapConfig.LAND_CUTOUTS = LAND_CUTOUTS
ZoneMapConfig.SEAMS = SEAMS

function ZoneMapConfig.GetZoneSpec(zoneId: string): ZoneSpec?
	return ZONES_BY_ID[zoneId]
end

function ZoneMapConfig.GetDepthProfileAtPosition(x: number, z: number): ZoneDepthProfile
	local zoneId = ZoneMapConfig.GetZoneAtPosition(x, z)
	local spec = ZONES_BY_ID[zoneId]
	if spec then
		return spec.Depth
	end
	return ZONES_BY_ID.SunnyIsland.Depth
end

function ZoneMapConfig.GetAtmosphereProfileAtPosition(x: number, z: number): (string, RegionAtmosphereProfile)
	local zoneId = ZoneMapConfig.GetZoneAtPosition(x, z)
	local spec = ZONES_BY_ID[zoneId]
	if spec then
		return zoneId, spec.Atmosphere
	end
	return "SunnyIsland", ZONES_BY_ID.SunnyIsland.Atmosphere
end

function ZoneMapConfig.GetSeamPolylines(): { SeamSpec }
	return SEAMS
end

function ZoneMapConfig.IsWithinWorldBounds(x: number, z: number, margin: number?): boolean
	if x ~= x or z ~= z then
		return false
	end
	local m = margin or 0
	return x >= (WORLD_MIN_X + m)
		and x <= (WORLD_MAX_X - m)
		and z >= (WORLD_MIN_Z + m)
		and z <= (WORLD_MAX_Z - m)
end

-- Deterministic 2D polygon lookup; always returns one of the 6 canonical ZoneId strings (never nil).
function ZoneMapConfig.GetZoneAtPosition(x: number, z: number): string
	if x ~= x or z ~= z or math.abs(x) == math.huge or math.abs(z) == math.huge then
		return "SunnyIsland"
	end

	local cx = math.clamp(x, WORLD_MIN_X, WORLD_MAX_X)
	local cz = math.clamp(z, WORLD_MIN_Z, WORLD_MAX_Z)

	local direct = findPolygonContaining(cx, cz)
	if direct then
		return direct
	end

	-- Boundary/seam tie-breaker: nudge tiny epsilon inward toward map center first
	local toCenterX = MAP_CENTER_X - cx
	local toCenterZ = MAP_CENTER_Z - cz
	local mag = math.sqrt(toCenterX * toCenterX + toCenterZ * toCenterZ)
	if mag > 1e-4 then
		local eps = 0.05
		local nudged = findPolygonContaining(cx + (toCenterX / mag) * eps, cz + (toCenterZ / mag) * eps)
		if nudged then
			return nudged
		end
	end

	-- Secondary tiny asymmetric tie-breaker for exact interior seam lines
	local asym = findPolygonContaining(
		math.clamp(cx + 0.03, WORLD_MIN_X + 0.01, WORLD_MAX_X - 0.01),
		math.clamp(cz - 0.04, WORLD_MIN_Z + 0.01, WORLD_MAX_Z - 0.01)
	)
	if asym then
		return asym
	end

	-- Nearest polygon edge fallback (guarantees non-nil ZoneId everywhere)
	local bestZoneId = "SunnyIsland"
	local bestDistSq = math.huge
	for i = 1, #ORDERED_ZONES do
		local zone = ORDERED_ZONES[i]
		local poly = zone.Polygon
		local n = #poly
		local j = n
		for k = 1, n do
			local a = poly[j]
			local b = poly[k]
			local dSq = distSqPointToSegment(cx, cz, a.X, a.Z, b.X, b.Z)
			if dSq < bestDistSq then
				bestDistSq = dSq
				bestZoneId = zone.Id
			end
			j = k
		end
	end
	return bestZoneId
end

function ZoneMapConfig.IsInsideLandCutout(x: number, z: number, extraMargin: number?): boolean
	if x ~= x or z ~= z then
		return true
	end
	local margin = math.max(0, extraMargin or 0)
	if x >= -1100-margin and x <= -250+margin and z >= -4555-margin and z <= -3630+margin then
		for _, coast in RiftIslandCoasts do
			local poly = coast.Polygon
			if pointInPolygon(x, z, poly) then return true end
			for j, a in poly do
				local b = poly[j % #poly + 1]
				if distSqPointToSegment(x, z, a.X, a.Z, b.X, b.Z) <= margin*margin + 1e-8 then return true end
			end
		end
	end
	for i = 1, #LAND_CUTOUTS do
		local cutout = LAND_CUTOUTS[i]
		if cutout.Shape == "Polygon" then
			local poly = cutout.Polygon :: { Point2D }
			if pointInPolygon(x, z, poly) then return true end
			for j = 1, #poly do
				local a, b = poly[j], poly[j % #poly + 1]
				if distSqPointToSegment(x, z, a.X, a.Z, b.X, b.Z) <= margin * margin + 1e-8 then return true end
			end
		elseif cutout.Shape == "Circle" then
			local dx = x - (cutout.CenterX :: number)
			local dz = z - (cutout.CenterZ :: number)
			local r = (cutout.Radius :: number) + margin
			if dx * dx + dz * dz <= r * r then
				return true
			end
		else
			if
				x >= (cutout.MinX :: number) - margin
				and x <= (cutout.MaxX :: number) + margin
				and z >= (cutout.MinZ :: number) - margin
				and z <= (cutout.MaxZ :: number) + margin
			then
				return true
			end
		end
	end
	return false
end

function ZoneMapConfig.IsValidWaterPositionInZone(zoneId: string, x: number, z: number, margin: number?): boolean
	local m = math.max(0, margin or 0)
	if not ZoneMapConfig.IsWithinWorldBounds(x, z, m) then
		return false
	end
	if ZoneMapConfig.IsInsideLandCutout(x, z, m) then
		return false
	end
	return ZoneMapConfig.GetZoneAtPosition(x, z) == zoneId
end

-- Rejection-samples a valid (x, z) water point inside zoneId's polygon and outside all land cutouts.
-- Optional nearPos/nearMinRadius/nearMaxRadius biases spawns near an active player in large outer seas.
function ZoneMapConfig.SampleWaterPointInZone(
	zoneId: string,
	rng: Random,
	extraMargin: number?,
	nearPos: Vector3?,
	nearMinRadius: number?,
	nearMaxRadius: number?
): (number?, number?)
	local zone = ZONES_BY_ID[zoneId]
	if not zone then
		return nil, nil
	end

	local margin = math.max(0, extraMargin or 5.0)

	-- 1. Optional player-proximity ring sampling (for vast outer sea zones)
	if nearPos and nearMinRadius and nearMaxRadius and nearMaxRadius > nearMinRadius then
		for _ = 1, 24 do
			local angle = rng:NextNumber(0, math.pi * 2)
			local dist = rng:NextNumber(nearMinRadius, nearMaxRadius)
			local px = nearPos.X + math.cos(angle) * dist
			local pz = nearPos.Z + math.sin(angle) * dist
			if ZoneMapConfig.IsValidWaterPositionInZone(zoneId, px, pz, margin) then
				return px, pz
			end
		end
	end

	-- 2. Optional starter-cove bias so Sunny Island & Lantern Harbor docks stay lively
	local cove = zone.CoveBias
	if cove and not nearPos and rng:NextNumber() < cove.Chance then
		local cMinX = cove.MinX + math.min(margin, 4)
		local cMaxX = cove.MaxX - math.min(margin, 4)
		local cMinZ = cove.MinZ + math.min(margin, 4)
		local cMaxZ = cove.MaxZ - math.min(margin, 4)
		if cMaxX > cMinX and cMaxZ > cMinZ then
			for _ = 1, 16 do
				local px = rng:NextNumber(cMinX, cMaxX)
				local pz = rng:NextNumber(cMinZ, cMaxZ)
				if ZoneMapConfig.IsValidWaterPositionInZone(zoneId, px, pz, margin) then
					return px, pz
				end
			end
		end
	end

	-- 3. Full polygon AABB rejection sampling
	local minX = math.max(WORLD_MIN_X + margin, zone.MinX + margin)
	local maxX = math.min(WORLD_MAX_X - margin, zone.MaxX - margin)
	local minZ = math.max(WORLD_MIN_Z + margin, zone.MinZ + margin)
	local maxZ = math.min(WORLD_MAX_Z - margin, zone.MaxZ - margin)
	if maxX <= minX or maxZ <= minZ then
		return nil, nil
	end

	for _ = 1, 64 do
		local px = rng:NextNumber(minX, maxX)
		local pz = rng:NextNumber(minZ, maxZ)
		if ZoneMapConfig.IsValidWaterPositionInZone(zoneId, px, pz, margin) then
			return px, pz
		end
	end

	return nil, nil
end

return table.freeze(ZoneMapConfig)
