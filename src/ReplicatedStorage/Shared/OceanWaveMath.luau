--!strict
--[[
	Deterministic 4-wave Gerstner ocean surface math shared between client visual
	ocean rendering (OceanWaveVisualController) and client boat physics coupling
	(BoatDriveController).

	Design invariants:
	- Zero server-to-client wave replication; synced strictly via workspace:GetServerTimeNow().
	- Wavelengths (L) and angular frequencies (omega) are permanently locked across all
	  weather and surge states to prevent phase snapping/rewinding during transitions.
	- Time is wrapped modulo each wave's exact Period before phase multiplication so
	  float precision never degrades over long server uptimes.
	- Per-wave steepness q <= 0.85 and total steepness sum(k * A * q) <= 0.90 guarantee
	  crests never fold or self-intersect, even in StormSurge.
	- Island shelter zones live in frozen data so Workspace.StreamingEnabled never removes them.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))

export type WaveComponent = {
	Index: number,
	Label: string,
	Wavelength: number,
	DirX: number,
	DirZ: number,
	Weight: number,
	SteepRatio: number,
	WaveNumber: number,
	Omega: number,
	Period: number,
}

export type WaveProfile = {
	Amplitude: number,
	Steepness: number,
	UvScrollSpeed: number,
}

export type SurgeWaveProfile = {
	Amplitude: number,
	Steepness: number,
	UvScrollSpeed: number,
	WarningEmissiveStrength: number,
	ActiveEmissiveStrength: number,
}

export type ResolvedWaveProfile = {
	Amplitude: number,
	Steepness: number,
	UvScrollSpeed: number,
	EmissiveStrength: number,
	EmissiveTint: Color3?,
}

export type ShelterZone = {
	Id: string,
	CenterX: number,
	CenterZ: number,
	InnerRadius: number,
	OuterRadius: number,
	DepressCove: boolean?,
}

local TWO_PI = math.pi * 2
local GRAVITY = 32.0
local MAX_WAVE_STEEPNESS_Q = 0.85
local MAX_TOTAL_STEEPNESS = 0.90
local OPEN_INNER_FLOOR = 0.08
local SHELTERED_COVE_FLOOR = 0.06
local COVE_DEPRESSION_STUDS = 0
local EAST_OPEN_START_X = 1150
local EAST_OPEN_FULL_X = 1850
local WAVE_SET_PERIOD_SECONDS = 86
local WAVE_SET_RISE_SECONDS = 14
local WAVE_SET_HOLD_END_SECONDS = 36
local WAVE_SET_FADE_END_SECONDS = 50
local WAVE_SET_MAX_EXTRA_AMPLITUDE = 0.45

local function makeWaveComponent(
	index: number,
	label: string,
	wavelength: number,
	rawDirX: number,
	rawDirZ: number,
	weight: number,
	steepRatio: number
): WaveComponent
	local mag = math.sqrt(rawDirX * rawDirX + rawDirZ * rawDirZ)
	local dirX = if mag > 1e-6 then rawDirX / mag else 1
	local dirZ = if mag > 1e-6 then rawDirZ / mag else 0
	local k = TWO_PI / wavelength
	local omega = math.sqrt(GRAVITY * k)
	local period = TWO_PI / omega

	return table.freeze({
		Index = index,
		Label = label,
		Wavelength = wavelength,
		DirX = dirX,
		DirZ = dirZ,
		Weight = weight,
		SteepRatio = steepRatio,
		WaveNumber = k,
		Omega = omega,
		Period = period,
	})
end

local WAVES: { WaveComponent } = table.freeze({
	makeWaveComponent(1, "PrimarySwell", 120.0, 0.866, 0.500, 0.48, 0.30),
	makeWaveComponent(2, "CrossSwell", 72.0, 0.422, 0.906, 0.28, 0.25),
	makeWaveComponent(3, "WindChop1", 38.0, -0.500, 0.866, 0.16, 0.20),
	makeWaveComponent(4, "WindChop2", 20.0, 0.940, -0.342, 0.08, 0.15),
})

local PROFILES: { [WorldEnvironmentConfig.WeatherId]: WaveProfile } = table.freeze({
	Misty = table.freeze({
		Amplitude = 0.26,
		Steepness = 0.15,
		UvScrollSpeed = 0.03,
	}),
	Clear = table.freeze({
		Amplitude = 0.40,
		Steepness = 0.20,
		UvScrollSpeed = 0.05,
	}),
	Breezy = table.freeze({
		Amplitude = 0.55,
		Steepness = 0.42,
		UvScrollSpeed = 0.11,
	}),
	LightRain = table.freeze({
		Amplitude = 0.75,
		Steepness = 0.52,
		UvScrollSpeed = 0.15,
	}),
	Rain = table.freeze({
		Amplitude = 1.15,
		Steepness = 0.64,
		UvScrollSpeed = 0.19,
	}),
	Squall = table.freeze({
		Amplitude = 2.20,
		Steepness = 0.85,
		UvScrollSpeed = 0.28,
	}),
}) :: { [WorldEnvironmentConfig.WeatherId]: WaveProfile }

local SURGE_PROFILES: { [WorldEventConfig.WorldEventId]: SurgeWaveProfile } = table.freeze({
	GlowtideSurge = table.freeze({
		Amplitude = 0.90,
		Steepness = 0.55,
		UvScrollSpeed = 0.14,
		WarningEmissiveStrength = 0.35,
		ActiveEmissiveStrength = 1.00,
	}),
	NightDrift = table.freeze({
		Amplitude = 0.65,
		Steepness = 0.46,
		UvScrollSpeed = 0.12,
		WarningEmissiveStrength = 0.20,
		ActiveEmissiveStrength = 0.55,
	}),
	DeepFrenzy = table.freeze({
		Amplitude = 1.25,
		Steepness = 0.65,
		UvScrollSpeed = 0.18,
		WarningEmissiveStrength = 0.25,
		ActiveEmissiveStrength = 0.70,
	}),
	StormSurge = table.freeze({
		Amplitude = 3.00,
		Steepness = 0.92,
		UvScrollSpeed = 0.36,
		WarningEmissiveStrength = 0.25,
		ActiveEmissiveStrength = 0.65,
	}),
}) :: { [WorldEventConfig.WorldEventId]: SurgeWaveProfile }

-- Derived from audited Workspace Edit-mode coordinates (StreamingEnabled-safe data)
-- DepressCove marks sheltered coves; zero depression keeps the mesh at sea level.
-- The smaller cove floor keeps shoreline motion calmer than exposed water.
local DEFAULT_SHELTERS: { ShelterZone } = table.freeze({
	table.freeze({ Id = "SunnyIsland", CenterX = 375, CenterZ = -405, InnerRadius = 580, OuterRadius = 760 }),
	table.freeze({ Id = "LanternHarbor", CenterX = -840, CenterZ = -1395, InnerRadius = 250, OuterRadius = 380 }),
	table.freeze({ Id = "Driftshore", CenterX = 675, CenterZ = -2430, InnerRadius = 215, OuterRadius = 340 }),
	table.freeze({ Id = "DeepReef", CenterX = -680, CenterZ = -4090, InnerRadius = 460, OuterRadius = 620 }),
	table.freeze({ Id = "SunkenReach", CenterX = 1200, CenterZ = -5625, InnerRadius = 215, OuterRadius = 340 }),
})

local function smoothstep01(t: number): number
	local c = math.clamp(t, 0, 1)
	return c * c * (3 - 2 * c)
end

local OceanWaveMath = {}

OceanWaveMath.GRAVITY = GRAVITY
OceanWaveMath.MAX_WAVE_STEEPNESS_Q = MAX_WAVE_STEEPNESS_Q
OceanWaveMath.MAX_TOTAL_STEEPNESS = MAX_TOTAL_STEEPNESS
OceanWaveMath.OPEN_INNER_FLOOR = OPEN_INNER_FLOOR
OceanWaveMath.SHELTERED_COVE_FLOOR = SHELTERED_COVE_FLOOR
OceanWaveMath.COVE_DEPRESSION_STUDS = COVE_DEPRESSION_STUDS
OceanWaveMath.WAVE_SET_PERIOD_SECONDS = WAVE_SET_PERIOD_SECONDS
OceanWaveMath.WAVE_SET_MAX_EXTRA_AMPLITUDE = WAVE_SET_MAX_EXTRA_AMPLITUDE
OceanWaveMath.WAVES = WAVES
OceanWaveMath.PROFILES = PROFILES
OceanWaveMath.SURGE_PROFILES = SURGE_PROFILES
OceanWaveMath.DEFAULT_SHELTERS = DEFAULT_SHELTERS

-- Dominant swell travel direction (unit XZ) for consistent wind UV scrolling
OceanWaveMath.PRIMARY_WIND_DIR_X = WAVES[1].DirX
OceanWaveMath.PRIMARY_WIND_DIR_Z = WAVES[1].DirZ

function OceanWaveMath.GetSmoothOuterFactor(worldZ: number, worldX: number?): number
	local startZ = WorldEnvironmentConfig.OUTER_STORM_START_Z
	local fullZ = WorldEnvironmentConfig.OUTER_STORM_FULL_Z
	local span = startZ - fullZ
	local zFactor = if span <= 0
		then (if worldZ <= fullZ then 1 else 0)
		else smoothstep01((startZ - worldZ) / span)

	if worldX == nil then
		return zFactor
	end

	local eastSpan = EAST_OPEN_FULL_X - EAST_OPEN_START_X
	local eastFactor = if eastSpan > 0
		then smoothstep01((worldX - EAST_OPEN_START_X) / eastSpan)
		else (if worldX >= EAST_OPEN_FULL_X then 1 else 0)
	return math.max(zFactor, eastFactor)
end

function OceanWaveMath.GetWaveSetStrength(serverTime: number): number
	local phase = serverTime % WAVE_SET_PERIOD_SECONDS
	if phase < WAVE_SET_RISE_SECONDS then
		return smoothstep01(phase / WAVE_SET_RISE_SECONDS)
	elseif phase < WAVE_SET_HOLD_END_SECONDS then
		return 1
	elseif phase < WAVE_SET_FADE_END_SECONDS then
		return 1 - smoothstep01(
			(phase - WAVE_SET_HOLD_END_SECONDS) / (WAVE_SET_FADE_END_SECONDS - WAVE_SET_HOLD_END_SECONDS)
		)
	end
	return 0
end

function OceanWaveMath.GetEffectiveAmplitude(baseAmplitude: number, spatialScale: number, serverTime: number): number
	if baseAmplitude <= 1e-6 then
		return 0
	end
	local openExposure = math.clamp((spatialScale - OPEN_INNER_FLOOR) / (1 - OPEN_INNER_FLOOR), 0, 1)
	if openExposure <= 0 then
		return baseAmplitude
	end
	local waveSet = OceanWaveMath.GetWaveSetStrength(serverTime)
	return baseAmplitude * (1 + WAVE_SET_MAX_EXTRA_AMPLITUDE * waveSet * openExposure)
end

function OceanWaveMath.GetShelterFactor(worldX: number, worldZ: number, shelters: { ShelterZone }?): number
	local list = shelters or DEFAULT_SHELTERS
	local maxShelter = 0
	for i = 1, #list do
		local s = list[i]
		local dx = worldX - s.CenterX
		local dz = worldZ - s.CenterZ
		local dist = math.sqrt(dx * dx + dz * dz)
		local factor: number
		if dist <= s.InnerRadius then
			factor = 1
		elseif dist >= s.OuterRadius then
			factor = 0
		else
			local span = s.OuterRadius - s.InnerRadius
			if span > 1e-4 then
				factor = 1 - smoothstep01((dist - s.InnerRadius) / span)
			else
				factor = 0
			end
		end
		if factor > maxShelter then
			maxShelter = factor
			if maxShelter >= 1 then
				return 1
			end
		end
	end
	return maxShelter
end

function OceanWaveMath.GetSpatialScale(worldX: number, worldZ: number, shelters: { ShelterZone }?): number
	local smoothOuter = OceanWaveMath.GetSmoothOuterFactor(worldZ, worldX)
	local baseScale = OPEN_INNER_FLOOR + (1 - OPEN_INNER_FLOOR) * smoothOuter
	local shelterFactor = OceanWaveMath.GetShelterFactor(worldX, worldZ, shelters)
	if shelterFactor <= 0 then
		return baseScale
	end
	return baseScale * (1 - shelterFactor) + SHELTERED_COVE_FLOOR * shelterFactor
end

function OceanWaveMath.GetCoveDepression(worldX: number, worldZ: number, shelters: { ShelterZone }?): number
	local list = shelters or DEFAULT_SHELTERS
	local maxCoveShelter = 0
	for i = 1, #list do
		local s = list[i]
		if s.DepressCove == true then
			local dx = worldX - s.CenterX
			local dz = worldZ - s.CenterZ
			local dist = math.sqrt(dx * dx + dz * dz)
			local factor: number
			if dist <= s.InnerRadius then
				factor = 1
			elseif dist >= s.OuterRadius then
				factor = 0
			else
				local span = s.OuterRadius - s.InnerRadius
				if span > 1e-4 then
					factor = 1 - smoothstep01((dist - s.InnerRadius) / span)
				else
					factor = 0
				end
			end
			if factor > maxCoveShelter then
				maxCoveShelter = factor
				if maxCoveShelter >= 1 then
					return -COVE_DEPRESSION_STUDS
				end
			end
		end
	end
	return -COVE_DEPRESSION_STUDS * maxCoveShelter
end

function OceanWaveMath.ResolveTargetProfile(
	weatherId: WorldEnvironmentConfig.WeatherId?,
	eventId: WorldEventConfig.WorldEventId?,
	eventPhase: WorldEventConfig.WorldEventPhase?
): ResolvedWaveProfile
	local base = (if weatherId then PROFILES[weatherId] else nil) or PROFILES.Clear
	if eventPhase ~= "Warning" and eventPhase ~= "Active" then
		return {
			Amplitude = base.Amplitude,
			Steepness = base.Steepness,
			UvScrollSpeed = base.UvScrollSpeed,
			EmissiveStrength = 0,
			EmissiveTint = nil,
		}
	end

	local surge = if eventId then SURGE_PROFILES[eventId] else nil
	if not surge then
		return {
			Amplitude = base.Amplitude,
			Steepness = base.Steepness,
			UvScrollSpeed = base.UvScrollSpeed,
			EmissiveStrength = 0,
			EmissiveTint = nil,
		}
	end

	local blend = if eventPhase == "Active" then 1.0 else 0.35
	local peakAmp = math.max(base.Amplitude, surge.Amplitude)
	local peakSteep = math.max(base.Steepness, surge.Steepness)
	local peakUv = math.max(base.UvScrollSpeed, surge.UvScrollSpeed)
	local emissiveStrength = if eventPhase == "Active"
		then surge.ActiveEmissiveStrength
		else surge.WarningEmissiveStrength
	local eventSpec = WorldEventConfig.GetSpec(eventId)
	local emissiveTint = if eventSpec then eventSpec.MoteColorStart else nil

	return {
		Amplitude = base.Amplitude + (peakAmp - base.Amplitude) * blend,
		Steepness = base.Steepness + (peakSteep - base.Steepness) * blend,
		UvScrollSpeed = base.UvScrollSpeed + (peakUv - base.UvScrollSpeed) * blend,
		EmissiveStrength = emissiveStrength,
		EmissiveTint = emissiveTint,
	}
end

function OceanWaveMath.ComputeEffectiveTotalSteepness(totalAmp: number, steepScale: number, spatialScale: number): number
	local effAmp = math.max(0, totalAmp) * math.max(0, spatialScale)
	local clampedSteep = math.clamp(steepScale, 0, 1.0)
	if effAmp <= 1e-6 or clampedSteep <= 0 then
		return 0
	end

	local totalKqa = 0
	for i = 1, #WAVES do
		local w = WAVES[i]
		local a = effAmp * w.Weight
		local ka = w.WaveNumber * a
		if ka > 1e-6 then
			local targetKqa = clampedSteep * w.SteepRatio
			local q = math.min(MAX_WAVE_STEEPNESS_Q, targetKqa / ka)
			totalKqa += ka * q
		end
	end
	return totalKqa
end

function OceanWaveMath.EvaluateSurface(
	worldX: number,
	worldZ: number,
	serverTime: number,
	totalAmp: number,
	steepScale: number,
	spatialScale: number
): (Vector3, Vector3)
	local effAmp = math.max(0, totalAmp) * math.max(0, spatialScale)
	if effAmp <= 1e-6 then
		return Vector3.zero, Vector3.yAxis
	end

	local clampedSteep = math.clamp(steepScale, 0, 1.0)
	local dispX = 0
	local dispY = 0
	local dispZ = 0

	-- Analytical tangent (dP/dx) and binormal (dP/dz) for right-handed normal (Binormal x Tangent)
	local tX, tY, tZ = 1, 0, 0
	local bX, bY, bZ = 0, 0, 1

	for i = 1, #WAVES do
		local w = WAVES[i]
		local a = effAmp * w.Weight
		local k = w.WaveNumber
		local ka = k * a
		local kqa = 0
		local qa = 0
		if ka > 1e-6 and clampedSteep > 0 then
			local targetKqa = clampedSteep * w.SteepRatio
			local q = math.min(MAX_WAVE_STEEPNESS_Q, targetKqa / ka)
			qa = q * a
			kqa = ka * q
		end

		local tMod = serverTime % w.Period
		local phase = k * (w.DirX * worldX + w.DirZ * worldZ) - w.Omega * tMod
		local c = math.cos(phase)
		local s = math.sin(phase)

		dispX += w.DirX * qa * c
		dispY += a * s
		dispZ += w.DirZ * qa * c

		local dx2 = w.DirX * w.DirX
		local dz2 = w.DirZ * w.DirZ
		local dxdz = w.DirX * w.DirZ

		tX -= dx2 * kqa * s
		tY += w.DirX * ka * c
		tZ -= dxdz * kqa * s

		bX -= dxdz * kqa * s
		bY += w.DirZ * ka * c
		bZ -= dz2 * kqa * s
	end

	-- Right-handed cross product: N = normalize(B x T) -> (0, +1, 0) on flat water
	local nX = bY * tZ - bZ * tY
	local nY = bZ * tX - bX * tZ
	local nZ = bX * tY - bY * tX
	local nMag = math.sqrt(nX * nX + nY * nY + nZ * nZ)
	local normal = if nMag > 1e-6
		then Vector3.new(nX / nMag, nY / nMag, nZ / nMag)
		else Vector3.yAxis

	return Vector3.new(dispX, dispY, dispZ), normal
end

function OceanWaveMath.SampleHeight(
	worldX: number,
	worldZ: number,
	serverTime: number,
	totalAmp: number,
	spatialScale: number
): number
	local effAmp = math.max(0, totalAmp) * math.max(0, spatialScale)
	if effAmp <= 1e-6 then
		return 0
	end

	local y = 0
	for i = 1, #WAVES do
		local w = WAVES[i]
		local a = effAmp * w.Weight
		local tMod = serverTime % w.Period
		local phase = w.WaveNumber * (w.DirX * worldX + w.DirZ * worldZ) - w.Omega * tMod
		y += a * math.sin(phase)
	end
	return y
end

return table.freeze(OceanWaveMath)
