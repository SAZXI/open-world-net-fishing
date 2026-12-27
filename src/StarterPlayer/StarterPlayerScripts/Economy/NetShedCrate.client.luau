--!strict
-- Filter the existing server-owned Plot 01 station prompt for this client.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local island = workspace:WaitForChild("SunnyIsland")
local plots = island:WaitForChild("Plots")
local plot = plots:WaitForChild("Plot_01")
local stationName = "CatchCrate"

local function update()
	local pilot = plot:FindFirstChild("OpenNetShed_Pilot")
	local station = if pilot then pilot:FindFirstChild(stationName) else nil
	local prompt = if station then station:FindFirstChild("NetShedStationPrompt") else nil
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = plot:GetAttribute("OwnerUserId") == player.UserId
			and player:GetAttribute("ShowcasePlotId") == 1
	end
end

plot:GetAttributeChangedSignal("OwnerUserId"):Connect(update)
player:GetAttributeChangedSignal("ShowcasePlotId"):Connect(update)
plot.DescendantAdded:Connect(function(object)
	if object.Name == "NetShedStationPrompt" or object.Name == stationName or object.Name == "OpenNetShed_Pilot" then
		task.defer(update)
	end
end)
update()
