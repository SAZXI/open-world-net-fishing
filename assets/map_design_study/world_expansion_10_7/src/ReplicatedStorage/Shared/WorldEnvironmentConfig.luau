--!strict
--[[
	Shared configuration and pure helpers for Day/Night cycle, Tides, and Weather.
	Server-authoritative clock/tide/weather syncs via ReplicatedStorage/Remotes/World.
]]

export type TimePhaseId = "Dawn" | "Day" | "Dusk" | "Night"
export type TideId = "Low" | "Mid" | "High"
export type WeatherId = "Clear" | "Breezy" | "LightRain" | "Misty" | "Squall"

export type WorldStatePayload = {
	serverTime: number,
	clockTime: number,
	dayLengthSeconds: number,
	timePhase: TimePhaseId,
	tide: TideId,
	tidePhase: number,
	weather: WeatherId,
	weatherEndsAt: number,
}

export type FishingModifiers = {
	bonusLuck: number,
	mutationWeightMults: { [string]: number },
}

export type TimePhaseSpec = {
	Id: TimePhaseId,
	DisplayName: string,
	DebugClockTime: number,
	DotColor: Color3,
	Brightness: number,
	Ambient: Color3,
	OutdoorAmbient: Color3,
	AtmosphereColor: Color3,
	AtmosphereDensity: number,
	AtmosphereHaze: number,
	LanternScale: number,
	BeaconScale: number,
}

export type TideSpec = {
	Id: TideId,
	DisplayName: string,
	DebugPhase: number,
	WaterTint: Color3,
	WaterTransparencyDelta: number,
	BonusLuck: number,
	MutationWeightMults: { [string]: number },
}

export type WeatherSpec = {
	Id: WeatherId,
	DisplayName: string,
	Weight: number,
	BrightnessMult: number,
	DensityAdd: number,
	HazeAdd: number,
	AtmosphereTint: Color3?,
	BonusLuck: number,
	MutationWeightMults: { [string]: number },
}

local WorldEnvironmentConfig = {}

WorldEnvironmentConfig.REMOTES_ROOT = "Remotes"
WorldEnvironmentConfig.REMOTES_FOLDER = "World"
WorldEnvironmentConfig.REMOTE_NAMES = table.freeze({
	RequestWorldState = "RequestWorldState",
	WorldStateChanged = "WorldStateChanged",
})

WorldEnvironmentConfig.DAY_LENGTH_SECONDS = 900
WorldEnvironmentConfig.TIDE_CYCLE_SECONDS = 450
WorldEnvironmentConfig.WEATHER_MIN_SECONDS = 240
WorldEnvironmentConfig.WEATHER_MAX_SECONDS = 420
WorldEnvironmentConfig.SQUALL_MIN_SECONDS = 180
WorldEnvironmentConfig.SQUALL_MAX_SECONDS = 270
WorldEnvironmentConfig.OUTER_STORM_START_Z = -1020
WorldEnvironmentConfig.OUTER_STORM_FULL_Z = -3450
WorldEnvironmentConfig.REQUEST_DEBOUNCE_SECONDS = 2.0
WorldEnvironmentConfig.DEFAULT_START_CLOCK_TIME = 14.5
WorldEnvironmentConfig.DEFAULT_START_TIDE_PHASE = 0.58

WorldEnvironmentConfig.TIME_PHASES = table.freeze({
	Dawn = table.freeze({
		Id = "Dawn" :: TimePhaseId,
		DisplayName = "Dawn",
		DebugClockTime = 6.3,
		DotColor = Color3.fromRGB(255, 186, 128),
		Brightness = 2.1,
		Ambient = Color3.fromRGB(92, 76, 86),
		OutdoorAmbient = Color3.fromRGB(118, 92, 96),
		AtmosphereColor = Color3.fromRGB(238, 190, 168),
		AtmosphereDensity = 0.34,
		AtmosphereHaze = 0.5,
		LanternScale = 0.85,
		BeaconScale = 0.95,
	}),
	Day = table.freeze({
		Id = "Day" :: TimePhaseId,
		DisplayName = "Day",
		DebugClockTime = 14.5,
		DotColor = Color3.fromRGB(255, 224, 118),
		Brightness = 3.0,
		Ambient = Color3.fromRGB(70, 70, 70),
		OutdoorAmbient = Color3.fromRGB(70, 70, 70),
		AtmosphereColor = Color3.fromRGB(199, 199, 199),
		AtmosphereDensity = 0.30,
		AtmosphereHaze = 0.0,
		LanternScale = 0.25,
		BeaconScale = 0.30,
	}),
	Dusk = table.freeze({
		Id = "Dusk" :: TimePhaseId,
		DisplayName = "Dusk",
		DebugClockTime = 18.3,
		DotColor = Color3.fromRGB(246, 138, 96),
		Brightness = 1.9,
		Ambient = Color3.fromRGB(96, 68, 72),
		OutdoorAmbient = Color3.fromRGB(122, 82, 74),
		AtmosphereColor = Color3.fromRGB(235, 162, 128),
		AtmosphereDensity = 0.36,
		AtmosphereHaze = 0.7,
		LanternScale = 0.85,
		BeaconScale = 1.05,
	}),
	Night = table.freeze({
		Id = "Night" :: TimePhaseId,
		DisplayName = "Night",
		DebugClockTime = 22.5,
		DotColor = Color3.fromRGB(126, 178, 255),
		Brightness = 1.15,
		Ambient = Color3.fromRGB(48, 60, 84),
		OutdoorAmbient = Color3.fromRGB(56, 74, 108),
		AtmosphereColor = Color3.fromRGB(92, 118, 162),
		AtmosphereDensity = 0.34,
		AtmosphereHaze = 0.35,
		LanternScale = 1.35,
		BeaconScale = 1.50,
	}),
}) :: { [TimePhaseId]: TimePhaseSpec }

WorldEnvironmentConfig.TIDES = table.freeze({
	Low = table.freeze({
		Id = "Low" :: TideId,
		DisplayName = "Low Tide",
		DebugPhase = 0.12,
		WaterTint = Color3.fromRGB(52, 176, 214),
		WaterTransparencyDelta = 0.05,
		BonusLuck = 0,
		MutationWeightMults = table.freeze({ Moss = 1.10 }),
	}),
	Mid = table.freeze({
		Id = "Mid" :: TideId,
		DisplayName = "Mid Tide",
		DebugPhase = 0.37,
		WaterTint = Color3.fromRGB(40, 166, 218),
		WaterTransparencyDelta = 0.0,
		BonusLuck = 0,
		MutationWeightMults = table.freeze({}),
	}),
	High = table.freeze({
		Id = "High" :: TideId,
		DisplayName = "High Tide",
		DebugPhase = 0.62,
		WaterTint = Color3.fromRGB(30, 146, 206),
		WaterTransparencyDelta = -0.05,
		BonusLuck = 0.08,
		MutationWeightMults = table.freeze({}),
	}),
}) :: { [TideId]: TideSpec }

WorldEnvironmentConfig.WEATHERS = table.freeze({
	Clear = table.freeze({
		Id = "Clear" :: WeatherId,
		DisplayName = "Clear",
		Weight = 40,
		BrightnessMult = 1.0,
		DensityAdd = 0.0,
		HazeAdd = 0.0,
		AtmosphereTint = nil,
		BonusLuck = 0,
		MutationWeightMults = table.freeze({}),
	}),
	Breezy = table.freeze({
		Id = "Breezy" :: WeatherId,
		DisplayName = "Breezy",
		Weight = 23,
		BrightnessMult = 0.98,
		DensityAdd = 0.01,
		HazeAdd = 0.1,
		AtmosphereTint = nil,
		BonusLuck = 0.04,
		MutationWeightMults = table.freeze({}),
	}),
	LightRain = table.freeze({
		Id = "LightRain" :: WeatherId,
		DisplayName = "Light Rain",
		Weight = 16,
		BrightnessMult = 0.78,
		DensityAdd = 0.09,
		HazeAdd = 1.1,
		AtmosphereTint = Color3.fromRGB(152, 172, 194),
		BonusLuck = 0.06,
		MutationWeightMults = table.freeze({ Bubble = 1.50 }),
	}),
	Misty = table.freeze({
		Id = "Misty" :: WeatherId,
		DisplayName = "Misty",
		Weight = 11,
		BrightnessMult = 0.88,
		DensityAdd = 0.14,
		HazeAdd = 2.0,
		AtmosphereTint = Color3.fromRGB(204, 212, 222),
		BonusLuck = 0.05,
		MutationWeightMults = table.freeze({ Gold = 1.35 }),
	}),
	Squall = table.freeze({
		Id = "Squall" :: WeatherId,
		DisplayName = "Squall",
		Weight = 10,
		BrightnessMult = 0.56,
		DensityAdd = 0.18,
		HazeAdd = 2.4,
		AtmosphereTint = Color3.fromRGB(92, 112, 142),
		BonusLuck = 0.14,
		MutationWeightMults = table.freeze({ Storm = 3.50, Bubble = 1.35 }),
	}),
}) :: { [WeatherId]: WeatherSpec }

WorldEnvironmentConfig.WEATHER_LIST = table.freeze({
	WorldEnvironmentConfig.WEATHERS.Clear,
	WorldEnvironmentConfig.WEATHERS.Breezy,
	WorldEnvironmentConfig.WEATHERS.LightRain,
	WorldEnvironmentConfig.WEATHERS.Misty,
	WorldEnvironmentConfig.WEATHERS.Squall,
})

function WorldEnvironmentConfig.GetOuterStormFactor(z: number): number
	local span = WorldEnvironmentConfig.OUTER_STORM_START_Z - WorldEnvironmentConfig.OUTER_STORM_FULL_Z
	if span <= 0 then
		return if z <= WorldEnvironmentConfig.OUTER_STORM_FULL_Z then 1 else 0
	end
	return math.clamp((WorldEnvironmentConfig.OUTER_STORM_START_Z - z) / span, 0, 1)
end

function WorldEnvironmentConfig.GetTimePhase(clockTime: number): TimePhaseId
	local h = clockTime % 24
	if h >= 5.5 and h < 7.5 then
		return "Dawn"
	elseif h >= 7.5 and h < 17.5 then
		return "Day"
	elseif h >= 17.5 and h < 19.5 then
		return "Dusk"
	end
	return "Night"
end

function WorldEnvironmentConfig.GetTideFromPhase(tidePhase: number): TideId
	local p = tidePhase % 1
	if p < 0.25 then
		return "Low"
	elseif p < 0.50 then
		return "Mid"
	elseif p < 0.75 then
		return "High"
	end
	return "Mid"
end

function WorldEnvironmentConfig.CombineFishingModifiers(tide: TideId, weather: WeatherId): FishingModifiers
	local tideSpec = WorldEnvironmentConfig.TIDES[tide] or WorldEnvironmentConfig.TIDES.Mid
	local weatherSpec = WorldEnvironmentConfig.WEATHERS[weather] or WorldEnvironmentConfig.WEATHERS.Clear

	local bonusLuck = tideSpec.BonusLuck + weatherSpec.BonusLuck
	local mutationWeightMults: { [string]: number } = {}

	for mutId, mult in pairs(tideSpec.MutationWeightMults) do
		mutationWeightMults[mutId] = (mutationWeightMults[mutId] or 1) * mult
	end
	for mutId, mult in pairs(weatherSpec.MutationWeightMults) do
		mutationWeightMults[mutId] = (mutationWeightMults[mutId] or 1) * mult
	end

	return {
		bonusLuck = bonusLuck,
		mutationWeightMults = mutationWeightMults,
	}
end

function WorldEnvironmentConfig.DescribeActiveModifiers(tide: TideId, weather: WeatherId): string
	local mods = WorldEnvironmentConfig.CombineFishingModifiers(tide, weather)
	local parts: { string } = {}

	local luckPct = math.floor(mods.bonusLuck * 100 + 0.5)
	if luckPct > 0 then
		table.insert(parts, string.format("+%d%% Luck", luckPct))
	end

	local mutKeys: { string } = {}
	for mutId, mult in pairs(mods.mutationWeightMults) do
		if mult > 1 then
			table.insert(mutKeys, mutId)
		end
	end
	table.sort(mutKeys)
	for _, mutId in ipairs(mutKeys) do
		local pct = math.floor((mods.mutationWeightMults[mutId] - 1) * 100 + 0.5)
		if pct > 0 then
			table.insert(parts, string.format("+%d%% %s", pct, mutId))
		end
	end

	if #parts == 0 then
		return "Calm coastal baseline"
	end
	return table.concat(parts, " • ")
end

function WorldEnvironmentConfig.FormatClockTime(clockTime: number): string
	local wrapped = clockTime % 24
	local totalMinutes = math.floor(wrapped * 60 + 0.5) % (24 * 60)
	local hour = math.floor(totalMinutes / 60)
	local minute = totalMinutes % 60
	return string.format("%02d:%02d", hour, minute)
end

return table.freeze(WorldEnvironmentConfig)
