--!strict
--[[
	Client HUD controller for Tides, Day/Night, and Weather:
	- Top-left frosted WorldStatusPill (216x36 at 232,16, 10px right of LicensePill).
	- Clickable WorldStatusPopover showing Time, Weather, Tide, and active modifiers.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))

local WorldEnvironmentController = require(script.Parent:WaitForChild("WorldEnvironmentController"))

local WorldStatusUiController = {}

local localPlayer = Players.LocalPlayer

local phaseDot: Frame
local statusLabel: TextLabel
local popoverFrame: Frame
local popoverHeaderLabel: TextLabel
local popoverWeatherLabel: TextLabel
local popoverTideLabel: TextLabel
local popoverModifiersLabel: TextLabel

local initialized = false

local function createCorner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
	return c
end

local function createStroke(parent: Instance, color: Color3?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(130, 175, 210)
	s.Transparency = transparency or 0.72
	s.Thickness = 1
	s.Parent = parent
	return s
end

local function refreshUi(state: WorldEnvironmentConfig.WorldStatePayload?)
	local activeState = state or WorldEnvironmentController.GetState()
	local phaseSpec = WorldEnvironmentConfig.TIME_PHASES[activeState.timePhase] or WorldEnvironmentConfig.TIME_PHASES.Day
	local weatherSpec = WorldEnvironmentConfig.WEATHERS[activeState.weather] or WorldEnvironmentConfig.WEATHERS.Clear
	local tideSpec = WorldEnvironmentConfig.TIDES[activeState.tide] or WorldEnvironmentConfig.TIDES.Mid

	if phaseDot then
		phaseDot.BackgroundColor3 = phaseSpec.DotColor
	end
	if statusLabel then
		statusLabel.Text = string.format("%s • %s • %s", phaseSpec.DisplayName, weatherSpec.DisplayName, tideSpec.DisplayName)
	end

	if popoverFrame and popoverFrame.Visible then
		local clockStr = WorldEnvironmentConfig.FormatClockTime(WorldEnvironmentController.GetCurrentClockTime())
		popoverHeaderLabel.Text = string.format("%s • %s", phaseSpec.DisplayName, clockStr)
		popoverHeaderLabel.TextColor3 = phaseSpec.DotColor
		popoverWeatherLabel.Text = string.format("Weather: %s", weatherSpec.DisplayName)
		popoverWeatherLabel.TextColor3 = if activeState.weather == "Squall"
			then Color3.fromRGB(152, 196, 255)
			else Color3.fromRGB(220, 232, 246)
		popoverTideLabel.Text = string.format("Tide: %s", tideSpec.DisplayName)
		popoverModifiersLabel.Text = string.format(
			"Modifiers: %s",
			WorldEnvironmentConfig.DescribeActiveModifiers(activeState.tide, activeState.weather)
		)
	end
end

local function closePopover()
	if popoverFrame then
		popoverFrame.Visible = false
	end
end

local function togglePopover()
	if not popoverFrame then
		return
	end
	popoverFrame.Visible = not popoverFrame.Visible
	if popoverFrame.Visible then
		refreshUi(nil)
	end
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("WorldStatusHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "WorldStatusHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local pillBtn = Instance.new("TextButton")
	pillBtn.Name = "WorldStatusPill"
	pillBtn.Position = UDim2.fromOffset(232, 16)
	pillBtn.Size = UDim2.fromOffset(216, 36)
	pillBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	pillBtn.BackgroundTransparency = 0.18
	pillBtn.Text = ""
	pillBtn.AutoButtonColor = true
	pillBtn.Parent = screenGui
	createCorner(pillBtn, UDim.new(0, 12))
	createStroke(pillBtn)

	phaseDot = Instance.new("Frame")
	phaseDot.Name = "PhaseDot"
	phaseDot.AnchorPoint = Vector2.new(0, 0.5)
	phaseDot.Position = UDim2.new(0, 12, 0.5, 0)
	phaseDot.Size = UDim2.fromOffset(10, 10)
	phaseDot.BackgroundColor3 = Color3.fromRGB(255, 224, 118)
	phaseDot.BorderSizePixel = 0
	phaseDot.Parent = pillBtn
	createCorner(phaseDot, UDim.new(1, 0))

	statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "StatusLabel"
	statusLabel.Position = UDim2.fromOffset(28, 0)
	statusLabel.Size = UDim2.new(1, -38, 1, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextSize = 12
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextColor3 = Color3.fromRGB(232, 240, 252)
	statusLabel.Text = "Day • Clear • High Tide"
	statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	statusLabel.Parent = pillBtn

	pillBtn.MouseButton1Click:Connect(togglePopover)

	popoverFrame = Instance.new("Frame")
	popoverFrame.Name = "WorldStatusPopover"
	popoverFrame.Position = UDim2.fromOffset(232, 58)
	popoverFrame.Size = UDim2.fromOffset(244, 122)
	popoverFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	popoverFrame.BackgroundTransparency = 0.08
	popoverFrame.Visible = false
	popoverFrame.Parent = screenGui
	createCorner(popoverFrame, UDim.new(0, 12))
	createStroke(popoverFrame)

	popoverHeaderLabel = Instance.new("TextLabel")
	popoverHeaderLabel.Name = "HeaderLabel"
	popoverHeaderLabel.Position = UDim2.fromOffset(14, 10)
	popoverHeaderLabel.Size = UDim2.new(1, -28, 0, 20)
	popoverHeaderLabel.BackgroundTransparency = 1
	popoverHeaderLabel.Font = Enum.Font.GothamBold
	popoverHeaderLabel.TextSize = 13
	popoverHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverHeaderLabel.TextColor3 = Color3.fromRGB(255, 224, 118)
	popoverHeaderLabel.Text = "Day • 14:30"
	popoverHeaderLabel.Parent = popoverFrame

	popoverWeatherLabel = Instance.new("TextLabel")
	popoverWeatherLabel.Name = "WeatherLabel"
	popoverWeatherLabel.Position = UDim2.fromOffset(14, 34)
	popoverWeatherLabel.Size = UDim2.new(1, -28, 0, 18)
	popoverWeatherLabel.BackgroundTransparency = 1
	popoverWeatherLabel.Font = Enum.Font.GothamMedium
	popoverWeatherLabel.TextSize = 12
	popoverWeatherLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverWeatherLabel.TextColor3 = Color3.fromRGB(220, 232, 246)
	popoverWeatherLabel.Text = "Weather: Clear"
	popoverWeatherLabel.Parent = popoverFrame

	popoverTideLabel = Instance.new("TextLabel")
	popoverTideLabel.Name = "TideLabel"
	popoverTideLabel.Position = UDim2.fromOffset(14, 54)
	popoverTideLabel.Size = UDim2.new(1, -28, 0, 18)
	popoverTideLabel.BackgroundTransparency = 1
	popoverTideLabel.Font = Enum.Font.GothamMedium
	popoverTideLabel.TextSize = 12
	popoverTideLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverTideLabel.TextColor3 = Color3.fromRGB(142, 210, 246)
	popoverTideLabel.Text = "Tide: High Tide"
	popoverTideLabel.Parent = popoverFrame

	popoverModifiersLabel = Instance.new("TextLabel")
	popoverModifiersLabel.Name = "ModifiersLabel"
	popoverModifiersLabel.Position = UDim2.fromOffset(14, 76)
	popoverModifiersLabel.Size = UDim2.new(1, -28, 0, 36)
	popoverModifiersLabel.BackgroundTransparency = 1
	popoverModifiersLabel.Font = Enum.Font.GothamMedium
	popoverModifiersLabel.TextSize = 11
	popoverModifiersLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverModifiersLabel.TextYAlignment = Enum.TextYAlignment.Top
	popoverModifiersLabel.TextWrapped = true
	popoverModifiersLabel.TextColor3 = Color3.fromRGB(168, 224, 186)
	popoverModifiersLabel.Text = "Modifiers: +8% Luck"
	popoverModifiersLabel.Parent = popoverFrame
end

function WorldStatusUiController.Init()
	if initialized then
		return
	end
	initialized = true

	buildGui()
	refreshUi(nil)

	WorldEnvironmentController.Subscribe(function(state)
		refreshUi(state)
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape and popoverFrame and popoverFrame.Visible then
			closePopover()
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			if popoverFrame and popoverFrame.Visible then
				refreshUi(nil)
			end
		end
	end)
end

return WorldStatusUiController
