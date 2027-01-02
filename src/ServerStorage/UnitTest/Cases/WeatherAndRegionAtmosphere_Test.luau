--!strict
-- Pure unit tests for stylized weather states (Sunshower, Rain, Squall, stackable Mist),
-- fishing modifier stacking, display formatting, wave profiles, and per-region atmospheres.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))

local function isFiniteNumber(n: any): boolean
	return typeof(n) == "number" and n == n and math.abs(n) < math.huge
end

return function(t)
	local expect = t.expect

	t.test("all 6 regions expose valid frozen Atmosphere profiles", function()
		expect.equal(#ZoneMapConfig.ORDERED_ZONES, 6)
		local seenTints: { [string]: boolean } = {}
		for _, zone in ipairs(ZoneMapConfig.ORDERED_ZONES) do
			local atmo = zone.Atmosphere
			expect.truthy(atmo ~= nil)
			expect.equal(typeof(atmo.ColorTint), "Color3")
			expect.equal(typeof(atmo.DecayTint), "Color3")
			expect.equal(typeof(atmo.AmbientTint), "Color3")
			expect.equal(typeof(atmo.OutdoorAmbientTint), "Color3")
			expect.equal(typeof(atmo.CcTint), "Color3")
			expect.equal(typeof(atmo.WindRibbonColor), "Color3")
			expect.equal(typeof(atmo.SparkleColor), "Color3")
			expect.equal(typeof(atmo.MistTint), "Color3")

			expect.truthy(isFiniteNumber(atmo.ColorBlend) and atmo.ColorBlend >= 0 and atmo.ColorBlend <= 1)
			expect.truthy(isFiniteNumber(atmo.DecayBlend) and atmo.DecayBlend >= 0 and atmo.DecayBlend <= 1)
			expect.truthy(isFiniteNumber(atmo.AmbientBlend) and atmo.AmbientBlend >= 0 and atmo.AmbientBlend <= 1)
			expect.truthy(isFiniteNumber(atmo.OutdoorBlend) and atmo.OutdoorBlend >= 0 and atmo.OutdoorBlend <= 1)
			expect.truthy(isFiniteNumber(atmo.DensityDelta) and math.abs(atmo.DensityDelta) <= 0.25)
			expect.truthy(isFiniteNumber(atmo.HazeDelta) and atmo.HazeDelta >= 0 and atmo.HazeDelta <= 3)
			expect.truthy(isFiniteNumber(atmo.Glare) and atmo.Glare >= 0 and atmo.Glare <= 2)
			expect.truthy(isFiniteNumber(atmo.Offset) and atmo.Offset >= 0 and atmo.Offset <= 1)
			expect.truthy(isFiniteNumber(atmo.BrightnessMult) and atmo.BrightnessMult >= 0.75 and atmo.BrightnessMult <= 1.25)

			-- Every region should have a distinct ColorTint identity
			local key = string.format("%.3f,%.3f,%.3f", atmo.ColorTint.R, atmo.ColorTint.G, atmo.ColorTint.B)
			expect.falsy(seenTints[key])
			seenTints[key] = true

			-- Lookup at zone anchor returns the matching zone and atmosphere
			local resolvedId, resolvedAtmo = ZoneMapConfig.GetAtmosphereProfileAtPosition(zone.AnchorPos.X, zone.AnchorPos.Z)
			expect.equal(resolvedId, zone.Id)
			expect.equal(resolvedAtmo, atmo)
		end

		-- NaN coordinates fall back cleanly to SunnyIsland
		local fallbackId, fallbackAtmo = ZoneMapConfig.GetAtmosphereProfileAtPosition(0 / 0, 0 / 0)
		expect.equal(fallbackId, "SunnyIsland")
		expect.equal(fallbackAtmo, ZoneMapConfig.ZONES.SunnyIsland.Atmosphere)
	end)

	t.test("weather rotation covers Clear, Breezy, Sunshower, Rain, and Squall", function()
		local totalWeight = 0
		local byId: { [string]: boolean } = {}
		for _, spec in ipairs(WorldEnvironmentConfig.WEATHER_LIST) do
			totalWeight += spec.Weight
			byId[spec.Id] = true
			expect.truthy(spec.Weight > 0)
			expect.truthy(isFiniteNumber(spec.WindSpeed) and spec.WindSpeed >= 0)
			expect.truthy(isFiniteNumber(spec.CloudCover) and spec.CloudCover >= 0 and spec.CloudCover <= 1)
		end
		expect.equal(totalWeight, 100)
		expect.truthy(byId.Clear)
		expect.truthy(byId.Breezy)
		expect.truthy(byId.LightRain)
		expect.truthy(byId.Rain)
		expect.truthy(byId.Squall)
		expect.equal(WorldEnvironmentConfig.WEATHERS.LightRain.DisplayName, "Sunshower")
		expect.equal(WorldEnvironmentConfig.WEATHERS.Rain.DisplayName, "Rain")
		-- Legacy Misty stays defined for backwards compatibility without entering base roll table
		expect.equal(WorldEnvironmentConfig.WEATHERS.Misty.Weight, 0)
	end)

	t.test("Storm Surge uses one Squall visual preset without changing fishing weather or mist", function()
		local config = WorldEnvironmentConfig
		for _, base in ipairs(config.WEATHER_LIST) do
			expect.equal(config.ResolveVisualWeather(base.Id, false), base)
			expect.equal(config.ResolveVisualWeather(base.Id, true), config.WEATHERS.Squall)
		end
		local before = config.CombineFishingModifiers("Mid", "LightRain", true)
		config.ResolveVisualWeather("LightRain", true)
		local after = config.CombineFishingModifiers("Mid", "LightRain", true)
		expect.near(after.bonusLuck, before.bonusLuck)
		expect.near(after.mutationWeightMults.Bubble, 1.50)
		expect.near(after.mutationWeightMults.Gold, 1.35)
		expect.equal(after.mutationWeightMults.Storm, nil)
	end)

	t.test("sheltered and exposed squall rain crossfade across a band", function()
		local blend = WorldEnvironmentConfig.GetSquallRainBlend
		expect.equal(blend(0), 0)
		expect.near(blend(0.35), 0.5)
		expect.equal(blend(1), 1)
		local last = 0
		for i = 0, 100 do
			local ratio = blend(i / 100)
			expect.truthy(ratio >= last and ratio <= 1)
			last = ratio
		end
	end)

	t.test("stackable Fog/Mist composes cleanly with base weather modifiers and display labels", function()
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("Clear", false), "Clear")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("Clear", true), "Misty")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("Breezy", true), "Misty Breeze")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("LightRain", false), "Sunshower")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("LightRain", true), "Misty Sunshower")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("Rain", true), "Misty Rain")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("Squall", true), "Misty Squall")
		expect.equal(WorldEnvironmentConfig.FormatWeatherDisplayName("Misty", true), "Misty")

		-- Sunshower + Mist stacks Luck (+6% + +5% = +11%) and combines Bubble (1.5x) + Gold (1.35x)
		local stacked = WorldEnvironmentConfig.CombineFishingModifiers("Mid", "LightRain", true)
		expect.near(stacked.bonusLuck, 0.11, 1e-6)
		expect.near(stacked.mutationWeightMults.Bubble, 1.50, 1e-6)
		expect.near(stacked.mutationWeightMults.Gold, 1.35, 1e-6)

		-- Legacy weather == "Misty" does not double-stack mist bonus when hasMist == true
		local legacyMist = WorldEnvironmentConfig.CombineFishingModifiers("Mid", "Misty", true)
		expect.near(legacyMist.bonusLuck, 0.05, 1e-6)
		expect.near(legacyMist.mutationWeightMults.Gold, 1.35, 1e-6)

		-- Rain + High Tide + Mist includes Luck, Bubble, Gold, and Storm in modifier summary
		local desc = WorldEnvironmentConfig.DescribeActiveModifiers("High", "Rain", true)
		expect.truthy(string.find(desc, "+21% Luck", 1, true) ~= nil)
		expect.truthy(string.find(desc, "+40% Bubble", 1, true) ~= nil)
		expect.truthy(string.find(desc, "+35% Gold", 1, true) ~= nil)
		expect.truthy(string.find(desc, "+75% Storm", 1, true) ~= nil)
	end)

	t.test("OceanWaveMath Rain profile sits cleanly between LightRain and Squall without folding", function()
		local sunshower = OceanWaveMath.ResolveTargetProfile("LightRain", nil, "Idle")
		local rain = OceanWaveMath.ResolveTargetProfile("Rain", nil, "Idle")
		local squall = OceanWaveMath.ResolveTargetProfile("Squall", nil, "Idle")

		expect.truthy(rain.Amplitude > sunshower.Amplitude and rain.Amplitude < squall.Amplitude)
		expect.truthy(rain.Steepness > sunshower.Steepness and rain.Steepness < squall.Steepness)

		local steepness = OceanWaveMath.ComputeEffectiveTotalSteepness(rain.Amplitude, rain.Steepness, 1.0)
		expect.truthy(steepness <= OceanWaveMath.MAX_TOTAL_STEEPNESS + 1e-6)
	end)
end
