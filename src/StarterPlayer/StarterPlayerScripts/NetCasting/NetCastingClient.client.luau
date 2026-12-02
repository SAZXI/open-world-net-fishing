--!strict
--[[
	Client bootstrap for Easy Net Casting and Fish Shadow rendering.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))

local FishShadowVisualController = require(script.Parent:WaitForChild("FishShadowVisualController"))
local NetAimPreview = require(script.Parent:WaitForChild("NetAimPreview"))
local NetVisualController = require(script.Parent:WaitForChild("NetVisualController"))
local NetHudController = require(script.Parent:WaitForChild("NetHudController"))
local NetInputController = require(script.Parent:WaitForChild("NetInputController"))
local EconomyUiController = require(
	script.Parent.Parent:WaitForChild("Economy"):WaitForChild("EconomyUiController")
)

local localPlayer = Players.LocalPlayer

local remotesRoot = ReplicatedStorage:WaitForChild(CastingConstants.REMOTES_ROOT)
local netCastingRemotes = remotesRoot:WaitForChild(CastingConstants.REMOTES_FOLDER)
local fishShadowsFolder = remotesRoot:WaitForChild(FishConfig.REMOTES_FOLDER)

local RequestCast = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.RequestCast) :: RemoteEvent
local RequestCancelCast = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.RequestCancelCast) :: RemoteEvent
local SetAutoCast = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.SetAutoCast) :: RemoteEvent
local SubmitChallengeTiming = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.SubmitChallengeTiming) :: RemoteEvent
local CastStateChanged = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.CastStateChanged) :: RemoteEvent
local HaulCompleted = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.HaulCompleted) :: RemoteEvent
local NetVisualSync = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.NetVisualSync) :: RemoteEvent

FishShadowVisualController.Init({
	RequestShadowSnapshot = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.RequestShadowSnapshot) :: RemoteEvent,
	ShadowSnapshot = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.ShadowSnapshot) :: RemoteEvent,
	ShadowSpawned = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.ShadowSpawned) :: RemoteEvent,
	ShadowUpdated = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.ShadowUpdated) :: RemoteEvent,
	ShadowDespawned = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.ShadowDespawned) :: RemoteEvent,
	HotspotSpawned = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.HotspotSpawned) :: RemoteEvent,
	HotspotDespawned = fishShadowsFolder:WaitForChild(FishConfig.REMOTE_NAMES.HotspotDespawned) :: RemoteEvent,
})

NetAimPreview.Init()
NetVisualController.Init(NetVisualSync)

NetInputController.Init({
	RequestCast = RequestCast,
	RequestCancelCast = RequestCancelCast,
	SetAutoCast = SetAutoCast,
	SubmitChallengeTiming = SubmitChallengeTiming,
})

NetHudController.Init({
	onToggleAutoCast = function()
		NetInputController.RequestToggleAutoCast()
	end,
	onCancelCast = function()
		NetInputController.RequestCancel()
	end,
	onChallengeAction = function()
		NetInputController.RequestChallengeCast()
	end,
	onNetBadgeClicked = function()
		EconomyUiController.OpenNetQuickSwitcher()
	end,
})

local prevCaughtCount = 0
local activeChallengeCycleId: number? = nil

CastStateChanged.OnClientEvent:Connect(function(payload: { [string]: any })
	if typeof(payload) ~= "table" then
		return
	end
	local state = if typeof(payload.state) == "string" then payload.state else CastingConstants.STATES.Idle
	local autoEnabled = if typeof(payload.autoCastEnabled) == "boolean" then payload.autoCastEnabled else false
	local caughtCount = if typeof(payload.caughtCount) == "number" then payload.caughtCount else 0

	if typeof(payload.challengeWindow) == "table" and typeof(payload.cycleId) == "number" then
		activeChallengeCycleId = payload.cycleId
	end
	if
		typeof(payload.challengeGrade) == "string"
		or state == CastingConstants.STATES.Idle
		or state == CastingConstants.STATES.Hauling
		or state == CastingConstants.STATES.Cooldown
	then
		activeChallengeCycleId = nil
	end

	if state == CastingConstants.STATES.Soaking and caughtCount > prevCaughtCount then
		NetVisualController.TriggerCatchPulse(localPlayer.UserId)
	end
	if state == CastingConstants.STATES.Idle or state == CastingConstants.STATES.Casting then
		prevCaughtCount = 0
	else
		prevCaughtCount = caughtCount
	end

	NetAimPreview.SetState(state, autoEnabled)
	NetInputController.SetState(state, autoEnabled, activeChallengeCycleId)
	NetHudController.OnCastStateChanged(payload)
end)

HaulCompleted.OnClientEvent:Connect(function(payload: { [string]: any })
	NetHudController.OnHaulCompleted(payload)
end)
