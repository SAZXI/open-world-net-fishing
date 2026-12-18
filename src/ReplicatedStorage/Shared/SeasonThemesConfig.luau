--!strict
--[[
	Optional per-month metadata for Monthly Seasonal Ranked Fishing:
	- Season Name, Season Number, Title/Badge/Crown labels, AccentColor, and optional RpScaleOverride.
	- Falls back deterministically for any unconfigured future YYYY-MM month key.
]]

export type SeasonThemeSpec = {
	SeasonKey: string,
	SeasonName: string,
	TitleLabel: string,
	BadgeLabel: string,
	CrownLabel: string,
	AccentColor: Color3,
	RpScaleOverride: number?,
}

local MONTH_NAMES: { string } = table.freeze({
	"January",
	"February",
	"March",
	"April",
	"May",
	"June",
	"July",
	"August",
	"September",
	"October",
	"November",
	"December",
})

local THEMES_BY_KEY: { [string]: SeasonThemeSpec } = table.freeze({
	["2026-12"] = table.freeze({
		SeasonKey = "2026-12",
		SeasonName = "Season 1: Glowtide Awakening",
		TitleLabel = "Glowtide Netmaster",
		BadgeLabel = "S1 Glowtide Crest",
		CrownLabel = "Glowtide Crown",
		AccentColor = Color3.fromRGB(108, 224, 214),
		RpScaleOverride = nil,
	}),
	["2027-01"] = table.freeze({
		SeasonKey = "2027-01",
		SeasonName = "Season 2: Lantern Current",
		TitleLabel = "Lantern Netmaster",
		BadgeLabel = "S2 Lantern Crest",
		CrownLabel = "Lantern Crown",
		AccentColor = Color3.fromRGB(255, 206, 98),
		RpScaleOverride = nil,
	}),
	["2027-02"] = table.freeze({
		SeasonKey = "2027-02",
		SeasonName = "Season 3: Deep Reef Surge",
		TitleLabel = "Reef Netmaster",
		BadgeLabel = "S3 Deep Reef Crest",
		CrownLabel = "Deep Reef Crown",
		AccentColor = Color3.fromRGB(116, 178, 255),
		RpScaleOverride = nil,
	}),
})

local SeasonThemesConfig = {}

SeasonThemesConfig.Themes = THEMES_BY_KEY

function SeasonThemesConfig.Get(monthKey: string): SeasonThemeSpec
	local found = THEMES_BY_KEY[monthKey]
	if found then
		return found
	end

	local yStr, mStr = string.match(monthKey, "^(%d%d%d%d)%-(%d%d)$")
	local yearNum = tonumber(yStr)
	local monthNum = tonumber(mStr)
	local label = if yearNum and monthNum and monthNum >= 1 and monthNum <= 12
		then string.format("%s %04d Tides", MONTH_NAMES[monthNum], yearNum)
		else ("Season " .. tostring(monthKey))

	return table.freeze({
		SeasonKey = monthKey,
		SeasonName = label,
		TitleLabel = "Netmaster",
		BadgeLabel = label .. " Crest",
		CrownLabel = "Netmaster Crown",
		AccentColor = Color3.fromRGB(108, 224, 214),
		RpScaleOverride = nil,
	})
end

return table.freeze(SeasonThemesConfig)
