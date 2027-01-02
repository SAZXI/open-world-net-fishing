--!strict
--[[
	Client-side running/walking controller for on-foot island traversal:
	- Running (WalkSpeed 24) is the default movement speed on all devices (no touch Run HUD).
	- Desktop: hold LeftShift or RightShift to walk slower (ignored while typing in a TextBox).
	- Gamepad: press ButtonL3 (left stick click) to toggle slow walk.
	- Touch: always runs by default when moving on foot.
	- Smoothly interpolates Humanoid.WalkSpeed (24 <-> 16) and applies a subtle composable
	  Camera.FieldOfView boost (+6 deg, skipped when Reduced Motion or Photo Mode is active).
	- Publishes LocalPlayer attribute "IsRunning" for other client VFX/audio controllers.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local HudMotion = require(script.Parent.Parent:WaitForChild("HudMotion"))

local WALK_SPEED = 16
local RUN_SPEED = 24
local SPEED_SMOOTH_RATE = 12
local RUN_FOV_BOOST = 6
local FOV_SMOOTH_RATE = 8
local MOVE_THRESHOLD = 0.12

local PlayerRunController = {}

local localPlayer = Players.LocalPlayer
local initialized = false
local isRunning = false
local gamepadWalkToggled = false

local activeHumanoid: Humanoid? = nil
local baseWalkSpeed = WALK_SPEED
local currentWalkSpeed = RUN_SPEED
local appliedFovOffset = 0

local connections: { RBXScriptConnection } = {}

local function setRunningAttribute(running: boolean)
	if isRunning ~= running then
		isRunning = running
		localPlayer:SetAttribute("IsRunning", running)
	end
end

local function isKeyboardWalkHeld(): boolean
	if UserInputService:GetFocusedTextBox() ~= nil then
		return false
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end

local function clearFovOffset()
	if appliedFovOffset ~= 0 then
		local cam = workspace.CurrentCamera
		if cam and localPlayer:GetAttribute("PhotoModeActive") ~= true then
			cam.FieldOfView = math.clamp(cam.FieldOfView - appliedFovOffset, 30, 120)
		end
		appliedFovOffset = 0
	end
end

local function bindCharacter(char: Model)
	activeHumanoid = nil
	clearFovOffset()
	setRunningAttribute(false)

	local humanoid = char:WaitForChild("Humanoid", 5)
	if localPlayer.Character ~= char then
		return
	end
	if humanoid and humanoid:IsA("Humanoid") then
		activeHumanoid = humanoid
		baseWalkSpeed = if humanoid.WalkSpeed > 0 and humanoid.WalkSpeed <= 20 then humanoid.WalkSpeed else WALK_SPEED
		currentWalkSpeed = RUN_SPEED
		if humanoid.SeatPart == nil and localPlayer:GetAttribute("IsSwimming") ~= true then
			humanoid.WalkSpeed = currentWalkSpeed
		end
	end
end

local function onCharacterRemoving()
	activeHumanoid = nil
	gamepadWalkToggled = false
	clearFovOffset()
	setRunningAttribute(false)
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonL3 then
		gamepadWalkToggled = not gamepadWalkToggled
	end
end

local function onRenderStepped(dt: number)
	local clampedDt = math.clamp(dt, 1 / 240, 0.1)
	local humanoid = activeHumanoid
	local photoMode = localPlayer:GetAttribute("PhotoModeActive") == true
	local swimming = localPlayer:GetAttribute("IsSwimming") == true

	if not humanoid or not humanoid.Parent or humanoid.Health <= 0 then
		setRunningAttribute(false)
		clearFovOffset()
		return
	end

	local seated = humanoid.SeatPart ~= nil
	local moving = humanoid.MoveDirection.Magnitude > MOVE_THRESHOLD
	if not moving then
		gamepadWalkToggled = false
	end

	local wantsWalk = isKeyboardWalkHeld() or gamepadWalkToggled
	local wantsRun = not wantsWalk

	local canRun = moving and not seated and not swimming and not photoMode
	local runningNow = wantsRun and canRun

	setRunningAttribute(runningNow)

	local targetSpeed = if wantsRun and not photoMode then RUN_SPEED else baseWalkSpeed
	local speedAlpha = 1 - math.exp(-clampedDt * SPEED_SMOOTH_RATE)
	currentWalkSpeed += (targetSpeed - currentWalkSpeed) * speedAlpha
	if math.abs(currentWalkSpeed - targetSpeed) < 0.05 then
		currentWalkSpeed = targetSpeed
	end
	if not seated and not swimming then
		humanoid.WalkSpeed = currentWalkSpeed
	end

	-- Composable Camera FOV boost (never fights PhotoModeController or Reduced Motion)
	local cam = workspace.CurrentCamera
	if cam then
		if photoMode then
			appliedFovOffset = 0
		else
			local targetFovOffset = if runningNow and not HudMotion.IsReduced() then RUN_FOV_BOOST else 0
			local fovAlpha = 1 - math.exp(-clampedDt * FOV_SMOOTH_RATE)
			local nextFovOffset = appliedFovOffset + (targetFovOffset - appliedFovOffset) * fovAlpha
			if math.abs(nextFovOffset - targetFovOffset) < 0.02 then
				nextFovOffset = targetFovOffset
			end
			if nextFovOffset ~= appliedFovOffset then
				cam.FieldOfView = math.clamp(cam.FieldOfView - appliedFovOffset + nextFovOffset, 30, 120)
				appliedFovOffset = nextFovOffset
			end
		end
	end
end

function PlayerRunController.IsRunning(): boolean
	return isRunning
end

function PlayerRunController.Init()
	if initialized then
		return
	end
	initialized = true
	localPlayer:SetAttribute("IsRunning", false)

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		local legacyTouchHud = playerGui:FindFirstChild("PlayerRunTouchHUD")
		if legacyTouchHud then
			legacyTouchHud:Destroy()
		end
	end

	table.insert(connections, localPlayer.CharacterAdded:Connect(bindCharacter))
	table.insert(connections, localPlayer.CharacterRemoving:Connect(onCharacterRemoving))
	table.insert(connections, UserInputService.InputBegan:Connect(onInputBegan))
	table.insert(connections, RunService.RenderStepped:Connect(onRenderStepped))

	if localPlayer.Character then
		task.spawn(bindCharacter, localPlayer.Character)
	end
end

function PlayerRunController.Destroy()
	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	table.clear(connections)
	clearFovOffset()
	if activeHumanoid and activeHumanoid.Parent then
		activeHumanoid.WalkSpeed = baseWalkSpeed
	end
	activeHumanoid = nil
	gamepadWalkToggled = false
	setRunningAttribute(false)
	initialized = false
end

return PlayerRunController
