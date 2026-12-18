--!strict
--[[
	Minimal client HUD for Net Casting:
	- Compact net badge (net name, capacity counter, subtle soak/haul progress bar).
	- Sleek "Auto" toggle pill button.
	- Floating feedback pill for haul summaries and brief error hints.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
local Art = require(script.Parent.Parent:WaitForChild("HarborIllustration"))

export type HudCallbacks = {
	onToggleAutoCast: () -> (),
	onCancelCast: () -> (),
	onChallengeAction: (() -> ())?,
	onNetBadgeClicked: (() -> ())?,
	onCenterCast: (() -> (boolean, string?))?,
	onTouchAimChanged: ((boolean) -> ())?,
}

local ERROR_MESSAGES: { [string]: string } = {
	NO_WATER_IN_RANGE = "Aim at water",
	TETHER_BROKEN = "Moved too far",
	BOAT_MOVING_TOO_FAST = "Slow down",
	BUSY = "Already casting",
	INVALID_NET = "Invalid net",
	INVENTORY_FULL = "Bag full — sell fish to keep casting",
}

local NetHudController = {}

local localPlayer = Players.LocalPlayer
local accentDot: Frame
local coopPill: Frame
local coopDot: Frame
local coopStroke: UIStroke
local coopLabel: TextLabel
local netLabel: TextLabel
local capacityLabel: TextLabel
local phaseLabel: TextLabel
local progressTrack: Frame
local progressFill: Frame
local autoButton: TextButton
local autoStroke: UIStroke
local autoStatusDot: Frame
local challengeButton: TextButton
local challengeStroke: UIStroke
local challengeStatusDot: Frame
local challengeBtnLabel: TextLabel
local cancelButton: TextButton
local challengeBarFrame: Frame
local challengeBarStroke: UIStroke
local challengeResistingLabel: TextLabel
local challengeGoodZone: Frame
local challengePerfectZone: Frame
local challengeCursor: Frame
local feedbackPill: Frame
local feedbackLabel: TextLabel

local currentState = CastingConstants.STATES.Idle
local currentAutoCast = false
local phaseStartTime = 0
local phaseDuration = 0
local feedbackExpiry = 0
local challengeTimingActive = false
local challengeStartTime = 0
local challengeDuration = 0
local seatConn: RBXScriptConnection? = nil
local castAction: TextButton
local aimReticle: Frame
local aimArmed = false
local refreshAction: (() -> ())? = nil
local netArt: Frame? = nil
local netArtId = ""
local revealCard: Frame
local revealTitle: TextLabel
local revealMeta: TextLabel
local revealVersion = 0
local hudCluster: Frame

local function isSeatedInTrawler(): boolean
	local char = localPlayer.Character
	local humanoid = if char then char:FindFirstChildOfClass("Humanoid") else nil
	local seatPart = if humanoid then humanoid.SeatPart else nil
	if not seatPart then
		return false
	end
	local boatModel = seatPart.Parent
	local activeBoats = workspace:FindFirstChild("ActiveBoats")
	if boatModel and boatModel:IsA("Model") and activeBoats and boatModel.Parent == activeBoats then
		return boatModel:GetAttribute("BoatId") == "Trawler" and boatModel:GetAttribute("OwnerUserId") == localPlayer.UserId
	end
	return false
end

local function showFeedback(message: string, bgColor: Color3)
	if not feedbackPill or not feedbackLabel then
		return
	end
	if revealCard then
		revealCard.Visible = false
		revealVersion += 1
		local gui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if gui then gui:SetAttribute("NauticalCatchReveal", false) end
	end
	feedbackLabel.Text = message
	feedbackPill.BackgroundColor3 = bgColor
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local storyHud = if playerGui then playerGui:FindFirstChild("StoryHUD") else nil
	local banner = if storyHud then storyHud:FindFirstChild("StoryUnlockBanner", true) else nil
	local storyVisible = banner ~= nil and banner:IsA("GuiObject") and banner.Visible
	feedbackPill.Position = UDim2.new(0.5, 0, 1, if storyVisible then -178 else -94)
	feedbackPill.Visible = true
	feedbackExpiry = os.clock() + 3.0
end

local function getEffectiveNetCapacity(netSpec: NetConfig.NetSpec?): number
	local baseCap = if netSpec then netSpec.Capacity else 5
	local bonusAttr = localPlayer:GetAttribute("EquippedNetSizeBonus")
	local bonus = if typeof(bonusAttr) == "number" and bonusAttr == bonusAttr and bonusAttr > 0
		then math.floor(bonusAttr)
		else 0
	local magnetBonus = if netSpec and netSpec.IsSpecial and netSpec.SpecialPerk == "Magnet" then 2 else 0
	local trawlerBonus = if isSeatedInTrawler() then 3 else 0
	return baseCap + bonus + magnetBonus + trawlerBonus
end

local function refreshNetBadge()
	if not netLabel or not accentDot then
		return
	end
	local attr = localPlayer:GetAttribute("EquippedNet")
	local netSpec = NetConfig.Get(if typeof(attr) == "string" then attr else NetConfig.DefaultNetId)
	if netSpec then
		if netArt and netArtId ~= netSpec.Id then
			netArt:Destroy()
			netArt = Art.Draw(accentDot.Parent :: GuiObject, "Net", UDim2.new(0, 2, 0.5, -23), Vector2.new(48, 46), netSpec.Id, netSpec.Color)
			netArtId = netSpec.Id
		end
		netLabel.Text = netSpec.DisplayName
		accentDot.BackgroundColor3 = netSpec.Color
		if capacityLabel and (currentState == CastingConstants.STATES.Idle or currentState == CastingConstants.STATES.Cooldown) then
			capacityLabel.Text = string.format("0/%d", getEffectiveNetCapacity(netSpec))
		end
	else
		netLabel.Text = "Net"
		accentDot.BackgroundColor3 = Color3.fromRGB(200, 210, 225)
	end
end

local function refreshAutoButton()
	if not autoButton or not autoStatusDot or not autoStroke then
		return
	end
	if currentAutoCast then
		autoButton.BackgroundColor3 = Color3.fromRGB(38, 168, 114)
		autoButton.BackgroundTransparency = 0.08
		autoStatusDot.BackgroundColor3 = Color3.fromRGB(175, 255, 215)
		autoStroke.Color = Color3.fromRGB(255, 255, 255)
		autoStroke.Transparency = 0.35
	else
		autoButton.BackgroundColor3 = Color3.fromRGB(24, 31, 44)
		autoButton.BackgroundTransparency = 0.18
		autoStatusDot.BackgroundColor3 = Color3.fromRGB(130, 142, 160)
		autoStroke.Color = Color3.fromRGB(115, 140, 165)
		autoStroke.Transparency = 0.72
	end
end

local function refreshChallengeButton()
	if not challengeButton or not challengeStatusDot or not challengeStroke or not challengeBtnLabel then
		return
	end
	if challengeTimingActive then
		challengeButton.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
		challengeButton.BackgroundTransparency = 0.05
		challengeStatusDot.BackgroundColor3 = Color3.fromRGB(255, 246, 200)
		challengeStroke.Color = Color3.fromRGB(255, 232, 168)
		challengeStroke.Transparency = 0.2
		challengeBtnLabel.Text = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
			then "Tap!"
			else "Tap! [Q]"
		challengeBtnLabel.TextColor3 = Color3.fromRGB(25, 20, 10)
	else
		challengeButton.BackgroundColor3 = Color3.fromRGB(24, 31, 44)
		challengeButton.BackgroundTransparency = 0.18
		challengeStatusDot.BackgroundColor3 = Color3.fromRGB(248, 204, 104)
		challengeStroke.Color = Color3.fromRGB(214, 174, 92)
		challengeStroke.Transparency = 0.65
		challengeBtnLabel.Text = "Challenge"
		challengeBtnLabel.TextColor3 = Color3.fromRGB(245, 248, 255)
	end
end

local function hideChallengeTimingBar()
	challengeTimingActive = false
	challengeStartTime = 0
	challengeDuration = 0
	if challengeResistingLabel then
		challengeResistingLabel.Visible = false
	end
	if challengeBarFrame then
		challengeBarFrame.Visible = false
	end
	refreshChallengeButton()
end

local function buildGui(callbacks: HudCallbacks)
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	local existing = playerGui:FindFirstChild("NetCastingHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "NetCastingHUD"
	screenGui.ResetOnSpawn = false
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Floating feedback pill above Challenge timing bar / bottom cluster
	feedbackPill = Instance.new("Frame")
	feedbackPill.Name = "FeedbackPill"
	feedbackPill.AnchorPoint = Vector2.new(0.5, 1)
	feedbackPill.Position = UDim2.new(0.5, 0, 1, -94)
	feedbackPill.Size = UDim2.fromOffset(0, 30)
	feedbackPill.AutomaticSize = Enum.AutomaticSize.X
	feedbackPill.BackgroundColor3 = Color3.fromRGB(24, 32, 44)
	feedbackPill.BackgroundTransparency = 0.12
	feedbackPill.Visible = false
	feedbackPill.Parent = screenGui

	local fbCorner = Instance.new("UICorner")
	fbCorner.CornerRadius = UDim.new(1, 0)
	fbCorner.Parent = feedbackPill

	local fbStroke = Instance.new("UIStroke")
	fbStroke.Color = Color3.fromRGB(255, 255, 255)
	fbStroke.Transparency = 0.8
	fbStroke.Thickness = 1
	fbStroke.Parent = feedbackPill

	local fbPad = Instance.new("UIPadding")
	fbPad.PaddingLeft = UDim.new(0, 14)
	fbPad.PaddingRight = UDim.new(0, 14)
	fbPad.Parent = feedbackPill

	feedbackLabel = Instance.new("TextLabel")
	feedbackLabel.Name = "FeedbackLabel"
	feedbackLabel.Size = UDim2.fromOffset(0, 30)
	feedbackLabel.AutomaticSize = Enum.AutomaticSize.X
	feedbackLabel.BackgroundTransparency = 1
	feedbackLabel.Font = Enum.Font.GothamMedium
	feedbackLabel.TextSize = 13
	feedbackLabel.TextColor3 = Color3.fromRGB(245, 248, 255)
	feedbackLabel.Text = ""
	feedbackLabel.Parent = feedbackPill

	-- A compact, non-modal catch plate. It never captures fishing input.
	revealCard = Instance.new("Frame")
	revealCard.Name = "CatchPlate"
	revealCard.AnchorPoint = Vector2.new(0.5, 1)
	revealCard.Position = UDim2.new(0.5, 0, 1, -94)
	revealCard.Size = UDim2.fromOffset(250, 64)
	revealCard.BackgroundColor3 = NauticalUi.Colors.Panel
	revealCard.BorderSizePixel = 0
	revealCard.Visible = false
	revealCard.Parent = screenGui
	local revealCorner = Instance.new("UICorner")
	revealCorner.CornerRadius = UDim.new(0, 13)
	revealCorner.Parent = revealCard
	local revealEdge = Instance.new("UIStroke")
	revealEdge.Name = "RarityEdge"
	revealEdge.Color = NauticalUi.Colors.Brass
	revealEdge.Thickness = 2
	revealEdge.Parent = revealCard
	revealTitle = Instance.new("TextLabel")
	revealTitle.BackgroundTransparency = 1
	revealTitle.Position = UDim2.fromOffset(14, 5)
	revealTitle.Size = UDim2.new(1, -28, 0, 27)
	revealTitle.TextXAlignment = Enum.TextXAlignment.Left
	revealTitle.TextTruncate = Enum.TextTruncate.AtEnd
	revealTitle.TextTruncate = Enum.TextTruncate.AtEnd
	revealTitle.Font = Enum.Font.Garamond
	revealTitle.TextSize = 20
	revealTitle.TextColor3 = NauticalUi.Colors.Cream
	revealTitle.Parent = revealCard
	revealMeta = Instance.new("TextLabel")
	revealMeta.BackgroundTransparency = 1
	revealMeta.Position = UDim2.fromOffset(14, 33)
	revealMeta.Size = UDim2.new(1, -28, 0, 24)
	revealMeta.TextXAlignment = Enum.TextXAlignment.Left
	revealMeta.TextTruncate = Enum.TextTruncate.AtEnd
	revealMeta.TextTruncate = Enum.TextTruncate.AtEnd
	revealMeta.Font = Enum.Font.GothamMedium
	revealMeta.TextSize = 12
	revealMeta.TextColor3 = NauticalUi.Colors.Muted
	revealMeta.Parent = revealCard

	-- Sleek Challenge Mode timing bar (visible only during active Challenge window)
	challengeBarFrame = Instance.new("Frame")
	challengeBarFrame.Name = "ChallengeTimingBar"
	challengeBarFrame.AnchorPoint = Vector2.new(0.5, 1)
	challengeBarFrame.Position = UDim2.new(0.5, 0, 1, -64)
	challengeBarFrame.Size = UDim2.fromOffset(240, 18)
	challengeBarFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	challengeBarFrame.BackgroundTransparency = 0.12
	challengeBarFrame.ClipsDescendants = false
	challengeBarFrame.Visible = false
	challengeBarFrame.Parent = screenGui

	local chBarCorner = Instance.new("UICorner")
	chBarCorner.CornerRadius = UDim.new(1, 0)
	chBarCorner.Parent = challengeBarFrame

	local chBarStroke = Instance.new("UIStroke")
	chBarStroke.Color = Color3.fromRGB(245, 206, 118)
	chBarStroke.Transparency = 0.45
	chBarStroke.Thickness = 1
	chBarStroke.Parent = challengeBarFrame
	challengeBarStroke = chBarStroke

	challengeResistingLabel = Instance.new("TextLabel")
	challengeResistingLabel.Name = "ResistingLabel"
	challengeResistingLabel.AnchorPoint = Vector2.new(0.5, 0)
	challengeResistingLabel.Position = UDim2.new(0.5, 0, 0, -18)
	challengeResistingLabel.Size = UDim2.fromOffset(140, 16)
	challengeResistingLabel.BackgroundTransparency = 1
	challengeResistingLabel.Font = Enum.Font.GothamBold
	challengeResistingLabel.TextSize = 11
	challengeResistingLabel.TextColor3 = Color3.fromRGB(255, 132, 112)
	challengeResistingLabel.Text = "Resisting!"
	challengeResistingLabel.Visible = false
	challengeResistingLabel.Parent = challengeBarFrame

	challengeGoodZone = Instance.new("Frame")
	challengeGoodZone.Name = "GoodZone"
	challengeGoodZone.AnchorPoint = Vector2.new(0.5, 0.5)
	challengeGoodZone.Position = UDim2.fromScale(0.62, 0.5)
	challengeGoodZone.Size = UDim2.new(0.38, 0, 1, -4)
	challengeGoodZone.BackgroundColor3 = Color3.fromRGB(64, 205, 162)
	challengeGoodZone.BackgroundTransparency = 0.35
	challengeGoodZone.BorderSizePixel = 0
	challengeGoodZone.ZIndex = 2
	challengeGoodZone.Parent = challengeBarFrame

	local goodCorner = Instance.new("UICorner")
	goodCorner.CornerRadius = UDim.new(1, 0)
	goodCorner.Parent = challengeGoodZone

	challengePerfectZone = Instance.new("Frame")
	challengePerfectZone.Name = "PerfectZone"
	challengePerfectZone.AnchorPoint = Vector2.new(0.5, 0.5)
	challengePerfectZone.Position = UDim2.fromScale(0.62, 0.5)
	challengePerfectZone.Size = UDim2.new(0.16, 0, 1, -2)
	challengePerfectZone.BackgroundColor3 = Color3.fromRGB(255, 214, 92)
	challengePerfectZone.BackgroundTransparency = 0.1
	challengePerfectZone.BorderSizePixel = 0
	challengePerfectZone.ZIndex = 3
	challengePerfectZone.Parent = challengeBarFrame

	local perfCorner = Instance.new("UICorner")
	perfCorner.CornerRadius = UDim.new(1, 0)
	perfCorner.Parent = challengePerfectZone

	challengeCursor = Instance.new("Frame")
	challengeCursor.Name = "Cursor"
	challengeCursor.AnchorPoint = Vector2.new(0.5, 0.5)
	challengeCursor.Position = UDim2.fromScale(0, 0.5)
	challengeCursor.Size = UDim2.fromOffset(4, 22)
	challengeCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	challengeCursor.BorderSizePixel = 0
	challengeCursor.ZIndex = 4
	challengeCursor.Parent = challengeBarFrame

	local cursorCorner = Instance.new("UICorner")
	cursorCorner.CornerRadius = UDim.new(1, 0)
	cursorCorner.Parent = challengeCursor

	-- Bottom-center pill cluster
	local cluster = Instance.new("Frame")
	hudCluster = cluster
	cluster.Name = "HudCluster"
	cluster.AnchorPoint = Vector2.new(0.5, 1)
	cluster.Position = UDim2.new(0.5, 0, 1, -20)
	cluster.Size = UDim2.fromOffset(0, 38)
	cluster.AutomaticSize = Enum.AutomaticSize.X
	cluster.BackgroundTransparency = 1
	cluster.Parent = screenGui
	local function updateClusterVisibility()
		cluster.Visible = playerGui:GetAttribute("NauticalModalOpen") ~= true
	end
	playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateClusterVisibility)
	updateClusterVisibility()

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 8)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = cluster

	-- Compact, non-blocking Co-op Crew / Shared Net Pill (hidden solo)
	coopPill = Instance.new("Frame")
	coopPill.Name = "CoopPill"
	coopPill.LayoutOrder = 0
	coopPill.Size = UDim2.fromOffset(0, 38)
	coopPill.AutomaticSize = Enum.AutomaticSize.X
	coopPill.BackgroundColor3 = Color3.fromRGB(18, 28, 38)
	coopPill.BackgroundTransparency = 0.16
	coopPill.Active = false
	coopPill.Visible = false
	coopPill.Parent = cluster

	local coopCorner = Instance.new("UICorner")
	coopCorner.CornerRadius = UDim.new(0, 14)
	coopCorner.Parent = coopPill

	coopStroke = Instance.new("UIStroke")
	coopStroke.Color = Color3.fromRGB(98, 224, 198)
	coopStroke.Transparency = 0.45
	coopStroke.Thickness = 1
	coopStroke.Parent = coopPill

	local coopPad = Instance.new("UIPadding")
	coopPad.PaddingLeft = UDim.new(0, 10)
	coopPad.PaddingRight = UDim.new(0, 10)
	coopPad.Parent = coopPill

	local coopInner = Instance.new("UIListLayout")
	coopInner.FillDirection = Enum.FillDirection.Horizontal
	coopInner.VerticalAlignment = Enum.VerticalAlignment.Center
	coopInner.Padding = UDim.new(0, 6)
	coopInner.Parent = coopPill

	coopDot = Instance.new("Frame")
	coopDot.Name = "CoopDot"
	coopDot.Size = UDim2.fromOffset(7, 7)
	coopDot.BackgroundColor3 = Color3.fromRGB(98, 224, 198)
	coopDot.BorderSizePixel = 0
	coopDot.Active = false
	coopDot.Parent = coopPill

	local coopDotCorner = Instance.new("UICorner")
	coopDotCorner.CornerRadius = UDim.new(1, 0)
	coopDotCorner.Parent = coopDot

	coopLabel = Instance.new("TextLabel")
	coopLabel.Name = "CoopLabel"
	coopLabel.Size = UDim2.fromOffset(0, 22)
	coopLabel.AutomaticSize = Enum.AutomaticSize.X
	coopLabel.BackgroundTransparency = 1
	coopLabel.Font = Enum.Font.GothamBold
	coopLabel.TextSize = 11
	coopLabel.TextColor3 = Color3.fromRGB(205, 248, 238)
	coopLabel.Text = ""
	coopLabel.Active = false
	coopLabel.Parent = coopPill

	-- Compact Net Badge (clickable quick-switcher)
	local netBadge = Instance.new("TextButton")
	netBadge.Name = "NetBadge"
	netBadge.LayoutOrder = 1
	netBadge.Size = UDim2.fromOffset(240, 52)
	netBadge.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	netBadge.BackgroundTransparency = 0.2
	netBadge.ClipsDescendants = true
	netBadge.Text = ""
	netBadge.AutoButtonColor = true
	netBadge.Parent = cluster
	Art.Feedback(netBadge)

	netBadge.MouseButton1Click:Connect(function()
		if callbacks.onNetBadgeClicked then
			callbacks.onNetBadgeClicked()
		end
	end)

	local badgeCorner = Instance.new("UICorner")
	badgeCorner.CornerRadius = UDim.new(0, 14)
	badgeCorner.Parent = netBadge

	local badgeStroke = Instance.new("UIStroke")
	badgeStroke.Color = Color3.fromRGB(130, 175, 210)
	badgeStroke.Transparency = 0.74
	badgeStroke.Thickness = 1
	badgeStroke.Parent = netBadge

	accentDot = Instance.new("Frame")
	accentDot.Name = "AccentDot"
	accentDot.AnchorPoint = Vector2.new(0, 0.5)
	accentDot.Position = UDim2.new(0, 12, 0.5, -1)
	accentDot.Size = UDim2.fromOffset(8, 8)
	accentDot.BorderSizePixel = 0
	accentDot.Parent = netBadge
	accentDot.Visible = false
	netArt = Art.Draw(netBadge, "Net", UDim2.new(0, 2, 0.5, -23), Vector2.new(48, 46), nil, nil)

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = accentDot

	netLabel = Instance.new("TextLabel")
	netLabel.Name = "NetLabel"
	netLabel.AnchorPoint = Vector2.new(0, 0.5)
	netLabel.Position = UDim2.new(0, 51, 0.5, -1)
	netLabel.Size = UDim2.fromOffset(124, 22)
	netLabel.BackgroundTransparency = 1
	netLabel.Font = Enum.Font.Garamond
	netLabel.TextSize = 18
	netLabel.TextXAlignment = Enum.TextXAlignment.Left
	netLabel.TextColor3 = Color3.fromRGB(236, 242, 250)
	netLabel.Text = "Twine Net"
	netLabel.Parent = netBadge

	capacityLabel = Instance.new("TextLabel")
	capacityLabel.Name = "CapacityLabel"
	capacityLabel.AnchorPoint = Vector2.new(1, 0.5)
	capacityLabel.Position = UDim2.new(1, -12, 0.5, -1)
	capacityLabel.Size = UDim2.fromOffset(48, 22)
	capacityLabel.BackgroundTransparency = 1
	capacityLabel.Font = Enum.Font.GothamBold
	capacityLabel.TextSize = 13
	capacityLabel.TextXAlignment = Enum.TextXAlignment.Right
	capacityLabel.TextColor3 = Color3.fromRGB(250, 236, 175)
	capacityLabel.Text = "0/5"
	capacityLabel.Parent = netBadge

	phaseLabel = Instance.new("TextLabel")
	phaseLabel.Name = "FishingPhase"
	phaseLabel.Position = UDim2.fromOffset(51, 27)
	phaseLabel.Size = UDim2.new(1, -63, 0, 16)
	phaseLabel.BackgroundTransparency = 1
	phaseLabel.Font = Enum.Font.GothamMedium
	phaseLabel.TextSize = 11
	phaseLabel.TextXAlignment = Enum.TextXAlignment.Left
	phaseLabel.TextColor3 = NauticalUi.Colors.Sea
	phaseLabel.Visible = false
	phaseLabel.Parent = netBadge

	-- Subtle bottom progress bar (shown only during Soaking / Hauling)
	progressTrack = Instance.new("Frame")
	progressTrack.Name = "ProgressTrack"
	progressTrack.AnchorPoint = Vector2.new(0.5, 1)
	progressTrack.Position = UDim2.new(0.5, 0, 1, -3)
	progressTrack.Size = UDim2.new(1, -22, 0, 4)
	progressTrack.BackgroundColor3 = Color3.fromRGB(45, 56, 72)
	progressTrack.BorderSizePixel = 0
	progressTrack.Visible = false
	progressTrack.Parent = netBadge

	local trackCorner = Instance.new("UICorner")
	trackCorner.CornerRadius = UDim.new(1, 0)
	trackCorner.Parent = progressTrack

	progressFill = Instance.new("Frame")
	progressFill.Name = "ProgressFill"
	progressFill.Size = UDim2.new(0, 0, 1, 0)
	progressFill.BackgroundColor3 = Color3.fromRGB(80, 235, 190)
	progressFill.BorderSizePixel = 0
	progressFill.Parent = progressTrack

	local fillCorner = Instance.new("UICorner")
	fillCorner.CornerRadius = UDim.new(1, 0)
	fillCorner.Parent = progressFill

	-- Sleek "Auto" Toggle Pill Button
	autoButton = Instance.new("TextButton")
	autoButton.Name = "AutoButton"
	autoButton.LayoutOrder = 2
	autoButton.Size = UDim2.fromOffset(80, 38)
	autoButton.Text = ""
	autoButton.AutoButtonColor = true
	autoButton.Parent = cluster
	Art.Feedback(autoButton)

	local autoCorner = Instance.new("UICorner")
	autoCorner.CornerRadius = UDim.new(1, 0)
	autoCorner.Parent = autoButton

	autoStroke = Instance.new("UIStroke")
	autoStroke.Thickness = 1
	autoStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	autoStroke.Parent = autoButton

	autoStatusDot = Instance.new("Frame")
	autoStatusDot.Name = "StatusDot"
	autoStatusDot.AnchorPoint = Vector2.new(0, 0.5)
	autoStatusDot.Position = UDim2.new(0, 14, 0.5, 0)
	autoStatusDot.Size = UDim2.fromOffset(8, 8)
	autoStatusDot.BorderSizePixel = 0
	autoStatusDot.Parent = autoButton

	local statusCorner = Instance.new("UICorner")
	statusCorner.CornerRadius = UDim.new(1, 0)
	statusCorner.Parent = autoStatusDot

	local autoLabel = Instance.new("TextLabel")
	autoLabel.Name = "AutoLabel"
	autoLabel.AnchorPoint = Vector2.new(1, 0.5)
	autoLabel.Position = UDim2.new(1, -13, 0.5, 0)
	autoLabel.Size = UDim2.fromOffset(40, 22)
	autoLabel.BackgroundTransparency = 1
	autoLabel.Font = Enum.Font.GothamBold
	autoLabel.TextSize = 13
	autoLabel.TextXAlignment = Enum.TextXAlignment.Left
	autoLabel.TextColor3 = Color3.new(1, 1, 1)
	autoLabel.Text = "Auto"
	autoLabel.Parent = autoButton

	autoButton.Activated:Connect(function()
		callbacks.onToggleAutoCast()
	end)

	-- Compact "Challenge" Pill Button (Right alongside Auto)
	challengeButton = Instance.new("TextButton")
	challengeButton.Name = "ChallengeButton"
	challengeButton.LayoutOrder = 3
	challengeButton.Size = UDim2.fromOffset(108, 38)
	challengeButton.Text = ""
	challengeButton.AutoButtonColor = true
	challengeButton.Parent = cluster
	Art.Feedback(challengeButton)

	local chCorner = Instance.new("UICorner")
	chCorner.CornerRadius = UDim.new(1, 0)
	chCorner.Parent = challengeButton

	challengeStroke = Instance.new("UIStroke")
	challengeStroke.Thickness = 1
	challengeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	challengeStroke.Parent = challengeButton

	challengeStatusDot = Instance.new("Frame")
	challengeStatusDot.Name = "StatusDot"
	challengeStatusDot.AnchorPoint = Vector2.new(0, 0.5)
	challengeStatusDot.Position = UDim2.new(0, 12, 0.5, 0)
	challengeStatusDot.Size = UDim2.fromOffset(8, 8)
	challengeStatusDot.BorderSizePixel = 0
	challengeStatusDot.Parent = challengeButton

	local chDotCorner = Instance.new("UICorner")
	chDotCorner.CornerRadius = UDim.new(1, 0)
	chDotCorner.Parent = challengeStatusDot

	challengeBtnLabel = Instance.new("TextLabel")
	challengeBtnLabel.Name = "ChallengeLabel"
	challengeBtnLabel.AnchorPoint = Vector2.new(1, 0.5)
	challengeBtnLabel.Position = UDim2.new(1, -12, 0.5, 0)
	challengeBtnLabel.Size = UDim2.fromOffset(72, 22)
	challengeBtnLabel.BackgroundTransparency = 1
	challengeBtnLabel.Font = Enum.Font.GothamBold
	challengeBtnLabel.TextSize = 13
	challengeBtnLabel.TextXAlignment = Enum.TextXAlignment.Left
	challengeBtnLabel.TextColor3 = Color3.fromRGB(245, 248, 255)
	challengeBtnLabel.Text = "Challenge"
	challengeBtnLabel.Parent = challengeButton

	challengeButton.Activated:Connect(function()
		if callbacks.onChallengeAction then
			callbacks.onChallengeAction()
		end
	end)

	-- Touch-accessible Cancel Pill Button (visible only while Casting or Soaking)
	cancelButton = Instance.new("TextButton")
	cancelButton.Name = "CancelButton"
	cancelButton.LayoutOrder = 4
	cancelButton.Size = UDim2.fromOffset(78, 38)
	cancelButton.BackgroundColor3 = Color3.fromRGB(142, 46, 54)
	cancelButton.BackgroundTransparency = 0.12
	cancelButton.Font = Enum.Font.GothamBold
	cancelButton.TextSize = 13
	cancelButton.TextColor3 = Color3.fromRGB(255, 240, 242)
	cancelButton.Text = "Cancel"
	cancelButton.AutoButtonColor = true
	cancelButton.Visible = false
	cancelButton.Parent = cluster
	Art.Feedback(cancelButton)

	local cancelCorner = Instance.new("UICorner")
	cancelCorner.CornerRadius = UDim.new(1, 0)
	cancelCorner.Parent = cancelButton

	local cancelStroke = Instance.new("UIStroke")
	cancelStroke.Color = Color3.fromRGB(255, 165, 170)
	cancelStroke.Transparency = 0.5
	cancelStroke.Thickness = 1
	cancelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cancelStroke.Parent = cancelButton

	cancelButton.Activated:Connect(function()
		callbacks.onCancelCast()
	end)

	local function reflowCluster()
		local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
		local camera = workspace.CurrentCamera
		if touch and camera then
			revealCard.Size = UDim2.fromOffset(214, 64)
			cluster.Size = UDim2.fromOffset(math.max(200, math.min(460, camera.ViewportSize.X - 110)), 0)
			cluster.AutomaticSize = Enum.AutomaticSize.Y
			cluster.Position = UDim2.new(0.5, 0, 1, -12)
			layout.Wraps = true
			layout.Padding = UDim.new(0, 6)
			netBadge.Size = UDim2.fromOffset(190, 48)
			netLabel.Size = UDim2.fromOffset(78, 22)
			netLabel.TextTruncate = Enum.TextTruncate.AtEnd
			autoButton.Size = UDim2.fromOffset(68, 48)
			challengeButton.Size = UDim2.fromOffset(98, 48)
			cancelButton.Size = UDim2.fromOffset(72, 48)
			autoLabel.Position = UDim2.new(0, 27, 0.5, 0)
			autoLabel.AnchorPoint = Vector2.new(0, 0.5)
			autoLabel.Size = UDim2.fromOffset(36, 22)
			challengeBtnLabel.Position = UDim2.new(0, 26, 0.5, 0)
			challengeBtnLabel.AnchorPoint = Vector2.new(0, 0.5)
			challengeBtnLabel.Size = UDim2.fromOffset(70, 22)
		else
			revealCard.Size = UDim2.fromOffset(250, 64)
			cluster.AutomaticSize = Enum.AutomaticSize.X
			cluster.Size = UDim2.fromOffset(0, 38)
			cluster.Position = UDim2.new(0.5, 0, 1, -20)
			layout.Wraps = false
			layout.Padding = UDim.new(0, 8)
			netBadge.Size = UDim2.fromOffset(240, 52)
			netLabel.Size = UDim2.fromOffset(124, 22)
			autoButton.Size = UDim2.fromOffset(80, 38)
			challengeButton.Size = UDim2.fromOffset(108, 38)
			cancelButton.Size = UDim2.fromOffset(78, 38)
			autoLabel.AnchorPoint = Vector2.new(1, 0.5)
			autoLabel.Position = UDim2.new(1, -13, 0.5, 0)
			autoLabel.Size = UDim2.fromOffset(40, 22)
			challengeBtnLabel.AnchorPoint = Vector2.new(1, 0.5)
			challengeBtnLabel.Position = UDim2.new(1, -12, 0.5, 0)
			challengeBtnLabel.Size = UDim2.fromOffset(72, 22)
		end
	end
	local viewportConnection: RBXScriptConnection? = nil
	local function bindViewport()
		if viewportConnection then viewportConnection:Disconnect() end
		local camera = workspace.CurrentCamera
		if camera then viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(reflowCluster) end
		reflowCluster()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(reflowCluster)
	bindViewport()

	-- Keep the primary action separate from the responsive bottom cluster.
	local actionLayer = Instance.new("ScreenGui")
	actionLayer.Name = "NauticalCastAction"
	actionLayer.ResetOnSpawn = false
	actionLayer.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	actionLayer.DisplayOrder = 15
	actionLayer.Parent = playerGui
	screenGui.Destroying:Connect(function() actionLayer:Destroy() end)
	castAction = Instance.new("TextButton")
	castAction.Name = "CastNet"
	castAction.AnchorPoint = Vector2.new(1, 1)
	castAction.Size = UDim2.fromOffset(156, 56)
	castAction.BackgroundColor3 = NauticalUi.Colors.Sea
	castAction.TextColor3 = NauticalUi.Colors.Deep
	castAction.Font = Enum.Font.Garamond
	castAction.TextSize = 21
	castAction.Text = ""
	castAction.Parent = actionLayer
	local actionCorner = Instance.new("UICorner")
	actionCorner.CornerRadius = UDim.new(0, 14)
	actionCorner.Parent = castAction
	local actionStroke = Instance.new("UIStroke")
	actionStroke.Color = NauticalUi.Colors.LightBrass
	actionStroke.Thickness = 2
	actionStroke.Parent = castAction
	NauticalUi.Button(castAction)
	Art.Feedback(castAction)
	local actionTrim = Instance.new("Frame")
	actionTrim.Name = "BrassTrim"
	actionTrim.Position = UDim2.new(0, 14, 1, -5)
	actionTrim.Size = UDim2.new(1, -28, 0, 2)
	actionTrim.BackgroundColor3 = NauticalUi.Colors.LightBrass
	actionTrim.BorderSizePixel = 0
	actionTrim.Parent = castAction
	Art.Draw(castAction, "Net", UDim2.new(0, 2, 0.5, -24), Vector2.new(48, 48))
	local actionLabel = Instance.new("TextLabel")
	actionLabel.BackgroundTransparency = 1
	actionLabel.Position = UDim2.fromOffset(46, 0)
	actionLabel.Size = UDim2.new(1, -50, 1, 0)
	actionLabel.Font = Enum.Font.Garamond
	actionLabel.TextSize = 23
	actionLabel.TextColor3 = NauticalUi.Colors.Deep
	actionLabel.Parent = castAction
	local aimHint = Instance.new("TextLabel")
	aimHint.Name = "AimInstruction"
	aimHint.AnchorPoint = Vector2.new(1, 1)
	aimHint.Size = UDim2.fromOffset(184, 36)
	aimHint.BackgroundColor3 = NauticalUi.Colors.Panel
	aimHint.TextColor3 = NauticalUi.Colors.Cream
	aimHint.Font = Enum.Font.GothamMedium
	aimHint.TextSize = 13
	aimHint.Text = "Hold, aim, then release"
	aimHint.Parent = actionLayer
	local hintCorner = Instance.new("UICorner")
	hintCorner.CornerRadius = UDim.new(0, 10)
	hintCorner.Parent = aimHint
	aimReticle = Instance.new("Frame")
	aimReticle.Name = "ControllerAim"
	aimReticle.AnchorPoint = Vector2.new(0.5, 0.5)
	aimReticle.Position = UDim2.fromScale(0.5, 0.5)
	aimReticle.Size = UDim2.fromOffset(20, 20)
	aimReticle.BackgroundTransparency = 1
	aimReticle.Visible = false
	aimReticle.Parent = actionLayer
	local reticleCorner = Instance.new("UICorner")
	reticleCorner.CornerRadius = UDim.new(1, 0)
	reticleCorner.Parent = aimReticle
	local reticleStroke = Instance.new("UIStroke")
	reticleStroke.Color = NauticalUi.Colors.LightBrass
	reticleStroke.Thickness = 2
	reticleStroke.Parent = aimReticle
	local lastPreferred = UserInputService.PreferredInput
	local function updateAction()
		local preferred = UserInputService.PreferredInput
		local touch = preferred == Enum.PreferredInput.Touch
		local controller = preferred == Enum.PreferredInput.Gamepad
		if preferred ~= lastPreferred then
			lastPreferred = preferred
			aimArmed = false
			if callbacks.onTouchAimChanged then callbacks.onTouchAimChanged(false) end
		end
		castAction.Position = UDim2.new(1, -18, 1, if touch then -145 else -76)
		castAction.Visible = currentState == CastingConstants.STATES.Idle and not currentAutoCast
			and localPlayer:GetAttribute("PhotoModeActive") ~= true
			and playerGui:GetAttribute("NauticalModalOpen") ~= true
		if not castAction.Visible or controller then
			aimArmed = false
			if callbacks.onTouchAimChanged then callbacks.onTouchAimChanged(false) end
		end
		actionLabel.Text = if aimArmed then "Cancel Aim" else "Cast Net"
		aimHint.Text = if touch then "Hold, aim, then release" else "Click water to cast"
		aimHint.Position = UDim2.new(1, -18, 1, if touch then -207 else -138)
		aimHint.Visible = aimArmed and castAction.Visible
		aimReticle.Visible = controller and castAction.Visible
	end
	refreshAction = updateAction
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateAction)
	localPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateAction)
	playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateAction)
	castAction.Activated:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			if callbacks.onCenterCast then
				local ok, reason = callbacks.onCenterCast()
				if not ok and reason then showFeedback(reason, NauticalUi.Colors.Panel) end
			end
		else
			aimArmed = not aimArmed
			if callbacks.onTouchAimChanged and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
				callbacks.onTouchAimChanged(aimArmed)
			end
			updateAction()
		end
	end)
	updateAction()

	refreshNetBadge()
	refreshAutoButton()
	refreshChallengeButton()
end

function NetHudController.ShowAimReason(reason: string)
	showFeedback(reason, NauticalUi.Colors.Panel)
end

local function refreshCoopPill(coop: { [string]: any })
	if not coopPill or not coopLabel or not coopDot or not coopStroke then
		return
	end
	local sameBoatAllies = if typeof(coop.sameBoatAllies) == "number" then coop.sameBoatAllies else 0
	local sharedAllies = if typeof(coop.sharedAllies) == "number" then coop.sharedAllies else 0
	local bonusLuckPct = if typeof(coop.bonusLuckPct) == "number" then coop.bonusLuckPct else 0

	if sameBoatAllies <= 0 and sharedAllies <= 0 then
		coopPill.Visible = false
		return
	end

	coopPill.Visible = true
	if sharedAllies > 0 then
		coopDot.BackgroundColor3 = Color3.fromRGB(255, 212, 92)
		coopStroke.Color = Color3.fromRGB(255, 212, 92)
		coopLabel.Text = string.format("Shared • +%d%% Luck", bonusLuckPct)
	else
		coopDot.BackgroundColor3 = Color3.fromRGB(98, 224, 198)
		coopStroke.Color = Color3.fromRGB(98, 224, 198)
		coopLabel.Text = string.format("Boat ×%d • +%d%% Luck", sameBoatAllies + 1, bonusLuckPct)
	end
end

function NetHudController.OnCastStateChanged(payload: { [string]: any })
	local state = if typeof(payload.state) == "string" then payload.state else CastingConstants.STATES.Idle
	local stateChanged = state ~= currentState
	currentState = state
	if stateChanged or typeof(payload.errorCode) == "string" then
		aimArmed = false
		if typeof(payload.errorCode) == "string" and refreshAction then refreshAction() end
	end

	if typeof(payload.autoCastEnabled) == "boolean" then
		currentAutoCast = payload.autoCastEnabled
		refreshAutoButton()
	end
	if refreshAction then refreshAction() end
	if typeof(payload.coop) == "table" then
		refreshCoopPill(payload.coop)
	end

	local netAttr = localPlayer:GetAttribute("EquippedNet")
	local netSpec = NetConfig.Get(if typeof(netAttr) == "string" then netAttr else NetConfig.DefaultNetId)
	local defaultCap = getEffectiveNetCapacity(netSpec)
	local capacity = if typeof(payload.capacity) == "number" then payload.capacity else defaultCap
	local caughtCount = if typeof(payload.caughtCount) == "number" then payload.caughtCount else 0

	if state == CastingConstants.STATES.Idle or state == CastingConstants.STATES.Cooldown then
		capacityLabel.Text = string.format("0/%d", defaultCap)
	else
		capacityLabel.Text = string.format("%d/%d", caughtCount, capacity)
	end

	local showProgress = state == CastingConstants.STATES.Soaking or state == CastingConstants.STATES.Hauling
	progressTrack.Visible = showProgress
	phaseLabel.Visible = showProgress
	netLabel.Position = UDim2.new(0, 51, 0.5, if showProgress then -11 else -1)
	capacityLabel.Position = UDim2.new(1, -12, 0.5, if showProgress then -11 else -1)
	if showProgress then
		phaseLabel.Text = if state == CastingConstants.STATES.Soaking then "Soaking" else "Hauling"
		phaseLabel.TextColor3 = if state == CastingConstants.STATES.Soaking then NauticalUi.Colors.Sea else NauticalUi.Colors.LightBrass
	end
	if cancelButton then
		cancelButton.Visible = state == CastingConstants.STATES.Casting or state == CastingConstants.STATES.Soaking
	end

	if state == CastingConstants.STATES.Soaking then
		progressFill.BackgroundColor3 = Color3.fromRGB(80, 235, 190)
	elseif state == CastingConstants.STATES.Hauling then
		progressFill.BackgroundColor3 = Color3.fromRGB(255, 210, 95)
	end

	if showProgress and typeof(payload.duration) == "number" and payload.duration > 0 then
		phaseStartTime = os.clock()
		phaseDuration = payload.duration
	elseif stateChanged and not showProgress then
		phaseDuration = 0
		progressFill.Size = UDim2.new(0, 0, 1, 0)
	end

	if typeof(payload.challengeWindow) == "table" then
		local win = payload.challengeWindow
		if
			typeof(win.startTime) == "number"
			and typeof(win.duration) == "number"
			and win.duration > 0
			and typeof(win.targetCenter) == "number"
		then
			local perfHalf = if typeof(win.perfectHalfWidth) == "number"
				then win.perfectHalfWidth
				else CastingConstants.CHALLENGE_PERFECT_HALF_WIDTH
			local goodHalf = if typeof(win.goodHalfWidth) == "number"
				then win.goodHalfWidth
				else CastingConstants.CHALLENGE_GOOD_HALF_WIDTH
			local center = math.clamp(win.targetCenter, 0.1, 0.9)
			local isResisting = payload.isResisting == true or win.isResisting == true

			challengeStartTime = win.startTime
			challengeDuration = win.duration
			challengeTimingActive = true

			if challengeResistingLabel then
				challengeResistingLabel.Visible = isResisting
			end
			if challengeBarStroke then
				challengeBarStroke.Color = if isResisting
					then Color3.fromRGB(255, 118, 98)
					else Color3.fromRGB(245, 206, 118)
			end
			if challengeGoodZone then
				challengeGoodZone.Position = UDim2.fromScale(center, 0.5)
				challengeGoodZone.Size = UDim2.new(math.clamp(goodHalf * 2, 0.08, 0.8), 0, 1, -4)
			end
			if challengePerfectZone then
				challengePerfectZone.Position = UDim2.fromScale(center, 0.5)
				challengePerfectZone.Size = UDim2.new(math.clamp(perfHalf * 2, 0.04, 0.4), 0, 1, -2)
			end
			if challengeCursor then
				challengeCursor.Position = UDim2.fromScale(0, 0.5)
			end
			if challengeBarFrame then
				challengeBarFrame.Visible = true
			end
			refreshChallengeButton()
		end
	end

	if typeof(payload.challengeGrade) == "string" then
		local isResisting = payload.isResisting == true
		hideChallengeTimingBar()
		if payload.challengeGrade == CastingConstants.CHALLENGE_GRADES.Perfect then
			local msg = if isResisting
				then "Perfect vs Resisting! (+3 bonus • +70% luck)"
				else "Perfect! (+2 bonus fish • +45% luck)"
			showFeedback(msg, Color3.fromRGB(168, 122, 24))
		elseif payload.challengeGrade == CastingConstants.CHALLENGE_GRADES.Good then
			local msg = if isResisting
				then "Good vs Resisting! (+2 bonus • +45% luck)"
				else "Good! (+1 bonus fish • +20% luck)"
			showFeedback(msg, Color3.fromRGB(34, 124, 94))
		elseif payload.challengeGrade == CastingConstants.CHALLENGE_GRADES.Miss then
			showFeedback("Timing missed — normal catch", Color3.fromRGB(64, 76, 94))
		end
	end

	if
		state == CastingConstants.STATES.Idle
		or state == CastingConstants.STATES.Hauling
		or state == CastingConstants.STATES.Cooldown
	then
		hideChallengeTimingBar()
	end

	if typeof(payload.errorCode) == "string" and payload.errorCode ~= "" then
		local msg = ERROR_MESSAGES[payload.errorCode] or payload.errorCode
		showFeedback(msg, Color3.fromRGB(132, 46, 52))
	end
end

function NetHudController.OnHaulCompleted(payload: { [string]: any })
	if typeof(payload) ~= "table" or typeof(payload.catches) ~= "table" then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui and playerGui:GetAttribute("NauticalModalOpen") == true then return end

	local catches = payload.catches
	local count = #catches
	local totalValue = 0
	local mutCounts: { [string]: number } = {}
	local bestSizeTier: string? = nil
	local bestSizeRank = 2
	local bestOdds = 0

	for _, entry in ipairs(catches) do
		if typeof(entry) == "table" then
			if typeof(entry.estimatedValue) == "number" then
				totalValue += entry.estimatedValue
			end
			if typeof(entry.sizeTier) == "string" then
				local sRank = FishConfig.GetSizeTierRank(entry.sizeTier)
				if sRank > bestSizeRank then
					bestSizeRank = sRank
					bestSizeTier = FishConfig.ResolveSizeTier(entry.sizeTier).DisplayName
				end
			end
			if typeof(entry.oddsDenom) == "number" and entry.oddsDenom > bestOdds then
				bestOdds = entry.oddsDenom
			end
			if typeof(entry.mutations) == "table" then
				for _, mut in ipairs(entry.mutations) do
					if typeof(mut) == "string" then
						mutCounts[mut] = (mutCounts[mut] or 0) + 1
					end
				end
			end
		end
	end

	local mutParts: { string } = {}
	for mutName, mutCount in pairs(mutCounts) do
		table.insert(mutParts, if mutCount > 1 then string.format("%dx %s", mutCount, mutName) else mutName)
	end
	table.sort(mutParts)

	local autoSoldCount = if typeof(payload.autoSoldCount) == "number" then math.max(0, math.floor(payload.autoSoldCount)) else 0
	local autoSoldCoins = if typeof(payload.autoSoldCoins) == "number" then math.max(0, math.floor(payload.autoSoldCoins)) else 0

	local parts: { string } = {}
	if count == 0 and autoSoldCount > 0 then
		table.insert(parts, string.format("Auto-sold %d fish • +%d C", autoSoldCount, autoSoldCoins))
	else
		table.insert(parts, string.format("+%d fish • %d C", count, totalValue))
		if autoSoldCount > 0 then
			table.insert(parts, string.format("(Auto-sold %d • +%d C)", autoSoldCount, autoSoldCoins))
		end
	end
	if bestSizeTier and bestOdds >= 20 then
		table.insert(parts, string.format("[%s • %s]", bestSizeTier, FishConfig.FormatOdds(bestOdds)))
	elseif bestSizeTier then
		table.insert(parts, "[" .. bestSizeTier .. "]")
	elseif bestOdds >= 20 then
		table.insert(parts, "[" .. FishConfig.FormatOdds(bestOdds) .. "]")
	end
	if #mutParts > 0 then
		table.insert(parts, "[" .. table.concat(mutParts, ", ") .. "]")
	end
	if payload.challengeGrade == CastingConstants.CHALLENGE_GRADES.Perfect or payload.challengeGrade == CastingConstants.CHALLENGE_GRADES.Good then
		table.insert(parts, "[" .. tostring(payload.challengeGrade) .. "]")
	end
	if payload.usedPity == true then
		table.insert(parts, "[Pity]")
	end

	showFeedback(table.concat(parts, " "), Color3.fromRGB(32, 92, 68))
	local featured: FishConfig.FishSpec? = nil
	local featuredEntry: { [string]: any }? = nil
	for _, entry in ipairs(catches) do
		if typeof(entry) == "table" and typeof(entry.fishId) == "string" then
			local spec = FishConfig.Get(entry.fishId)
			local mutationCount = if typeof(entry.mutations) == "table" then #entry.mutations else 0
			local previousMutationCount = if featuredEntry and typeof(featuredEntry.mutations) == "table" then #featuredEntry.mutations else 0
			if spec and (not featured or spec.RarityRank > featured.RarityRank
				or (spec.RarityRank == featured.RarityRank and mutationCount > previousMutationCount)) then
				featured = spec
				featuredEntry = entry
			end
		end
	end
	-- Auto fishing keeps its compact summary for ordinary catches.
	if not featured or not revealCard or (currentAutoCast and featured.RarityRank < 5) then return end
	local accent = if featured.RarityRank >= 5 then NauticalUi.Colors.Brass else NauticalUi.Colors.Sea
	revealTitle.Text = featured.DisplayName .. (if count > 1 then string.format("  +%d", count - 1) else "")
	local rarity = string.gsub(featured.Rarity, "(%l)(%u)", "%1 %2")
	local weight = if featuredEntry and typeof(featuredEntry.weight) == "number"
		then string.format(" · %.2f kg", featuredEntry.weight) else ""
	revealMeta.Text = rarity .. weight .. string.format(" · %d C", math.round(totalValue))
	local edge = revealCard:FindFirstChild("RarityEdge")
	if edge and edge:IsA("UIStroke") then edge.Color = accent end
	revealCard.Position = UDim2.new(0.5, 0, 1, hudCluster.Position.Y.Offset - hudCluster.AbsoluteSize.Y - 8)
	feedbackPill.Visible = false
	revealCard.Visible = true
	if playerGui then playerGui:SetAttribute("NauticalCatchReveal", true) end
	revealVersion += 1
	local version = revealVersion
	local scale = revealCard:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = revealCard
	scale.Scale = 1
	if localPlayer:GetAttribute("NauticalReducedMotion") ~= true then
		scale.Scale = 0.94
		TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if featured.RarityRank >= 5 then
			-- A single fading outline marks a rare catch without covering the world.
			local ripple = Instance.new("Frame")
			ripple.Name = "CatchRipple"
			ripple.AnchorPoint = Vector2.new(0.5, 0.5)
			ripple.Position = UDim2.fromScale(0.5, 0.5)
			ripple.Size = UDim2.fromScale(1, 1)
			ripple.BackgroundTransparency = 1
			ripple.Parent = revealCard
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(0, 13)
			round.Parent = ripple
			local stroke = Instance.new("UIStroke")
			stroke.Color = accent
			stroke.Thickness = 2
			stroke.Parent = ripple
			local info = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			TweenService:Create(stroke, info, { Transparency = 1 }):Play()
			local fade = TweenService:Create(ripple, info, { Size = UDim2.fromScale(1.12, 1.35) })
			fade.Completed:Once(function() ripple:Destroy() end)
			fade:Play()
		end
	end
	task.delay(3, function()
		if revealVersion == version and revealCard then
			revealCard.Visible = false
			if playerGui then playerGui:SetAttribute("NauticalCatchReveal", false) end
		end
	end)
end

function NetHudController.Init(callbacks: HudCallbacks)
	buildGui(callbacks)

	localPlayer:GetAttributeChangedSignal("EquippedNet"):Connect(refreshNetBadge)
	localPlayer:GetAttributeChangedSignal("EquippedNetSizeBonus"):Connect(refreshNetBadge)

	local function disconnectSeatWatcher()
		if seatConn then
			seatConn:Disconnect()
			seatConn = nil
		end
	end

	local function bindSeatWatcher(char: Model)
		disconnectSeatWatcher()
		local humanoid = char:WaitForChild("Humanoid", 10)
		if not humanoid or not humanoid:IsA("Humanoid") or localPlayer.Character ~= char then
			return
		end
		seatConn = humanoid:GetPropertyChangedSignal("SeatPart"):Connect(refreshNetBadge)
		refreshNetBadge()
	end

	localPlayer.CharacterAdded:Connect(bindSeatWatcher)
	localPlayer.CharacterRemoving:Connect(function()
		disconnectSeatWatcher()
		refreshNetBadge()
	end)
	if localPlayer.Character then
		bindSeatWatcher(localPlayer.Character)
	end

	RunService.RenderStepped:Connect(function()
		local now = os.clock()

		if feedbackPill and feedbackPill.Visible and now >= feedbackExpiry then
			feedbackPill.Visible = false
		end

		if progressTrack and progressTrack.Visible and phaseDuration > 0 then
			local alpha = math.clamp((now - phaseStartTime) / phaseDuration, 0, 1)
			progressFill.Size = UDim2.new(alpha, 0, 1, 0)
			local seconds = math.max(0, math.ceil(phaseDuration - (now - phaseStartTime)))
			local phase = if currentState == CastingConstants.STATES.Soaking then "Soaking" else "Hauling"
			local text = string.format("%s · %ds", phase, seconds)
			if phaseLabel.Text ~= text then phaseLabel.Text = text end
		end

		if challengeTimingActive and challengeBarFrame and challengeBarFrame.Visible and challengeDuration > 0 then
			local serverNow = workspace:GetServerTimeNow()
			local alpha = math.clamp((serverNow - challengeStartTime) / challengeDuration, 0, 1)
			if challengeCursor then
				challengeCursor.Position = UDim2.fromScale(alpha, 0.5)
			end
		end
	end)
end

return NetHudController
