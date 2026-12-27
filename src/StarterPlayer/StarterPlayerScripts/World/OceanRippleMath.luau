--!strict
-- Small traveling slopes used only for the ocean's lighting normals.
local OceanRippleMath = {}

local K1 = 2 * math.pi / 52
local K2 = 2 * math.pi / 76
local OMEGA1 = math.sqrt(32 * K1)
local OMEGA2 = math.sqrt(32 * K2)
local PERIOD1 = 2 * math.pi / OMEGA1
local PERIOD2 = 2 * math.pi / OMEGA2

function OceanRippleMath.GetTimeOffsets(serverTime: number): (number, number)
	return OMEGA1 * (serverTime % PERIOD1), OMEGA2 * (serverTime % PERIOD2)
end

function OceanRippleMath.GetSlope(x: number, z: number, time1: number, time2: number): (number, number)
	local slope1 = 0.55 * K1 * math.cos(K1 * (0.8 * x + 0.6 * z) - time1)
	local slope2 = 0.34 * K2 * math.cos(K2 * (-0.6 * x + 0.8 * z) - time2)
	return 0.8 * slope1 - 0.6 * slope2, 0.6 * slope1 + 0.8 * slope2
end

return table.freeze(OceanRippleMath)
