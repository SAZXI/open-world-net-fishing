--!strict
-- Shared client quality control for decorative world effects.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Players = game:GetService("Players")

export type Level = "High" | "Medium" | "Low"
local Quality = {}
local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local ceiling = if touch then 2 else 3
local level = ceiling
local seconds, frames = 0, 0
local slowWindows, fastWindows = 0, 0
local names: { Level } = { "Low", "Medium", "High" }

local connection = RunService.Heartbeat:Connect(function(dt)
	-- Ignore long loading stalls when estimating sustained frame time.
	seconds += math.min(dt, 0.1)
	frames += 1
	if seconds < 3 then return end
	local average = seconds / frames
	seconds, frames = 0, 0
	if average > 1 / 38 then
		slowWindows += 1
		fastWindows = 0
		if slowWindows >= 2 then
			level = math.max(1, level - 1)
			slowWindows = 0
		end
	elseif average < 1 / 50 then
		fastWindows += 1
		slowWindows = 0
		if fastWindows >= 3 then
			level = math.min(ceiling, level + 1)
			fastWindows = 0
		end
	else
		slowWindows, fastWindows = 0, 0
	end
end)

function Quality.GetLevel(): Level
	if Players.LocalPlayer:GetAttribute("FishnettPerformanceMode") == true then return "Low" end
	return names[level]
end

script.Destroying:Connect(function() connection:Disconnect() end)
return Quality
