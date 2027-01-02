--!strict
-- Illustrated shortcuts to the existing screens. Dock transactions remain in the dock UI.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local Ui = require(script.Parent:WaitForChild("NauticalUi"))
local Art = require(script.Parent:WaitForChild("HarborIllustration"))
local Glyphs = require(script.Parent:WaitForChild("HudGlyphs"))
local Motion = require(script.Parent:WaitForChild("HudMotion"))
local ModalInput = require(script.Parent:WaitForChild("NauticalModalInput"))
local FieldPanels = require(script.Parent:WaitForChild("HudFieldPanels"))
local economy = script.Parent:WaitForChild("Economy")
local FishBook = require(economy:WaitForChild("FishBookUiController"))
local Tasks = require(economy:WaitForChild("DailyTasksUiController"))
local Market = require(economy:WaitForChild("EconomyUiController"))
local Cosmetics = require(economy:WaitForChild("CosmeticShopUiController"))
local Photo = require(economy:WaitForChild("PhotoModeController"))
local License = require(economy:WaitForChild("LicenseUiController"))
local Records = require(economy:WaitForChild("RecordBoardUiController"))
local NetConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("NetConfig"))
local WorldStatus = require(script.Parent:WaitForChild("World"):WaitForChild("WorldStatusUiController"))
local NetInput = require(script.Parent:WaitForChild("NetCasting"):WaitForChild("NetInputController"))
local EconomyState = require(economy:WaitForChild("EconomyStateStore"))
local ShopTheme = require(economy:WaitForChild("ShopTheme"))
local Boats = require(script.Parent:WaitForChild("Boats"):WaitForChild("BoatUiController"))
local BoatConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("BoatConfig"))
local ZoneMapConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("ZoneMapConfig"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local C = Ui.Colors
local HC = ShopTheme.Colors
local Harbor = require(script.Parent:WaitForChild("HarborSignal"))
ShopTheme.Start(playerGui)

local function deckEdge(target: GuiObject)
	target.BorderSizePixel = 0
	local stroke = Instance.new("UIStroke")
	stroke.Name = "DeckEdge"
	stroke.Color = HC.Edge
	stroke.Transparency = 0.65
	stroke.Thickness = 1
	stroke.Parent = target
end

local screen = Instance.new("ScreenGui")
screen.Name = "NauticalNavigation"
screen.ResetOnSpawn = false
screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
screen.DisplayOrder = 16
screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screen.Parent = playerGui

local location = Instance.new("TextButton")
location.Text = ""
location.Name = "LocationBanner"
location.Position = UDim2.fromOffset(70, 8)
location.Size = UDim2.fromOffset(210, 46)
location.Visible = false
location.Parent = screen
local locationCorner = Instance.new("UICorner")
locationCorner.CornerRadius = UDim.new(0, 12)
locationCorner.Parent = location
location.BackgroundColor3 = Harbor.Colors.Panel
location.BackgroundTransparency = 0.04
deckEdge(location)
local locationMark = Instance.new("Frame")
locationMark.Name = "IslandMark"
locationMark.Position = UDim2.fromOffset(10, 16)
locationMark.Size = UDim2.fromOffset(8, 8)
locationMark.BackgroundColor3 = Harbor.Colors.Sea
locationMark.BorderSizePixel = 0
locationMark.Parent = location
local markRound = Instance.new("UICorner")
markRound.CornerRadius = UDim.new(1, 0)
markRound.Parent = locationMark
location.Activated:Connect(WorldStatus.OpenPopover)
local locationLabel = Instance.new("TextLabel")
locationLabel.BackgroundTransparency = 1
locationLabel.Position = UDim2.fromOffset(25, 6)
locationLabel.Size = UDim2.new(1, -31, 0, 18)
locationLabel.FontFace = Ui.Fonts.Strong
locationLabel.TextSize = 18
locationLabel.TextColor3 = C.Cream
locationLabel.TextXAlignment = Enum.TextXAlignment.Left
locationLabel.TextTruncate = Enum.TextTruncate.AtEnd
locationLabel.Parent = location
local locationWeather = Instance.new("TextLabel")
locationWeather.Name = "WeatherAndTide"
locationWeather.Position = UDim2.fromOffset(25, 25)
locationWeather.Size = UDim2.new(1, -31, 0, 14)
locationWeather.BackgroundTransparency = 1
locationWeather.Font = Enum.Font.GothamMedium
locationWeather.TextColor3 = Harbor.Colors.Muted
locationWeather.TextXAlignment = Enum.TextXAlignment.Left
locationWeather.TextTruncate = Enum.TextTruncate.AtEnd
locationWeather.TextSize = 10
locationWeather.Parent = location
local function refreshLocationWeather()
	local label = playerGui:GetAttribute("HarborWeatherAndTide")
	locationWeather.Text = if typeof(label) == "string" then label else ""
end
playerGui:GetAttributeChangedSignal("HarborWeatherAndTide"):Connect(refreshLocationWeather)
refreshLocationWeather()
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
currency.BackgroundColor3 = HC.Wallet
currency.BackgroundTransparency = 0.08
deckEdge(currency)
ShopTheme.Tag(currency, ShopTheme.Tags.Wallet)
local currencyLabel = Instance.new("TextLabel")
currencyLabel.BackgroundTransparency = 1
currencyLabel.Position = UDim2.fromOffset(12, 0)
currencyLabel.Size = UDim2.new(1, -48, 1, 0)
currencyLabel.FontFace = Ui.Fonts.Strong
currencyLabel.TextSize = 15
currencyLabel.TextColor3 = Harbor.Colors.Gold
currencyLabel.TextXAlignment = Enum.TextXAlignment.Left
currencyLabel.TextScaled = true
local walletTextLimit = Instance.new("UITextSizeConstraint")
walletTextLimit.MaxTextSize = 15
walletTextLimit.MinTextSize = 10
walletTextLimit.Parent = currencyLabel
currencyLabel.Parent = currency
local levelLabel = Instance.new("TextLabel")
levelLabel.Name = "WalletLicense"
levelLabel.BackgroundTransparency = 1
levelLabel.Position = UDim2.new(1, -44, 0, 0)
levelLabel.Size = UDim2.fromOffset(36, 45)
levelLabel.Font = Enum.Font.GothamBold
levelLabel.TextSize = 9
levelLabel.TextColor3 = HC.Muted
levelLabel.TextXAlignment = Enum.TextXAlignment.Right
levelLabel.Parent = currency
local function refreshWalletLevel()
	local level = Players.LocalPlayer:GetAttribute("LicenseLevel")
	levelLabel.Text = if typeof(level) == "number" and level > 0 then "LV " .. tostring(math.floor(level)) else "COINS"
end
Players.LocalPlayer:GetAttributeChangedSignal("LicenseLevel"):Connect(refreshWalletLevel)
refreshWalletLevel()

local function formatCoins(amount: number): string
	local text = tostring(math.floor(math.max(0, amount)))
	return (text:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end
EconomyState.Subscribe(function(state)
	currencyLabel.Text = formatCoins(state.coins) .. " C"
end)

local mobileQuick = Instance.new("Frame")
mobileQuick.Name = "HarborSignalTouchShortcuts"
mobileQuick.Position = UDim2.fromOffset(14, 58)
mobileQuick.Size = UDim2.fromOffset(123, 44)
mobileQuick.BackgroundTransparency = 1
mobileQuick.Visible = false
mobileQuick.Parent = screen
local showTouchQuick = false

local rail = Instance.new("Frame")
local railButtons: {TextButton} = {}
rail.Name = "NavigationRail"
rail.AnchorPoint = Vector2.new(0.5, 1)
rail.Position = UDim2.new(0.5, 0, 1, -12)
rail.Size = UDim2.fromOffset(285, 49)
rail.BackgroundColor3 = Harbor.Colors.Panel
rail.BackgroundTransparency = 0.05
deckEdge(rail)
rail.Parent = screen
rail.BorderSizePixel = 0
local railCorner = Instance.new("UICorner")
railCorner.CornerRadius = UDim.new(0, 17)
railCorner.Parent = rail

local compass = Instance.new("Frame")
compass.Name = "BearingStrip"
compass.AnchorPoint = Vector2.new(0.5, 0)
compass.Position = UDim2.new(0.5, 0, 0, 8)
compass.Size = UDim2.fromOffset(166, 30)
compass.BackgroundColor3 = HC.Panel
compass.BackgroundTransparency = 0.20
compass.Visible = false
compass.Parent = screen
deckEdge(compass)
ShopTheme.Tag(compass, ShopTheme.Tags.Panel)
local compassCorner = Instance.new("UICorner")
compassCorner.CornerRadius = UDim.new(0, 11)
compassCorner.Parent = compass
local compassLabels: { TextLabel } = {}
for i = 1, 3 do
	local cell = Instance.new("TextLabel")
	cell.Name = if i == 2 then "Bearing" else "AdjacentHeading"
	cell.BackgroundTransparency = 1
	cell.Position = UDim2.fromScale((i - 1) / 3, 0)
	cell.Size = UDim2.fromScale(1 / 3, 1)
	cell.Font = Enum.Font.GothamBold
	cell.TextSize = if i == 2 then 13 else 10
	cell.TextColor3 = if i == 2 then HC.Gold else HC.Muted
	cell.Text = ""
	cell.Parent = compass
	compassLabels[i] = cell
end
local directions = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
local headingClock = 0
local headingConnection = RunService.Heartbeat:Connect(function(dt)
	if not compass.Visible then return end
	headingClock += dt
	if headingClock < 0.12 then return end
	headingClock = 0
	local current = workspace.CurrentCamera
	if not current then return end
	local aim = current.CFrame.LookVector
	if aim.X * aim.X + aim.Z * aim.Z < 0.001 then return end
	local bearing = math.deg(math.atan2(aim.X, -aim.Z)) % 360
	local index = math.floor((bearing + 22.5) / 45) % 8
	compassLabels[1].Text = directions[(index - 1) % 8 + 1]
	compassLabels[2].Text = string.format("%s %03d°", directions[index + 1], math.round(bearing) % 360)
	compassLabels[3].Text = directions[(index + 1) % 8 + 1]
end)
screen.Destroying:Connect(function() headingConnection:Disconnect() end)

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
menuToggle:SetAttribute("HarborSignalStyled", true)
deckEdge(menuToggle)
local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 12)
toggleCorner.Parent = menuToggle
local exploreIcon = Glyphs.Draw(menuToggle, "HarborMap", UDim2.fromOffset(11, 9), 26)
local exploreIconScale = Instance.new("UIScale")
exploreIconScale.Parent = exploreIcon
local exploreLabel = Instance.new("TextLabel")
exploreLabel.Name = "TouchExploreLabel"
exploreLabel.BackgroundTransparency = 1
exploreLabel.Position = UDim2.fromOffset(29, 0)
exploreLabel.Size = UDim2.new(1, -31, 1, 0)
exploreLabel.FontFace = Ui.Fonts.Strong
exploreLabel.TextColor3 = Harbor.Colors.Shell
exploreLabel.TextSize = 11
exploreLabel.Text = "Explore"
exploreLabel.TextXAlignment = Enum.TextXAlignment.Left
exploreLabel.Visible = false
exploreLabel.Parent = menuToggle
Motion.Button(menuToggle)

local buttons: { TextButton } = {}
local expanded = false
local compact = false
local useLeftRail = false
local leftRailTwoCol = false
local showWideCompass = false
local compactTouchModes = false
local modeStatus = Instance.new("TextLabel")
modeStatus.Name = "FishingModeStatus"
modeStatus.Position = UDim2.fromOffset(14, 102)
modeStatus.Size = UDim2.fromOffset(192, 20)
modeStatus.BackgroundTransparency = 1
modeStatus.FontFace = Ui.Fonts.Text
modeStatus.TextSize = 13
modeStatus.TextColor3 = C.Cream
modeStatus.TextXAlignment = Enum.TextXAlignment.Left
modeStatus.Visible = false
modeStatus.Parent = screen

local function updateModeStatus()
	local auto = playerGui:GetAttribute("NauticalAutoNetEnabled") == true
	local challenge = playerGui:GetAttribute("NauticalChallengeSelected") == true
	local eventOverlay = playerGui:GetAttribute("TideSignalBannerVisible") == true
		or playerGui:GetAttribute("HarborWorldStatusPillVisible") == true
	modeStatus.Text = string.format("Auto %s · Challenge %s", if auto then "On" else "Off", if challenge then "On" else "Off")
	modeStatus.Visible = compactTouchModes and menuToggle.Visible and not expanded and not eventOverlay
end
playerGui:GetAttributeChangedSignal("NauticalAutoNetEnabled"):Connect(updateModeStatus)
playerGui:GetAttributeChangedSignal("NauticalChallengeSelected"):Connect(updateModeStatus)
playerGui:GetAttributeChangedSignal("HarborWorldStatusPillVisible"):Connect(updateModeStatus)

local compactPanel = Instance.new("Frame")
compactPanel.Name = "CompactExplore"
compactPanel.AnchorPoint = Vector2.new(0.5, 0.5)
compactPanel.Position = UDim2.fromScale(0.5, 0.5)
compactPanel.Size = UDim2.new(1, -24, 1, -24)
compactPanel.BackgroundColor3 = Harbor.Colors.Panel
compactPanel:SetAttribute("HarborSignalStyled", true)
compactPanel.Active = true
compactPanel.Visible = false
compactPanel.Parent = screen
local panelBounds = Instance.new("UISizeConstraint")
panelBounds.MaxSize = Vector2.new(464, 550)
panelBounds.Parent = compactPanel
local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 16)
panelCorner.Parent = compactPanel
deckEdge(compactPanel)
local panelTitle = Instance.new("TextLabel")
panelTitle.BackgroundTransparency = 1
panelTitle.Position = UDim2.fromOffset(60, 7)
panelTitle.Size = UDim2.new(1, -122, 0, 26)
panelTitle.Font = Enum.Font.GothamBold
panelTitle.TextSize = 22
panelTitle.TextColor3 = Harbor.Colors.Shell
panelTitle.TextXAlignment = Enum.TextXAlignment.Left
panelTitle.Text = "Explore"
panelTitle.Parent = compactPanel
local exploreSubtitle = Instance.new("TextLabel")
exploreSubtitle.BackgroundTransparency = 1
exploreSubtitle.Position = UDim2.fromOffset(60, 34)
exploreSubtitle.Size = UDim2.new(1, -120, 0, 16)
exploreSubtitle.Font = Enum.Font.GothamMedium
exploreSubtitle.TextColor3 = Harbor.Colors.Muted
exploreSubtitle.TextSize = 11
exploreSubtitle.TextXAlignment = Enum.TextXAlignment.Left
exploreSubtitle.TextTruncate = Enum.TextTruncate.AtEnd
exploreSubtitle.Text = "Travel, fishing gear, and preferences"
exploreSubtitle.Parent = compactPanel
Glyphs.Tile(compactPanel, "HarborMap", UDim2.fromOffset(13, 9), 36)
local panelClose = Instance.new("TextButton")
panelClose.Name = "Close"
panelClose.AnchorPoint = Vector2.new(1, 0)
panelClose.Position = UDim2.new(1, -8, 0, 4)
panelClose.Size = UDim2.fromOffset(44, 44)
panelClose.BackgroundColor3 = Harbor.Colors.Raised
panelClose.TextColor3 = C.Cream
panelClose.TextSize = 22
panelClose.Text = ""
panelClose.Parent = compactPanel
panelClose.BorderSizePixel = 0
panelClose:SetAttribute("HarborSignalStyled", true)
Glyphs.Draw(panelClose, "Close", UDim2.fromOffset(11, 11), 22)
Motion.Button(panelClose)
local closeRound = Instance.new("UICorner")
closeRound.CornerRadius = UDim.new(0, 10)
closeRound.Parent = panelClose
local compactList = Instance.new("ScrollingFrame")
compactList.Name = "Shortcuts"
compactList.BackgroundTransparency = 1
compactList.BorderSizePixel = 0
compactList.Position = UDim2.fromOffset(13, 59)
compactList.Size = UDim2.new(1, -26, 1, -71)
compactList.CanvasSize = UDim2.new()
compactList.ScrollingDirection = Enum.ScrollingDirection.Y
compactList.ScrollBarThickness = 4
compactList.ScrollBarImageColor3 = Harbor.Colors.Edge
compactList.Parent = compactPanel
local exploreHeadings: { TextLabel } = {}
for group, title in ipairs({ "TRAVEL & WORLD", "FISHING", "PLAYER & SETTINGS" }) do
	local heading = Instance.new("TextLabel")
	heading.Name = "Section" .. group
	heading.BackgroundTransparency = 1
	heading.Font = Enum.Font.GothamBold
	heading.TextSize = 10
	heading.TextColor3 = Harbor.Colors.Sea
	heading.TextXAlignment = Enum.TextXAlignment.Left
	heading.Text = title
	heading.Parent = compactList
	exploreHeadings[group] = heading
end
local preview: Frame? = nil
local settingsPanel: Frame? = nil
local blockers: { [GuiObject]: RBXScriptConnection } = {}
local openedAt: { [GuiObject]: number } = {}
local openers: { [GuiObject]: GuiObject } = {}
local modalSequence = 0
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
	MarketModal = true, ShowcaseModal = true, PilotCatchCrate = true, FishBookModal = true, DailyTasksModal = true,
	QuestDialogModal = true, CosmeticShopModal = true, RecordBoardModal = true,
	SeasonResetRecapModal = true, BoatDockModal = true, StoryDialogueModal = true, FleetPreview = true,
	LicensePopover = true, WorldStatusPopover = true, NauticalSettings = true,
	HudBagPanel = true, HudMapPanel = true, SeasonRankModal = true, HarborOverview = true,
}

local function updateRail()
	local owner: GuiObject? = nil
	local highestOrder = -math.huge
	local latest = -math.huge
	local storyBlocked = false
	for object in pairs(blockers) do
		if ModalInput.IsVisible(object) then
			if object.Name == "MarketModal" or object.Name == "BoatDockModal" or object.Name == "FishBookModal" then
				storyBlocked = true
			end
			local screenGui = object:FindFirstAncestorWhichIsA("ScreenGui")
			local order = if screenGui then screenGui.DisplayOrder else 0
			local sequence = openedAt[object] or 0
			if order > highestOrder or (order == highestOrder and sequence > latest) then
				owner = object
				highestOrder = order
				latest = sequence
			end
		end
	end
	local previous = ModalInput.GetOwner()
	local busy = owner ~= nil
	local available = not busy and Players.LocalPlayer:GetAttribute("PhotoModeActive") ~= true
	rail.Visible = available and not expanded
	mobileQuick.Visible = false
	compass.Visible = showWideCompass and available and not expanded
		and playerGui:GetAttribute("TideSignalBannerVisible") ~= true
	menuToggle.Visible = available and not (leftRailTwoCol and expanded)
	-- Wide market screens can keep the corner readout without crowding the panel.
	-- My Nets has an equipped-net summary rather than a second wallet.
	local isShop = owner ~= nil and (owner.Name == "MarketModal" or owner.Name == "CosmeticShopModal")
	local duplicateWallet = owner ~= nil and owner:GetAttribute("FishnettShopWalletInHeader") == true
	currency.Visible = Players.LocalPlayer:GetAttribute("PhotoModeActive") ~= true
		and (available or (isShop and (not compact or not duplicateWallet)))
	Motion.SetOpen(compactPanel, available and expanded)
	location.Visible = inWorld and available
	ModalInput.SetOwner(owner, if previous then openers[previous] else nil, menuToggle)
	playerGui:SetAttribute("NauticalModalOpen", busy or (available and expanded))
	playerGui:SetAttribute("NauticalStoryBlocked", storyBlocked)
	if busy then
		expanded = false
	end
	menuToggle.BackgroundColor3 = if expanded then Harbor.Colors.Raised else Harbor.Colors.Panel
	local y = 0
	for group, heading in ipairs(exploreHeadings) do
		heading.Position = UDim2.fromOffset(2, y)
		heading.Size = UDim2.new(1, -8, 0, 17)
		y += 20
		local count = 0
		for _, button in ipairs(buttons) do
			if button:GetAttribute("ExploreGroup") ~= group then continue end
			local visible = button:GetAttribute("CompactTouchOnly") ~= true or compactTouchModes
			button.Visible = visible
			if not visible then continue end
			local left = count % 2 == 0
			button.Size = UDim2.new(0.5, -8, 0, 44)
			button.Position = UDim2.new(if left then 0 else 0.5, if left then 0 else 1,
				0, y + math.floor(count / 2) * 50)
			count += 1
		end
		y += math.ceil(count / 2) * 50 + 3
	end
	compactList.CanvasSize = UDim2.fromOffset(0, y)
	updateModeStatus()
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
	panel.Size = UDim2.new(1, -24, 0, 222)
	panel.Active = true
	panel.Parent = screen
	settingsPanel = panel
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(444, 222)
	bounds.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 14)
	corner.Parent = panel
	panel.BackgroundColor3 = Harbor.Colors.Panel
	panel.BorderSizePixel = 0
	local function caption(parent: GuiObject, value: string, x: number, y: number, right: number, height: number, px: number, ink: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = UDim2.fromOffset(x, y)
		l.Size = UDim2.new(1, -x - right, 0, height)
		l.FontFace = Ui.Fonts.Strong
		l.TextSize = px
		l.TextColor3 = ink
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Text = value
		l.Parent = parent
		return l
	end
	caption(panel, "Settings & Photo", 54, 12, 88, 24, 18, Harbor.Colors.Shell)
	caption(panel, "Control motion, effects and photo mode", 54, 37, 14, 16, 11, Harbor.Colors.Muted)
	Glyphs.Tile(panel, "Settings", UDim2.fromOffset(13, 14), 29)
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -13, 0, 6)
	close.Size = UDim2.fromOffset(63, 44)
	close.BackgroundColor3 = Harbor.Colors.Raised
	close.TextColor3 = Harbor.Colors.Shell
	close.FontFace = Ui.Fonts.Strong
	close.TextSize = 12
	close.Text = "Close"
	close.Parent = panel
	local closeCorner = Instance.new("UICorner")
	closeCorner.CornerRadius = UDim.new(0, 8)
	closeCorner.Parent = close
	Motion.Button(close)
	local function dismiss()
		panel.Visible = false
		updateRail()
		focus(menuToggle)
	end
	close.Activated:Connect(dismiss)
	ModalInput.Register(panel, dismiss, close, true)
	local function setting(name: string, icon: Glyphs.Kind, y: number, activate: () -> ()): TextLabel
		local row = Instance.new("TextButton")
		row.Name = name:gsub(" ", "")
		row.Position = UDim2.fromOffset(13, y)
		row.Size = UDim2.new(1, -26, 0, 44)
		row.BorderSizePixel = 0
		row.BackgroundColor3 = Harbor.Colors.Raised
		row.Text = ""
		row.Parent = panel
		local r = Instance.new("UICorner")
		r.CornerRadius = UDim.new(0, 7)
		r.Parent = row
		Glyphs.Tile(row, icon, UDim2.fromOffset(7, 10), 24)
		caption(row, name, 42, 0, 90, 44, 13, Harbor.Colors.Shell)
		local stateLabel = caption(row, "", 0, 0, 11, 44, 11, Harbor.Colors.Sea)
		stateLabel.TextXAlignment = Enum.TextXAlignment.Right
		Motion.Button(row)
		row.Activated:Connect(activate)
		return stateLabel
	end
	local player = Players.LocalPlayer
	local reduced = setting("Reduced Motion", "Wave", 66, function()
		player:SetAttribute("NauticalReducedMotion", player:GetAttribute("NauticalReducedMotion") ~= true)
	end)
	local quality = setting("Low FX", "Gear", 113, function()
		player:SetAttribute("FishnettPerformanceMode", player:GetAttribute("FishnettPerformanceMode") ~= true)
	end)
	setting("Photo Mode", "Camera", 160, function()
		dismiss()
		Photo.Enter()
	end).Text = "HIDE HUD"
	local function refresh()
		reduced.Text = if Motion.IsReduced() then "ON" else "OFF"
		quality.Text = if player:GetAttribute("FishnettPerformanceMode") == true then "ON" else "OFF"
	end
	for _, attribute in { "NauticalReducedMotion", "FishnettPerformanceMode" } do
		local connection = player:GetAttributeChangedSignal(attribute):Connect(refresh)
		panel.Destroying:Once(function() connection:Disconnect() end)
	end
	local osMotion = GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refresh)
	panel.Destroying:Once(function() osMotion:Disconnect() end)
	refresh()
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
	ModalInput.Register(panel, closePreview, close, true)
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

type OverviewRow = { title: string, value: string, icon: Glyphs.Kind, run: (() -> ())? }
local overview: Frame? = nil
local overviewOpener: GuiObject? = nil
local function openOverview(title: string, subtitle: string, icon: Glyphs.Kind, rows: {OverviewRow})
	if overview then overview:Destroy() end
	overviewOpener = GuiService.SelectedObject
	local panel = Instance.new("Frame")
	panel.Name = "HarborOverview"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(1, -24, 0, 236)
	panel.BackgroundColor3 = Harbor.Colors.Panel
	panel.BorderSizePixel = 0
	panel.Active = true
	overview = panel
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(444, 236)
	bounds.Parent = panel
	local function round(obj: GuiObject, radius: number)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = obj
	end
	round(panel, 12)
	deckEdge(panel)
	local function label(parent: GuiObject, value: string, position: UDim2, size: UDim2, px: number, color: Color3, strong: boolean): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = position
		l.Size = size
		l.Font = if strong then Enum.Font.BuilderSansBold else Enum.Font.BuilderSans
		l.TextSize = px
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.TextColor3 = color
		l.Text = value
		l.Parent = parent
		return l
	end
	Glyphs.Tile(panel, icon, UDim2.fromOffset(13, 14), 29)
	label(panel, title, UDim2.fromOffset(53, 10), UDim2.new(1, -136, 0, 24), 17, Harbor.Colors.Shell, true)
	label(panel, subtitle, UDim2.fromOffset(53, 34), UDim2.new(1, -76, 0, 18), 12, Harbor.Colors.Muted, false)
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -13, 0, 6)
	close.Size = UDim2.fromOffset(63, 44)
	close.BackgroundTransparency = 1
	close.Text = ""
	close.Parent = panel
	local closeFace = label(close, "Close", UDim2.fromOffset(0, 8), UDim2.fromOffset(63, 28), 12, Harbor.Colors.Shell, true)
	closeFace.BackgroundColor3 = Harbor.Colors.Raised
	closeFace.BackgroundTransparency = 0
	closeFace.TextXAlignment = Enum.TextXAlignment.Center
	round(closeFace, 7)
	local function dismiss()
		panel.Visible = false
		if overview == panel then overview = nil end
		panel:Destroy()
		updateRail()
		local opener = overviewOpener
		if opener and ModalInput.IsVisible(opener) then focus(opener) else focus(menuToggle) end
	end
	close.Activated:Connect(dismiss)
	ModalInput.Register(panel, dismiss, close, true)
	for i, row in ipairs(rows) do
		local button = Instance.new("TextButton")
		button.Name = "OverviewRow" .. tostring(i)
		button.Text = ""
		button.Position = UDim2.fromOffset(13, 64 + (i - 1) * 52)
		button.Size = UDim2.new(1, -26, 0, 44)
		button.BackgroundColor3 = Harbor.Colors.Raised
		button.BorderSizePixel = 0
		button.Selectable = row.run ~= nil
		button.Active = row.run ~= nil
		button.AutoButtonColor = row.run ~= nil
		button.Parent = panel
		round(button, 7)
		Glyphs.Tile(button, row.icon, UDim2.fromOffset(7, 7), 24)
		label(button, row.title, UDim2.fromOffset(38, 0), UDim2.new(0.62, -39, 1, 0), 12, Harbor.Colors.Shell, true)
		local value = label(button, row.value, UDim2.fromScale(0.60, 0), UDim2.new(0.4, -10, 1, 0), 10, Harbor.Colors.Sea, true)
		value.TextXAlignment = Enum.TextXAlignment.Right
		local run = row.run
		if run then
			Motion.Button(button)
			button.Activated:Connect(function()
				dismiss()
				run()
			end)
		end
	end
	panel.Parent = screen
	openers[panel] = overviewOpener
	updateRail()
	focus(close)
end

local function netsOverview()
	local open = Market.OpenNetQuickSwitcher
	local state = EconomyState.GetState()
	local current = NetConfig.Get(state.equippedNetId)
	openOverview("Nets", "Switch quickly between the fishing nets", "HarborNets", {
		{title = "Twine Net", value = if state.equippedNetId == "Twine" then "EQUIPPED" else "VIEW NET", icon = "HarborNets", run = open},
		{title = "Rope Net", value = if state.equippedNetId == "Rope" then "EQUIPPED" else "VIEW NET", icon = "HarborNets", run = open},
		{title = "Net details", value = if current then string.upper(current.DisplayName) else "COMPARE", icon = "Gear", run = open},
	})
end
local function bagOverview()
	local state = EconomyState.GetState()
	local open = function() FieldPanels.OpenBag(screen) end
	openOverview("Fish Bag", "Capacity and recent catches", "HarborBag", {
		{title = "Bag space", value = string.format("%d / %d", #state.fish, state.bagCapacity), icon = "HarborBag", run = open},
		{title = "Recent catches", value = "SORT / VALUE", icon = "HarborBook", run = open},
		{title = "Sunny Market", value = "SELL AT COUNTER", icon = "Shop", run = open},
	})
end
local function bookOverview()
	openOverview("Fish Book", "Discover species and track collection rewards", "HarborBook", {
		{title = "Search fish", value = "FILTER", icon = "HarborBook", run = function() FishBook.OpenModal("Search") end},
		{title = "Sunny Island", value = "SPECIES", icon = "HarborMap", run = FishBook.OpenModal},
		{title = "Species progress", value = "VIEW REWARDS", icon = "HarborTasks", run = function() FishBook.OpenModal("Progress") end},
	})
end
local function tasksOverview()
	openOverview("Tasks", "Daily and weekly goals", "HarborTasks", {
		{title = "Daily tasks", value = "PROGRESS", icon = "HarborTasks", run = function() Tasks.OpenModal("Daily") end},
		{title = "Weekly tasks", value = "VIEW", icon = "HarborTasks", run = function() Tasks.OpenModal("Weekly") end},
		{title = "Rewards", value = "VIEW CLAIMS", icon = "Coin", run = Tasks.OpenModal},
	})
end
local function mapOverview()
	openOverview("Map & Explore", "Find destinations around Horizon", "HarborMap", {
		{title = "World map", value = "VIEW REGION", icon = "HarborMap", run = function() FieldPanels.OpenMap(screen, fleetPreview) end},
		{title = "Boats", value = "FLEET GUIDE", icon = "Boat", run = fleetPreview},
		{title = "World status", value = "WEATHER / TIDE", icon = "TideSignal", run = WorldStatus.OpenPopover},
	})
end
local function fleetOverview()
	local state = EconomyState.GetState()
	local owned = 0
	for _, isOwned in pairs(state.ownedBoats) do if isOwned then owned += 1 end end
	local rowboat = BoatConfig.Get("Rowboat")
	local driving = Boats.CanSetCourse()
	openOverview("Dock & Fleet", "From the dock to your next destination", "Boat", {
		{title = "Rowboat", value = if state.ownedBoats.Rowboat then "OWNED" elseif rowboat then formatCoins(rowboat.Price) .. " C" else "VIEW BOAT", icon = "Boat", run = fleetPreview},
		{title = "Owned boats", value = string.format("%d OWNED", owned), icon = "Boat", run = fleetPreview},
		{title = "Set Course", value = "OPEN AT HELM", icon = "HarborMap", run = if driving then Boats.OpenCoursePicker else nil},
	})
end
local function progressOverview()
	openOverview("License & Seasonal Rank", "Keep track of your fishing progression", "Bag", {
		{title = "Fishing License", value = "LEVEL " .. tostring(EconomyState.GetState().license.level), icon = "Bag", run = License.OpenPopover},
		{title = "Season rank", value = "VIEW RANK", icon = "Compass", run = Records.OpenSeasonRank},
		{title = "Leaderboard", value = "VIEW", icon = "HarborTasks", run = Records.OpenModal},
	})
end

local actions: { { label: string, icon: Art.Kind, run: () -> (), compactOnly: boolean?, compactTouchOnly: boolean? } } = {
	{ label = "Boats", icon = "Boat", run = fleetOverview },
	{ label = "Fish Bag", icon = "Book", run = bagOverview },
	{ label = "World Map", icon = "Boat", run = mapOverview },
	{ label = "Fish Book", icon = "Book", run = bookOverview },
	{ label = "Nets", icon = "Net", run = netsOverview },
	{ label = "Auto Net", icon = "Net", run = NetInput.RequestToggleAutoCast },
	{ label = "Challenge", icon = "Net", run = NetInput.RequestToggleChallenge, compactTouchOnly = true },
	{ label = "Tasks", icon = "Tasks", run = tasksOverview },
	{ label = "Settings", icon = "Settings", run = openSettings },
	{ label = "Cosmetics", icon = "Shop", compactOnly = true, run = function() Cosmetics.OpenModal(nil) end },
	{ label = "Photo", icon = "Camera", compactOnly = true, run = Photo.Enter },
	{ label = "Sell", icon = "Coin", compactOnly = true, run = function() Boats.TeleportToShop("Sell") end },
	{ label = "Gear", icon = "Gear", compactOnly = true, run = function() Boats.TeleportToShop("Gear") end },
	{ label = "License", icon = "Settings", run = progressOverview },
	{ label = "World Status", icon = "Boat", run = WorldStatus.OpenPopover },
}
local function glyphFor(label: string): Glyphs.Kind
	if label == "Challenge" then return "Compass" end
	if label == "Fish Bag" then return "HarborBag" end
	if label == "World Map" then return "HarborMap" end
	if label == "Fish Book" then return "HarborBook" end
	if label == "Nets" then return "HarborNets" end
	if label == "Auto Net" then return "HarborCast" end
	if label == "Boats" then return "Boat" end
	if label == "Tasks" then return "HarborTasks" end
	if label == "Cosmetics" then return "Shop" end
	if label == "Photo" then return "Camera" end
	if label == "Sell" then return "Coin" end
	if label == "Gear" then return "Gear" end
	if label == "License" then return "Bag" end
	if label == "World Status" then return "TideSignal" end
	return "Settings"
end
local exploreGroups: { [string]: number } = {
	Boats = 1, ["World Map"] = 1, ["World Status"] = 1,
	Nets = 2, ["Fish Bag"] = 2, ["Fish Book"] = 2, ["Auto Net"] = 2, Challenge = 2, Sell = 2, Gear = 2,
}
local hotbarOrder: { [string]: number } = {
	Nets = 1, ["Fish Bag"] = 2, ["Fish Book"] = 3, Tasks = 4, ["World Map"] = 5,
}
local hotbarKeys: { Enum.KeyCode } = {
	Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five,
}
local harborIcons: { Glyphs.Kind } = { "HarborNets", "HarborBag", "HarborBook", "HarborTasks", "HarborMap" }
local hotbarBindings: { [Enum.KeyCode]: () -> () } = {}
local hotbarLabels: { [string]: string } = {
	Nets = "Nets", ["Fish Bag"] = "Bag", ["Fish Book"] = "Fish Book", Tasks = "Tasks", ["World Map"] = "Map",
}
for _, action in ipairs(actions) do
	local button = Instance.new("TextButton")
	button.Name = action.label .. "Shortcut"
	button:SetAttribute("CompactOnly", action.compactOnly == true)
	button:SetAttribute("CompactTouchOnly", action.compactTouchOnly == true)
	button:SetAttribute("ExploreGroup", exploreGroups[action.label] or 3)
	button:SetAttribute("HarborSignalStyled", true)
	button.Text = ""
	button.BackgroundColor3 = Harbor.Colors.Raised
	button.BorderSizePixel = 0
	button.Parent = compactList
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 9)
	round.Parent = button
	Motion.Button(button)
	Glyphs.Tile(button, glyphFor(action.label), UDim2.new(0, 7, 0.5, -15), 30)
	local hasMode = action.label == "Auto Net" or action.label == "Challenge"
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromOffset(44, if hasMode then 1 else 0)
	label.Size = UDim2.new(1, -49, if hasMode then 0 else 1, if hasMode then 24 else 0)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.TextColor3 = Harbor.Colors.Shell
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Text = action.label
	label.Parent = button
	if hasMode then
		local status = Instance.new("TextLabel")
		status.BackgroundTransparency = 1
		status.Position = UDim2.fromOffset(44, 23)
		status.Size = UDim2.new(1, -49, 0, 15)
		status.Font = Enum.Font.GothamBold
		status.TextSize = 9
		status.TextXAlignment = Enum.TextXAlignment.Left
		status.Parent = button
		local attribute = if action.label == "Auto Net" then "NauticalAutoNetEnabled" else "NauticalChallengeSelected"
		local function updateMode()
			local enabled = playerGui:GetAttribute(attribute) == true
			status.Text = if enabled then "ON" else "OFF"
			status.TextColor3 = if enabled then Harbor.Colors.Sea else Harbor.Colors.Muted
		end
		playerGui:GetAttributeChangedSignal(attribute):Connect(updateMode)
		updateMode()
	end
	table.insert(buttons, button)
	button.Activated:Connect(function()
		expanded = false
		updateRail()
		action.run()
		updateRail()
	end)
	local order = hotbarOrder[action.label]
	if order and order <= 2 then
		local quick = Instance.new("TextButton")
		quick.Name = action.label .. "TouchShortcut"
		quick.Size = UDim2.fromOffset(59, 44)
		quick.Position = UDim2.fromOffset((order - 1) * 64, 0)
		quick.BackgroundColor3 = Harbor.Colors.Panel
		quick.BorderSizePixel = 0
		quick.Text = ""
		quick.Parent = mobileQuick
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = quick
		Glyphs.Draw(quick, harborIcons[order], UDim2.fromOffset(6, 12), 20)
		local caption = Instance.new("TextLabel")
		caption.Name = "ShortcutLabel"
		caption.BackgroundTransparency = 1
		caption.Position = UDim2.fromOffset(29, 14)
		caption.Size = UDim2.new(1, -32, 0, 15)
		caption.Font = Enum.Font.GothamBold
		caption.TextSize = 10
		caption.TextColor3 = Harbor.Colors.Shell
		caption.Text = hotbarLabels[action.label]
		caption.Parent = quick
		ShopTheme.Tag(quick, ShopTheme.Tags.Button)
		quick.Activated:Connect(action.run)
	end
	if order then
		hotbarBindings[hotbarKeys[order]] = action.run
		local shortcut = Instance.new("TextButton")
		shortcut.Name = action.label .. "Rail"
		shortcut:SetAttribute("FullLabel", hotbarLabels[action.label] or action.label)
		shortcut:SetAttribute("ShortLabel", if action.label == "Fish Book" then "Book" else (hotbarLabels[action.label] or action.label))
		shortcut.Text = ""
		shortcut.Size = UDim2.fromOffset(53, 49)
		shortcut.LayoutOrder = order
		shortcut.BackgroundColor3 = if order == 1 then Harbor.Colors.Raised else HC.Card
		shortcut.Parent = rail
			table.insert(railButtons, shortcut)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = shortcut
		shortcut.BorderSizePixel = 0
		shortcut.BackgroundTransparency = if order == 1 then 0.04 else 1
		Motion.Button(shortcut)
		local artBox = Instance.new("Frame")
		artBox.Name = "ShortcutArt"
		artBox.AnchorPoint = Vector2.new(0.5, 0)
		artBox.Position = UDim2.new(0.5, 0, 0, 4)
		artBox.Size = UDim2.fromOffset(30, 30)
		artBox.BackgroundTransparency = 1
		artBox.Parent = shortcut
		Glyphs.Draw(artBox, harborIcons[order], UDim2.fromOffset(0, 0), 30)
		local caption = Instance.new("TextLabel")
		caption.Name = "ShortcutLabel"
		caption.Position = UDim2.new(0, 2, 1, -19)
		caption.Size = UDim2.new(1, -4, 0, 15)
		caption.BackgroundTransparency = 1
		caption.TextColor3 = HC.Ink
		caption.Font = Enum.Font.GothamBold
		caption.TextSize = 10
		caption.Text = hotbarLabels[action.label] or action.label
		caption.Parent = shortcut
		local keyLabel = Instance.new("TextLabel")
		keyLabel.Name = "KeyHint"
		keyLabel.Position = UDim2.fromOffset(5, 4)
		keyLabel.Size = UDim2.fromOffset(12, 13)
		keyLabel.BackgroundTransparency = 1
		keyLabel.Font = Enum.Font.GothamBold
		keyLabel.TextColor3 = HC.Muted
		keyLabel.TextSize = 10
		keyLabel.Text = tostring(order)
		keyLabel.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		keyLabel.Parent = shortcut
		shortcut.Activated:Connect(action.run)
	end
end
table.sort(railButtons, function(a, b)
	return a.LayoutOrder < b.LayoutOrder
end)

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
		local function updateModal()
			if item.Visible then
				modalSequence += 1
				openedAt[item] = modalSequence
				local selected = GuiService.SelectedObject
				openers[item] = if selected and not selected:IsDescendantOf(item) then selected else nil
			end
			updateRail()
			if not item.Visible then
				openedAt[item] = nil
				openers[item] = nil
			end
		end
		blockers[item] = item:GetPropertyChangedSignal("Visible"):Connect(updateModal)
		item.AncestryChanged:Connect(function(_, parent)
			if not parent then
				local connection = blockers[item]
				if connection then
					connection:Disconnect()
					blockers[item] = nil
				end
				updateRail()
				openedAt[item] = nil
				openers[item] = nil
			end
		end)
		updateModal()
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
local function computeTopLeftY(): number
	local topInset = GuiService:GetGuiInset().Y
	local topBarMaxY = GuiService.TopbarInset.Max.Y
	local coreBottom = math.max(topInset, topBarMaxY)
	return math.max(0, math.ceil(coreBottom - screen.AbsolutePosition.Y)) + 8
end

local function refreshLayout()
	local camera = workspace.CurrentCamera
	local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
	local safeSize = if screen.AbsoluteSize.X > 0 and screen.AbsoluteSize.Y > 0 then screen.AbsoluteSize else viewport
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
	local isPhone = isTouch and math.min(safeSize.X, safeSize.Y) < 500
	compact = isTouch or viewport.X < 800 or viewport.Y < 500
	useLeftRail = compact
	leftRailTwoCol = useLeftRail and safeSize.Y < 460
	compactTouchModes = isTouch and safeSize.X > safeSize.Y and safeSize.Y < 460
	showTouchQuick = false

	local topLeftY = computeTopLeftY()
	local edgeMargin = if isPhone then 10 else 14
	local railRightX = 0

	if not useLeftRail then
		-- Desktop PC: keep NavigationRail horizontally at the bottom middle.
		rail.AnchorPoint = Vector2.new(0.5, 1)
		rail.Position = UDim2.new(0.5, 0, 1, -12)
		railCorner.CornerRadius = UDim.new(0, 17)
		local largeRail = viewport.X >= 1000
		local railW = if largeRail then 420 else 305
		local railH = if largeRail then 73 else 57
		local btnW = if largeRail then 76 else 54
		local btnH = if largeRail then 59 else 47
		local gap = 5
		local startX = math.floor((railW - (#railButtons * btnW + (#railButtons - 1) * gap)) / 2)
		local startY = math.floor((railH - btnH) / 2)
		rail.Size = UDim2.fromOffset(railW, railH)
		for index, button in ipairs(railButtons) do
			button.AnchorPoint = Vector2.zero
			button.Position = UDim2.fromOffset(startX + (index - 1) * (btnW + gap), startY)
			button.Size = UDim2.fromOffset(btnW, btnH)
			local art = button:FindFirstChild("ShortcutArt")
			if art and art:IsA("Frame") then
				art.Position = UDim2.new(0.5, 0, 0, 4)
				local scale = art:FindFirstChildOfClass("UIScale")
				if not scale then scale = Instance.new("UIScale"); scale.Parent = art end
				scale.Scale = if largeRail then 1 else 0.7
			end
			local caption = button:FindFirstChild("ShortcutLabel")
			if caption and caption:IsA("TextLabel") then
				caption.Position = UDim2.new(0, 2, 1, if largeRail then -19 else -17)
				caption.Size = UDim2.new(1, -4, 0, if largeRail then 15 else 14)
				caption.TextSize = if largeRail then 10 else 9
				local full = button:GetAttribute("FullLabel")
				if typeof(full) == "string" then caption.Text = full end
			end
		end

		location.AnchorPoint = Vector2.zero
		location.Position = UDim2.fromOffset(66, topLeftY)
		location.Size = UDim2.fromOffset(179, 45)
		locationCorner.CornerRadius = UDim.new(0, 12)
		locationMark.Position = UDim2.fromOffset(10, 16)
		locationMark.Size = UDim2.fromOffset(8, 8)
		locationLabel.Position = UDim2.fromOffset(25, 6)
		locationLabel.Size = UDim2.new(1, -31, 0, 18)
		locationLabel.TextSize = 15
		locationWeather.Position = UDim2.fromOffset(25, 25)
		locationWeather.Size = UDim2.new(1, -31, 0, 14)
		locationWeather.TextSize = 10

		menuToggle.AnchorPoint = Vector2.zero
		menuToggle.Position = UDim2.fromOffset(14, topLeftY)
		menuToggle.Size = UDim2.fromOffset(44, 45)
		menuToggle.ZIndex = 1
		toggleCorner.CornerRadius = UDim.new(0, 12)
		exploreIcon.AnchorPoint = Vector2.zero
		exploreIcon.Position = UDim2.fromOffset(9, 9)
		exploreIconScale.Scale = 1
		exploreLabel.Visible = false

		currency.Size = UDim2.fromOffset(143, 45)
		currency.AnchorPoint = Vector2.new(1, 0)
		currency.Position = UDim2.new(1, -14, 0, 8)
		currencyCorner.CornerRadius = UDim.new(0, 12)
		currencyLabel.Position = UDim2.fromOffset(12, 0)
		currencyLabel.Size = UDim2.new(1, -48, 1, 0)
		walletTextLimit.MaxTextSize = 15
		levelLabel.Position = UDim2.new(1, -44, 0, 0)
		levelLabel.Size = UDim2.fromOffset(36, 45)
		levelLabel.TextSize = 9
	elseif leftRailTwoCol then
		-- Landscape Phone: compact 2x3 left dock (5 nav buttons + Explore in slot 6)
		-- with smaller visual tiles and generous 6px touch gaps so the world stays open.
		local pad = 5
		local gap = 6
		local btnW = 40
		local btnH = 36
		local railX = 10
		local railW = pad * 2 + btnW * 2 + gap
		local railH = pad * 2 + btnH * 3 + gap * 2
		railRightX = railX + railW

		rail.AnchorPoint = Vector2.zero
		rail.Position = UDim2.fromOffset(railX, topLeftY)
		rail.Size = UDim2.fromOffset(railW, railH)
		railCorner.CornerRadius = UDim.new(0, 12)

		for index, button in ipairs(railButtons) do
			local col = (index - 1) % 2
			local row = math.floor((index - 1) / 2)
			button.AnchorPoint = Vector2.zero
			button.Position = UDim2.fromOffset(pad + col * (btnW + gap), pad + row * (btnH + gap))
			button.Size = UDim2.fromOffset(btnW, btnH)
			local art = button:FindFirstChild("ShortcutArt")
			if art and art:IsA("Frame") then
				art.Position = UDim2.new(0.5, 0, 0, 2)
				local scale = art:FindFirstChildOfClass("UIScale")
				if not scale then scale = Instance.new("UIScale"); scale.Parent = art end
				scale.Scale = 0.58
			end
			local caption = button:FindFirstChild("ShortcutLabel")
			if caption and caption:IsA("TextLabel") then
				caption.Position = UDim2.new(0, 1, 1, -13)
				caption.Size = UDim2.new(1, -2, 0, 11)
				caption.TextSize = 8
				local short = button:GetAttribute("ShortLabel")
				if typeof(short) == "string" then caption.Text = short end
			end
		end

		-- Dock Explore cleanly into slot 6 (col 1, row 2) of the left rail.
		menuToggle.AnchorPoint = Vector2.zero
		menuToggle.Position = UDim2.fromOffset(railX + pad + btnW + gap, topLeftY + pad + 2 * (btnH + gap))
		menuToggle.Size = UDim2.fromOffset(btnW, btnH)
		menuToggle.ZIndex = rail.ZIndex + 2
		toggleCorner.CornerRadius = UDim.new(0, 8)
		exploreIcon.AnchorPoint = Vector2.new(0.5, 0)
		exploreIcon.Position = UDim2.new(0.5, 0, 0, 2)
		exploreIconScale.Scale = 0.67
		exploreLabel.Position = UDim2.new(0, 1, 1, -13)
		exploreLabel.Size = UDim2.new(1, -2, 0, 11)
		exploreLabel.TextSize = 8
		exploreLabel.TextXAlignment = Enum.TextXAlignment.Center
		exploreLabel.Text = "Explore"
		exploreLabel.Visible = true

		-- Compact top-center LocationBanner clear of Roblox TopBar and Wallet.
		local locW = math.clamp(math.floor(safeSize.X - 310), 116, 138)
		location.AnchorPoint = Vector2.new(0.5, 0)
		location.Position = UDim2.new(0.5, 0, 0, 8)
		location.Size = UDim2.fromOffset(locW, 34)
		locationCorner.CornerRadius = UDim.new(0, 10)
		locationMark.Position = UDim2.fromOffset(9, 13)
		locationMark.Size = UDim2.fromOffset(6, 6)
		locationLabel.Position = UDim2.fromOffset(20, 3)
		locationLabel.Size = UDim2.new(1, -24, 0, 15)
		locationLabel.TextSize = 11
		locationWeather.Position = UDim2.fromOffset(20, 18)
		locationWeather.Size = UDim2.new(1, -24, 0, 12)
		locationWeather.TextSize = 9

		modeStatus.AnchorPoint = Vector2.new(0.5, 0)
		modeStatus.Position = UDim2.new(0.5, 0, 0, 45)
		modeStatus.Size = UDim2.fromOffset(168, 14)
		modeStatus.TextSize = 10
		modeStatus.TextXAlignment = Enum.TextXAlignment.Center

		currency.Size = UDim2.fromOffset(106, 34)
		currency.AnchorPoint = Vector2.new(1, 0)
		currency.Position = UDim2.new(1, -10, 0, 8)
		currencyCorner.CornerRadius = UDim.new(0, 10)
		currencyLabel.Position = UDim2.fromOffset(10, 0)
		currencyLabel.Size = UDim2.new(1, -40, 1, 0)
		walletTextLimit.MaxTextSize = 13
		levelLabel.Position = UDim2.new(1, -36, 0, 0)
		levelLabel.Size = UDim2.fromOffset(29, 34)
		levelLabel.TextSize = 8
	else
		-- Tablet & Portrait Phone: place NavigationRail vertically along the left side.
		local pad = 5
		local gap = if isPhone then 6 else 5
		local btnW = if isPhone then 44 else 54
		local btnH = if isPhone then 38 else 46
		local railW = pad * 2 + btnW
		local railH = pad * 2 + #railButtons * btnH + (#railButtons - 1) * gap
		railRightX = edgeMargin + railW

		local headerH = if isPhone then 36 else 44
		rail.AnchorPoint = Vector2.zero
		rail.Position = UDim2.fromOffset(edgeMargin, topLeftY + headerH + 8)
		rail.Size = UDim2.fromOffset(railW, railH)
		railCorner.CornerRadius = UDim.new(0, if isPhone then 12 else 14)

		for index, button in ipairs(railButtons) do
			button.AnchorPoint = Vector2.zero
			button.Position = UDim2.fromOffset(pad, pad + (index - 1) * (btnH + gap))
			button.Size = UDim2.fromOffset(btnW, btnH)
			local art = button:FindFirstChild("ShortcutArt")
			if art and art:IsA("Frame") then
				art.Position = UDim2.new(0.5, 0, 0, if isPhone then 2 else 4)
				local scale = art:FindFirstChildOfClass("UIScale")
				if not scale then scale = Instance.new("UIScale"); scale.Parent = art end
				scale.Scale = if isPhone then 0.6 else 0.7
			end
			local caption = button:FindFirstChild("ShortcutLabel")
			if caption and caption:IsA("TextLabel") then
				caption.Position = UDim2.new(0, 2, 1, if isPhone then -14 else -16)
				caption.Size = UDim2.new(1, -4, 0, if isPhone then 12 else 14)
				caption.TextSize = if isPhone then 8 else 9
				local labelAttr = if btnW < 52 then button:GetAttribute("ShortLabel") else button:GetAttribute("FullLabel")
				if typeof(labelAttr) == "string" then caption.Text = labelAttr end
			end
		end

		menuToggle.AnchorPoint = Vector2.zero
		menuToggle.Position = UDim2.fromOffset(edgeMargin, topLeftY)
		menuToggle.Size = UDim2.fromOffset(if isPhone then 38 else 44, headerH)
		menuToggle.ZIndex = 1
		toggleCorner.CornerRadius = UDim.new(0, if isPhone then 10 else 12)
		exploreIcon.AnchorPoint = Vector2.new(0.5, 0.5)
		exploreIcon.Position = UDim2.fromScale(0.5, 0.5)
		exploreIconScale.Scale = if isPhone then 0.8 else 0.96
		exploreLabel.Visible = false

		local locX = edgeMargin + (if isPhone then 44 else 50)
		local curW = if isPhone then 106 else 136
		local locW = if isPhone then math.clamp(math.floor(safeSize.X - locX - curW - 18), 106, 146) else 156
		location.AnchorPoint = Vector2.zero
		location.Position = UDim2.fromOffset(locX, topLeftY)
		location.Size = UDim2.fromOffset(locW, headerH)
		locationCorner.CornerRadius = UDim.new(0, if isPhone then 10 else 12)
		locationMark.Position = UDim2.fromOffset(if isPhone then 9 else 10, if isPhone then 14 else 16)
		locationMark.Size = UDim2.fromOffset(if isPhone then 6 else 8, if isPhone then 6 else 8)
		locationLabel.Position = UDim2.fromOffset(if isPhone then 20 else 25, if isPhone then 4 else 6)
		locationLabel.Size = UDim2.new(1, if isPhone then -24 else -31, 0, if isPhone then 15 else 18)
		locationLabel.TextSize = if isPhone then 11 else 13
		locationWeather.Position = UDim2.fromOffset(if isPhone then 20 else 25, if isPhone then 19 else 25)
		locationWeather.Size = UDim2.new(1, if isPhone then -24 else -31, 0, if isPhone then 12 else 14)
		locationWeather.TextSize = if isPhone then 9 else 10

		currency.Size = UDim2.fromOffset(curW, headerH)
		currency.AnchorPoint = Vector2.new(1, 0)
		currency.Position = UDim2.new(1, -edgeMargin, 0, 8)
		currencyCorner.CornerRadius = UDim.new(0, if isPhone then 10 else 12)
		currencyLabel.Position = UDim2.fromOffset(if isPhone then 10 else 12, 0)
		currencyLabel.Size = UDim2.new(1, if isPhone then -40 else -48, 1, 0)
		walletTextLimit.MaxTextSize = if isPhone then 13 else 15
		levelLabel.Position = UDim2.new(1, if isPhone then -36 else -44, 0, 0)
		levelLabel.Size = UDim2.fromOffset(if isPhone then 29 else 36, headerH)
		levelLabel.TextSize = if isPhone then 8 else 9
	end

	playerGui:SetAttribute("HarborLeftRailRight", railRightX)
	playerGui:SetAttribute("HarborLocationCentered", leftRailTwoCol)

	for _, child in ipairs(rail:GetChildren()) do
		local hint = child:FindFirstChild("KeyHint")
		if hint and hint:IsA("TextLabel") then
			hint.Visible = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		end
	end
	showWideCompass = not useLeftRail and viewport.X >= 1040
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
GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(refreshLayout)
screen:GetPropertyChangedSignal("AbsolutePosition"):Connect(refreshLayout)
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(refreshLayout)
Players.LocalPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateRail)
playerGui:GetAttributeChangedSignal("TideSignalBannerVisible"):Connect(updateRail)
UserInputService.InputBegan:Connect(function(input, processed)
	-- Roblox CoreGui always marks Escape as gameProcessed; handle modal dismissal
	-- before the processed guard so Escape closes the active game modal cleanly.
	if input.KeyCode == Enum.KeyCode.Escape or (not processed and input.KeyCode == Enum.KeyCode.ButtonB) then
		local focusedBox = UserInputService:GetFocusedTextBox()
		if focusedBox then
			focusedBox:ReleaseFocus()
			return
		end
		local owner = ModalInput.GetOwner()
		if owner then
			if owner == preview then
				ModalInput.CloseIfActive(owner, closePreview)
			elseif owner == settingsPanel then
				ModalInput.CloseIfActive(owner, function()
					owner.Visible = false
					updateRail()
					focus(menuToggle)
				end)
			elseif owner.Name == "HudBagPanel" or owner.Name == "HudMapPanel" then
				ModalInput.CloseIfActive(owner, function()
					Motion.SetOpen(owner, false)
					focus(menuToggle)
				end)
			else
				ModalInput.CloseActive()
			end
		elseif compactPanel.Visible and compactPanel:GetAttribute("HudOpen") == true then
			expanded = false
			updateRail()
			focus(menuToggle)
		end
		return
	end
	if processed then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local openShortcut = hotbarBindings[input.KeyCode]
		if openShortcut then
			if rail.Visible and not GuiService.MenuIsOpen and not UserInputService:GetFocusedTextBox() then
				openShortcut()
			end
			return
		end
	end
end)
bindCamera()

-- Sample the shared zone map at a low frequency and update only when the zone changes.
local lastZone: string? = nil
local lastTopInset = -1
task.spawn(function()
	while screen.Parent do
		-- Core UI can finish initializing after this LocalScript starts.
		local inset = math.max(GuiService:GetGuiInset().Y, GuiService.TopbarInset.Max.Y)
		if inset ~= lastTopInset then
			lastTopInset = inset
			refreshLayout()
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
