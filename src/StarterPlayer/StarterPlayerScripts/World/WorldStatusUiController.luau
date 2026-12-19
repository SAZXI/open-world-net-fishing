--!strict
--[[
	Client HUD controller for Tides, Day/Night, and Weather:
	- Persistent top-left WorldStatusPill below the navigation or location header.
	- Clickable WorldStatusPopover showing Time, Weather, Tide, and active modifiers.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))

local WorldEnvironmentController = require(script.Parent:WaitForChild("WorldEnvironmentController"))

local WorldStatusUiController = {}

local localPlayer = Players.LocalPlayer

local pillStroke: UIStroke
local phaseDot: Frame
local statusLabel: TextLabel
local popoverFrame: Frame
local popoverHeaderLabel: TextLabel
local popoverWeatherLabel: TextLabel
local popoverTideLabel: TextLabel
local popoverEventLabel: TextLabel
local popoverModifiersLabel: TextLabel
local eventToastFrame: Frame
local eventToastLabel: TextLabel
local eventToastStroke: UIStroke
local eventToastExpiry = 0
local lastToastedKey = "Idle:"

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

local function showEventToast(msg: string, accentColor: Color3)
	if not eventToastFrame or not eventToastLabel or not eventToastStroke then
		return
	end
	eventToastLabel.Text = msg
	eventToastStroke.Color = accentColor
	eventToastFrame.Visible = true
	eventToastExpiry = os.clock() + 5.0
end

local function handleEventTransitionToast(eventState: WorldEventConfig.WorldEventStatePayload)
	local nextPhase = eventState.phase
	local toastKey = nextPhase .. ":" .. tostring(eventState.eventId)
	if toastKey ~= lastToastedKey then
		lastToastedKey = toastKey
		local spec = WorldEventConfig.GetSpec(eventState.eventId) or WorldEventConfig.EVENTS.GlowtideSurge
		if nextPhase == "Warning" then
			local rem = math.max(0, eventState.phaseEndsAt - workspace:GetServerTimeNow())
			showEventToast(
				string.format("%s approaching in %s!", spec.DisplayName, WorldEventConfig.FormatCountdown(rem)),
				spec.AccentColor
			)
		elseif nextPhase == "Active" then
			showEventToast(
				string.format("%s Active! %s", spec.DisplayName, spec.SummaryText),
				spec.AccentColor
			)
		end
	end
end

local function refreshUi(state: WorldEnvironmentConfig.WorldStatePayload?)
	local activeState = state or WorldEnvironmentController.GetState()
	local eventState = WorldEnvironmentController.GetEventState()
	local phaseSpec = WorldEnvironmentConfig.TIME_PHASES[activeState.timePhase] or WorldEnvironmentConfig.TIME_PHASES.Day
	local weatherSpec = WorldEnvironmentConfig.WEATHERS[activeState.weather] or WorldEnvironmentConfig.WEATHERS.Clear
	local tideSpec = WorldEnvironmentConfig.TIDES[activeState.tide] or WorldEnvironmentConfig.TIDES.Mid

	local isEventWarning = eventState.phase == "Warning"
	local isEventActive = eventState.phase == "Active"
	local eventSpec = if isEventWarning or isEventActive
		then (WorldEventConfig.GetSpec(eventState.eventId) or WorldEventConfig.EVENTS.GlowtideSurge)
		else nil
	local remainingSeconds = if eventSpec
		then math.max(0, eventState.phaseEndsAt - workspace:GetServerTimeNow())
		else 0
	local countdownStr = if eventSpec then WorldEventConfig.FormatCountdown(remainingSeconds) else ""

	if phaseDot then
		phaseDot.BackgroundColor3 = if eventSpec then eventSpec.AccentColor else phaseSpec.DotColor
	end
	if pillStroke then
		pillStroke.Color = if eventSpec then eventSpec.AccentColor else Color3.fromRGB(130, 175, 210)
		pillStroke.Transparency = if isEventActive then 0.28 elseif isEventWarning then 0.42 else 0.72
	end
	if statusLabel then
		if isEventActive and eventSpec then
			statusLabel.Text = string.format("%s %s • %s", eventSpec.ShortLabel, countdownStr, phaseSpec.DisplayName)
		elseif isEventWarning and eventSpec then
			statusLabel.Text = string.format("%s in %s • %s", eventSpec.ShortLabel, countdownStr, phaseSpec.DisplayName)
		else
			statusLabel.Text = string.format("%s • %s • %s", phaseSpec.DisplayName, weatherSpec.DisplayName, tideSpec.DisplayName)
		end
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

		if popoverEventLabel then
			if isEventActive and eventSpec then
				popoverEventLabel.Text = string.format("Event: %s (%s)", eventSpec.DisplayName, countdownStr)
				popoverEventLabel.TextColor3 = eventSpec.AccentColor
			elseif isEventWarning and eventSpec then
				popoverEventLabel.Text = string.format("Event: %s in %s", eventSpec.DisplayName, countdownStr)
				popoverEventLabel.TextColor3 = eventSpec.AccentColor
			else
				popoverEventLabel.Text = "Event: Calm Waters"
				popoverEventLabel.TextColor3 = Color3.fromRGB(165, 184, 206)
			end
		end

		local modSummary = WorldEnvironmentConfig.DescribeActiveModifiers(activeState.tide, activeState.weather)
		if isEventActive and eventSpec then
			modSummary = if modSummary == "Calm coastal baseline"
				then eventSpec.SummaryText
				else (modSummary .. " • " .. eventSpec.SummaryText)
		end
		popoverModifiersLabel.Text = string.format("Modifiers: %s", modSummary)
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

function WorldStatusUiController.OpenPopover()
	if popoverFrame and not popoverFrame.Visible then togglePopover() end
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
	screenGui.Enabled = true
	screenGui.DisplayOrder = 17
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
	pillStroke = createStroke(pillBtn)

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
	popoverFrame.Size = UDim2.fromOffset(272, 166)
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

	popoverEventLabel = Instance.new("TextLabel")
	popoverEventLabel.Name = "EventLabel"
	popoverEventLabel.Position = UDim2.fromOffset(14, 74)
	popoverEventLabel.Size = UDim2.new(1, -28, 0, 18)
	popoverEventLabel.BackgroundTransparency = 1
	popoverEventLabel.Font = Enum.Font.GothamBold
	popoverEventLabel.TextSize = 12
	popoverEventLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverEventLabel.TextColor3 = Color3.fromRGB(165, 184, 206)
	popoverEventLabel.Text = "Event: Calm Waters"
	popoverEventLabel.Parent = popoverFrame

	popoverModifiersLabel = Instance.new("TextLabel")
	popoverModifiersLabel.Name = "ModifiersLabel"
	popoverModifiersLabel.Position = UDim2.fromOffset(14, 96)
	popoverModifiersLabel.Size = UDim2.new(1, -28, 0, 58)
	popoverModifiersLabel.BackgroundTransparency = 1
	popoverModifiersLabel.Font = Enum.Font.GothamMedium
	popoverModifiersLabel.TextSize = 11
	popoverModifiersLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverModifiersLabel.TextYAlignment = Enum.TextYAlignment.Top
	popoverModifiersLabel.TextWrapped = true
	popoverModifiersLabel.TextColor3 = Color3.fromRGB(168, 224, 186)
	popoverModifiersLabel.Text = "Modifiers: +8% Luck"
	popoverModifiersLabel.Parent = popoverFrame

	-- Non-blocking top-center WorldEventToast clear of top HUD bars
	eventToastFrame = Instance.new("Frame")
	eventToastFrame.Name = "WorldEventToast"
	eventToastFrame.AnchorPoint = Vector2.new(0.5, 0)
	eventToastFrame.Position = UDim2.new(0.5, 0, 0, 62)
	eventToastFrame.Size = UDim2.fromOffset(0, 34)
	eventToastFrame.AutomaticSize = Enum.AutomaticSize.X
	eventToastFrame.BackgroundColor3 = Color3.fromRGB(16, 26, 38)
	eventToastFrame.BackgroundTransparency = 0.08
	eventToastFrame.Active = false
	eventToastFrame.Visible = false
	eventToastFrame.Parent = screenGui
	createCorner(eventToastFrame, UDim.new(1, 0))
	eventToastStroke = createStroke(eventToastFrame, Color3.fromRGB(108, 238, 232), 0.3)

	local toastPad = Instance.new("UIPadding")
	toastPad.PaddingLeft = UDim.new(0, 16)
	toastPad.PaddingRight = UDim.new(0, 16)
	toastPad.Parent = eventToastFrame

	eventToastLabel = Instance.new("TextLabel")
	eventToastLabel.Size = UDim2.fromOffset(0, 34)
	eventToastLabel.AutomaticSize = Enum.AutomaticSize.X
	eventToastLabel.BackgroundTransparency = 1
	eventToastLabel.Font = Enum.Font.GothamBold
	eventToastLabel.TextSize = 13
	eventToastLabel.TextColor3 = Color3.fromRGB(220, 250, 255)
	eventToastLabel.Text = ""
	eventToastLabel.Active = false
	eventToastLabel.Parent = eventToastFrame

	-- Match the navigation layout while keeping the world readout visible.
	local viewportConnection: RBXScriptConnection? = nil
	local function updateLayout()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
		local compact = UserInputService.PreferredInput == Enum.PreferredInput.Touch
			or viewport.X < 800 or viewport.Y < 500
		local x = if compact then 14 else 70
		local y = if compact then 116 else 62
		pillBtn.Position = UDim2.fromOffset(x, y)
		popoverFrame.Position = UDim2.fromOffset(x, y + 42)
		pillBtn.Visible = true
	end
	local function bindViewport()
		if viewportConnection then viewportConnection:Disconnect() end
		local camera = workspace.CurrentCamera
		viewportConnection = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateLayout) else nil
		updateLayout()
	end
	local cameraConnection = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
	local inputConnection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateLayout)
	screenGui.Destroying:Connect(function()
		if viewportConnection then viewportConnection:Disconnect() end
		cameraConnection:Disconnect()
		inputConnection:Disconnect()
	end)
	bindViewport()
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

	WorldEnvironmentController.SubscribeEvent(function(eventState)
		handleEventTransitionToast(eventState)
		refreshUi(nil)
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
			if eventToastFrame and eventToastFrame.Visible and os.clock() >= eventToastExpiry then
				eventToastFrame.Visible = false
			end
			if (popoverFrame and popoverFrame.Visible) or WorldEnvironmentController.GetEventState().phase ~= "Idle" then
				refreshUi(nil)
			end
		end
	end)
end

return WorldStatusUiController
