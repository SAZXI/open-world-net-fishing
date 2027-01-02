--!strict
-- Show this station prompt only on the plot owned by the local player.
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local island = workspace:WaitForChild("SunnyIsland")
local plots = island:WaitForChild("Plots")
local stationName = "CatchCrate"
local watched: {[Instance]: RBXScriptConnection} = {}
local function updatePlot(plot: Instance)
	local pilot = plot:FindFirstChild("OpenNetShed_Pilot")
	local station = if pilot then pilot:FindFirstChild(stationName) else nil
	local prompt = if station then station:FindFirstChild("NetShedStationPrompt") else nil
	if prompt and prompt:IsA("ProximityPrompt") then
		prompt.Enabled = plot:GetAttribute("OwnerUserId") == player.UserId
			and tonumber(string.match(plot.Name, "^Plot_(%d%d)$")) == player:GetAttribute("ShowcasePlotId")
	end
end

local function watch(plot: Instance)
	if not string.match(plot.Name,"^Plot_%d%d$") or watched[plot] then return end
	watched[plot] = plot:GetAttributeChangedSignal("OwnerUserId"):Connect(function() updatePlot(plot) end)
	updatePlot(plot)
end
plots.ChildAdded:Connect(watch)
plots.ChildRemoved:Connect(function(plot)
	local connection = watched[plot]
	if connection then connection:Disconnect(); watched[plot] = nil end
end)
plots.DescendantAdded:Connect(function(object)
	if object.Name ~= "NetShedStationPrompt" and object.Name ~= stationName and object.Name ~= "OpenNetShed_Pilot" then return end
	local plot: Instance? = object
	while plot and plot.Parent ~= plots do plot = plot.Parent end
	if plot then task.defer(updatePlot, plot) end
end)
player:GetAttributeChangedSignal("ShowcasePlotId"):Connect(function()
	for plot in watched do updatePlot(plot) end
end)
for _, plot in plots:GetChildren() do watch(plot) end
