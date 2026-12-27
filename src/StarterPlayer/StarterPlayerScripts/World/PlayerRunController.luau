--!strict
--[[
	Client-side running/sprinting controller for on-foot island traversal:
	- Desktop: hold LeftShift or RightShift to run (ignored while typing in a TextBox).
	- Gamepad: press ButtonL3 (left stick click) to toggle run, or hold ButtonL2.
	- Touch: shows a compact Nautical-styled Run toggle pill when touch is the preferred input,
	  automatically hidden during Photo Mode, open modals, swimming, or boat seating.
	- Smoothly interpolates Humanoid.WalkSpeed (16 -> 24) and applies a subtle composable
	  Camera.FieldOfView boost (+6 deg, skipped when Reduced Motion or Photo Mode is active).
	- Publishes LocalPlayer attribute "IsRunning" for other client VFX/audio controllers.
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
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
local touchRunToggled = false
local gamepadRunToggled = false

local activeHumanoid: Humanoid? = nil
local baseWalkSpeed = WALK_SPEED
local currentWalkSpeed = WALK_SPEED
local appliedFovOffset = 0

local touchGui: ScreenGui? = nil
local touchButton: TextButton? = nil
local touchStroke: UIStroke? = nil
local touchDot: Frame? = nil

local connections: { RBXScriptConnection } = {}

local function setRunningAttribute(running: boolean)
	if isRunning ~= running then
		isRunning = running
		localPlayer:SetAttribute("IsRunning", running)
	end
end

local function isKeyboardRunHeld(): boolean
	if UserInputService:GetFocusedTextBox() ~= nil then
		return false
	end
	return UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
end

local function isGamepadRunHeld(): boolean
	return UserInputService:IsKeyDown(Enum.KeyCode.ButtonL2)
end

local function updateTouchButtonVisual()
	local btn = touchButton
	local stroke = touchStroke
	local dot = touchDot
	if not btn or not stroke or not dot then
		return
	end

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local modalOpen = playerGui ~= nil and playerGui:GetAttribute("NauticalModalOpen") == true
	local photoMode = localPlayer:GetAttribute("PhotoModeActive") == true
	local swimming = localPlayer:GetAttribute("IsSwimming") == true
	local seated = activeHumanoid ~= nil and activeHumanoid.SeatPart ~= nil
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch

	btn.Visible = isTouch and not modalOpen and not photoMode and not swimming and not seated

	if touchRunToggled then
		btn.BackgroundColor3 = NauticalUi.Colors.Panel:Lerp(NauticalUi.Colors.Sea, 0.24)
		stroke.Color = NauticalUi.Colors.Sea
		dot.BackgroundColor3 = NauticalUi.Colors.Sea
	else
		btn.BackgroundColor3 = NauticalUi.Colors.Deep
		stroke.Color = NauticalUi.Colors.Brass
		dot.BackgroundColor3 = NauticalUi.Colors.Muted
	end
end

local function ensureTouchButton()
	if touchGui and touchGui.Parent then
		return
	end
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local gui = Instance.new("ScreenGui")
	gui.Name = "PlayerRunTouchHUD"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 15
	gui.Parent = playerGui

	local btn = Instance.new("TextButton")
	btn.Name = "RunToggleButton"
	btn.AnchorPoint = Vector2.new(1, 1)
	btn.Position = UDim2.new(1, -16, 1, -172)
	btn.Size = UDim2.fromOffset(88, 44)
	btn.AutoButtonColor = false
	btn.BackgroundColor3 = NauticalUi.Colors.Deep
	btn.BackgroundTransparency = 0.08
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.Visible = false
	btn.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = btn

	local stroke = Instance.new("UIStroke")
	stroke.Color = NauticalUi.Colors.Brass
	stroke.Thickness = 1.6
	stroke.Transparency = 0.15
	stroke.Parent = btn

	local dot = Instance.new("Frame")
	dot.Name = "ActiveDot"
	dot.AnchorPoint = Vector2.new(0, 0.5)
	dot.Position = UDim2.new(0, 12, 0.5, 0)
	dot.Size = UDim2.fromOffset(10, 10)
	dot.BackgroundColor3 = NauticalUi.Colors.Muted
	dot.BorderSizePixel = 0
	dot.Parent = btn

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = dot

	local label = Instance.new("TextLabel")
	label.Name = "Label"
	label.AnchorPoint = Vector2.new(1, 0.5)
	label.Position = UDim2.new(1, -12, 0.5, 0)
	label.Size = UDim2.new(1, -34, 1, 0)
	label.BackgroundTransparency = 1
	label.FontFace = NauticalUi.Fonts.Strong
	label.Text = "Run"
	label.TextSize = 15
	label.TextColor3 = NauticalUi.Colors.Cream
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = btn

	table.insert(
		connections,
		btn.Activated:Connect(function()
			touchRunToggled = not touchRunToggled
			updateTouchButtonVisual()
		end)
	)

	table.insert(connections, playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateTouchButtonVisual))

	touchGui = gui
	touchButton = btn
	touchStroke = stroke
	touchDot = dot
	updateTouchButtonVisual()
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
		currentWalkSpeed = baseWalkSpeed
		updateTouchButtonVisual()
	end
end

local function onCharacterRemoving()
	activeHumanoid = nil
	gamepadRunToggled = false
	clearFovOffset()
	setRunningAttribute(false)
	updateTouchButtonVisual()
end

local function onInputBegan(input: InputObject, gameProcessed: boolean)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.ButtonL3 then
		gamepadRunToggled = not gamepadRunToggled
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
		gamepadRunToggled = false
	end

	local wantsRun = isKeyboardRunHeld()
		or isGamepadRunHeld()
		or gamepadRunToggled
		or (UserInputService.PreferredInput == Enum.PreferredInput.Touch and touchRunToggled)

	local canRun = moving and not seated and not swimming and not photoMode
	local runningNow = wantsRun and canRun

	setRunningAttribute(runningNow)

	local targetSpeed = if runningNow then RUN_SPEED else baseWalkSpeed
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

	ensureTouchButton()

	table.insert(connections, localPlayer.CharacterAdded:Connect(bindCharacter))
	table.insert(connections, localPlayer.CharacterRemoving:Connect(onCharacterRemoving))
	table.insert(connections, UserInputService.InputBegan:Connect(onInputBegan))
	table.insert(connections, UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateTouchButtonVisual))
	table.insert(connections, localPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateTouchButtonVisual))
	table.insert(connections, localPlayer:GetAttributeChangedSignal("IsSwimming"):Connect(updateTouchButtonVisual))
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
	if touchGui and touchGui.Parent then
		touchGui:Destroy()
	end
	touchGui = nil
	touchButton = nil
	touchStroke = nil
	touchDot = nil
	touchRunToggled = false
	gamepadRunToggled = false
	setRunningAttribute(false)
	initialized = false
end

return PlayerRunController
