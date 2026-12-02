--!strict
--[[
	Client bootstrap for World Environment (Day/Night, Tides, Weather):
	- Connects WorldStateChanged to WorldEnvironmentController.
	- Initializes WorldStatusUiController HUD.
	- Requests initial world state snapshot from server.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))

local RemotesRoot = ReplicatedStorage:WaitForChild(WorldEnvironmentConfig.REMOTES_ROOT)
local WorldRemotes = RemotesRoot:WaitForChild(WorldEnvironmentConfig.REMOTES_FOLDER)

local RequestWorldState = WorldRemotes:WaitForChild(WorldEnvironmentConfig.REMOTE_NAMES.RequestWorldState) :: RemoteEvent
local WorldStateChanged = WorldRemotes:WaitForChild(WorldEnvironmentConfig.REMOTE_NAMES.WorldStateChanged) :: RemoteEvent

local WorldEnvironmentController = require(script.Parent:WaitForChild("WorldEnvironmentController"))
local WorldStatusUiController = require(script.Parent:WaitForChild("WorldStatusUiController"))

WorldEnvironmentController.Init()
WorldStatusUiController.Init()

WorldStateChanged.OnClientEvent:Connect(function(payload: any)
	WorldEnvironmentController.ApplyWorldState(payload)
end)

RequestWorldState:FireServer()
