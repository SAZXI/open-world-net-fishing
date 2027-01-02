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
local FishCatchAnimation = require(script.Parent:WaitForChild("FishCatchAnimation"))
local NetAimPreview = require(script.Parent:WaitForChild("NetAimPreview"))
local FishingAudio = require(script.Parent:WaitForChild("FishingAudioController"))
local NetVisualController = require(script.Parent:WaitForChild("NetVisualController"))
local FishingCharacterController = require(script.Parent:WaitForChild("FishingCharacterController"))
local HeldFishController = require(script.Parent:WaitForChild("HeldFishController"))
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
local SetHeldFish = netCastingRemotes:WaitForChild(CastingConstants.REMOTE_NAMES.SetHeldFish) :: RemoteEvent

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
FishingCharacterController.Init(NetVisualSync)
HeldFishController.Init(SetHeldFish)

NetInputController.Init({
	RequestCast = RequestCast,
	RequestCancelCast = RequestCancelCast,
	SetAutoCast = SetAutoCast,
	SubmitChallengeTiming = SubmitChallengeTiming,
}, NetHudController.ShowAimReason)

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
	onCenterCast = function()
		return NetInputController.RequestCastAtCenter()
	end,
	onTouchAimChanged = NetInputController.SetTouchAimArmed,
})

local activeChallengeCycleId: number? = nil
local fighting = false

CastStateChanged.OnClientEvent:Connect(function(payload: { [string]: any })
	if typeof(payload) ~= "table" then
		return
	end
	FishCatchAnimation.PlayPayload(payload)
	local state = if typeof(payload.state) == "string" then payload.state else CastingConstants.STATES.Idle
	local autoEnabled = if typeof(payload.autoCastEnabled) == "boolean" then payload.autoCastEnabled else false
	-- Local presentation bridge for the Seasonal Ranked modal.
	if typeof(payload.autoCastEnabled) == "boolean" then
		localPlayer:SetAttribute("SeasonRankAutoCastEnabled", autoEnabled)
	end
	if typeof(payload.challengeGrade) == "string" then
		FishingCharacterController.OnGrade(payload.challengeGrade)
	end

	if (typeof(payload.challengeWindow) == "table" or typeof(payload.fightWindow) == "table") and typeof(payload.cycleId) == "number" then
		activeChallengeCycleId = payload.cycleId
		fighting = typeof(payload.fightWindow) == "table"
	end
	if
		typeof(payload.challengeGrade) == "string"
		or state == CastingConstants.STATES.Idle
		or state == CastingConstants.STATES.Hauling
		or state == CastingConstants.STATES.Cooldown
	then
		activeChallengeCycleId = nil
		fighting = false
	end

	NetAimPreview.SetState(state, autoEnabled)
	NetInputController.SetState(state, autoEnabled, activeChallengeCycleId, fighting)
	if typeof(payload.errorCode) == "string" then
		NetInputController.SetTouchAimArmed(false)
	end
	NetHudController.OnCastStateChanged(payload)
end)

HaulCompleted.OnClientEvent:Connect(function(payload: { [string]: any })
	if typeof(payload) ~= "table" then return end
	if (typeof(payload.catches) == "table" and #payload.catches > 0)
		or (typeof(payload.autoSoldCount) == "number" and payload.autoSoldCount > 0) then
		FishingAudio.Play("Catch")
	end
	NetHudController.OnHaulCompleted(payload)
end)
