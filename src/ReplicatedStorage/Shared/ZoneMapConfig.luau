--!strict
--[[
	Shared read-only 2D irregular polygon zone map for the 3,600 x 4,400 open-world sea
	(X in [-1100, +2500], Z in [-4320, +80]).

	Decouples curved zone boundaries from the flat <= 2048-stud physical "Water" tile grid:
	- Every interior seam (S1..S5) is shared verbatim by its two adjacent polygons so the
	  6 canonical zones form an exact 100%-coverage, 0-gap, 0-overlap planar partition.
	- Land-exclusion cutouts keep shadows, hotspots, and trophies out of solid islands.
	- Preserves all 6 canonical ZoneId keys:
	  SunnyIsland, LanternHarbor, Driftshore, Bluewide, DeepReef, SunkenReach.
]]

export type Point2D = {
	X: number,
	Z: number,
}

export type LandCutout = {
	Id: string,
	Shape: "Box" | "Circle",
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
	UnderwaterAtmoDensity: number,
	UnderwaterAtmoHaze: number,
	UnderwaterAtmoColor: Color3,
	UnderwaterAtmoDecay: Color3,
	UnderwaterDofFarIntensity: number,
	PlanktonColor: Color3,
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
}

export type SeamSpec = {
	Id: string,
	Label: string,
	Color: Color3,
	Points: { Point2D },
}

local WORLD_MIN_X = -1100
local WORLD_MAX_X = 2500
local WORLD_MIN_Z = -4320
local WORLD_MAX_Z = 80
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

-- Shared curved interior seam polylines (West -> East) matching MAP LAYOUT DRAWING.md
-- S1: SunnyIsland <-> LanternHarbor (low wide dome hugging south border Z = +80)
local SEAM_S1: { Point2D } = table.freeze({
	pt(-560, 80),
	pt(-500, -30),
	pt(-360, -145),
	pt(-190, -220),
	pt(0, -245),
	pt(190, -215),
	pt(350, -140),
	pt(470, -25),
	pt(520, 80),
})

-- S2: LanternHarbor <-> Driftshore (idx 1..8) / Bluewide (idx 8..10)
local SEAM_S2: { Point2D } = table.freeze({
	pt(-1100, -440),
	pt(-840, -540),
	pt(-560, -640),
	pt(-280, -700),
	pt(0, -720),
	pt(280, -670),
	pt(540, -540),
	pt(760, -340), -- idx 8: triple-point junction of LanternHarbor, Driftshore, Bluewide
	pt(900, -120),
	pt(960, 80),
})

-- S3: Driftshore <-> Bluewide (large sweeping west dome around DriftIsland (0, -1120) down-right to S2[8])
local SEAM_S3: { Point2D } = table.freeze({
	pt(-1100, -1480),
	pt(-800, -1620),
	pt(-460, -1700),
	pt(-120, -1720),
	pt(220, -1660),
	pt(520, -1480),
	pt(720, -1140),
	pt(800, -740),
	pt(760, -340), -- matches SEAM_S2[8]
})

-- S4: Bluewide <-> DeepReef (full-width wavy border near Z = -2200)
local SEAM_S4: { Point2D } = table.freeze({
	pt(-1100, -2140),
	pt(-640, -2220),
	pt(-140, -2280),
	pt(420, -2210),
	pt(980, -2120),
	pt(1540, -2190),
	pt(2040, -2260),
	pt(2500, -2180),
})

-- S5: DeepReef <-> SunkenReach (full-width wavy border near Z = -3260)
local SEAM_S5: { Point2D } = table.freeze({
	pt(-1100, -3220),
	pt(-580, -3310),
	pt(-40, -3250),
	pt(540, -3190),
	pt(1120, -3270),
	pt(1700, -3330),
	pt(2140, -3260),
	pt(2500, -3210),
})

local SEAMS: { SeamSpec } = table.freeze({
	table.freeze({
		Id = "S1",
		Label = "SunnyIsland_LanternHarbor",
		Color = Color3.fromRGB(255, 224, 102),
		Points = SEAM_S1,
	}),
	table.freeze({
		Id = "S2",
		Label = "LanternHarbor_DriftshoreBluewide",
		Color = Color3.fromRGB(255, 162, 82),
		Points = SEAM_S2,
	}),
	table.freeze({
		Id = "S3",
		Label = "Driftshore_Bluewide",
		Color = Color3.fromRGB(102, 232, 198),
		Points = SEAM_S3,
	}),
	table.freeze({
		Id = "S4",
		Label = "Bluewide_DeepReef",
		Color = Color3.fromRGB(122, 178, 255),
		Points = SEAM_S4,
	}),
	table.freeze({
		Id = "S5",
		Label = "DeepReef_SunkenReach",
		Color = Color3.fromRGB(196, 134, 255),
		Points = SEAM_S5,
	}),
})

-- Assemble the 6 exact closed zone polygons from shared seams + world border edges
local function buildZoneSpec(
	id: string,
	displayName: string,
	order: number,
	maxShadows: number,
	guideColor: Color3,
	anchorPos: Vector3,
	poly: { Point2D },
	coveBias: CoveBiasBox?,
	depth: ZoneDepthProfile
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
	})
end

local sunnyPoly: { Point2D } = {}
appendChain(sunnyPoly, SEAM_S1, 1, #SEAM_S1)

local harborPoly: { Point2D } = { pt(WORLD_MIN_X, WORLD_MAX_Z) }
appendChain(harborPoly, SEAM_S2, 1, #SEAM_S2)
appendChain(harborPoly, SEAM_S1, #SEAM_S1, 1)

local driftPoly: { Point2D } = {}
appendChain(driftPoly, SEAM_S2, 1, 8)
appendChain(driftPoly, SEAM_S3, #SEAM_S3, 1)

local bluewidePoly: { Point2D } = {
	pt(960, WORLD_MAX_Z),
	pt(WORLD_MAX_X, WORLD_MAX_Z),
}
appendChain(bluewidePoly, SEAM_S4, #SEAM_S4, 1)
appendChain(bluewidePoly, SEAM_S3, 1, #SEAM_S3)
appendChain(bluewidePoly, SEAM_S2, 9, #SEAM_S2)

local deepReefPoly: { Point2D } = {}
appendChain(deepReefPoly, SEAM_S4, 1, #SEAM_S4)
appendChain(deepReefPoly, SEAM_S5, #SEAM_S5, 1)

local sunkenPoly: { Point2D } = {}
appendChain(sunkenPoly, SEAM_S5, 1, #SEAM_S5)
table.insert(sunkenPoly, pt(WORLD_MAX_X, WORLD_MIN_Z))
table.insert(sunkenPoly, pt(WORLD_MIN_X, WORLD_MIN_Z))

local ZONES_BY_ID: { [string]: ZoneSpec } = table.freeze({
	SunnyIsland = buildZoneSpec(
		"SunnyIsland",
		"Sunny Island",
		1,
		14,
		Color3.fromRGB(70, 198, 232),
		Vector3.new(0, 0, -72),
		sunnyPoly,
		{
			MinX = -65,
			MaxX = 65,
			MinZ = -112,
			MaxZ = -32,
			Chance = 0.70,
		},
		{
			SeafloorY = -12,
			SurfaceTint = Color3.fromRGB(42, 168, 218),
			UnderwaterTint = Color3.fromRGB(172, 234, 244),
			UnderwaterBrightness = -0.01,
			UnderwaterBlurSize = 0.8,
			UnderwaterAtmoDensity = 0.42,
			UnderwaterAtmoHaze = 2.0,
			UnderwaterAtmoColor = Color3.fromRGB(78, 206, 232),
			UnderwaterAtmoDecay = Color3.fromRGB(24, 118, 162),
			UnderwaterDofFarIntensity = 0.18,
			PlanktonColor = Color3.fromRGB(224, 252, 246),
		}
	),
	LanternHarbor = buildZoneSpec(
		"LanternHarbor",
		"Lantern Harbor",
		2,
		14,
		Color3.fromRGB(255, 196, 108),
		Vector3.new(0, 0, -463),
		harborPoly,
		{
			MinX = -53,
			MaxX = 53,
			MinZ = -500,
			MaxZ = -426,
			Chance = 0.70,
		},
		{
			SeafloorY = -20,
			SurfaceTint = Color3.fromRGB(34, 148, 202),
			UnderwaterTint = Color3.fromRGB(144, 218, 234),
			UnderwaterBrightness = -0.03,
			UnderwaterBlurSize = 1.1,
			UnderwaterAtmoDensity = 0.48,
			UnderwaterAtmoHaze = 2.6,
			UnderwaterAtmoColor = Color3.fromRGB(52, 168, 202),
			UnderwaterAtmoDecay = Color3.fromRGB(18, 84, 128),
			UnderwaterDofFarIntensity = 0.22,
			PlanktonColor = Color3.fromRGB(196, 242, 236),
		}
	),
	Driftshore = buildZoneSpec(
		"Driftshore",
		"Driftshore",
		3,
		13,
		Color3.fromRGB(48, 174, 214),
		Vector3.new(180, 0, -1120),
		driftPoly,
		nil,
		{
			SeafloorY = -30,
			SurfaceTint = Color3.fromRGB(28, 130, 188),
			UnderwaterTint = Color3.fromRGB(120, 200, 226),
			UnderwaterBrightness = -0.04,
			UnderwaterBlurSize = 1.4,
			UnderwaterAtmoDensity = 0.54,
			UnderwaterAtmoHaze = 3.2,
			UnderwaterAtmoColor = Color3.fromRGB(36, 142, 188),
			UnderwaterAtmoDecay = Color3.fromRGB(14, 66, 112),
			UnderwaterDofFarIntensity = 0.25,
			PlanktonColor = Color3.fromRGB(168, 230, 246),
		}
	),
	Bluewide = buildZoneSpec(
		"Bluewide",
		"Bluewide",
		4,
		15,
		Color3.fromRGB(28, 122, 196),
		Vector3.new(1620, 0, -1240),
		bluewidePoly,
		nil,
		{
			SeafloorY = -45,
			SurfaceTint = Color3.fromRGB(22, 104, 176),
			UnderwaterTint = Color3.fromRGB(98, 176, 224),
			UnderwaterBrightness = -0.06,
			UnderwaterBlurSize = 1.8,
			UnderwaterAtmoDensity = 0.60,
			UnderwaterAtmoHaze = 3.9,
			UnderwaterAtmoColor = Color3.fromRGB(24, 108, 178),
			UnderwaterAtmoDecay = Color3.fromRGB(10, 48, 96),
			UnderwaterDofFarIntensity = 0.28,
			PlanktonColor = Color3.fromRGB(148, 214, 255),
		}
	),
	DeepReef = buildZoneSpec(
		"DeepReef",
		"Deep Reef",
		5,
		13,
		Color3.fromRGB(36, 92, 172),
		Vector3.new(-260, 0, -2700),
		deepReefPoly,
		nil,
		{
			SeafloorY = -65,
			SurfaceTint = Color3.fromRGB(18, 76, 148),
			UnderwaterTint = Color3.fromRGB(78, 148, 210),
			UnderwaterBrightness = -0.08,
			UnderwaterBlurSize = 2.2,
			UnderwaterAtmoDensity = 0.68,
			UnderwaterAtmoHaze = 4.6,
			UnderwaterAtmoColor = Color3.fromRGB(18, 78, 148),
			UnderwaterAtmoDecay = Color3.fromRGB(8, 32, 76),
			UnderwaterDofFarIntensity = 0.32,
			PlanktonColor = Color3.fromRGB(122, 238, 255),
		}
	),
	SunkenReach = buildZoneSpec(
		"SunkenReach",
		"Sunken Reach",
		6,
		13,
		Color3.fromRGB(24, 58, 128),
		Vector3.new(1180, 0, -3550),
		sunkenPoly,
		nil,
		{
			SeafloorY = -90,
			SurfaceTint = Color3.fromRGB(14, 52, 116),
			UnderwaterTint = Color3.fromRGB(62, 114, 186),
			UnderwaterBrightness = -0.10,
			UnderwaterBlurSize = 2.5,
			UnderwaterAtmoDensity = 0.76,
			UnderwaterAtmoHaze = 5.4,
			UnderwaterAtmoColor = Color3.fromRGB(12, 44, 102),
			UnderwaterAtmoDecay = Color3.fromRGB(4, 18, 46),
			UnderwaterDofFarIntensity = 0.36,
			PlanktonColor = Color3.fromRGB(154, 224, 255),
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

-- Solid island footprints excluded from fish shadow, hotspot, and trophy placement
local LAND_CUTOUTS: { LandCutout } = table.freeze({
	table.freeze({
		Id = "SunnyIslandLand",
		Shape = "Box" :: "Box",
		MinX = -58,
		MaxX = 58,
		MinZ = -36,
		MaxZ = 80,
	}),
	table.freeze({
		Id = "LanternHarborQuayAndHill",
		Shape = "Box" :: "Box",
		MinX = -84,
		MaxX = 88,
		MinZ = -630,
		MaxZ = -505,
	}),
	table.freeze({
		Id = "LanternHarborWestBreakwater",
		Shape = "Box" :: "Box",
		MinX = -84,
		MaxX = -58,
		MinZ = -505,
		MaxZ = -426,
	}),
	table.freeze({
		Id = "LanternHarborEastHeadland",
		Shape = "Box" :: "Box",
		MinX = 58,
		MaxX = 88,
		MinZ = -505,
		MaxZ = -432,
	}),
	table.freeze({
		Id = "DriftIsland",
		Shape = "Circle" :: "Circle",
		CenterX = 0,
		CenterZ = -1120,
		Radius = 82,
	}),
	table.freeze({
		Id = "RiftRingIsland",
		Shape = "Circle" :: "Circle",
		CenterX = -520,
		CenterZ = -2700,
		Radius = 112,
	}),
	table.freeze({
		Id = "SunkenIsland",
		Shape = "Circle" :: "Circle",
		CenterX = 1450,
		CenterZ = -3550,
		Radius = 104,
	}),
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
	for i = 1, #LAND_CUTOUTS do
		local cutout = LAND_CUTOUTS[i]
		if cutout.Shape == "Circle" then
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
