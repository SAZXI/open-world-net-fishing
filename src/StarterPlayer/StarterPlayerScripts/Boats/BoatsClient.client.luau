--!strict
--[[
	Client bootstrap for Boats & Travel:
	- Initializes BoatDriveController and BoatUiController.
	- Syncs BoatActionResult and listens for BoatDockPrompt.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))

local EconomyStateStore = require(
	script.Parent.Parent:WaitForChild("Economy"):WaitForChild("EconomyStateStore")
)

local BoatDriveController = require(script.Parent:WaitForChild("BoatDriveController"))
local BoatWaterVfx = require(script.Parent:WaitForChild("BoatWaterVfx"))
local BoatUiController = require(script.Parent:WaitForChild("BoatUiController"))

local remotesRoot = ReplicatedStorage:WaitForChild("Remotes")
local boatsFolder = remotesRoot:WaitForChild(BoatConfig.REMOTES_FOLDER)
local economyFolder = remotesRoot:WaitForChild(EconomyConstants.REMOTES_FOLDER)

local BuyBoat = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.BuyBoat) :: RemoteEvent
local EquipBoat = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.EquipBoat) :: RemoteEvent
local SpawnBoat = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.SpawnBoat) :: RemoteEvent
local DespawnBoat = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.DespawnBoat) :: RemoteEvent
local FastTravelDock = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.FastTravelDock) :: RemoteEvent
local TeleportNearestShop = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.TeleportNearestShop) :: RemoteEvent
local BoatActionResult = boatsFolder:WaitForChild(BoatConfig.REMOTE_NAMES.BoatActionResult) :: RemoteEvent
local BuyBoatUpgrade = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyBoatUpgrade) :: RemoteEvent

BoatDriveController.Init()
BoatWaterVfx.Init()

BoatUiController.Init({
	BuyBoat = BuyBoat,
	EquipBoat = EquipBoat,
	SpawnBoat = SpawnBoat,
	DespawnBoat = DespawnBoat,
	FastTravelDock = FastTravelDock,
	TeleportNearestShop = TeleportNearestShop,
	BuyBoatUpgrade = BuyBoatUpgrade,
})

BoatActionResult.OnClientEvent:Connect(function(payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	if typeof(payload.hasActiveBoat) == "boolean" then
		EconomyStateStore.SetHasActiveBoat(payload.hasActiveBoat)
	end
	BoatUiController.OnBoatActionResult(payload)
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt, playerWhoTriggered: Player)
	if playerWhoTriggered ~= Players.LocalPlayer then
		return
	end
	if prompt.Name ~= "BoatDockPrompt" then
		return
	end
	local parent = prompt.Parent
	local anchorPos: Vector3? = nil
	if parent then
		if parent:IsA("BasePart") then
			anchorPos = parent.Position
		elseif parent:IsA("Attachment") then
			anchorPos = parent.WorldPosition
		elseif parent:IsA("Model") then
			anchorPos = parent:GetPivot().Position
		end
	end
	if anchorPos then
		local dockTitle = if #prompt.ObjectText > 0 then prompt.ObjectText else "Boat Dock"
		local harbor = workspace:FindFirstChild("LanternHarbor")
		local dockId = if harbor and prompt:IsDescendantOf(harbor) then "LanternHarbor" else "SunnyIsland"
		BoatUiController.OpenBoatDockModal(anchorPos, dockTitle, dockId)
	end
end)
