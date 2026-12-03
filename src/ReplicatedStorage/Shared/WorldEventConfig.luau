--!strict
--[[
	Shared configuration and pure helpers for server-wide Ocean Surge Events (M4: Multi-Event Ocean Surges).
	Events: GlowtideSurge, NightDrift, DeepFrenzy, StormSurge.
	Server-authoritative event state replicates via ReplicatedStorage/Remotes/World.
]]

export type WorldEventPhase = "Idle" | "Warning" | "Active"
export type WorldEventId = "GlowtideSurge" | "NightDrift" | "DeepFrenzy" | "StormSurge"

export type WorldEventStatePayload = {
	serverTime: number,
	phase: WorldEventPhase,
	eventId: WorldEventId?,
	displayName: string?,
	phaseStartedAt: number,
	phaseEndsAt: number,
	nextEventAt: number,
}

export type WorldEventSpec = {
	Id: WorldEventId,
	DisplayName: string,
	ShortLabel: string,
	SummaryText: string,
	Weight: number,
	WarningSeconds: number,
	ActiveSeconds: number,
	BonusLuck: number,
	MutationChanceMult: number,
	MutationWeightMults: { [string]: number },
	IntervalMultiplier: number,
	OuterZoneIntervalMultiplier: number,
	OuterZoneBonusLuck: number,
	OuterZoneMutationWeightMults: { [string]: number }?,
	DeepZoneId: string?,
	DeepExtraBonusLuck: number,
	DeepExtraMutationWeightMults: { [string]: number },
	ChallengeWindowScale: number,
	ChallengeBonusLuck: number,
	HotspotExtraMax: number,
	HotspotIntervalMult: number,
	HotspotShimmerWeightMult: number,
	HotspotOuterZoneWeightMult: number,
	ForceSquallVisuals: boolean,
	WaterTint: Color3,
	AmbientTint: Color3,
	AtmosphereTint: Color3,
	AccentColor: Color3,
	MoteColorStart: Color3,
	MoteColorEnd: Color3,
}

local OUTER_ZONES: { [string]: boolean } = table.freeze({
	Driftshore = true,
	Bluewide = true,
	DeepReef = true,
	SunkenReach = true,
})

local WorldEventConfig = {}

WorldEventConfig.REMOTES_ROOT = "Remotes"
WorldEventConfig.REMOTES_FOLDER = "World"
WorldEventConfig.REMOTE_NAMES = table.freeze({
	RequestWorldEventSync = "RequestWorldEventSync",
	WorldEventStateChanged = "WorldEventStateChanged",
})

WorldEventConfig.INITIAL_DELAY_MIN = 420 -- 7 min after startup
WorldEventConfig.INITIAL_DELAY_MAX = 540 -- 9 min after startup
WorldEventConfig.COOLDOWN_MIN = 900 -- 15 min between surges
WorldEventConfig.COOLDOWN_MAX = 1200 -- 20 min between surges
WorldEventConfig.REQUEST_DEBOUNCE_SECONDS = 2.0
WorldEventConfig.DEBUG_MIN_DURATION = 15
WorldEventConfig.DEBUG_MAX_DURATION = 600

WorldEventConfig.ORDER = table.freeze({
	"GlowtideSurge",
	"NightDrift",
	"DeepFrenzy",
	"StormSurge",
} :: { WorldEventId })

WorldEventConfig.EVENTS = table.freeze({
	GlowtideSurge = table.freeze({
		Id = "GlowtideSurge" :: WorldEventId,
		DisplayName = "Glowtide Surge",
		ShortLabel = "Glowtide",
		SummaryText = "+35% Luck • +45% Mut • Star/Rainbow Surge",
		Weight = 30,
		WarningSeconds = 20,
		ActiveSeconds = 180,
		BonusLuck = 0.35,
		MutationChanceMult = 1.45,
		MutationWeightMults = table.freeze({
			Star = 4.0,
			Rainbow = 4.5,
			Lantern = 2.5,
		}),
		IntervalMultiplier = 1.0,
		OuterZoneIntervalMultiplier = 1.0,
		OuterZoneBonusLuck = 0,
		OuterZoneMutationWeightMults = nil,
		DeepZoneId = "SunkenReach",
		DeepExtraBonusLuck = 0.20,
		DeepExtraMutationWeightMults = table.freeze({
			Star = 1.5,
			Rainbow = 1.5,
		}),
		ChallengeWindowScale = 1.0,
		ChallengeBonusLuck = 0,
		HotspotExtraMax = 1,
		HotspotIntervalMult = 0.5,
		HotspotShimmerWeightMult = 2.0,
		HotspotOuterZoneWeightMult = 1.0,
		ForceSquallVisuals = false,
		WaterTint = Color3.fromRGB(42, 208, 232),
		AmbientTint = Color3.fromRGB(54, 152, 186),
		AtmosphereTint = Color3.fromRGB(82, 204, 228),
		AccentColor = Color3.fromRGB(108, 238, 232),
		MoteColorStart = Color3.fromRGB(92, 238, 255),
		MoteColorEnd = Color3.fromRGB(255, 232, 148),
	}),
	NightDrift = table.freeze({
		Id = "NightDrift" :: WorldEventId,
		DisplayName = "Night Drift",
		ShortLabel = "Night Drift",
		SummaryText = "+20% Luck • Faster Outer Bites • Bubble/Frost",
		Weight = 25,
		WarningSeconds = 15,
		ActiveSeconds = 150,
		BonusLuck = 0.20,
		MutationChanceMult = 1.25,
		MutationWeightMults = table.freeze({
			Bubble = 2.8,
			Frost = 3.0,
		}),
		IntervalMultiplier = 0.92,
		OuterZoneIntervalMultiplier = 0.85,
		OuterZoneBonusLuck = 0.10,
		OuterZoneMutationWeightMults = nil,
		DeepZoneId = nil,
		DeepExtraBonusLuck = 0,
		DeepExtraMutationWeightMults = table.freeze({}),
		ChallengeWindowScale = 1.0,
		ChallengeBonusLuck = 0,
		HotspotExtraMax = 1,
		HotspotIntervalMult = 0.75,
		HotspotShimmerWeightMult = 1.25,
		HotspotOuterZoneWeightMult = 1.5,
		ForceSquallVisuals = false,
		WaterTint = Color3.fromRGB(48, 128, 214),
		AmbientTint = Color3.fromRGB(58, 92, 158),
		AtmosphereTint = Color3.fromRGB(96, 140, 210),
		AccentColor = Color3.fromRGB(148, 206, 255),
		MoteColorStart = Color3.fromRGB(168, 224, 255),
		MoteColorEnd = Color3.fromRGB(224, 240, 255),
	}),
	DeepFrenzy = table.freeze({
		Id = "DeepFrenzy" :: WorldEventId,
		DisplayName = "Deep Frenzy",
		ShortLabel = "Deep Frenzy",
		SummaryText = "Outer +40% Luck • Outer Hotspots • Coral/Moss",
		Weight = 25,
		WarningSeconds = 15,
		ActiveSeconds = 150,
		BonusLuck = 0.18,
		MutationChanceMult = 1.20,
		MutationWeightMults = table.freeze({
			Coral = 2.6,
			Moss = 2.4,
		}),
		IntervalMultiplier = 0.92,
		OuterZoneIntervalMultiplier = 0.90,
		OuterZoneBonusLuck = 0.22,
		OuterZoneMutationWeightMults = table.freeze({
			Coral = 1.4,
			Moss = 1.3,
		}),
		DeepZoneId = nil,
		DeepExtraBonusLuck = 0,
		DeepExtraMutationWeightMults = table.freeze({}),
		ChallengeWindowScale = 1.0,
		ChallengeBonusLuck = 0,
		HotspotExtraMax = 1,
		HotspotIntervalMult = 0.65,
		HotspotShimmerWeightMult = 1.0,
		HotspotOuterZoneWeightMult = 2.5,
		ForceSquallVisuals = false,
		WaterTint = Color3.fromRGB(36, 178, 156),
		AmbientTint = Color3.fromRGB(42, 134, 124),
		AtmosphereTint = Color3.fromRGB(74, 176, 164),
		AccentColor = Color3.fromRGB(110, 236, 186),
		MoteColorStart = Color3.fromRGB(96, 236, 184),
		MoteColorEnd = Color3.fromRGB(255, 168, 156),
	}),
	StormSurge = table.freeze({
		Id = "StormSurge" :: WorldEventId,
		DisplayName = "Storm Surge",
		ShortLabel = "Storm Surge",
		SummaryText = "+22% Luck • Storm 3.8x • +20% Challenge Window",
		Weight = 20,
		WarningSeconds = 15,
		ActiveSeconds = 150,
		BonusLuck = 0.22,
		MutationChanceMult = 1.30,
		MutationWeightMults = table.freeze({
			Storm = 3.8,
		}),
		IntervalMultiplier = 0.95,
		OuterZoneIntervalMultiplier = 1.0,
		OuterZoneBonusLuck = 0,
		OuterZoneMutationWeightMults = nil,
		DeepZoneId = nil,
		DeepExtraBonusLuck = 0,
		DeepExtraMutationWeightMults = table.freeze({}),
		ChallengeWindowScale = 1.20,
		ChallengeBonusLuck = 0.18,
		HotspotExtraMax = 1,
		HotspotIntervalMult = 0.70,
		HotspotShimmerWeightMult = 1.2,
		HotspotOuterZoneWeightMult = 1.5,
		ForceSquallVisuals = true,
		WaterTint = Color3.fromRGB(44, 102, 168),
		AmbientTint = Color3.fromRGB(56, 86, 132),
		AtmosphereTint = Color3.fromRGB(84, 118, 166),
		AccentColor = Color3.fromRGB(138, 198, 255),
		MoteColorStart = Color3.fromRGB(144, 212, 255),
		MoteColorEnd = Color3.fromRGB(214, 238, 255),
	}),
}) :: { [WorldEventId]: WorldEventSpec }

function WorldEventConfig.IsOuterZone(zoneId: string?): boolean
	if typeof(zoneId) ~= "string" then
		return false
	end
	return OUTER_ZONES[zoneId] == true
end

function WorldEventConfig.GetSpec(eventId: string?): WorldEventSpec?
	if typeof(eventId) ~= "string" then
		return nil
	end
	return WorldEventConfig.EVENTS[eventId :: WorldEventId]
end

function WorldEventConfig.FormatCountdown(remainingSeconds: number): string
	local clamped = math.max(0, math.floor(remainingSeconds + 0.5))
	local minutes = math.floor(clamped / 60)
	local seconds = clamped % 60
	return string.format("%02d:%02d", minutes, seconds)
end

return table.freeze(WorldEventConfig)
