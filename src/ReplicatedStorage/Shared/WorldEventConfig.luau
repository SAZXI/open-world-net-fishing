--!strict
--[[
	Shared configuration and pure helpers for server-wide Ocean Surge Events (M4-Lite: Glowtide Surge).
	Server-authoritative event state replicates via ReplicatedStorage/Remotes/World.
]]

export type WorldEventPhase = "Idle" | "Warning" | "Active"
export type WorldEventId = "GlowtideSurge"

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
	WarningSeconds: number,
	ActiveSeconds: number,
	BonusLuck: number,
	MutationChanceMult: number,
	MutationWeightMults: { [string]: number },
	DeepZoneId: string,
	DeepExtraBonusLuck: number,
	DeepExtraMutationWeightMults: { [string]: number },
	HotspotExtraMax: number,
	HotspotIntervalMult: number,
	HotspotShimmerWeightMult: number,
	WaterTint: Color3,
	AmbientTint: Color3,
	AtmosphereTint: Color3,
	AccentColor: Color3,
}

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

WorldEventConfig.EVENTS = table.freeze({
	GlowtideSurge = table.freeze({
		Id = "GlowtideSurge" :: WorldEventId,
		DisplayName = "Glowtide Surge",
		WarningSeconds = 20,
		ActiveSeconds = 180,
		BonusLuck = 0.35,
		MutationChanceMult = 1.45,
		MutationWeightMults = table.freeze({
			Star = 4.0,
			Rainbow = 4.5,
			Lantern = 2.5,
		}),
		DeepZoneId = "SunkenReach",
		DeepExtraBonusLuck = 0.20,
		DeepExtraMutationWeightMults = table.freeze({
			Star = 1.5,
			Rainbow = 1.5,
		}),
		HotspotExtraMax = 1,
		HotspotIntervalMult = 0.5,
		HotspotShimmerWeightMult = 2.0,
		WaterTint = Color3.fromRGB(42, 208, 232),
		AmbientTint = Color3.fromRGB(54, 152, 186),
		AtmosphereTint = Color3.fromRGB(82, 204, 228),
		AccentColor = Color3.fromRGB(108, 238, 232),
	}),
}) :: { [WorldEventId]: WorldEventSpec }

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
