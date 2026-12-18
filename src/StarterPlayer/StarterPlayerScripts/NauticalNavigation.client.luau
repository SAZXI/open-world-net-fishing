--!strict
-- Illustrated shortcuts to the existing screens. Dock transactions remain in the dock UI.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Ui = require(script.Parent:WaitForChild("NauticalUi"))
local Art = require(script.Parent:WaitForChild("HarborIllustration"))
local economy = script.Parent:WaitForChild("Economy")
local FishBook = require(economy:WaitForChild("FishBookUiController"))
local Tasks = require(economy:WaitForChild("DailyTasksUiController"))
local Market = require(economy:WaitForChild("EconomyUiController"))
local BoatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoatConfig"))
local ZoneMapConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ZoneMapConfig"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local C = Ui.Colors

local screen = Instance.new("ScreenGui")
screen.Name = "NauticalNavigation"
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screen.DisplayOrder = 16
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local location = Instance.new("Frame")
location.Name = "LocationBanner"
local topInset = GuiService:GetGuiInset()
location.Position = UDim2.fromOffset(18, 64 + topInset.Y)
location.Size = UDim2.fromOffset(204, 48)
location.Visible = false
location.Parent = screen
local locationCorner = Instance.new("UICorner")
locationCorner.CornerRadius = UDim.new(0, 12)
locationCorner.Parent = location
Ui.Surface(location, false)
local locationIcon = Ui.Icon(location, "Sun", UDim2.fromOffset(7, 6), 36)
local locationLabel = Instance.new("TextLabel")
locationLabel.BackgroundTransparency = 1
locationLabel.Position = UDim2.fromOffset(48, 0)
locationLabel.Size = UDim2.new(1, -54, 1, 0)
locationLabel.Font = Enum.Font.Garamond
locationLabel.TextSize = 19
locationLabel.TextColor3 = C.Cream
locationLabel.TextXAlignment = Enum.TextXAlignment.Left
locationLabel.TextTruncate = Enum.TextTruncate.AtEnd
locationLabel.Parent = location
local inWorld = false

local rail = Instance.new("Frame")
rail.Name = "NavigationRail"
rail.AnchorPoint = Vector2.new(0, 0.5)
rail.Position = UDim2.new(0, 14, 0.48, 0)
rail.Size = UDim2.fromOffset(126, 248)
rail.BackgroundTransparency = 1
rail.Parent = screen

local menuToggle = Instance.new("TextButton")
menuToggle.Name = "ExploreToggle"
menuToggle.Size = UDim2.fromOffset(126, 48)
menuToggle.BackgroundColor3 = C.Panel
menuToggle.Text = "Explore"
menuToggle.TextColor3 = C.Cream
menuToggle.Font = Enum.Font.Garamond
menuToggle.TextSize = 19
menuToggle.Visible = false
menuToggle.Parent = rail
Ui.Surface(menuToggle, false)
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 12)
toggleCorner.Parent = menuToggle

local buttons: { TextButton } = {}
local expanded = false
local compact = false
local preview: Frame? = nil
local settingsPanel: Frame? = nil
local blockers: { [GuiObject]: RBXScriptConnection } = {}
local function focus(object: GuiObject?)
	if object and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = object
	end
end
local modalNames: { [string]: boolean } = {
	MarketModal = true, ShowcaseModal = true, FishBookModal = true, DailyTasksModal = true,
	QuestDialogModal = true, CosmeticShopModal = true, RecordBoardModal = true,
	SeasonResetRecapModal = true, BoatDockModal = true, StoryDialogueModal = true, FleetPreview = true,
	LicensePopover = true, WorldStatusPopover = true, SetCoursePanel = true, NauticalSettings = true,
}

local function updateRail()
	local busy = false
	for object in pairs(blockers) do
		if object.Parent and object.Visible then
			busy = true
			break
		end
	end
	rail.Visible = not busy and Players.LocalPlayer:GetAttribute("PhotoModeActive") ~= true
	location.Visible = inWorld and rail.Visible
	playerGui:SetAttribute("NauticalModalOpen", busy)
	if busy then
		expanded = false
	end
	menuToggle.Visible = true
	menuToggle.Text = if compact then (if expanded then "Close" else "Explore") else (if expanded then "Less" else "More")
	for i, button in ipairs(buttons) do
		button.Visible = expanded or (not compact and i == 1)
		button.Position = if compact
			then UDim2.fromOffset(((i - 1) % 2) * 134, 54 + math.floor((i - 1) / 2) * 62)
			else UDim2.fromOffset(0, 54 + (i - 1) * 62)
	end
	rail.Position = UDim2.new(0, 14, if compact then 0.58 else 0.48, 0)
	rail.Size = UDim2.fromOffset(if compact and expanded then 260 else 126,
		if compact then (if expanded then 240 else 48) else (if expanded then 360 else 112))
end

local function closePreview()
	if preview then
		preview.Visible = false
	end
	updateRail()
	focus(menuToggle)
end

local function openSettings()
	if settingsPanel then
		settingsPanel.Visible = true
		updateRail()
		focus(settingsPanel:FindFirstChild("Close") :: GuiObject?)
		return
	end
	local panel = Instance.new("Frame")
	panel.Name = "NauticalSettings"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.86, 0, 0, 150)
	panel.Active = true
	panel.Parent = screen
	settingsPanel = panel
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(380, 150)
	bounds.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = panel
	Ui.Surface(panel, true)
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(16, 8)
	title.Size = UDim2.new(1, -70, 0, 40)
	title.Font = Enum.Font.Garamond
	title.TextSize = 23
	title.TextColor3 = C.Cream
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Interface Settings"
	title.Parent = panel
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 6)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = C.Deep
	close.TextColor3 = C.Cream
	close.TextSize = 20
	close.Text = "×"
	close.Parent = panel
	Ui.Button(close)
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 10)
	closeCorner.Parent = close
	close.Activated:Connect(function()
		panel.Visible = false
		updateRail()
		focus(menuToggle)
	end)
	local motion = Instance.new("TextButton")
	motion.Position = UDim2.fromOffset(14, 56)
	motion.Size = UDim2.new(1, -28, 0, 46)
	motion.BackgroundColor3 = C.Deep
	motion.TextColor3 = C.Cream
	motion.Font = Enum.Font.GothamMedium
	motion.TextSize = 15
	motion.Parent = panel
	Ui.Button(motion)
	local motionCorner = Instance.new("UICorner")
	motionCorner.CornerRadius = UDim.new(0, 10)
	motionCorner.Parent = motion
	local function refreshMotion()
		motion.Text = "Reduce HUD motion · " .. (if Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true then "On" else "Off")
	end
	refreshMotion()
	motion.Activated:Connect(function()
		Players.LocalPlayer:SetAttribute("NauticalReducedMotion", Players.LocalPlayer:GetAttribute("NauticalReducedMotion") ~= true)
		refreshMotion()
	end)
	local note = Instance.new("TextLabel")
	note.BackgroundTransparency = 1
	note.Position = UDim2.fromOffset(16, 106)
	note.Size = UDim2.new(1, -32, 0, 32)
	note.TextColor3 = C.Muted
	note.TextSize = 12
	note.Font = Enum.Font.Gotham
	note.Text = "Applies to catch and XP animations for this session."
	note.TextWrapped = true
	note.Parent = panel
	updateRail()
	focus(close)
end

local function fleetPreview()
	if preview then
		preview.Visible = true
		updateRail()
		focus(preview:FindFirstChild("Close") :: GuiObject?)
		return
	end
	local panel = Instance.new("Frame")
	panel.Name = "FleetPreview"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.86, 0, 0.76, 0)
	panel.Active = true
	panel.Parent = screen
	preview = panel
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(440, 400)
	bounds.Parent = panel
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 16)
	round.Parent = panel
	Ui.Surface(panel, true)
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 10)
	title.Size = UDim2.new(1, -74, 0, 30)
	title.Font = Enum.Font.Garamond
	title.TextSize = 23
	title.TextColor3 = C.Cream
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Fleet Guide"
	title.Parent = panel
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -10, 0, 8)
	close.Size = UDim2.fromOffset(44, 44)
	close.BackgroundColor3 = C.Deep
	close.TextColor3 = C.Cream
	close.Font = Enum.Font.GothamBold
	close.TextSize = 20
	close.Text = "×"
	close.Parent = panel
	Ui.Button(close)
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 10)
	closeCorner.Parent = close
	close.Activated:Connect(closePreview)
	local hint = Instance.new("TextLabel")
	hint.BackgroundTransparency = 1
	hint.Position = UDim2.fromOffset(18, 43)
	hint.Size = UDim2.new(1, -36, 0, 36)
	hint.Font = Enum.Font.Gotham
	hint.TextSize = 13
	hint.TextColor3 = C.Muted
	hint.TextWrapped = true
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Text = "Visit a boat dock to purchase, equip or launch a boat."
	hint.Parent = panel
	local list = Instance.new("ScrollingFrame")
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.Position = UDim2.fromOffset(14, 84)
	list.Size = UDim2.new(1, -28, 1, -98)
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = C.Brass
	list.Parent = panel
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = list
	for index, id in ipairs(BoatConfig.Order) do
		local spec = BoatConfig.Get(id)
		if spec then
			local card = Instance.new("Frame")
			card.Name = "FleetCard_" .. id
			card.LayoutOrder = index
			card.Size = UDim2.new(1, -8, 0, 60)
			card.BackgroundColor3 = C.Deep
			card.Parent = list
			local cardCorner = Instance.new("UICorner")
			cardCorner.CornerRadius = UDim.new(0, 10)
			cardCorner.Parent = card
			Art.Draw(card, "Boat", UDim2.fromOffset(4, 4), Vector2.new(48, 50))
			local name = Instance.new("TextLabel")
			name.BackgroundTransparency = 1
			name.Position = UDim2.fromOffset(56, 6)
			name.Size = UDim2.new(1, -66, 0, 24)
			name.Font = Enum.Font.GothamBold
			name.TextSize = 15
			name.TextColor3 = C.Cream
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Text = spec.DisplayName
			name.Parent = card
			local details = Instance.new("TextLabel")
			details.BackgroundTransparency = 1
			details.Position = UDim2.fromOffset(56, 30)
			details.Size = UDim2.new(1, -66, 0, 20)
			details.Font = Enum.Font.GothamMedium
			details.TextSize = 12
			details.TextColor3 = C.Muted
			details.TextXAlignment = Enum.TextXAlignment.Left
			details.Text = string.format("%d seats · %d speed", spec.SeatCount, spec.TopSpeed)
			details.Parent = card
		end
	end
	updateRail()
	focus(close)
end

local actions: { { label: string, icon: Ui.Icon, run: () -> () } } = {
	{ label = "Fish Book", icon = "Book", run = function() FishBook.OpenModal() end },
	{ label = "Nets", icon = "Net", run = function() Market.OpenNetQuickSwitcher() end },
	{ label = "Boats", icon = "Boat", run = fleetPreview },
	{ label = "Tasks", icon = "Tasks", run = function() Tasks.OpenModal() end },
	{ label = "Settings", icon = "Settings", run = openSettings },
}
for _, action in ipairs(actions) do
	local button = Instance.new("TextButton")
	button.Name = action.label .. "Shortcut"
	button.Size = UDim2.fromOffset(126, 54)
	button.Text = ""
	button.AutoButtonColor = true
	button.Parent = rail
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = button
	Ui.Surface(button, false)
	Art.Feedback(button)
	local artKind: Art.Kind = if action.icon == "Book" then "Book" elseif action.icon == "Net" then "Net"
		elseif action.icon == "Boat" then "Boat" elseif action.icon == "Tasks" then "Tasks" else "Settings"
	Art.Draw(button, artKind, UDim2.new(0, 3, 0.5, -24), Vector2.new(50, 48))
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(54, 0)
	label.Size = UDim2.new(1, -58, 1, 0)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = C.Cream
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = action.label
	label.Parent = button
	table.insert(buttons, button)
	button.Activated:Connect(function()
		expanded = false
		updateRail()
		action.run()
		updateRail()
	end)
end

menuToggle.Activated:Connect(function()
	expanded = not expanded
	updateRail()
	if expanded and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = buttons[if compact then 1 else 2]
	end
end)
Art.Feedback(menuToggle)

local function watch(item: Instance)
	if not item:IsA("GuiObject") then
		return
	end
	if modalNames[item.Name] and not blockers[item] then
		blockers[item] = item:GetPropertyChangedSignal("Visible"):Connect(updateRail)
		item.AncestryChanged:Connect(function(_, parent)
			if not parent then
				local connection = blockers[item]
				if connection then
					connection:Disconnect()
					blockers[item] = nil
				end
				updateRail()
			end
		end)
		updateRail()
	elseif item.Name == "FishBookPill" or item.Name == "DailyTasksPill" then
		-- The rail replaces these two shortcuts. Keyboard shortcuts remain available.
		item.Visible = false
		item:GetPropertyChangedSignal("Visible"):Connect(function()
			if item.Visible then item.Visible = false end
		end)
	end
end
for _, item in ipairs(playerGui:GetDescendants()) do
	watch(item)
end
playerGui.DescendantAdded:Connect(function(item)
	if item:IsA("GuiObject") and (modalNames[item.Name] or item.Name == "FishBookPill" or item.Name == "DailyTasksPill") then
		task.defer(watch, item)
	end
end)

local cameraConnection: RBXScriptConnection? = nil
local function refreshLayout()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
	compact = UserInputService.PreferredInput == Enum.PreferredInput.Touch or viewport.X < 800 or viewport.Y < 500
	if not compact then
		expanded = false
	end
	updateRail()
end
local function bindCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
	end
	local camera = workspace.CurrentCamera
	cameraConnection = if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(refreshLayout) else nil
	refreshLayout()
end
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refreshLayout)
Players.LocalPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateRail)
UserInputService.InputBegan:Connect(function(input, processed)
	if (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) and settingsPanel and settingsPanel.Visible then
		settingsPanel.Visible = false
		updateRail()
		focus(menuToggle)
	elseif input.KeyCode == Enum.KeyCode.Escape and preview and preview.Visible then
		closePreview()
	elseif not processed and input.KeyCode == Enum.KeyCode.ButtonB and preview and preview.Visible then
		closePreview()
	end
end)
bindCamera()

-- Sample the shared zone map at a low frequency and update only when the zone changes.
local lastZone: string? = nil
local lastTopInset = -1
task.spawn(function()
	while screen.Parent do
		-- Core UI can finish initializing after this LocalScript starts.
		local inset = GuiService:GetGuiInset()
		if inset.Y ~= lastTopInset then
			lastTopInset = inset.Y
			location.Position = UDim2.fromOffset(18, 64 + inset.Y)
		end
		local character = Players.LocalPlayer.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		local valid = root ~= nil and root:IsA("BasePart")
		local zone: string? = nil
		if valid and root and root:IsA("BasePart") and ZoneMapConfig.IsWithinWorldBounds(root.Position.X, root.Position.Z) then
			zone = ZoneMapConfig.GetZoneAtPosition(root.Position.X, root.Position.Z)
		end
		if zone ~= lastZone then
			lastZone = zone
			local spec = if zone then ZoneMapConfig.GetZoneSpec(zone) else nil
			inWorld = spec ~= nil
			locationLabel.Text = if spec then spec.DisplayName else ""
			locationIcon:Destroy()
			local icon: Ui.Icon = if zone == "SunnyIsland" then "Sun" elseif zone == "LanternHarbor" then "Boat"
				elseif zone == "Driftshore" then "Fish" elseif zone == "Bluewide" then "Net" else "Star"
			locationIcon = Ui.Icon(location, icon, UDim2.fromOffset(7, 6), 36)
			updateRail()
		end
		task.wait(0.5)
	end
end)
