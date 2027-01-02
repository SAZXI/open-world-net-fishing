--!strict
-- Pure unit tests for Fishnett water mechanics: Gerstner wave invariants,
-- island shelters, eastern/northern outer-sea ramp, ocean area queries,
-- casting swim error contract, and RiftGate waypoint/route integrity.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")

local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local IslandTravelLayout = require(Shared:WaitForChild("IslandTravelLayout"))
local OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))
local OceanWaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local ZoneMapConfig = require(Shared:WaitForChild("ZoneMapConfig"))

return function(t)
	local expect = t.expect

	t.test("all 5 islands and docks are sheltered by OceanWaveMath", function()
		local dockPoints = {
			SunnyIsland = IslandTravelLayout.Docks.SunnyIsland.Deck,
			LanternHarbor = IslandTravelLayout.Docks.LanternHarbor.Deck,
			Driftshore = IslandTravelLayout.Docks.Driftshore.Deck,
			DeepReef = IslandTravelLayout.Docks.DeepReef.Deck,
			SunkenReach = IslandTravelLayout.Docks.SunkenReach.Deck,
		}
		for id, pos in pairs(dockPoints) do
			local shelter = OceanWaveMath.GetShelterFactor(pos.X, pos.Z)
			expect.truthy(shelter >= 0.99)
			local scale = OceanWaveMath.GetSpatialScale(pos.X, pos.Z)
			expect.truthy(scale <= OceanWaveMath.SHELTERED_COVE_FLOOR + 0.01)
		end

		-- Far open seas should have zero island shelter.
		expect.near(OceanWaveMath.GetShelterFactor(2475, -2925), 0, 1e-6)
		expect.near(OceanWaveMath.GetShelterFactor(2800, -5800), 0, 1e-6)
	end)

	t.test("outer-sea swell ramp covers northern seas and eastern Bluewide", function()
		-- Sunny Island remains calm; 1-arg call remains backwards-compatible.
		expect.near(OceanWaveMath.GetSmoothOuterFactor(-405), 0, 1e-6)
		expect.near(OceanWaveMath.GetSmoothOuterFactor(-405, 375), 0, 1e-6)

		-- Northern deep waters ramp to 1.0.
		expect.near(OceanWaveMath.GetSmoothOuterFactor(-3600, 0), 1, 1e-6)

		-- Southern Bluewide (east of X=1850, Z > -1020) ramps to open sea.
		expect.near(OceanWaveMath.GetSmoothOuterFactor(-400, 2400), 1, 1e-6)
		expect.truthy(OceanWaveMath.GetSpatialScale(2400, -400) >= 0.95)
	end)

	t.test("effective wave amplitude is bounded and calm near shore", function()
		expect.equal(OceanWaveMath.GetEffectiveAmplitude(0, 1.0, 20), 0)

		-- Sheltered water receives no open-water wave-set amplification.
		local calmAmp = OceanWaveMath.GetEffectiveAmplitude(2.2, OceanWaveMath.SHELTERED_COVE_FLOOR, 25)
		expect.near(calmAmp, 2.2, 1e-6)

		-- Open water peaks during hold window [14..36] and returns to baseline after 50s.
		local peakAmp = OceanWaveMath.GetEffectiveAmplitude(2.0, 1.0, 25)
		expect.near(peakAmp, 2.0 * (1 + OceanWaveMath.WAVE_SET_MAX_EXTRA_AMPLITUDE), 1e-6)
		local lullAmp = OceanWaveMath.GetEffectiveAmplitude(2.0, 1.0, 65)
		expect.near(lullAmp, 2.0, 1e-6)
	end)

	t.test("Gerstner crests never fold even during peak StormSurge wave set", function()
		local stormProfile = OceanWaveMath.ResolveTargetProfile("Squall", "StormSurge", "Active")
		local peakAmp = OceanWaveMath.GetEffectiveAmplitude(stormProfile.Amplitude, 1.0, 25)
		local steepness = OceanWaveMath.ComputeEffectiveTotalSteepness(peakAmp, stormProfile.Steepness, 1.0)
		expect.truthy(steepness <= OceanWaveMath.MAX_TOTAL_STEEPNESS + 1e-6)

		-- Flat water returns zero displacement and exact +Y normal.
		local flatDisp, flatNormal = OceanWaveMath.EvaluateSurface(500, -3000, 25, 0, stormProfile.Steepness, 1.0)
		expect.equal(flatDisp, Vector3.zero)
		expect.equal(flatNormal, Vector3.yAxis)

		-- Sample grid across open water at peak surge: normals must always point upward.
		for x = 2000, 2600, 120 do
			for z = -5500, -3500, 250 do
				local disp, normal = OceanWaveMath.EvaluateSurface(x, z, 25, peakAmp, stormProfile.Steepness, 1.0)
				expect.truthy(disp.Y == disp.Y and math.abs(disp.Y) < 10)
				expect.truthy(normal.Y > 0.15)
				expect.near(normal.Magnitude, 1.0, 1e-4)
			end
		end
	end)

	t.test("OceanWaterQuery rejects island land cutouts and accepts open ocean", function()
		-- Island interiors are rejected.
		expect.equal(OceanWaterQuery.IsOceanArea(375, -405), false)
		expect.equal(OceanWaterQuery.IsOceanArea(-840, -1395), false)
		expect.equal(OceanWaterQuery.IsOceanArea(675, -2430), false)
		expect.equal(OceanWaterQuery.IsOceanArea(-680, -4090), false)
		expect.equal(OceanWaterQuery.IsOceanArea(1200, -5625), false)

		-- Out of world bounds is rejected.
		expect.equal(OceanWaterQuery.IsOceanArea(ZoneMapConfig.WORLD_MIN_X - 50, -1000), false)
		expect.equal(OceanWaterQuery.IsOceanArea(ZoneMapConfig.WORLD_MAX_X + 50, -1000), false)

		-- Open-water points in Driftshore, Bluewide, and SunkenReach are valid ocean.
		expect.equal(OceanWaterQuery.IsOceanArea(210, -2430), true)
		expect.equal(OceanWaterQuery.IsOceanArea(2475, -2925), true)
		expect.equal(OceanWaterQuery.IsOceanArea(1200, -5040), true)
	end)

	t.test("RiftGate waypoint and swim error contract are aligned", function()
		expect.equal(CastingConstants.ERROR_CODES.SWIMMING, "SWIMMING")
		local rift = BoatConfig.GetWaypoint("RiftGate")
		expect.truthy(rift ~= nil)
		local pos = (rift :: BoatConfig.WaypointSpec).Position
		expect.equal(ZoneMapConfig.GetZoneAtPosition(pos.X, pos.Z), "Driftshore")
		expect.equal(OceanWaterQuery.IsOceanArea(pos.X, pos.Z), true)
		expect.truthy(IslandTravelLayout.IsClear(pos, pos))
	end)
end
