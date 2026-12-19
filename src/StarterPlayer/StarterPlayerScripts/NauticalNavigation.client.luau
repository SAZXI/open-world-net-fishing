--!strict
-- Illustrated shortcuts to the existing screens. Dock transactions remain in the dock UI.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Ui = require(script.Parent:WaitForChild("NauticalUi"))
local Art = require(script.Parent:WaitForChild("HarborIllustration"))
local Glyphs = require(script.Parent:WaitForChild("HudGlyphs"))
local Motion = require(script.Parent:WaitForChild("HudMotion"))
local FieldPanels = require(script.Parent:WaitForChild("HudFieldPanels"))
local economy = script.Parent:WaitForChild("Economy")
local FishBook = require(economy:WaitForChild("FishBookUiController"))
local Tasks = require(economy:WaitForChild("DailyTasksUiController"))
local Market = require(economy:WaitForChild("EconomyUiController"))
local Cosmetics = require(economy:WaitForChild("CosmeticShopUiController"))
local Photo = require(economy:WaitForChild("PhotoModeController"))
local License = require(economy:WaitForChild("LicenseUiController"))
local WorldStatus = require(script.Parent:WaitForChild("World"):WaitForChild("WorldStatusUiController"))
local NetInput = require(script.Parent:WaitForChild("NetCasting"):WaitForChild("NetInputController"))
local EconomyState = require(economy:WaitForChild("EconomyStateStore"))
local Boats = require(script.Parent:WaitForChild("Boats"):WaitForChild("BoatUiController"))
local BoatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoatConfig"))
local ZoneMapConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ZoneMapConfig"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local C = Ui.Colors

local screen = Instance.new("ScreenGui")
screen.Name = "NauticalNavigation"
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
screen.DisplayOrder = 16
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local location = Instance.new("Frame")
location.Name = "LocationBanner"
location.Position = UDim2.fromOffset(70, 8)
location.Size = UDim2.fromOffset(210, 46)
location.Visible = false
location.Parent = screen
local locationCorner = Instance.new("UICorner")
locationCorner.CornerRadius = UDim.new(0, 12)
locationCorner.Parent = location
Ui.Surface(location, false)
Glyphs.Draw(location, "Pin", UDim2.fromOffset(9, 8), 30)
local locationLabel = Instance.new("TextLabel")
locationLabel.BackgroundTransparency = 1
locationLabel.Position = UDim2.fromOffset(46, 0)
locationLabel.Size = UDim2.new(1, -54, 1, 0)
locationLabel.FontFace = Ui.Fonts.Display
locationLabel.TextSize = 18
locationLabel.TextColor3 = C.Cream
locationLabel.TextXAlignment = Enum.TextXAlignment.Left
locationLabel.TextTruncate = Enum.TextTruncate.AtEnd
locationLabel.Parent = location
local inWorld = false

local currency = Instance.new("Frame")
currency.Name = "CurrencyReadout"
currency.AnchorPoint = Vector2.new(1, 0)
currency.Position = UDim2.new(1, -14, 0, 8)
currency.Size = UDim2.fromOffset(148, 46)
currency.Parent = screen
local currencyCorner = Instance.new("UICorner")
currencyCorner.CornerRadius = UDim.new(0, 12)
currencyCorner.Parent = currency
Ui.Surface(currency, false)
Glyphs.Draw(currency, "Coin", UDim2.fromOffset(9, 8), 30)
local currencyLabel = Instance.new("TextLabel")
currencyLabel.BackgroundTransparency = 1
currencyLabel.Position = UDim2.fromOffset(45, 0)
currencyLabel.Size = UDim2.new(1, -54, 1, 0)
currencyLabel.FontFace = Ui.Fonts.Strong
currencyLabel.TextSize = 20
currencyLabel.TextColor3 = C.Cream
currencyLabel.TextXAlignment = Enum.TextXAlignment.Right
currencyLabel.TextTruncate = Enum.TextTruncate.AtEnd
currencyLabel.Parent = currency
local function formatCoins(amount: number): string
	local text = tostring(math.floor(math.max(0, amount)))
	return (text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
EconomyState.Subscribe(function(state)
	currencyLabel.Text = formatCoins(state.coins)
end)

local rail = Instance.new("Frame")
rail.Name = "NavigationRail"
rail.AnchorPoint = Vector2.zero
rail.Position = UDim2.fromOffset(14, 72)
rail.Size = UDim2.fromOffset(50, 166)
rail.BackgroundTransparency = 1
rail.Parent = screen

local menuToggle = Instance.new("TextButton")
menuToggle.Name = "ExploreToggle"
menuToggle.Size = UDim2.fromOffset(48, 46)
menuToggle.BackgroundColor3 = C.Panel
menuToggle.Text = ""
menuToggle.TextColor3 = C.Cream
menuToggle.FontFace = Ui.Fonts.Display
menuToggle.TextSize = 19
menuToggle.Visible = false
menuToggle.Parent = screen
menuToggle.Position = UDim2.fromOffset(14, 8)
Ui.Surface(menuToggle, false)
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 12)
toggleCorner.Parent = menuToggle
Glyphs.Draw(menuToggle, "Menu", UDim2.fromOffset(11, 9), 28)
Motion.Button(menuToggle)

local buttons: { TextButton } = {}
local expanded = false
local compact = false
local compactPanel = Instance.new("Frame")
compactPanel.Name = "CompactExplore"
compactPanel.AnchorPoint = Vector2.new(0.5, 0.5)
compactPanel.Position = UDim2.fromScale(0.5, 0.5)
compactPanel.Size = UDim2.fromScale(0.88, 0.82)
compactPanel.BackgroundColor3 = C.Panel
compactPanel.Active = true
compactPanel.Visible = false
compactPanel.Parent = screen
local panelBounds = Instance.new("UISizeConstraint")
panelBounds.MaxSize = Vector2.new(390, 340)
panelBounds.Parent = compactPanel
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 16)
panelCorner.Parent = compactPanel
Ui.Surface(compactPanel, true)
local panelTitle = Instance.new("TextLabel")
panelTitle.BackgroundTransparency = 1
panelTitle.Position = UDim2.fromOffset(16, 4)
panelTitle.Size = UDim2.new(1, -70, 0, 44)
panelTitle.FontFace = Ui.Fonts.Display
panelTitle.TextSize = 22
panelTitle.TextColor3 = C.Cream
panelTitle.TextXAlignment = Enum.TextXAlignment.Left
panelTitle.Text = "Explore"
panelTitle.Parent = compactPanel
local panelClose = Instance.new("TextButton")
panelClose.Name = "Close"
panelClose.AnchorPoint = Vector2.new(1, 0)
panelClose.Position = UDim2.new(1, -8, 0, 4)
panelClose.Size = UDim2.fromOffset(44, 44)
panelClose.BackgroundColor3 = C.Deep
panelClose.TextColor3 = C.Cream
panelClose.TextSize = 22
panelClose.Text = ""
panelClose.Parent = compactPanel
Ui.Button(panelClose)
Glyphs.Draw(panelClose, "Close", UDim2.fromOffset(11, 11), 22)
Motion.Button(panelClose)
local closeRound = Instance.new("UICorner")
closeRound.CornerRadius = UDim.new(0, 10)
closeRound.Parent = panelClose
local compactList = Instance.new("ScrollingFrame")
compactList.Name = "Shortcuts"
compactList.BackgroundTransparency = 1
compactList.BorderSizePixel = 0
compactList.Position = UDim2.fromOffset(12, 54)
compactList.Size = UDim2.new(1, -24, 1, -66)
compactList.CanvasSize = UDim2.new()
compactList.AutomaticCanvasSize = Enum.AutomaticSize.Y
compactList.ScrollBarThickness = 4
compactList.ScrollBarImageColor3 = C.Brass
compactList.Parent = compactPanel
local preview: Frame? = nil
local settingsPanel: Frame? = nil
local blockers: { [GuiObject]: RBXScriptConnection } = {}
local compactShortcuts: { [GuiObject]: boolean } = {}
local function updateShortcuts()
	for item, wasVisible in pairs(compactShortcuts) do
		if item.Parent then
			item.Visible = false
		end
	end
end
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
	HudBagPanel = true, HudMapPanel = true, SeasonRankModal = true,
}

local function updateRail()
	local busy = false
	for object in pairs(blockers) do
		if object.Parent and object.Visible then
			busy = true
			break
		end
	end
	local available = not busy and Players.LocalPlayer:GetAttribute("PhotoModeActive") ~= true
	rail.Visible = available and not compact and not expanded
	menuToggle.Visible = available
	currency.Visible = available
	Motion.SetOpen(compactPanel, available and expanded)
	location.Visible = inWorld and available
	playerGui:SetAttribute("NauticalModalOpen", busy or (available and expanded))
	if busy then
		expanded = false
	end
	menuToggle.BackgroundColor3 = if expanded then C.Deep:Lerp(C.Sea, 0.22) else C.Panel
	for i, button in ipairs(buttons) do
		button.Size = UDim2.new(0.5, -5, 0, 48)
		button.Position = UDim2.new(if (i - 1) % 2 == 0 then 0 else 0.5,
			if (i - 1) % 2 == 0 then 0 else 4, 0, math.floor((i - 1) / 2) * 56)
	end
	compactList.CanvasSize = UDim2.fromOffset(0, math.ceil(#buttons / 2) * 56)
end

panelClose.Activated:Connect(function()
	expanded = false
	updateRail()
	focus(menuToggle)
end)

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
	title.FontFace = Ui.Fonts.Display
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
	motion.FontFace = Ui.Fonts.Text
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
	note.FontFace = Ui.Fonts.Text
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
	title.FontFace = Ui.Fonts.Display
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
	close.FontFace = Ui.Fonts.Strong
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
	hint.FontFace = Ui.Fonts.Text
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
			name.FontFace = Ui.Fonts.Strong
			name.TextSize = 15
			name.TextColor3 = C.Cream
			name.TextXAlignment = Enum.TextXAlignment.Left
			name.Text = spec.DisplayName
			name.Parent = card
			local details = Instance.new("TextLabel")
			details.BackgroundTransparency = 1
			details.Position = UDim2.fromOffset(56, 30)
			details.Size = UDim2.new(1, -66, 0, 20)
			details.FontFace = Ui.Fonts.Text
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

local actions: { { label: string, icon: Art.Kind, run: () -> (), compactOnly: boolean? } } = {
	{ label = "Boats", icon = "Boat", run = fleetPreview },
	{ label = "Fish Bag", icon = "Book", run = function() FieldPanels.OpenBag(screen) end },
	{ label = "World Map", icon = "Boat", run = function() FieldPanels.OpenMap(screen) end },
	{ label = "Fish Book", icon = "Book", run = function() FishBook.OpenModal() end },
	{ label = "Nets", icon = "Net", run = function() Market.OpenNetQuickSwitcher() end },
	{ label = "Auto Net", icon = "Net", run = NetInput.RequestToggleAutoCast },
	{ label = "Tasks", icon = "Tasks", run = function() Tasks.OpenModal() end },
	{ label = "Settings", icon = "Settings", run = openSettings },
	{ label = "Cosmetics", icon = "Shop", compactOnly = true, run = function() Cosmetics.OpenModal(nil) end },
	{ label = "Photo", icon = "Camera", compactOnly = true, run = Photo.Enter },
	{ label = "Sell", icon = "Coin", compactOnly = true, run = function() Boats.TeleportToShop("Sell") end },
	{ label = "Gear", icon = "Gear", compactOnly = true, run = function() Boats.TeleportToShop("Gear") end },
	{ label = "License", icon = "Settings", run = License.OpenPopover },
	{ label = "World", icon = "Boat", run = WorldStatus.OpenPopover },
}
local function glyphFor(label: string): Glyphs.Kind
	if label == "Fish Bag" then return "Bag" end
	if label == "World Map" then return "Map" end
	if label == "Fish Book" then return "Book" end
	if label == "Nets" or label == "Auto Net" then return "Net" end
	if label == "Boats" then return "Boat" end
	if label == "Tasks" then return "Tasks" end
	if label == "Cosmetics" then return "Shop" end
	if label == "Photo" then return "Camera" end
	if label == "Sell" then return "Coin" end
	if label == "Gear" then return "Gear" end
	if label == "License" then return "Bag" end
	if label == "World" then return "Wave" end
	return "Settings"
end
for index, action in ipairs(actions) do
	local button = Instance.new("TextButton")
	button.Name = action.label .. "Shortcut"
	button:SetAttribute("CompactOnly", action.compactOnly == true)
	button.Size = UDim2.fromOffset(126, 54)
	button.Text = ""
	button.AutoButtonColor = true
	button.Parent = compactList
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 12)
	round.Parent = button
	Ui.Surface(button, false)
	Motion.Button(button)
	Glyphs.Draw(button, glyphFor(action.label), UDim2.new(0, 8, 0.5, -15), 30)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(43, 0)
	label.Size = UDim2.new(1, -47, 1, 0)
	label.FontFace = Ui.Fonts.Text
	label.TextSize = 15
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextColor3 = C.Cream
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = action.label
	label.Parent = button
	if action.label == "Auto Net" then
		local function updateAutoLabel()
			label.Text = if playerGui:GetAttribute("NauticalAutoNetEnabled") == true then "Auto Net · On" else "Auto Net · Off"
		end
		playerGui:GetAttributeChangedSignal("NauticalAutoNetEnabled"):Connect(updateAutoLabel)
		updateAutoLabel()
	end
	table.insert(buttons, button)
	button.Activated:Connect(function()
		expanded = false
		updateRail()
		action.run()
		updateRail()
	end)
	if index <= 3 then
		local shortcut = Instance.new("TextButton")
		shortcut.Name = action.label .. "Rail"
		shortcut.Text = ""
		shortcut.Size = UDim2.fromOffset(50, 50)
		shortcut.Position = UDim2.fromOffset(0, (index - 1) * 58)
		shortcut.Parent = rail
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 11)
		corner.Parent = shortcut
		Ui.Surface(shortcut, false)
		Glyphs.Draw(shortcut, glyphFor(action.label), UDim2.fromOffset(9, 9), 32)
		Motion.Button(shortcut)
		local tip = Instance.new("TextLabel")
		tip.Name = "ShortcutLabel"
		tip.Position = UDim2.fromOffset(57, 5)
		tip.Size = UDim2.fromOffset(100, 40)
		tip.BackgroundColor3 = C.Deep
		tip.TextColor3 = C.Cream
		tip.FontFace = Ui.Fonts.Text
		tip.TextSize = 14
		tip.Text = action.label
		tip.Visible = false
		tip.ZIndex = 5
		tip.Parent = shortcut
		local tipCorner = Instance.new("UICorner")
		tipCorner.CornerRadius = UDim.new(0, 8)
		tipCorner.Parent = tip
		shortcut.MouseEnter:Connect(function() tip.Visible = true end)
		shortcut.MouseLeave:Connect(function() tip.Visible = false end)
		shortcut.SelectionGained:Connect(function() tip.Visible = true end)
		shortcut.SelectionLost:Connect(function() tip.Visible = false end)
		shortcut.Activated:Connect(function() tip.Visible = false; action.run() end)
	end
end

menuToggle.Activated:Connect(function()
	expanded = not expanded
	if expanded then compactList.CanvasPosition = Vector2.zero end
	updateRail()
	if expanded and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = buttons[1]
	end
end)

local function watchShortcut(item: GuiObject)
	if compactShortcuts[item] ~= nil then return end
	compactShortcuts[item] = item.Visible
	item:GetPropertyChangedSignal("Visible"):Connect(function()
		if item.Visible then item.Visible = false end
	end)
	item.Destroying:Connect(function() compactShortcuts[item] = nil end)
	item.Visible = false
end

local replaced: { [string]: boolean } = {
	ShopPill = true, PhotoPill = true, ShopTeleportCluster = true, LicensePill = true,
	CoinPill = true, FishBookPill = true, DailyTasksPill = true,
}

local function watch(item: Instance)
	if not item:IsA("GuiObject") then
		return
	end
	if replaced[item.Name] then
		watchShortcut(item)
	elseif modalNames[item.Name] and not blockers[item] then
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
	end
end
for _, item in ipairs(playerGui:GetDescendants()) do
	watch(item)
end
playerGui.DescendantAdded:Connect(function(item)
	if item:IsA("GuiObject") and (modalNames[item.Name] or replaced[item.Name]) then
		task.defer(watch, item)
	end
end)

local cameraConnection: RBXScriptConnection? = nil
local function refreshLayout()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
	compact = UserInputService.PreferredInput == Enum.PreferredInput.Touch or viewport.X < 800 or viewport.Y < 500
	location.Position = if compact then UDim2.fromOffset(14, 62) else UDim2.fromOffset(70, 8)
	local rankWidth = math.clamp(math.floor(viewport.X * 0.42), 124, 160)
	location.Size = UDim2.fromOffset(if compact then math.max(90, math.min(210, viewport.X - rankWidth - 36)) else 210, 46)
	locationLabel.TextSize = if compact then 15 else 18
	currency.Size = UDim2.fromOffset(if compact then 132 else 148, 46)
	if not compact then
		expanded = false
	end
	updateShortcuts()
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
	if (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) and compactPanel.Visible then
		expanded = false
		updateRail()
		focus(menuToggle)
	elseif (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) and FieldPanels.Close() then
		focus(menuToggle)
	elseif (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) and settingsPanel and settingsPanel.Visible then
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
			updateRail()
		end
		task.wait(0.5)
	end
end)
