--!strict
--[[
	Client HUD controller for Tides, Day/Night, and Weather:
	- Persistent top-left WorldStatusPill below the navigation or location header.
	- Clickable WorldStatusPopover showing Time, Weather, Tide, and active modifiers.
]]

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))
local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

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
local popoverEventPhase: TextLabel
local popoverEventDetail: TextLabel
local popoverCountdown: TextLabel
local popoverCountdownCaption: TextLabel
local popoverClockCard: Frame
local popoverProgress: Frame
local popoverProgressTrack: Frame
local popoverBody: ScrollingFrame
local popoverModifiersLabel: TextLabel
local eventToastFrame: Frame
local eventToastLabel: TextLabel
local eventToastPhase: TextLabel
local eventToastDetail: TextLabel
local eventToastClock: TextLabel
local eventToastClockMode: TextLabel
local eventToastClockPanel: Frame
local eventToastAccent: Frame
local eventToastGui: PlayerGui?
local eventPill: TextButton
local eventPillIcon: Frame
local reservesStatus = false
local hasWorldEvent = false
local eventToastEndsAt = 0
local previousEvent: WorldEventConfig.WorldEventStatePayload? = nil
local eventToastStroke: UIStroke
local eventToastExpiry = 0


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

local function setToastVisible(visible: boolean)
	eventToastFrame.Visible = visible
	eventPill.Visible = hasWorldEvent and not (reservesStatus and visible)
		and localPlayer:GetAttribute("PhotoModeActive") ~= true
		and (not eventToastGui or eventToastGui:GetAttribute("NauticalModalOpen") ~= true)
	local gui = eventToastGui
	if gui then
		gui:SetAttribute("TideSignalBannerVisible", visible)
		gui:SetAttribute("TideSignalBannerReservesStatus", reservesStatus and visible)
		gui:SetAttribute("HarborWorldStatusPillVisible", eventPill.Visible)
	end
end

local warningDetails: { [WorldEventConfig.WorldEventId]: string } = {
	GlowtideSurge = "Star fish favored",
	NightDrift = "Fish outer waters",
	DeepFrenzy = "Fish outer waters",
	StormSurge = "Ready a Storm Net",
}

local function showEventToast(spec: WorldEventConfig.WorldEventSpec, phase: string, endsAt: number)
	local gui = eventToastGui
	if not gui or gui:GetAttribute("NauticalModalOpen") == true
		or localPlayer:GetAttribute("PhotoModeActive") == true then return end
	local upcoming = phase == "Warning"
	local ended = phase == "Ended"
	local accent = if upcoming then Harbor.Gold elseif ended then Harbor.Muted else spec.AccentColor
	eventToastPhase.Text = if upcoming then "WORLD EVENT  /  UPCOMING" elseif ended then "WORLD EVENT  /  ENDED" else "WORLD EVENT  /  LIVE"
	eventToastPhase.TextColor3 = accent
	eventToastLabel.Text = if ended then spec.DisplayName .. " ended" else spec.DisplayName
	eventToastDetail.Text = if upcoming then warningDetails[spec.Id]
		elseif ended then "Event bonuses ended"
		else (string.split(spec.SummaryText, utf8.char(0x2022))[1]:gsub("%s+$", ""))
	eventToastStroke.Color = accent
	eventToastAccent.BackgroundColor3 = accent
	eventToastClock.TextColor3 = accent
	eventToastClockMode.Text = if upcoming then "UNTIL START" else "LEFT"
	eventToastClockPanel.Visible = not ended
	eventToastEndsAt = endsAt
	eventToastClock.Text = if ended then "" else WorldEventConfig.FormatCountdown(endsAt - workspace:GetServerTimeNow())
	eventToastExpiry = os.clock() + (if ended then 4 else 6)
	setToastVisible(true)
end

local function handleEventTransitionToast(eventState: WorldEventConfig.WorldEventStatePayload)
	local previous = previousEvent
	previousEvent = eventState
	-- The first snapshot hydrates the persistent status, not the announcement queue.
	if not previous then return end
	if previous.phase == eventState.phase and previous.eventId == eventState.eventId
		and previous.phaseStartedAt == eventState.phaseStartedAt then return end
	local spec = WorldEventConfig.GetSpec(eventState.eventId)
	if spec and (eventState.phase == "Warning" or eventState.phase == "Active") then
		if eventState.phaseEndsAt > workspace:GetServerTimeNow() then
			showEventToast(spec, eventState.phase, eventState.phaseEndsAt)
		end
	elseif eventState.phase == "Idle" and previous.phase == "Active" then
		local ended = WorldEventConfig.GetSpec(previous.eventId)
		if ended then showEventToast(ended, "Ended", 0) end
	end
end

local function refreshUi(state: WorldEnvironmentConfig.WorldStatePayload?)
	local activeState = state or WorldEnvironmentController.GetState()
	local eventState = WorldEnvironmentController.GetEventState()
	local phaseSpec = WorldEnvironmentConfig.TIME_PHASES[activeState.timePhase] or WorldEnvironmentConfig.TIME_PHASES.Day
	local weatherDisplayName = WorldEnvironmentConfig.FormatWeatherDisplayName(activeState.weather, activeState.hasMist)
	local tideSpec = WorldEnvironmentConfig.TIDES[activeState.tide] or WorldEnvironmentConfig.TIDES.Mid

	local now = workspace:GetServerTimeNow()
	local isEventWarning = eventState.phase == "Warning" and eventState.phaseEndsAt > now
	local isEventActive = eventState.phase == "Active" and eventState.phaseEndsAt > now
	local eventSpec = if isEventWarning or isEventActive then WorldEventConfig.GetSpec(eventState.eventId) else nil
	if eventToastGui then
		eventToastGui:SetAttribute("HarborWeatherAndTide", weatherDisplayName .. " · " .. tideSpec.DisplayName)
	end
	hasWorldEvent = eventSpec ~= nil
	if eventPill and eventToastFrame then setToastVisible(eventToastFrame.Visible) end
	local remainingSeconds = if eventSpec
		then math.max(0, eventState.phaseEndsAt - now)
		else 0
	local countdownStr = if eventSpec then WorldEventConfig.FormatCountdown(remainingSeconds) else ""

	if phaseDot then
		phaseDot.BackgroundColor3 = phaseSpec.DotColor
		phaseDot.Visible = eventSpec == nil
		eventPillIcon.Visible = eventSpec ~= nil
	end
	if pillStroke then
		pillStroke.Color = if eventSpec then eventSpec.AccentColor else Color3.fromRGB(130, 175, 210)
		pillStroke.Transparency = if isEventActive then 0.28 elseif isEventWarning then 0.42 else 0.72
	end
	if statusLabel then
		if isEventActive and eventSpec then
			statusLabel.Text = string.format("%s · %s", eventSpec.ShortLabel, countdownStr)
		elseif isEventWarning and eventSpec then
			statusLabel.Text = string.format("%s  |  in %s", eventSpec.ShortLabel, countdownStr)
		else
			statusLabel.Text = string.format("%s • %s • %s", phaseSpec.DisplayName, weatherDisplayName, tideSpec.DisplayName)
		end
	end

	if popoverFrame and popoverFrame.Visible then
		local clock = WorldEnvironmentConfig.FormatClockTime(WorldEnvironmentController.GetCurrentClockTime())
		popoverHeaderLabel.Text = phaseSpec.DisplayName .. "  " .. clock
		popoverWeatherLabel.Text = weatherDisplayName
		popoverTideLabel.Text = tideSpec.DisplayName

		local nextEventIn = if eventState.phase == "Idle" then eventState.nextEventAt - now else 0
		local accent = if eventSpec then (if isEventWarning then Harbor.Gold else Harbor.Sea) else Harbor.Muted
		popoverEventPhase.Text = if eventSpec then (if isEventWarning then "UPCOMING" else "LIVE") else "WORLD EVENTS"
		popoverEventPhase.TextColor3 = accent
		popoverEventLabel.Text = if eventSpec then eventSpec.DisplayName else "No active event"
		popoverEventDetail.Text = if eventSpec then eventSpec.SummaryText else "No event bonuses are active."
		popoverClockCard.Visible = eventSpec ~= nil or nextEventIn > 0
		popoverCountdown.Text = if eventSpec then countdownStr else WorldEventConfig.FormatCountdown(nextEventIn)
		popoverCountdown.TextColor3 = accent
		popoverCountdownCaption.Text = if not eventSpec then "NEXT EVENT" elseif isEventWarning then "STARTS IN" else "TIME LEFT"
		popoverProgressTrack.Visible = eventSpec ~= nil
		if eventSpec then
			local duration = math.max(1, eventState.phaseEndsAt - eventState.phaseStartedAt)
			popoverProgress.BackgroundColor3 = accent
			popoverProgress.Size = UDim2.fromScale(math.clamp(remainingSeconds / duration, 0, 1), 1)
		end

		local summary = WorldEnvironmentConfig.DescribeActiveModifiers(activeState.tide, activeState.weather, activeState.hasMist)
		popoverModifiersLabel.Text = if summary == "Calm coastal baseline" then "No weather or tide bonuses." else summary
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
		popoverBody.CanvasPosition = Vector2.zero
		refreshUi(nil)
	end
end

function WorldStatusUiController.OpenPopover()
	if popoverFrame and not popoverFrame.Visible then togglePopover() end
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui") :: PlayerGui
	local existing = playerGui:FindFirstChild("WorldStatusHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "WorldStatusHUD"
	screenGui.ResetOnSpawn = false
	screenGui.Enabled = true
	screenGui.DisplayOrder = 17
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	local pillBtn = Instance.new("TextButton")
	pillBtn.Name = "WorldStatusPill"
	pillBtn:SetAttribute("HarborSignalStyled", true)
	pillBtn.Visible = false
	pillBtn.Position = UDim2.fromOffset(232, 16)
	pillBtn.Size = UDim2.fromOffset(216, 36)
	pillBtn.BackgroundColor3 = Harbor.Panel
	pillBtn.BackgroundTransparency = 0.26
	pillBtn.BorderSizePixel = 0
	eventPill = pillBtn
	eventToastGui = playerGui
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
	eventPillIcon = Glyphs.Draw(pillBtn, "TideSignal", UDim2.new(0, 5, 0.5, -10), 20, Harbor.Sea, Harbor.Gold)
	eventPillIcon.Visible = false

	statusLabel = Instance.new("TextLabel")
	statusLabel.Name = "StatusLabel"
	statusLabel.Position = UDim2.fromOffset(35, 0)
	statusLabel.Size = UDim2.new(1, -38, 1, 0)
	statusLabel.BackgroundTransparency = 1
	statusLabel.Font = Enum.Font.GothamMedium
	statusLabel.TextSize = 10
	statusLabel.TextXAlignment = Enum.TextXAlignment.Left
	statusLabel.TextColor3 = Harbor.Shell
	statusLabel.Text = "Day • Clear • High Tide"
	statusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	statusLabel.Parent = pillBtn

	pillBtn.Activated:Connect(togglePopover)

	popoverFrame = Instance.new("Frame")
	popoverFrame.Name = "WorldStatusPopover"
	popoverFrame:SetAttribute("HarborSignalStyled", true)
	popoverFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	popoverFrame.Position = UDim2.fromScale(0.5, 0.5)
	popoverFrame.Size = UDim2.new(1, -24, 1, -22)
	popoverFrame.BackgroundColor3 = Harbor.Panel
	popoverFrame.BorderSizePixel = 0
	popoverFrame.Active = true
	popoverFrame.Visible = false
	popoverFrame.Parent = screenGui
	createCorner(popoverFrame, UDim.new(0, 14))
	createStroke(popoverFrame, Harbor.Edge, 0.24)
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(436, 325)
	bounds.Parent = popoverFrame

	local function panelText(parent: GuiObject, name: string, value: string, x: number, y: number, h: number, size: number, color: Color3, bold: boolean, inset: number?): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.new(1, -x - (inset or 8), 0, h)
		label.Text = value
		label.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
		label.TextColor3 = color
		label.TextSize = size
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.Parent = parent
		return label
	end
	local function card(parent: GuiObject, name: string, position: UDim2, size: UDim2): Frame
		local surface = Instance.new("Frame")
		surface.Name = name
		surface.Position = position
		surface.Size = size
		surface.BackgroundColor3 = Harbor.Raised
		surface.BorderSizePixel = 0
		surface.Parent = parent
		createCorner(surface, UDim.new(0, 9))
		return surface
	end

	Glyphs.Tile(popoverFrame, "TideSignal", UDim2.fromOffset(13, 10), 34)
	panelText(popoverFrame, "PanelTitle", "World Status", 58, 6, 42, 20, Harbor.Shell, true, 64)
	local closeButton = Instance.new("TextButton")
	closeButton.Name = "Close"
	closeButton:SetAttribute("HarborSignalStyled", true)
	closeButton.AnchorPoint = Vector2.new(1, 0)
	closeButton.Position = UDim2.new(1, -8, 0, 6)
	closeButton.Size = UDim2.fromOffset(44, 44)
	closeButton.Text = ""
	closeButton.BackgroundColor3 = Harbor.Raised
	closeButton.BorderSizePixel = 0
	closeButton.Selectable = true
	closeButton.Parent = popoverFrame
	createCorner(closeButton, UDim.new(0, 9))
	Glyphs.Draw(closeButton, "Close", UDim2.fromOffset(11, 11), 22)
	closeButton.Activated:Connect(closePopover)
	ModalInput.Register(popoverFrame, closePopover, closeButton, true)

	popoverBody = Instance.new("ScrollingFrame")
	popoverBody.Name = "WorldStatusBody"
	popoverBody.Position = UDim2.fromOffset(13, 57)
	popoverBody.Size = UDim2.new(1, -26, 1, -68)
	popoverBody.CanvasSize = UDim2.fromOffset(0, 254)
	popoverBody.BackgroundTransparency = 1
	popoverBody.BorderSizePixel = 0
	popoverBody.ScrollBarThickness = 3
	popoverBody.ScrollBarImageColor3 = Harbor.Edge
	popoverBody.ScrollingDirection = Enum.ScrollingDirection.Y
	popoverBody.Parent = popoverFrame
	local content = Instance.new("Frame")
	content.Name = "Readout"
	content.Size = UDim2.new(1, -5, 0, 254)
	content.BackgroundTransparency = 1
	content.Parent = popoverBody

	panelText(content, "ConditionsHeading", "CURRENT CONDITIONS", 1, 0, 14, 10, Harbor.Sea, true)
	local function tile(index: number, title: string): TextLabel
		local cell = card(content, title, UDim2.new((index - 1) / 3, if index == 1 then 0 else 2, 0, 20), UDim2.new(1 / 3, -5, 0, 51))
		panelText(cell, "Caption", string.upper(title), 8, 5, 15, 9, Harbor.Muted, true)
		return panelText(cell, "Value", "", 8, 22, 22, 12, Harbor.Shell, true)
	end
	popoverHeaderLabel = tile(1, "Time")
	popoverWeatherLabel = tile(2, "Weather")
	popoverTideLabel = tile(3, "Tide")

	local event = card(content, "Event", UDim2.fromOffset(0, 80), UDim2.new(1, 0, 0, 97))
	popoverEventPhase = panelText(event, "Phase", "", 11, 6, 15, 10, Harbor.Sea, true, 94)
	popoverEventLabel = panelText(event, "EventName", "", 11, 22, 22, 16, Harbor.Shell, true, 94)
	popoverEventDetail = panelText(event, "EventEffects", "", 11, 46, 33, 11, Harbor.Muted, false, 11)
	popoverEventDetail.TextTruncate = Enum.TextTruncate.None
	popoverEventDetail.TextWrapped = true
	popoverEventDetail.TextYAlignment = Enum.TextYAlignment.Top

	popoverClockCard = card(event, "EventClock", UDim2.new(1, -84, 0, 7), UDim2.fromOffset(75, 38))
	popoverClockCard.BackgroundColor3 = Harbor.Panel
	popoverCountdown = panelText(popoverClockCard, "Countdown", "", 0, 2, 20, 15, Harbor.Sea, true, 0)
	popoverCountdown.TextXAlignment = Enum.TextXAlignment.Center
	popoverCountdownCaption = panelText(popoverClockCard, "ClockCaption", "", 0, 21, 13, 8, Harbor.Muted, true, 0)
	popoverCountdownCaption.TextXAlignment = Enum.TextXAlignment.Center
	popoverProgressTrack = card(event, "RemainingTimeTrack", UDim2.new(0, 11, 1, -11), UDim2.new(1, -22, 0, 4))
	popoverProgressTrack.BackgroundColor3 = Harbor.Panel
	popoverProgress = card(popoverProgressTrack, "RemainingTime", UDim2.fromOffset(0, 0), UDim2.fromScale(0, 1))
	popoverProgress.BackgroundColor3 = Harbor.Sea

	local effects = card(content, "ConditionsEffects", UDim2.fromOffset(0, 185), UDim2.new(1, 0, 0, 65))
	panelText(effects, "Heading", "WEATHER & TIDE BONUSES", 11, 5, 16, 10, Harbor.Sea, true)
	popoverModifiersLabel = panelText(effects, "ModifiersLabel", "", 11, 25, 35, 11, Harbor.Shell, false, 11)
	popoverModifiersLabel.TextTruncate = Enum.TextTruncate.None
	popoverModifiersLabel.TextWrapped = true
	popoverModifiersLabel.TextYAlignment = Enum.TextYAlignment.Top

	-- One non-interactive banner, reused across all phases and events.
	eventToastFrame = Instance.new("Frame")
	eventToastFrame.Name = "WorldEventToast"
	eventToastFrame.AnchorPoint = Vector2.new(0.5, 0)
	eventToastFrame.BackgroundColor3 = Harbor.Panel
	eventToastFrame.BorderSizePixel = 0
	eventToastFrame.Active = false
	eventToastFrame.Visible = false
	eventToastFrame.ZIndex = 8
	eventToastFrame.Parent = screenGui
	createCorner(eventToastFrame, UDim.new(0, 13))
	eventToastStroke = createStroke(eventToastFrame, Harbor.Edge, 0.28)

	eventToastAccent = Instance.new("Frame")
	eventToastAccent.Name = "PhaseAccent"
	eventToastAccent.Position = UDim2.fromOffset(2, 12)
	eventToastAccent.Size = UDim2.new(0, 3, 1, -24)
	eventToastAccent.BorderSizePixel = 0
	eventToastAccent.ZIndex = 9
	eventToastAccent.Parent = eventToastFrame
	createCorner(eventToastAccent, UDim.new(0, 2))
	Glyphs.Draw(eventToastFrame, "TideSignal", UDim2.new(0, 11, 0.5, -13), 26, Harbor.Sea, Harbor.Gold)

	local function toastText(parent: GuiObject, name: string, size: number, bold: boolean): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.BackgroundTransparency = 1
		label.Text = ""
		label.TextTruncate = Enum.TextTruncate.AtEnd
		label.TextColor3 = Harbor.Shell
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextSize = size
		label.Font = if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
		label.ZIndex = 10
		label.Parent = parent
		return label
	end
	eventToastPhase = toastText(eventToastFrame, "Phase", 10, true)
	eventToastLabel = toastText(eventToastFrame, "EventName", 20, true)
	eventToastDetail = toastText(eventToastFrame, "EventEffect", 11, false)
	eventToastDetail.TextColor3 = Harbor.Muted
	eventToastClockPanel = Instance.new("Frame")
	eventToastClockPanel.Name = "Countdown"
	eventToastClockPanel.AnchorPoint = Vector2.new(1, 0.5)
	eventToastClockPanel.Position = UDim2.new(1, -9, 0.5, 0)
	eventToastClockPanel.Size = UDim2.fromOffset(60, 38)
	eventToastClockPanel.BackgroundColor3 = Harbor.Raised
	eventToastClockPanel.BorderSizePixel = 0
	eventToastClockPanel.ZIndex = 9
	eventToastClockPanel.Parent = eventToastFrame
	createCorner(eventToastClockPanel, UDim.new(0, 8))
	eventToastClock = toastText(eventToastClockPanel, "TimeRemaining", 15, true)
	eventToastClock.Position = UDim2.fromOffset(0, 4)
	eventToastClock.Size = UDim2.new(1, 0, 0, 19)
	eventToastClock.TextXAlignment = Enum.TextXAlignment.Center
	eventToastClockMode = toastText(eventToastClockPanel, "ClockMode", 8, true)
	eventToastClockMode.Position = UDim2.fromOffset(0, 23)
	eventToastClockMode.Size = UDim2.new(1, 0, 0, 11)
	eventToastClockMode.TextXAlignment = Enum.TextXAlignment.Center

	-- Match the navigation layout while keeping the world readout visible.
	local viewportConnection: RBXScriptConnection? = nil
	local function updateLayout()
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
		local safeWidth = if screenGui.AbsoluteSize.X > 0 then math.min(viewport.X, screenGui.AbsoluteSize.X) else viewport.X
		local safeHeight = if screenGui.AbsoluteSize.Y > 0 then math.min(viewport.Y, screenGui.AbsoluteSize.Y) else viewport.Y
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
			or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		local compact = touch or viewport.X < 800 or viewport.Y < 500
		local landscapePhone = compact and safeHeight < 460
		local coreBottom = math.max(GuiService:GetGuiInset().Y, GuiService.TopbarInset.Max.Y)
		local topLeftY = math.max(0, math.ceil(coreBottom - screenGui.AbsolutePosition.Y)) + 8

		local leftRailRightAttr = playerGui:GetAttribute("HarborLeftRailRight")
		local leftRailRight = if typeof(leftRailRightAttr) == "number" and leftRailRightAttr > 0
			then leftRailRightAttr
			elseif landscapePhone then 106
			elseif compact then (if safeWidth < 500 then 64 else 78)
			else 0
		local isPhone = touch and math.min(safeWidth, safeHeight) < 500

		if landscapePhone then
			-- Landscape phone: LocationBanner is centered at top (Y=8..42);
			-- place WorldStatusPill centered cleanly beneath it with 6px gap.
			pillBtn.AnchorPoint = Vector2.new(0.5, 0)
			pillBtn.Position = UDim2.new(0.5, 0, 0, 48)
			pillBtn.Size = UDim2.fromOffset(math.clamp(math.floor(safeWidth - 310), 124, 142), 34)
		elseif compact then
			-- Tablet & portrait phone: place WorldStatusPill to the right of the left NavigationRail.
			local x = leftRailRight + 8
			local headerH = if isPhone then 36 else 44
			local maxPillW = math.max(110, math.floor(safeWidth - x - (if isPhone then 124 else 144)))
			pillBtn.AnchorPoint = Vector2.zero
			pillBtn.Position = UDim2.fromOffset(x, topLeftY + headerH + 8)
			pillBtn.Size = UDim2.fromOffset(math.min(if isPhone then 142 else 164, maxPillW), if isPhone then 36 elseif touch then 44 else 34)
		else
			pillBtn.AnchorPoint = Vector2.zero
			pillBtn.Position = UDim2.fromOffset(66, topLeftY + 51)
			pillBtn.Size = UDim2.fromOffset(179, 32)
		end

		reservesStatus = safeWidth < 600 or landscapePhone
		local wide = not compact and safeWidth >= 950
		local midsize = not compact and not wide
		local bannerHeight = if wide then 74 elseif landscapePhone then 58 else 67
		if landscapePhone then
			local bannerWidth = math.clamp(math.floor(safeWidth - 250), 210, 272)
			eventToastFrame.AnchorPoint = Vector2.new(0.5, 0)
			eventToastFrame.Position = UDim2.new(0.5, 0, 0, 48)
			eventToastFrame.Size = UDim2.fromOffset(bannerWidth, bannerHeight)
		elseif compact and safeWidth < 500 then
			-- Portrait phone: align right of the left NavigationRail so it never clips or overlaps it.
			local bannerWidth = math.max(200, math.floor(safeWidth - leftRailRight - 20))
			eventToastFrame.AnchorPoint = Vector2.new(1, 0)
			eventToastFrame.Position = UDim2.new(1, -10, 0, topLeftY + 44)
			eventToastFrame.Size = UDim2.fromOffset(bannerWidth, bannerHeight)
		elseif compact then
			-- Tablet: open top-center strip between top-left location and top-right wallet.
			local bannerWidth = math.clamp(math.floor(safeWidth - 400), 240, 340)
			eventToastFrame.AnchorPoint = Vector2.new(0.5, 0)
			eventToastFrame.Position = UDim2.new(0.5, 0, 0, 8)
			eventToastFrame.Size = UDim2.fromOffset(bannerWidth, bannerHeight)
		else
			local bannerWidth = if wide then math.min(406, safeWidth - 580)
				elseif midsize then math.clamp(safeWidth - 576, 216, 320)
				else math.min(300, safeWidth - 360)
			eventToastFrame.AnchorPoint = Vector2.new(0.5, 0)
			eventToastFrame.Position = UDim2.new(0.5, 0, 0, if midsize then (topLeftY + 12) else 8)
			eventToastFrame.Size = UDim2.fromOffset(bannerWidth, bannerHeight)
		end
		local textX = if wide then 55 else 44
		eventToastClockPanel.Size = UDim2.fromOffset(if wide then 69 else 54, 34)
		eventToastPhase.Position = UDim2.fromOffset(textX, 9)
		eventToastPhase.Size = UDim2.new(1, -121, 0, 13)
		eventToastLabel.Position = UDim2.fromOffset(textX, 24)
		eventToastLabel.Size = UDim2.new(1, -121, 0, 23)
		eventToastLabel.TextSize = if wide then 20 else 15
		eventToastDetail.Position = UDim2.fromOffset(textX, if wide then 51 else 47)
		eventToastDetail.Size = UDim2.new(1, -121, 0, 14)
		setToastVisible(eventToastFrame.Visible)
	end
	local function bindViewport()
		if viewportConnection then viewportConnection:Disconnect() end
		local camera = workspace.CurrentCamera
		viewportConnection = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateLayout) else nil
		updateLayout()
	end
	local cameraConnection = workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
	local inputConnection = UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateLayout)
	local topbarConnection = GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(updateLayout)
	local posConnection = screenGui:GetPropertyChangedSignal("AbsolutePosition"):Connect(updateLayout)
	local sizeConnection = screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateLayout)
	local railConnection = playerGui:GetAttributeChangedSignal("HarborLeftRailRight"):Connect(updateLayout)
	screenGui.Destroying:Connect(function()
		if viewportConnection then viewportConnection:Disconnect() end
		cameraConnection:Disconnect()
		inputConnection:Disconnect()
		topbarConnection:Disconnect()
		posConnection:Disconnect()
		sizeConnection:Disconnect()
		railConnection:Disconnect()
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
			ModalInput.CloseIfActive(popoverFrame, closePopover)
		end
	end)

	task.spawn(function()
		while true do
			task.wait(0.5)
			if eventToastFrame and eventToastFrame.Visible then
				local hiddenByMode = localPlayer:GetAttribute("PhotoModeActive") == true
					or (eventToastGui ~= nil and eventToastGui:GetAttribute("NauticalModalOpen") == true)
				local remaining = eventToastEndsAt - workspace:GetServerTimeNow()
				if hiddenByMode or os.clock() >= eventToastExpiry or (eventToastEndsAt > 0 and remaining <= 0) then
					setToastVisible(false)
				elseif eventToastClockPanel.Visible then
					eventToastClock.Text = WorldEventConfig.FormatCountdown(remaining)
				end
			end
			if (popoverFrame and popoverFrame.Visible) or WorldEnvironmentController.GetEventState().phase ~= "Idle" then
				refreshUi(nil)
			end
		end
	end)
end

return WorldStatusUiController
