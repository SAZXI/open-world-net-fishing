--!strict
--[[
	Client bootstrap for World Environment (Day/Night, Tides, Weather) & Ocean Surge Events:
	- Connects WorldStateChanged and WorldEventStateChanged to WorldEnvironmentController.
	- Initializes WorldStatusUiController HUD.
	- Requests initial snapshots from server.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))

local RemotesRoot = ReplicatedStorage:WaitForChild(WorldEnvironmentConfig.REMOTES_ROOT)
local WorldRemotes = RemotesRoot:WaitForChild(WorldEnvironmentConfig.REMOTES_FOLDER)

local RequestWorldState = WorldRemotes:WaitForChild(WorldEnvironmentConfig.REMOTE_NAMES.RequestWorldState) :: RemoteEvent
local WorldStateChanged = WorldRemotes:WaitForChild(WorldEnvironmentConfig.REMOTE_NAMES.WorldStateChanged) :: RemoteEvent
local RequestWorldEventSync = WorldRemotes:WaitForChild(WorldEventConfig.REMOTE_NAMES.RequestWorldEventSync) :: RemoteEvent
local WorldEventStateChanged = WorldRemotes:WaitForChild(WorldEventConfig.REMOTE_NAMES.WorldEventStateChanged) :: RemoteEvent

local WorldEnvironmentController = require(script.Parent:WaitForChild("WorldEnvironmentController"))
local OceanWaveVisualController = require(script.Parent:WaitForChild("OceanWaveVisualController"))
local WaterSwimController = require(script.Parent:WaitForChild("WaterSwimController"))
local PlayerRunController = require(script.Parent:WaitForChild("PlayerRunController"))
local WorldStatusUiController = require(script.Parent:WaitForChild("WorldStatusUiController"))
local DistantLandmarkVfx = require(script.Parent:WaitForChild("DistantLandmarkVfx"))
local ShorelineVfx = require(script.Parent:WaitForChild("ShorelineVfx"))

WorldEnvironmentController.Init()
DistantLandmarkVfx.Init()
WaterSwimController.Init()
PlayerRunController.Init()
WorldStatusUiController.Init()

WorldStateChanged.OnClientEvent:Connect(function(payload: any)
	WorldEnvironmentController.ApplyWorldState(payload)
end)

WorldEventStateChanged.OnClientEvent:Connect(function(payload: any)
	WorldEnvironmentController.ApplyWorldEventState(payload)
end)

RequestWorldState:FireServer()
RequestWorldEventSync:FireServer()

-- Initialize the visual ocean after the environment bootstrap. A failed mesh
-- must not prevent the rest of the world controllers from starting.
task.spawn(function()
	local ok, err = pcall(OceanWaveVisualController.Init)
	if not ok then
		warn("[WorldClient] OceanWaveVisualController.Init failed: " .. tostring(err))
		OceanWaveVisualController.Destroy()
	else
		ShorelineVfx.Init()
	end
end)
