--!strict
local OceanWaves = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("OceanWaveVisualController"))

export type Cache = {
	phaseSeed: number,
	surfaceHeight: number,
	nextWaveSampleAt: number,
}

local Sampling = {}

function Sampling.IsLow(): boolean
	return OceanWaves.GetLiveWaveParams().tier == "Low"
end

function Sampling.Sample(cache: Cache, pos: Vector3, serverNow: number, clockNow: number, low: boolean): number
	if clockNow >= cache.nextWaveSampleAt then
		cache.surfaceHeight = OceanWaves.SampleVisibleHeight(pos.X, pos.Z, serverNow)
		cache.nextWaveSampleAt = if low then clockNow + 0.12 + (cache.phaseSeed % 0.06) else clockNow + 1 / 30
	end
	return cache.surfaceHeight
end

return Sampling
