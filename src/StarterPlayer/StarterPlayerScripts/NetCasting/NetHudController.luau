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
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))
local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local Motion = require(script.Parent.Parent:WaitForChild("HudMotion"))
local CatchRevealEffects = require(script.Parent:WaitForChild("CatchRevealEffects"))

export type HudCallbacks = {
	onToggleAutoCast: () -> (),
	onCancelCast: () -> (),
	onChallengeAction: (() -> ())?,
	onNetBadgeClicked: (() -> ())?,
	onCenterCast: (() -> (boolean, string?))?,
	onTouchAimChanged: ((boolean) -> ())?,
}

local FISH_BUYER_NAME = "Sunny Island Market"

local ERROR_MESSAGES: { [string]: string } = {
	NO_WATER_IN_RANGE = "Aim at water",
	TETHER_BROKEN = "Moved too far",
	BOAT_MOVING_TOO_FAST = "Slow down",
	SWIMMING = "Exit the water to cast",
	BUSY = "Already casting",
	INVALID_NET = "Invalid net",
	INVENTORY_FULL = "Bag full. Sell at " .. FISH_BUYER_NAME .. " to keep casting.",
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
local phaseTimeLabel: TextLabel
local progressTrack: Frame
local progressFill: Frame
local autoButton: TextButton
local autoStroke: UIStroke
local autoStatusDot: Frame
local challengeButton: TextButton
local challengeStroke: UIStroke
local challengeStatusDot: Frame
local challengeBtnLabel: TextLabel
local autoStateLabel: TextLabel
local challengeStateLabel: TextLabel
local cancelButton: TextButton
local challengeCard: Frame
local fightRequired = 0
local fightTaps = 0
local fightActive = false
local challengeBarFrame: Frame
local challengeBarStroke: UIStroke
local challengeResistingLabel: TextLabel
local challengeGoodZone: Frame
local challengePerfectZone: Frame
local challengeCursor: Frame
local feedbackPill: Frame
local feedbackLabel: TextLabel

local ACTION_DARK = Harbor.Panel
local ACTION_MINT = Harbor.Sea
local ACTION_BLUE = Harbor.Info
local ACTION_TEXT = Harbor.Shell
local ACTION_INK = Harbor.Panel

local currentState = CastingConstants.STATES.Idle
local currentAutoCast = false
local phaseStartTime = 0
local phaseDuration = 0
local feedbackExpiry = 0
local firstHaulSeen = false
local sellHintPending = false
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
local coopAvailable = false
local soakPanel: Frame
local refreshCluster: (() -> ())? = nil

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
	feedbackPill.Position = UDim2.fromScale(0.5, 0.38)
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
			netArt = Glyphs.Draw(accentDot.Parent :: GuiObject, "HarborNets", UDim2.new(0, 7, 0.5, -10), 20)
			netArtId = netSpec.Id
		end
		netLabel.Text = netSpec.DisplayName
		accentDot.BackgroundColor3 = netSpec.Color
		if capacityLabel and (currentState == CastingConstants.STATES.Idle or currentState == CastingConstants.STATES.Cooldown) then
			capacityLabel.Text = "EQUIPPED"
		end
	else
		netLabel.Text = "Net"
		accentDot.BackgroundColor3 = Color3.fromRGB(200, 210, 225)
	end
end

local autoTitleLabel: TextLabel

local function refreshAutoButton()
	if not autoButton or not autoStatusDot or not autoStroke then return end
	autoButton.BackgroundColor3 = if currentAutoCast then Color3.fromRGB(26, 83, 72) else NauticalUi.Colors.Panel
	autoButton.BackgroundTransparency = 0
	autoStroke.Color = if currentAutoCast then NauticalUi.Colors.Sea else Color3.fromRGB(65, 91, 91)
	autoStroke.Transparency = if currentAutoCast then 0.08 else 0.2
	autoStatusDot.BackgroundColor3 = if currentAutoCast then NauticalUi.Colors.Sea else NauticalUi.Colors.Muted
	if autoTitleLabel then
		autoTitleLabel.Text = if autoButton:GetAttribute("HarborSlim") then (if currentAutoCast then "Auto Net · On" else "Auto Net · Off") else "Auto Net"
	end
	if autoStateLabel then
		autoStateLabel.Text = if currentAutoCast then "Running" else "Off"
		autoStateLabel.TextColor3 = if currentAutoCast then NauticalUi.Colors.Sea else NauticalUi.Colors.Muted
	end
end

local function refreshChallengeButton()
	if not challengeButton or not challengeStatusDot or not challengeStroke or not challengeBtnLabel then return end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	local selected = playerGui and playerGui:GetAttribute("NauticalChallengeSelected") == true
	challengeButton.BackgroundColor3 = if challengeTimingActive then NauticalUi.Colors.LightBrass
		elseif selected then Color3.fromRGB(78, 61, 39) else NauticalUi.Colors.Panel
	challengeButton.BackgroundTransparency = 0
	challengeStroke.Color = if challengeTimingActive or selected then NauticalUi.Colors.LightBrass else NauticalUi.Colors.Brass
	challengeStroke.Transparency = if challengeTimingActive or selected then 0 else 0.45
	challengeBtnLabel.Text = if fightActive then ("Tap " .. tostring(fightTaps) .. "/" .. tostring(fightRequired)) elseif challengeTimingActive then
		(if UserInputService.PreferredInput == Enum.PreferredInput.Touch then "Tap!"
		elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Pull [R2]" else "Pull [Q]")
		else "Challenge"
	challengeBtnLabel.TextColor3 = if challengeTimingActive then NauticalUi.Colors.Deep else NauticalUi.Colors.Cream
	if challengeStateLabel then
		challengeStateLabel.Text = if challengeTimingActive then "Timing" elseif selected then "Manual aim" else "Precision"
		challengeStateLabel.TextColor3 = if challengeTimingActive then NauticalUi.Colors.Deep
			elseif selected then NauticalUi.Colors.LightBrass else NauticalUi.Colors.Muted
	end
end

local function hideChallengeTimingBar()
	fightActive = false
	fightRequired = 0
	fightTaps = 0
	challengeTimingActive = false
	challengeStartTime = 0
	challengeDuration = 0
	if challengeResistingLabel then
		challengeResistingLabel.Visible = false
	end
	if challengeBarFrame then
		challengeBarFrame.Visible = false
		challengeCard.Visible = false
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
	feedbackLabel.FontFace = NauticalUi.Fonts.Text
	feedbackLabel.TextSize = 13
	feedbackLabel.TextColor3 = Color3.fromRGB(245, 248, 255)
	feedbackLabel.Text = ""
	feedbackLabel.Parent = feedbackPill

	-- A compact, non-modal catch plate. It never captures fishing input.
	revealCard = Instance.new("Frame")
	revealCard.Name = "CatchPlate"
	revealCard.AnchorPoint = Vector2.new(0.5, 1)
	revealCard.Position = UDim2.new(0.5, 0, 1, -94)
	revealCard.Size = UDim2.fromOffset(260, 72)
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
	local fishIcon = Instance.new("Frame")
	fishIcon.Name = "CatchFishIcon"
	fishIcon.Position = UDim2.fromOffset(10, 17)
	fishIcon.Size = UDim2.fromOffset(39, 39)
	fishIcon.BorderSizePixel = 0
	fishIcon.BackgroundColor3 = NauticalUi.Colors.Deep
	fishIcon.Parent = revealCard
	local iconCorner = Instance.new("UICorner")
	iconCorner.CornerRadius = UDim.new(0, 9)
	iconCorner.Parent = fishIcon
	local tail = Instance.new("Frame")
	tail.Position = UDim2.fromOffset(23, 14)
	tail.Size = UDim2.fromOffset(10, 10)
	tail.Rotation = 45
	tail.BorderSizePixel = 0
	tail:SetAttribute("CatchInk", true)
	tail.Parent = fishIcon
	local body = Instance.new("Frame")
	body.Position = UDim2.fromOffset(7, 12)
	body.Size = UDim2.fromOffset(23, 14)
	body.BorderSizePixel = 0
	body:SetAttribute("CatchInk", true)
	body.Parent = fishIcon
	local bodyCorner = Instance.new("UICorner")
	bodyCorner.CornerRadius = UDim.new(1, 0)
	bodyCorner.Parent = body
	local eye = Instance.new("Frame")
	eye.Position = UDim2.fromOffset(4, 5)
	eye.Size = UDim2.fromOffset(3, 3)
	eye.BorderSizePixel = 0
	eye.BackgroundColor3 = NauticalUi.Colors.Deep
	eye.Parent = body
	local eyeCorner = Instance.new("UICorner")
	eyeCorner.CornerRadius = UDim.new(1, 0)
	eyeCorner.Parent = eye
	local kicker = Instance.new("TextLabel")
	kicker.Name = "CatchKicker"
	kicker.Position = UDim2.fromOffset(59, 6)
	kicker.Size = UDim2.new(1, -66, 0, 12)
	kicker.BackgroundTransparency = 1
	kicker.FontFace = NauticalUi.Fonts.Strong
	kicker.TextSize = 9
	kicker.TextColor3 = Harbor.Muted
	kicker.TextXAlignment = Enum.TextXAlignment.Left
	kicker.Text = "CATCH REVEALED"
	kicker.Parent = revealCard
	local accentLine = Instance.new("Frame")
	accentLine.Name = "CatchAccent"
	accentLine.Position = UDim2.new(0, 59, 1, -7)
	accentLine.Size = UDim2.fromOffset(42, 2)
	accentLine.BorderSizePixel = 0
	accentLine.Parent = revealCard
	revealTitle = Instance.new("TextLabel")
	revealTitle.BackgroundTransparency = 1
	revealTitle.Position = UDim2.fromOffset(59, 18)
	revealTitle.Size = UDim2.new(1, -67, 0, 26)
	revealTitle.TextXAlignment = Enum.TextXAlignment.Left
	revealTitle.TextTruncate = Enum.TextTruncate.AtEnd
	revealTitle.TextTruncate = Enum.TextTruncate.AtEnd
	revealTitle.FontFace = NauticalUi.Fonts.Strong
	revealTitle.TextSize = 20
	revealTitle.TextColor3 = NauticalUi.Colors.Cream
	revealTitle.Parent = revealCard
	revealMeta = Instance.new("TextLabel")
	revealMeta.BackgroundTransparency = 1
	revealMeta.Position = UDim2.fromOffset(59, 43)
	revealMeta.Size = UDim2.new(1, -67, 0, 19)
	revealMeta.TextXAlignment = Enum.TextXAlignment.Left
	revealMeta.TextTruncate = Enum.TextTruncate.AtEnd
	revealMeta.TextTruncate = Enum.TextTruncate.AtEnd
	revealMeta.FontFace = NauticalUi.Fonts.Text
	revealMeta.TextSize = 12
	revealMeta.TextColor3 = NauticalUi.Colors.Muted
	revealMeta.Parent = revealCard
	CatchRevealEffects.Init(revealCard)

	-- The Harbor Signal challenge card uses the same context dock as normal progress.
	challengeCard = Instance.new("Frame")
	challengeCard.Name = "HarborChallengeCard"
	challengeCard.BackgroundColor3 = Color3.fromRGB(20, 43, 52)
	challengeCard.BorderSizePixel = 0
	challengeCard.Visible = false
	challengeCard.Parent = screenGui
	local challengeCorner = Instance.new("UICorner")
	challengeCorner.CornerRadius = UDim.new(0, 11)
	challengeCorner.Parent = challengeCard
	local function timingText(name: string, value: string, x: number, y: number, w: number, size: number, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.Name = name
		label.Position = UDim2.fromOffset(x, y)
		label.Size = UDim2.fromOffset(w, 17)
		label.BackgroundTransparency = 1
		label.FontFace = NauticalUi.Fonts.Strong
		label.TextSize = size
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextColor3 = color
		label.Text = value
		label.Parent = challengeCard
		return label
	end
	timingText("TimingTitle", "Time your pull", 12, 8, 132, 15, Color3.fromRGB(255, 243, 220))
	timingText("TimingHint", "Hit the marked window", 12, 26, 150, 11, Color3.fromRGB(194, 211, 205))
	local timingNow = timingText("TimingNow", "NOW", 0, 8, 32, 13, Color3.fromRGB(249, 198, 106))
	timingNow.AnchorPoint = Vector2.new(1, 0)
	timingNow.Position = UDim2.new(1, -12, 0, 8)
	timingNow.TextXAlignment = Enum.TextXAlignment.Right
	-- The existing timing windows and cursor retain their server-relative math.
	challengeBarFrame = Instance.new("Frame")
	challengeBarFrame.Name = "ChallengeTimingBar"
	challengeBarFrame.AnchorPoint = Vector2.new(0.5, 1)
	challengeBarFrame.Position = UDim2.new(0.5, 0, 1, -13)
	challengeBarFrame.Size = UDim2.new(1, -24, 0, 9)
	challengeBarFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	challengeBarFrame.BackgroundTransparency = 0.12
	challengeBarFrame.ClipsDescendants = false
	challengeBarFrame.Visible = false
	challengeBarFrame.Parent = challengeCard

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
	challengeResistingLabel.AnchorPoint = Vector2.new(1, 0)
	challengeResistingLabel.Position = UDim2.new(1, -12, 0, 26)
	challengeResistingLabel.Size = UDim2.fromOffset(56, 16)
	challengeResistingLabel.TextXAlignment = Enum.TextXAlignment.Right
	challengeResistingLabel.BackgroundTransparency = 1
	challengeResistingLabel.FontFace = NauticalUi.Fonts.Strong
	challengeResistingLabel.TextSize = 11
	challengeResistingLabel.TextColor3 = Color3.fromRGB(255, 132, 112)
	challengeResistingLabel.Text = "Resisting!"
	challengeResistingLabel.Visible = false
	challengeResistingLabel.Parent = challengeCard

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
	challengeCursor.Size = UDim2.fromOffset(3, 15)
	challengeCursor.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	challengeCursor.BorderSizePixel = 0
	challengeCursor.ZIndex = 4
	challengeCursor.Parent = challengeBarFrame

	local cursorCorner = Instance.new("UICorner")
	cursorCorner.CornerRadius = UDim.new(1, 0)
	cursorCorner.Parent = challengeCursor

	-- Full-screen transparent layer. Children are anchored to their own safe edges.
	local cluster = Instance.new("Frame")
	hudCluster = cluster
	cluster.Name = "HudCluster"
	cluster.Position = UDim2.fromScale(0, 0)
	cluster.Size = UDim2.fromScale(1, 1)
	cluster.BackgroundTransparency = 1
	cluster.Parent = screenGui
	challengeCard.Parent = cluster
	local function updateClusterVisibility()
		cluster.Visible = playerGui:GetAttribute("NauticalModalOpen") ~= true and localPlayer:GetAttribute("PhotoModeActive") ~= true
	end
	playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateClusterVisibility)
	localPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateClusterVisibility)
	updateClusterVisibility()

	-- Manual Challenge guidance stays visible until the player casts or changes mode.
	local challengeHint = Instance.new("Frame")
	challengeHint.Name = "ChallengeAimGuide"
	challengeHint.AnchorPoint = Vector2.new(1, 1)
	challengeHint.Size = UDim2.fromOffset(270, 48)
	challengeHint.BackgroundColor3 = NauticalUi.Colors.Deep
	challengeHint.BackgroundTransparency = 0.06
	challengeHint.BorderSizePixel = 0
	challengeHint.Visible = false
	challengeHint.Parent = cluster
	local guideCorner = Instance.new("UICorner")
	guideCorner.CornerRadius = UDim.new(0, 10)
	guideCorner.Parent = challengeHint
	local guideStroke = Instance.new("UIStroke")
	guideStroke.Color = NauticalUi.Colors.LightBrass
	guideStroke.Transparency = 0.28
	guideStroke.Thickness = 1.5
	guideStroke.Parent = challengeHint
	local guideTitle = Instance.new("TextLabel")
	guideTitle.BackgroundTransparency = 1
	guideTitle.Position = UDim2.fromOffset(12, 3)
	guideTitle.Size = UDim2.new(1, -24, 0, 19)
	guideTitle.FontFace = NauticalUi.Fonts.Strong
	guideTitle.TextSize = 13
	guideTitle.TextColor3 = NauticalUi.Colors.LightBrass
	guideTitle.TextXAlignment = Enum.TextXAlignment.Left
	guideTitle.Text = "CHALLENGE  ·  MANUAL AIM"
	guideTitle.Parent = challengeHint
	local guideBody = Instance.new("TextLabel")
	guideBody.BackgroundTransparency = 1
	guideBody.Position = UDim2.fromOffset(12, 23)
	guideBody.Size = UDim2.new(1, -24, 0, 20)
	guideBody.FontFace = NauticalUi.Fonts.Text
	guideBody.TextSize = 13
	guideBody.TextColor3 = NauticalUi.Colors.Cream
	guideBody.TextXAlignment = Enum.TextXAlignment.Left
	guideBody.Parent = challengeHint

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
	coopLabel.FontFace = NauticalUi.Fonts.Strong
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
	Motion.Button(netBadge)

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
	netArt = Glyphs.Draw(netBadge, "HarborNets", UDim2.new(0, 7, 0.5, -10), 20)

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = accentDot

	netLabel = Instance.new("TextLabel")
	netLabel.Name = "NetLabel"
	netLabel.AnchorPoint = Vector2.new(0, 0.5)
	netLabel.Position = UDim2.new(0, 56, 0, 8)
	netLabel.Size = UDim2.new(1, -66, 0, 23)
	netLabel.BackgroundTransparency = 1
	netLabel.FontFace = NauticalUi.Fonts.Display
	netLabel.TextSize = 18
	netLabel.TextXAlignment = Enum.TextXAlignment.Left
	netLabel.TextColor3 = Color3.fromRGB(236, 242, 250)
	netLabel.Text = "Twine Net"
	netLabel.Parent = netBadge

	capacityLabel = Instance.new("TextLabel")
	capacityLabel.Name = "CapacityLabel"
	capacityLabel.AnchorPoint = Vector2.zero
	capacityLabel.Position = UDim2.fromOffset(56, 32)
	capacityLabel.Size = UDim2.new(1, -66, 0, 18)
	capacityLabel.BackgroundTransparency = 1
	capacityLabel.FontFace = NauticalUi.Fonts.Strong
	capacityLabel.TextSize = 14
	capacityLabel.TextXAlignment = Enum.TextXAlignment.Left
	capacityLabel.TextColor3 = NauticalUi.Colors.Muted
	capacityLabel.Text = "EQUIPPED"
	capacityLabel.Parent = netBadge

	phaseLabel = Instance.new("TextLabel")
	phaseLabel.Name = "FishingPhase"
	phaseLabel.Position = UDim2.fromOffset(51, 27)
	phaseLabel.Size = UDim2.new(1, -63, 0, 16)
	phaseLabel.BackgroundTransparency = 1
	phaseLabel.FontFace = NauticalUi.Fonts.Text
	phaseLabel.TextSize = 11
	phaseLabel.TextXAlignment = Enum.TextXAlignment.Left
	phaseLabel.TextColor3 = NauticalUi.Colors.Sea
	phaseLabel.Visible = false
	soakPanel = Instance.new("Frame")
	soakPanel.Name = "SoakStatus"
	soakPanel.AnchorPoint = Vector2.new(0.5, 1)
	soakPanel.Position = UDim2.new(0.5, 0, 1, -18)
	soakPanel.Size = UDim2.fromOffset(272, 60)
	soakPanel.Visible = false
	soakPanel.Parent = cluster
	local soakCorner = Instance.new("UICorner")
	soakCorner.CornerRadius = UDim.new(0, 12)
	soakCorner.Parent = soakPanel
	soakPanel.BackgroundColor3 = ACTION_DARK
	soakPanel.BorderSizePixel = 0
	local rim = Instance.new("UIStroke")
	rim.Color = ACTION_BLUE
	rim.Transparency = 0.52
	rim.Parent = soakPanel
	Glyphs.Draw(soakPanel, "Wave", UDim2.fromOffset(11, 8), 24, ACTION_BLUE)
	phaseLabel.Position = UDim2.fromOffset(42, 6)
	phaseLabel.Size = UDim2.new(1, -105, 0, 27)
	phaseLabel.FontFace = NauticalUi.Fonts.Strong
	phaseLabel.TextSize = 15
	phaseLabel.Parent = soakPanel
	local phaseDetail = Instance.new("TextLabel")
	phaseDetail.Name = "PhaseDetail"
	phaseDetail.BackgroundTransparency = 1
	phaseDetail.TextXAlignment = Enum.TextXAlignment.Left
	phaseDetail.Position = UDim2.fromOffset(43, 31)
	phaseDetail.Size = UDim2.new(1, -55, 0, 16)
	phaseDetail.FontFace = NauticalUi.Fonts.Text
	phaseDetail.TextColor3 = Harbor.Muted
	phaseDetail.TextSize = 12
	phaseDetail.Parent = soakPanel
	local function refreshPhaseDetail()
		if not capacityLabel then return end
		local count = capacityLabel.Text
		phaseDetail.Text = if currentState == CastingConstants.STATES.Hauling then "Net returning" else count
	end
	if capacityLabel then capacityLabel:GetPropertyChangedSignal("Text"):Connect(refreshPhaseDetail) end
	phaseLabel:GetPropertyChangedSignal("Text"):Connect(refreshPhaseDetail)
	refreshPhaseDetail()
	phaseTimeLabel = Instance.new("TextLabel")
	phaseTimeLabel.Name = "TimeRemaining"
	phaseTimeLabel.AnchorPoint = Vector2.new(1, 0)
	phaseTimeLabel.Position = UDim2.new(1, -12, 0, 6)
	phaseTimeLabel.Size = UDim2.fromOffset(52, 27)
	phaseTimeLabel.BackgroundTransparency = 1
	phaseTimeLabel.FontFace = NauticalUi.Fonts.Strong
	phaseTimeLabel.TextSize = 15
	phaseTimeLabel.TextColor3 = ACTION_TEXT
	phaseTimeLabel.TextXAlignment = Enum.TextXAlignment.Right
	phaseTimeLabel.Parent = soakPanel

	-- Subtle bottom progress bar (shown only during Soaking / Hauling)
	progressTrack = Instance.new("Frame")
	progressTrack.Name = "ProgressTrack"
	progressTrack.AnchorPoint = Vector2.new(0.5, 1)
	progressTrack.Position = UDim2.new(0.5, 0, 1, -9)
	progressTrack.Size = UDim2.new(1, -24, 0, 8)
	progressTrack.BackgroundColor3 = Color3.fromRGB(45, 56, 72)
	progressTrack.BorderSizePixel = 0
	progressTrack.Visible = false
	progressTrack.Parent = soakPanel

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

	-- Secondary controls stay visually quieter than the action area.
	local function makeModeButton(name: string, title: string, isAuto: boolean): (TextButton, UIStroke, Frame, TextLabel, TextLabel)
		local button = Instance.new("TextButton")
		button.Name = name
		button.Text = ""
		button.AutoButtonColor = true
		button.BackgroundColor3 = ACTION_DARK
		button.BorderSizePixel = 0
		button.ZIndex = 2
		button.Parent = cluster
		Motion.Button(button)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 10)
		corner.Parent = button
		local edge = Instance.new("UIStroke")
		edge.Thickness = 1
		edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edge.Parent = button
		local iconPlate = Instance.new("Frame")
		iconPlate.Name = "IconPlate"
		iconPlate.AnchorPoint = Vector2.new(0, 0.5)
		iconPlate.Position = UDim2.new(0, 7, 0.5, 0)
		iconPlate.Size = UDim2.fromOffset(34, 34)
		iconPlate.BackgroundColor3 = NauticalUi.Colors.Deep
		iconPlate.BorderSizePixel = 0
		iconPlate.ZIndex = 3
		iconPlate.Parent = button
		local iconCorner = Instance.new("UICorner")
		iconCorner.CornerRadius = UDim.new(0, 8)
		iconCorner.Parent = iconPlate
		if isAuto then
			NauticalUi.Icon(iconPlate, "Net", UDim2.fromOffset(4, 4), 26)
		else
			Glyphs.Draw(iconPlate, "Compass", UDim2.fromOffset(4, 4), 26, NauticalUi.Colors.LightBrass)
		end
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromOffset(47, 5)
		label.Size = UDim2.new(1, -51, 0, 22)
		label.FontFace = NauticalUi.Fonts.Strong
		label.TextSize = 14
		label.TextColor3 = ACTION_TEXT
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.Text = title
		label.ZIndex = 3
		label.Parent = button
		local dot = Instance.new("Frame")
		dot.AnchorPoint = Vector2.new(0, 0.5)
		dot.Position = UDim2.fromOffset(47, 36)
		dot.Size = UDim2.fromOffset(7, 7)
		dot.BorderSizePixel = 0
		dot.ZIndex = 3
		dot.Parent = button
		local dotCorner = Instance.new("UICorner")
		dotCorner.CornerRadius = UDim.new(1, 0)
		dotCorner.Parent = dot
		local stateLabel = Instance.new("TextLabel")
		stateLabel.BackgroundTransparency = 1
		stateLabel.Position = UDim2.fromOffset(58, 26)
		stateLabel.Size = UDim2.new(1, -61, 0, 20)
		stateLabel.FontFace = NauticalUi.Fonts.Text
		stateLabel.TextSize = 12
		stateLabel.TextXAlignment = Enum.TextXAlignment.Left
		stateLabel.TextColor3 = NauticalUi.Colors.Muted
		stateLabel.ZIndex = 3
		stateLabel.Parent = button
		return button, edge, dot, label, stateLabel
	end

	autoButton, autoStroke, autoStatusDot, autoTitleLabel, autoStateLabel = makeModeButton("AutoButton", "Auto Net", true)
	challengeButton, challengeStroke, challengeStatusDot, challengeBtnLabel, challengeStateLabel = makeModeButton("ChallengeButton", "Challenge", false)
	autoButton.Activated:Connect(function()
		callbacks.onToggleAutoCast()
	end)
	challengeButton.Activated:Connect(function()
		if callbacks.onChallengeAction then callbacks.onChallengeAction() end
	end)
	refreshAutoButton()
	refreshChallengeButton()

	-- Touch-accessible Cancel Pill Button (visible only while Casting or Soaking)
	cancelButton = Instance.new("TextButton")
	cancelButton.Name = "CancelButton"
	cancelButton.LayoutOrder = 4
	cancelButton.Size = UDim2.fromOffset(78, 38)
	cancelButton.BackgroundColor3 = Color3.fromRGB(142, 46, 54)
	cancelButton.BackgroundTransparency = 0.12
	cancelButton.FontFace = NauticalUi.Fonts.Strong
	cancelButton.TextSize = 13
	cancelButton.TextColor3 = Color3.fromRGB(255, 240, 242)
	cancelButton.Text = "Cancel"
	cancelButton.AutoButtonColor = true
	cancelButton.Visible = false
	cancelButton.Parent = cluster
	Motion.Button(cancelButton)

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
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
		local safeSize = if screenGui.AbsoluteSize.X > 0 and screenGui.AbsoluteSize.Y > 0 then screenGui.AbsoluteSize else viewport
		local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
			or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		local compact = isTouch or viewport.X < 800 or viewport.Y < 500
		local compactTouchModes = isTouch and safeSize.X > safeSize.Y and safeSize.Y < 460
		local narrowTouch = isTouch and safeSize.X < 500
		local dockLift = if narrowTouch then (if safeSize.Y < 380 then 42 else 82) else 0
		local bottomPad = if compactTouchModes then 10 else 14
		local short = compact and (safeSize.Y < 460 or (narrowTouch and safeSize.Y < 520))

		-- Harbor Signal: equipment stays in the bottom-left corner on desktop;
		-- on touch devices Nets is slot 1 of the left NavigationRail, leaving the thumbstick clear.
		netBadge.AnchorPoint = Vector2.new(0, 1)
		netBadge.Position = UDim2.new(0, 14, 1, -14)
		netBadge.Size = UDim2.fromOffset(138, 47)
		netBadge.Visible = not compact
		netLabel.AnchorPoint = Vector2.zero
		netLabel.Position = UDim2.fromOffset(32, 19)
		netLabel.Size = UDim2.new(1, -36, 0, 21)
		netLabel.FontFace = NauticalUi.Fonts.Strong
		netLabel.TextSize = 14
		netLabel.TextTruncate = Enum.TextTruncate.AtEnd
		capacityLabel.AnchorPoint = Vector2.zero
		capacityLabel.Position = UDim2.fromOffset(32, 4)
		capacityLabel.Size = UDim2.new(1, -36, 0, 15)
		capacityLabel.TextSize = 10

		coopPill.AnchorPoint = if compact then Vector2.new(0.5, 0) else Vector2.new(0, 0)
		coopPill.Position = if compact
			then UDim2.new(0.5, 0, 0, if compactTouchModes then 78 else 12)
			else UDim2.fromOffset(70, 180)
		coopPill.Visible = coopAvailable and not short
		revealCard.Size = UDim2.fromOffset(if compact then 226 else 260, 72)

		local idle = currentState == CastingConstants.STATES.Idle
		local slim = idle and not compact
		local function modeLayout(button: TextButton, title: TextLabel, stateLabel: TextLabel, dot: Frame)
			local plate = button:FindFirstChild("IconPlate")
			if plate and plate:IsA("Frame") then plate.Visible = not slim end
			button:SetAttribute("HarborSlim", slim)
			title.Position = if slim then UDim2.fromOffset(6, 0) else UDim2.fromOffset(47, 5)
			title.Size = if slim then UDim2.new(1, -12, 1, 0) else UDim2.new(1, -51, 0, 22)
			title.TextXAlignment = if slim then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
			title.TextSize = if slim then 12 else 14
			stateLabel.Visible = not slim
			dot.Visible = not slim
		end
		modeLayout(autoButton, autoTitleLabel, autoStateLabel, autoStatusDot)
		modeLayout(challengeButton, challengeBtnLabel, challengeStateLabel, challengeStatusDot)
		refreshAutoButton()
		refreshChallengeButton()

		local inProgress = currentState == CastingConstants.STATES.Soaking or currentState == CastingConstants.STATES.Hauling
		local showActionProgress = inProgress and not challengeTimingActive
		autoButton.Visible = not challengeTimingActive and not aimArmed
			and not (compactTouchModes and idle)
		challengeButton.Visible = (idle or challengeTimingActive) and not aimArmed
			and (not compactTouchModes or not idle or challengeTimingActive)

		if compact then
			local isPhone = isTouch and math.min(safeSize.X, safeSize.Y) < 500
			local autoW = if compactTouchModes then 112 elseif narrowTouch then 116 else 138
			local chalW = if compactTouchModes then 116 elseif narrowTouch then 116 else 142
			local cancelW = if isPhone then 74 else 86
			local modeH = if compactTouchModes then 36 elseif narrowTouch then 38 else 44
			local cancelH = if isPhone then 36 else 44
			local rowGap = if isPhone then 10 else 8
			local castH = if compactTouchModes then 42 elseif narrowTouch then 46 else 56
			local soakH = if compactTouchModes then 50 else 64

			autoButton.Size = UDim2.fromOffset(autoW, modeH)
			challengeButton.Size = UDim2.fromOffset(chalW, modeH)
			cancelButton.Size = UDim2.fromOffset(cancelW, cancelH)

			soakPanel.AnchorPoint = Vector2.new(0.5, 1)
			soakPanel.Position = UDim2.new(0.5, 0, 1, -bottomPad - dockLift)
			soakPanel.Size = UDim2.fromOffset(if compactTouchModes then 166 else 210, soakH)
			soakPanel.Visible = showActionProgress

			challengeCard.AnchorPoint = Vector2.new(0.5, 1)
			challengeCard.Position = UDim2.new(0.5, 0, 1, -(bottomPad + modeH + 8) - dockLift)
			challengeCard.Size = UDim2.fromOffset(if compactTouchModes then 188 else 224, if compactTouchModes then 58 else 68)

			if idle then
				local modeBottom = bottomPad + castH + 10 + dockLift
				autoButton.AnchorPoint = Vector2.new(1, 1)
				autoButton.Position = UDim2.new(0.5, -math.floor(rowGap / 2), 1, -modeBottom)
				challengeButton.AnchorPoint = Vector2.new(0, 1)
				challengeButton.Position = UDim2.new(0.5, math.floor(rowGap / 2), 1, -modeBottom)
			elseif challengeTimingActive then
				local rowBottom = bottomPad + dockLift
				if cancelButton.Visible then
					local totalW = cancelW + rowGap + chalW
					local halfW = math.floor(totalW / 2)
					cancelButton.AnchorPoint = Vector2.new(0, 1)
					cancelButton.Position = UDim2.new(0.5, -halfW, 1, -rowBottom)
					challengeButton.AnchorPoint = Vector2.new(1, 1)
					challengeButton.Position = UDim2.new(0.5, halfW, 1, -rowBottom)
				else
					challengeButton.AnchorPoint = Vector2.new(0.5, 1)
					challengeButton.Position = UDim2.new(0.5, 0, 1, -rowBottom)
				end
			else
				local controlBottom = (if showActionProgress then (bottomPad + soakH + 8) else bottomPad) + dockLift
				if autoButton.Visible and cancelButton.Visible then
					local totalW = autoW + rowGap + cancelW
					local halfW = math.floor(totalW / 2)
					autoButton.AnchorPoint = Vector2.new(0, 1)
					autoButton.Position = UDim2.new(0.5, -halfW, 1, -controlBottom)
					cancelButton.AnchorPoint = Vector2.new(1, 1)
					cancelButton.Position = UDim2.new(0.5, halfW, 1, -controlBottom)
				elseif cancelButton.Visible then
					cancelButton.AnchorPoint = Vector2.new(0.5, 1)
					cancelButton.Position = UDim2.new(0.5, 0, 1, -controlBottom)
				elseif autoButton.Visible then
					autoButton.AnchorPoint = Vector2.new(0.5, 1)
					autoButton.Position = UDim2.new(0.5, 0, 1, -controlBottom)
				end
			end
		else
			local function dockRight(offset: number, bottom: number): UDim2
				return UDim2.new(1, -14 + offset, 1, -bottom)
			end
			for _, button in { autoButton, challengeButton, cancelButton } do
				button.AnchorPoint = Vector2.new(1, 1)
			end
			autoButton.Size = UDim2.fromOffset(if slim then 101 else 142, if slim then 28 else 52)
			challengeButton.Size = UDim2.fromOffset(if slim then 101 else 148, if slim then 28 else 52)
			cancelButton.Size = UDim2.fromOffset(96, 32)
			if idle then
				autoButton.Position = dockRight(if slim then -108 else -154, 90)
				challengeButton.Position = dockRight(0, 90)
			elseif challengeTimingActive then
				challengeButton.Position = dockRight(0, 14)
				cancelButton.Position = dockRight(-156, 14)
			else
				local controlBottom = if showActionProgress then 90 else 14
				cancelButton.Position = dockRight(0, controlBottom)
				autoButton.Position = dockRight(if cancelButton.Visible then -120 else 0, controlBottom)
			end
			soakPanel.AnchorPoint = Vector2.new(1, 1)
			soakPanel.Position = dockRight(0, if challengeTimingActive then 76 else 14)
			soakPanel.Size = UDim2.fromOffset(209, 69)
			soakPanel.Visible = showActionProgress
			challengeCard.AnchorPoint = soakPanel.AnchorPoint
			challengeCard.Position = soakPanel.Position
			challengeCard.Size = UDim2.fromOffset(224, 69)
		end

	end
	refreshCluster = reflowCluster
	local viewportConnection: RBXScriptConnection? = nil
	local function bindViewport()
		if viewportConnection then viewportConnection:Disconnect() end
		local camera = workspace.CurrentCamera
		if camera then
			viewportConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
				reflowCluster()
				if refreshAction then refreshAction() end
			end)
		end
		reflowCluster()
	end
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindViewport)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(reflowCluster)
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		reflowCluster()
		if refreshAction then refreshAction() end
	end)
	playerGui:GetAttributeChangedSignal("TideSignalBannerReservesStatus"):Connect(reflowCluster)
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
	castAction.Size = UDim2.fromOffset(174, 62)
	castAction.BackgroundColor3 = Harbor.Coral
	castAction.TextColor3 = NauticalUi.Colors.Cream
	castAction.FontFace = NauticalUi.Fonts.Display
	castAction.TextSize = 21
	castAction.Text = ""
	castAction.Parent = actionLayer
	local actionCorner = Instance.new("UICorner")
	actionCorner.CornerRadius = UDim.new(0, 12)
	actionCorner.Parent = castAction
	local actionStroke = Instance.new("UIStroke")
	actionStroke.Color = Harbor.Panel
	actionStroke.Transparency = 0.1
	actionStroke.Thickness = 1.5
	actionStroke.Parent = castAction
	castAction.AutoButtonColor = true
	Motion.Button(castAction)
	local castBadge = Instance.new("Frame")
	castBadge.Name = "CastIconTile"
	castBadge.BackgroundColor3 = Harbor.Panel
	castBadge.BorderSizePixel = 0
	castBadge.Position = UDim2.new(0, 8, 0.5, -18)
	castBadge.Size = UDim2.fromOffset(36, 36)
	castBadge.Parent = castAction
	local badgeRound = Instance.new("UICorner")
	badgeRound.CornerRadius = UDim.new(0, 9)
	badgeRound.Parent = castBadge
	local castIcon = Glyphs.Draw(castBadge, "HarborCast", UDim2.fromOffset(2, 2), 32)
	local castIconScale = Instance.new("UIScale")
	castIconScale.Parent = castIcon
	local actionLabel = Instance.new("TextLabel")
	actionLabel.BackgroundTransparency = 1
	actionLabel.Position = UDim2.fromOffset(55, 9)
	actionLabel.Size = UDim2.new(1, -61, 0, 26)
	actionLabel.TextXAlignment = Enum.TextXAlignment.Left
	actionLabel.TextTruncate = Enum.TextTruncate.AtEnd
	actionLabel.FontFace = NauticalUi.Fonts.Strong
	actionLabel.TextSize = 19
	actionLabel.TextColor3 = ACTION_INK
	actionLabel.Parent = castAction
	local aimHint = Instance.new("TextLabel")
	aimHint.Name = "AimInstruction"
	aimHint.AnchorPoint = Vector2.new(1, 1)
	aimHint.Size = UDim2.new(1, -61, 0, 17)
	aimHint.BackgroundTransparency = 1
	aimHint.TextColor3 = ACTION_INK
	aimHint.TextXAlignment = Enum.TextXAlignment.Left
	aimHint.FontFace = NauticalUi.Fonts.Text
	aimHint.TextSize = 13
	aimHint.Text = "Hold, aim, then release"
	aimHint.Parent = castAction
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
	local aimTween: Tween? = nil
	local edgeTween: Tween? = nil
	local function updateAimStyle()
		local valid = playerGui:GetAttribute("NauticalValidAim") == true
		local color = if valid then Harbor.Coral:Lerp(Harbor.Shell, 0.20) else Harbor.Coral
		local edge = if valid then ACTION_TEXT else Harbor.Panel
		if aimTween then aimTween:Cancel() end
		if edgeTween then edgeTween:Cancel() end
		if Motion.IsReduced() then
			castAction.BackgroundColor3 = color
			actionStroke.Color = edge
			return
		end
		local info = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		aimTween = TweenService:Create(castAction, info, { BackgroundColor3 = color })
		edgeTween = TweenService:Create(actionStroke, info, { Color = edge })
		if aimTween then aimTween:Play() end
		if edgeTween then edgeTween:Play() end
	end
	playerGui:GetAttributeChangedSignal("NauticalValidAim"):Connect(updateAimStyle)
	updateAimStyle()
	local function updateAction()
		local preferred = UserInputService.PreferredInput
		local camera = workspace.CurrentCamera
		local viewport = if camera then camera.ViewportSize else Vector2.new(1024, 768)
		local safeSize = if actionLayer.AbsoluteSize.X > 0 and actionLayer.AbsoluteSize.Y > 0 then actionLayer.AbsoluteSize else viewport
		local isTouch = preferred == Enum.PreferredInput.Touch
			or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
		local touch = isTouch or viewport.X < 800 or viewport.Y < 500
		local compactTouchModes = isTouch and safeSize.X > safeSize.Y and safeSize.Y < 460
		local controller = preferred == Enum.PreferredInput.Gamepad
		if preferred ~= lastPreferred then
			lastPreferred = preferred
			aimArmed = false
			if callbacks.onTouchAimChanged then callbacks.onTouchAimChanged(false) end
		end
		castAction.AnchorPoint = if touch then Vector2.new(0.5, 1) else Vector2.new(1, 1)
		local wideAction = not touch and viewport.X >= 1000
		local isPhone = isTouch and math.min(safeSize.X, safeSize.Y) < 500
		local narrowTouch = isTouch and safeSize.X < 500
		local touchActionW = if compactTouchModes then 154 elseif narrowTouch then 168 else 200
		local touchActionH = if compactTouchModes then 42 elseif narrowTouch then 46 else 56
		castAction.Size = UDim2.fromOffset(if wideAction then 247 elseif touch then touchActionW else 209, if wideAction then 73 elseif touch then touchActionH else 69)
		actionCorner.CornerRadius = UDim.new(0, if isPhone then 10 else 12)
		local badgePx = if wideAction then 55 elseif isPhone then 28 else 36
		castBadge.Size = UDim2.fromOffset(badgePx, badgePx)
		castBadge.AnchorPoint = Vector2.new(0, 0.5)
		castBadge.Position = UDim2.new(0, if isPhone then 7 else 9, 0.5, 0)
		castIcon.Position = UDim2.fromOffset(if wideAction then 8 elseif isPhone then 3 else 2, if wideAction then 8 elseif isPhone then 3 else 2)
		castIconScale.Scale = if wideAction then 39 / 32 elseif isPhone then 22 / 32 else 1
		local textLeft = if wideAction then 76 elseif isPhone then 42 else 55
		actionLabel.Position = UDim2.fromOffset(textLeft, if compactTouchModes then 4 elseif narrowTouch then 5 elseif touch then 6 else 10)
		actionLabel.Size = UDim2.new(1, -(textLeft + 6), 0, if isPhone then 18 else 24)
		local dockLift = if narrowTouch
			then (if safeSize.Y < 380 then 42 else 82) else 0
		local bottomPad = if compactTouchModes then 10 else 14
		castAction.Position = if touch then UDim2.new(0.5, 0, 1, -bottomPad - dockLift) else UDim2.new(1, -14, 1, -14)
		castAction.Visible = currentState == CastingConstants.STATES.Idle and not currentAutoCast
			and localPlayer:GetAttribute("PhotoModeActive") ~= true
			and playerGui:GetAttribute("NauticalModalOpen") ~= true
		if not castAction.Visible or controller then
			aimArmed = false
			if callbacks.onTouchAimChanged then callbacks.onTouchAimChanged(false) end
		end
		local challengeSelected = playerGui:GetAttribute("NauticalChallengeSelected") == true
		challengeHint.Visible = challengeSelected and not aimArmed and (not touch or safeSize.Y >= 460)
			and dockLift == 0 and safeSize.Y >= 520 and currentState == CastingConstants.STATES.Idle and not currentAutoCast
			and localPlayer:GetAttribute("PhotoModeActive") ~= true and playerGui:GetAttribute("NauticalModalOpen") ~= true
		challengeHint.AnchorPoint = if touch then Vector2.new(0.5, 1) else Vector2.new(1, 1)
		challengeHint.Position = if touch then UDim2.new(0.5, 0, 1, -142 - dockLift) else UDim2.new(1, -14, 1, -160)
		guideBody.Text = if touch then "Tap Cast, aim on water, release." elseif controller then "Aim with camera, press R2 to cast." else "Point at water, click to cast."
		actionLabel.TextSize = if isPhone then (if challengeSelected then 12 else 14) elseif challengeSelected then 15 else 19
		actionLabel.Text = if aimArmed then "Release to cast" elseif challengeSelected then "Cast Challenge" else "Cast net"
		aimHint.Text = if aimArmed then "Tap here to cancel" else "Aim at the water"
		aimHint.TextSize = if isPhone then 10 else 13
		aimHint.AnchorPoint = Vector2.zero
		aimHint.Position = UDim2.fromOffset(if wideAction then 77 else textLeft, if compactTouchModes then 22 elseif narrowTouch then 24 elseif touch then 30 else 41)
		aimHint.Size = UDim2.new(1, -(textLeft + 6), 0, if isPhone then 14 else 17)
		aimHint.Visible = castAction.Visible
		aimReticle.Visible = controller and castAction.Visible
		reflowCluster()
	end
	refreshAction = updateAction
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateAction)
	actionLayer:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateAction)
	localPlayer:GetAttributeChangedSignal("PhotoModeActive"):Connect(updateAction)
	playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateAction)
	playerGui:GetAttributeChangedSignal("NauticalChallengeSelected"):Connect(function()
		refreshChallengeButton()
		updateAction()
	end)
	castAction.Activated:Connect(function()
		if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			if callbacks.onCenterCast then
				local ok, reason = callbacks.onCenterCast()
				if not ok and reason then showFeedback(reason, NauticalUi.Colors.Panel) end
			end
		else
			aimArmed = not aimArmed
			if callbacks.onTouchAimChanged then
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
	if revealCard and revealCard.Visible then return end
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
		coopAvailable = false
		coopPill.Visible = false
		return
	end

	coopAvailable = true
	coopPill.Visible = true
	if refreshCluster then refreshCluster() end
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
		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if playerGui then playerGui:SetAttribute("NauticalAutoNetEnabled", currentAutoCast) end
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
		capacityLabel.Text = "EQUIPPED"
	else
		capacityLabel.Text = string.format("%d / %d fish", caughtCount, capacity)
	end

	local showProgress = state == CastingConstants.STATES.Soaking or state == CastingConstants.STATES.Hauling
	progressTrack.Visible = showProgress
	phaseLabel.Visible = showProgress
	soakPanel.Visible = showProgress
	if showProgress then
		phaseLabel.Text = if state == CastingConstants.STATES.Soaking then "Net soaking" else "Hauling in"
		phaseLabel.TextColor3 = ACTION_TEXT
		if stateChanged then
			phaseTimeLabel.Text = ""
			progressFill.Size = UDim2.fromScale(0, 1)
		end
	end
	if cancelButton then
		cancelButton.Visible = state == CastingConstants.STATES.Casting or state == CastingConstants.STATES.Soaking
	end

	if state == CastingConstants.STATES.Soaking then
		progressFill.BackgroundColor3 = ACTION_BLUE
	elseif state == CastingConstants.STATES.Hauling then
		progressFill.BackgroundColor3 = ACTION_MINT
	end

	if showProgress and typeof(payload.duration) == "number" and payload.duration > 0 then
		phaseStartTime = os.clock()
		phaseDuration = payload.duration
	elseif stateChanged then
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

			fightActive = false
			if challengeGoodZone then challengeGoodZone.Visible = true end
			if challengePerfectZone then challengePerfectZone.Visible = true end
			challengeStartTime = win.startTime
			challengeDuration = win.duration
			challengeTimingActive = true

			if challengeResistingLabel then
				challengeResistingLabel.Visible = isResisting
				local hint = challengeCard:FindFirstChild("TimingHint")
				if hint and hint:IsA("TextLabel") then hint.Text = if isResisting then "Hit the marked window" else "Hit the marked window" end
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
				challengeCard.Visible = true
			end
			refreshChallengeButton()
		end
	end

	if typeof(payload.fightWindow) == "table" then
		local win = payload.fightWindow
		if typeof(win.startTime) == "number" and typeof(win.duration) == "number" and win.duration > 0
			and typeof(win.required) == "number" and typeof(win.taps) == "number" then
			fightActive = true
			fightRequired = win.required
			fightTaps = win.taps
			challengeStartTime = win.startTime
			challengeDuration = win.duration
			challengeTimingActive = true
			if challengeGoodZone then challengeGoodZone.Visible = false end
			if challengePerfectZone then challengePerfectZone.Visible = false end
			if challengeResistingLabel then challengeResistingLabel.Visible = true end
			local hint = challengeCard:FindFirstChild("TimingHint")
			if hint and hint:IsA("TextLabel") then hint.Text = "Tap six times to haul" end
			if challengeBarFrame then challengeBarFrame.Visible = true end
			if challengeCard then challengeCard.Visible = true end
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
			showFeedback("Timing missed — net cancelled", Color3.fromRGB(64, 76, 94))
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
		local msg = if payload.errorCode == "CHALLENGE_TIMEOUT" then "Timing expired — net cancelled" elseif payload.errorCode == "CHALLENGE_FIGHT_FAILED" then "Fight failed — net cancelled" else ERROR_MESSAGES[payload.errorCode] or payload.errorCode
		showFeedback(msg, Color3.fromRGB(132, 46, 52))
	end
	if refreshCluster then refreshCluster() end
end

function NetHudController.OnHaulCompleted(payload: { [string]: any })
	if typeof(payload) ~= "table" or typeof(payload.catches) ~= "table" then
		return
	end
	if #payload.catches > 0 and not firstHaulSeen then
		firstHaulSeen = true
		sellHintPending = true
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
	local accent = CatchRevealEffects.GetColor(featured.RarityRank)
	revealTitle.Text = featured.DisplayName .. (if count > 1 then string.format("  +%d", count - 1) else "")
	local rarity = string.gsub(featured.Rarity, "(%l)(%u)", "%1 %2")
	local weight = if featuredEntry and typeof(featuredEntry.weight) == "number"
		then string.format(" · %.2f kg", featuredEntry.weight) else ""
	revealMeta.Text = rarity .. weight .. string.format(" · %d C", math.round(totalValue))
	local edge = revealCard:FindFirstChild("RarityEdge")
	if edge and edge:IsA("UIStroke") then edge.Color = accent end
	local revealPosition = UDim2.fromScale(0.5, 0.38)
	revealCard.Position = revealPosition
	feedbackPill.Visible = false
	revealCard.Visible = true
	if playerGui then playerGui:SetAttribute("NauticalCatchReveal", true) end
	revealVersion += 1
	local version = revealVersion
	if playerGui then CatchRevealEffects.Play(featured.RarityRank, playerGui, revealPosition) end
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
		-- Let the catch result and other feedback finish before showing this once.
		local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
		if sellHintPending and feedbackPill and not feedbackPill.Visible
			and revealCard and not revealCard.Visible
			and (currentState == CastingConstants.STATES.Idle or currentState == CastingConstants.STATES.Cooldown)
			and not (playerGui and playerGui:GetAttribute("NauticalModalOpen") == true)
		then
			sellHintPending = false
			showFeedback("Sell your fish at " .. FISH_BUYER_NAME .. ".", NauticalUi.Colors.Panel)
		end

		if progressTrack and progressTrack.Visible and phaseDuration > 0 then
			local alpha = math.clamp((now - phaseStartTime) / phaseDuration, 0, 1)
			progressFill.Size = UDim2.new(alpha, 0, 1, 0)
			local seconds = math.max(0, math.ceil(phaseDuration - (now - phaseStartTime)))
			local countdown = tostring(seconds) .. "s"
			if phaseTimeLabel.Text ~= countdown then phaseTimeLabel.Text = countdown end
		end

		if challengeTimingActive and challengeBarFrame and challengeBarFrame.Visible and challengeDuration > 0 then
			local serverNow = workspace:GetServerTimeNow()
			local elapsed = math.max(0, serverNow - challengeStartTime)
			local phase = (elapsed / CastingConstants.CHALLENGE_LEG_DURATION) % 2
			local alpha = if fightActive then math.clamp(elapsed / challengeDuration, 0, 1) else (if phase <= 1 then phase else 2 - phase)
			if challengeCursor then
				challengeCursor.Position = UDim2.fromScale(alpha, 0.5)
			end
		end
	end)
end

return NetHudController
