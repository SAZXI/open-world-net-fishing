--!strict
--[[
	Client input controller for Easy Net Casting:
	- MouseButton1: casts toward the live NetAimPreview landing ring targetPos.
	- Touch: evaluates touch point with NetAimPreview and casts toward targetPos.
	- [F]: toggles Auto-Cast.
	- [X]: cancels active Casting / Soaking session.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))

local NetAimPreview = require(script.Parent:WaitForChild("NetAimPreview"))

export type InputRemotes = {
	RequestCast: RemoteEvent,
	RequestCancelCast: RemoteEvent,
	SetAutoCast: RemoteEvent,
	SubmitChallengeTiming: RemoteEvent,
}

local NetInputController = {}

local localPlayer = Players.LocalPlayer
local remotes: InputRemotes
local currentState = CastingConstants.STATES.Idle
local autoCastEnabled = false
local challengeSelected = false
local activeChallengeCycleId: number? = nil
local touchAimArmed = false
local aimingTouch: InputObject? = nil
local aimRejected: ((string) -> ())? = nil

function NetInputController.SetTouchAimArmed(armed: boolean)
	touchAimArmed = armed
	if not armed then
		aimingTouch = nil
		NetAimPreview.SetTouchPoint(nil)
	end
end

function NetInputController.SetState(state: string, autoEnabled: boolean, challengeCycleId: number?)
	currentState = state
	autoCastEnabled = autoEnabled
	activeChallengeCycleId = challengeCycleId
	if state ~= CastingConstants.STATES.Idle or autoEnabled then
		NetInputController.SetTouchAimArmed(false)
	end
end

local function setChallengeSelected(selected: boolean)
	challengeSelected = selected
	NetAimPreview.SetManualAim(selected)
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		playerGui:SetAttribute("NauticalChallengeSelected", selected)
	end
end

-- Selecting Challenge never casts or equips a net. During a timing window,
-- the same action submits the timing input.
function NetInputController.RequestChallengeCast()
	if not remotes then
		return
	end
	if activeChallengeCycleId ~= nil then
		local cid = activeChallengeCycleId
		activeChallengeCycleId = nil
		remotes.SubmitChallengeTiming:FireServer({ cycleId = cid })
		return
	end
	if currentState ~= CastingConstants.STATES.Idle then
		return
	end
	setChallengeSelected(not challengeSelected)
	if challengeSelected and autoCastEnabled then
		remotes.SetAutoCast:FireServer({ enabled = false })
	end
end

local function castMode(): string
	return if challengeSelected then CastingConstants.MODES.Challenge else CastingConstants.MODES.Easy
end

function NetInputController.RequestToggleAutoCast()
	if not remotes then
		return
	end
	if not autoCastEnabled then setChallengeSelected(false) end
	remotes.SetAutoCast:FireServer({
		enabled = not autoCastEnabled,
	})
end

-- Controller players aim with the camera and cast at the center of the view.
function NetInputController.RequestCastAtCenter(): (boolean, string?)
	local camera = workspace.CurrentCamera
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if not remotes or not camera or currentState ~= CastingConstants.STATES.Idle or autoCastEnabled
		or localPlayer:GetAttribute("PhotoModeActive") == true
		or (playerGui and playerGui:GetAttribute("NauticalModalOpen") == true) then
		return false, nil
	end
	local center = camera.ViewportSize / 2
	local target = NetAimPreview.EvaluateScreenPoint(Vector3.new(center.X, center.Y, 0))
	if not target.isValid or not target.targetPos then
		return false, target.invalidReason or "Aim at water"
	end
	remotes.RequestCast:FireServer({
		mode = castMode(),
		targetPos = target.targetPos,
		aimDirection = target.aimDirection,
		suggestedShadowId = target.suggestedShadowId,
	})
	return true, nil
end

function NetInputController.RequestCancel()
	if not remotes then
		return
	end
	if currentState == CastingConstants.STATES.Casting or currentState == CastingConstants.STATES.Soaking then
		remotes.RequestCancelCast:FireServer({
			reason = "PlayerCancel",
		})
	end
end

function NetInputController.Init(inputRemotes: InputRemotes, onAimRejected: (string) -> ())
	remotes = inputRemotes
	aimRejected = onAimRejected

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if gameProcessedEvent or localPlayer:GetAttribute("PhotoModeActive") == true then
			return
		end
		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if playerGui and playerGui:GetAttribute("NauticalModalOpen") == true then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if activeChallengeCycleId ~= nil then
				NetInputController.RequestChallengeCast()
				return
			end
			if currentState == CastingConstants.STATES.Idle and not autoCastEnabled then
				local target = NetAimPreview.GetCurrentTarget()
				if target.isValid and target.targetPos then
					remotes.RequestCast:FireServer({
						mode = castMode(),
						targetPos = target.targetPos,
						aimDirection = target.aimDirection,
						suggestedShadowId = target.suggestedShadowId,
					})
				end
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if activeChallengeCycleId ~= nil then
				NetInputController.RequestChallengeCast()
				return
			end
			if currentState == CastingConstants.STATES.Idle and not autoCastEnabled and touchAimArmed and not aimingTouch then
				aimingTouch = input
				NetAimPreview.SetTouchPoint(Vector2.new(input.Position.X, input.Position.Y))
			end
		elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
			if activeChallengeCycleId ~= nil then
				NetInputController.RequestChallengeCast()
			else
				local ok, reason = NetInputController.RequestCastAtCenter()
				if not ok and reason and aimRejected then aimRejected(reason) end
			end
		elseif input.KeyCode == Enum.KeyCode.Q then
			NetInputController.RequestChallengeCast()
		elseif input.KeyCode == Enum.KeyCode.F then
			NetInputController.RequestToggleAutoCast()
		elseif input.KeyCode == Enum.KeyCode.X then
			NetInputController.RequestCancel()
		end
	end)

	UserInputService.InputChanged:Connect(function(input: InputObject)
		if input == aimingTouch then
			NetAimPreview.SetTouchPoint(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	UserInputService.InputEnded:Connect(function(input: InputObject)
		if input ~= aimingTouch then return end
		aimingTouch = nil
		NetAimPreview.SetTouchPoint(nil)
		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if not touchAimArmed or currentState ~= CastingConstants.STATES.Idle or autoCastEnabled
			or localPlayer:GetAttribute("PhotoModeActive") == true
			or (playerGui and playerGui:GetAttribute("NauticalModalOpen") == true) then return end
		local target = NetAimPreview.EvaluateScreenPoint(input.Position)
		if target.isValid and target.targetPos then
			NetInputController.SetTouchAimArmed(false)
			remotes.RequestCast:FireServer({
				mode = castMode(),
				targetPos = target.targetPos,
				aimDirection = target.aimDirection,
				suggestedShadowId = target.suggestedShadowId,
			})
		elseif aimRejected then
			aimRejected(target.invalidReason or "Aim at water")
		end
	end)
end

return NetInputController
