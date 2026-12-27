--!strict
-- Cosmetic timing shared by the net, tether and fish. All inputs are normalized haul time.
local Motion = {}

local function smooth(t: number): number
	local x = math.clamp(t, 0, 1)
	return x * x * (3 - 2 * x)
end

function Motion.Pull(phase: number): number
	-- Overlap the draws so the loaded net keeps moving through the hand transfer.
	return 0.46 * smooth((phase - 0.02) / 0.55)
		+ 0.46 * smooth((phase - 0.43) / 0.55) + 0.08 * smooth(phase)
end

function Motion.Runoff(phase: number): number
	local start = smooth((phase - 0.12) / 0.16)
	local finish = 1 - smooth((phase - 0.70) / 0.28)
	local pullSpeed = math.max(0, Motion.Pull(math.min(1, phase + 0.01)) - Motion.Pull(math.max(0, phase - 0.01))) / 0.08
	return start * finish * (0.3 + 0.7 * math.clamp(pullSpeed, 0, 1))
end

function Motion.Cancel(phase: number): number
	local x = math.clamp(phase, 0, 1)
	return x * x * x * (x * (x * 6 - 15) + 10)
end

function Motion.FishEffort(phase: number, seed: number): number
	-- Short smooth pulses leave real rest intervals. Each fish has a different offset.
	local shift = ((seed % 5) - 2) * 0.018
	local function pulse(center: number, width: number): number
		local d = math.abs(phase - center - shift) / width
		return if d >= 1 then 0 else (1 - d * d) ^ 2
	end
	return math.max(pulse(0.29, 0.115), pulse(0.65, 0.125), pulse(0.89, 0.085))
end

return table.freeze(Motion)
