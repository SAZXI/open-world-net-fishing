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
local activeChallengeCycleId: number? = nil

function NetInputController.SetState(state: string, autoEnabled: boolean, challengeCycleId: number?)
	currentState = state
	autoCastEnabled = autoEnabled
	activeChallengeCycleId = challengeCycleId
end

function NetInputController.RequestChallengeCast()
	if not remotes then
		return
	end
	if activeChallengeCycleId ~= nil then
		local cid = activeChallengeCycleId
		activeChallengeCycleId = nil
		remotes.SubmitChallengeTiming:FireServer({
			cycleId = cid,
		})
		return
	end
	if currentState == CastingConstants.STATES.Idle then
		local target = NetAimPreview.GetCurrentTarget()
		remotes.RequestCast:FireServer({
			mode = CastingConstants.MODES.Challenge,
			targetPos = if target.isValid then target.targetPos else nil,
			aimDirection = target.aimDirection,
			suggestedShadowId = target.suggestedShadowId,
		})
	end
end

function NetInputController.RequestToggleAutoCast()
	if not remotes then
		return
	end
	remotes.SetAutoCast:FireServer({
		enabled = not autoCastEnabled,
	})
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

function NetInputController.Init(inputRemotes: InputRemotes)
	remotes = inputRemotes

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if gameProcessedEvent or localPlayer:GetAttribute("PhotoModeActive") == true then
			return
		end

		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			if activeChallengeCycleId ~= nil then
				NetInputController.RequestChallengeCast()
				return
			end
			if currentState == CastingConstants.STATES.Idle and not autoCastEnabled then
				local target = NetAimPreview.GetCurrentTarget()
				if target.targetPos then
					remotes.RequestCast:FireServer({
						mode = CastingConstants.MODES.Easy,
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
			if currentState == CastingConstants.STATES.Idle and not autoCastEnabled then
				local target = NetAimPreview.EvaluateScreenPoint(input.Position)
				if target.targetPos then
					remotes.RequestCast:FireServer({
						mode = CastingConstants.MODES.Easy,
						targetPos = target.targetPos,
						aimDirection = target.aimDirection,
						suggestedShadowId = target.suggestedShadowId,
					})
				end
			end
		elseif input.KeyCode == Enum.KeyCode.Q then
			NetInputController.RequestChallengeCast()
		elseif input.KeyCode == Enum.KeyCode.F then
			NetInputController.RequestToggleAutoCast()
		elseif input.KeyCode == Enum.KeyCode.X then
			NetInputController.RequestCancel()
		end
	end)
end

return NetInputController
