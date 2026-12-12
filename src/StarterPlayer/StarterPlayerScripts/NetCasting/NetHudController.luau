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

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))

export type HudCallbacks = {
	onToggleAutoCast: () -> (),
	onCancelCast: () -> (),
	onChallengeAction: (() -> ())?,
	onNetBadgeClicked: (() -> ())?,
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
	feedbackLabel.Text = message
	feedbackPill.BackgroundColor3 = bgColor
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
	screenGui.IgnoreGuiInset = false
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
	cluster.Name = "HudCluster"
	cluster.AnchorPoint = Vector2.new(0.5, 1)
	cluster.Position = UDim2.new(0.5, 0, 1, -20)
	cluster.Size = UDim2.fromOffset(0, 38)
	cluster.AutomaticSize = Enum.AutomaticSize.X
	cluster.BackgroundTransparency = 1
	cluster.Parent = screenGui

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
	netBadge.Size = UDim2.fromOffset(186, 38)
	netBadge.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	netBadge.BackgroundTransparency = 0.2
	netBadge.ClipsDescendants = true
	netBadge.Text = ""
	netBadge.AutoButtonColor = true
	netBadge.Parent = cluster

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

	local dotCorner = Instance.new("UICorner")
	dotCorner.CornerRadius = UDim.new(1, 0)
	dotCorner.Parent = accentDot

	netLabel = Instance.new("TextLabel")
	netLabel.Name = "NetLabel"
	netLabel.AnchorPoint = Vector2.new(0, 0.5)
	netLabel.Position = UDim2.new(0, 26, 0.5, -1)
	netLabel.Size = UDim2.fromOffset(105, 22)
	netLabel.BackgroundTransparency = 1
	netLabel.Font = Enum.Font.GothamMedium
	netLabel.TextSize = 13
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

	-- Subtle bottom progress bar (shown only during Soaking / Hauling)
	progressTrack = Instance.new("Frame")
	progressTrack.Name = "ProgressTrack"
	progressTrack.AnchorPoint = Vector2.new(0.5, 1)
	progressTrack.Position = UDim2.new(0.5, 0, 1, -3)
	progressTrack.Size = UDim2.new(1, -22, 0, 3)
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

	autoButton.MouseButton1Click:Connect(function()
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

	challengeButton.MouseButton1Click:Connect(function()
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

	local cancelCorner = Instance.new("UICorner")
	cancelCorner.CornerRadius = UDim.new(1, 0)
	cancelCorner.Parent = cancelButton

	local cancelStroke = Instance.new("UIStroke")
	cancelStroke.Color = Color3.fromRGB(255, 165, 170)
	cancelStroke.Transparency = 0.5
	cancelStroke.Thickness = 1
	cancelStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cancelStroke.Parent = cancelButton

	cancelButton.MouseButton1Click:Connect(function()
		callbacks.onCancelCast()
	end)

	refreshNetBadge()
	refreshAutoButton()
	refreshChallengeButton()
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

	if typeof(payload.autoCastEnabled) == "boolean" then
		currentAutoCast = payload.autoCastEnabled
		refreshAutoButton()
	end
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
