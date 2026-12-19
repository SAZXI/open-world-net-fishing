--!strict
--[[
	Client UI for Fishing License XP & Level Progression:
	- Top-left frosted LicensePill (Lv. X, Rank Title, XP/xpToNext, bottom XP bar).
	- Clickable perks popover (Bag Capacity, Luck Bonus, Next Rank).
	- Top-center celebratory LicenseLevelUpToast banner.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))

export type LicenseUiRemotes = {
	RequestRebirth: RemoteEvent,
}

local LicenseUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: LicenseUiRemotes? = nil

local levelBadgeLabel: TextLabel
local rankLabel: TextLabel
local xpLabel: TextLabel
local xpFillBar: Frame
local xpTween: Tween? = nil
local previousXpRatio: number? = nil

local popoverFrame: Frame
local popoverHeaderLabel: TextLabel
local popoverBagLabel: TextLabel
local popoverLuckLabel: TextLabel
local popoverNextLabel: TextLabel
local recordsHeaderLabel: TextLabel
local recordsHaulsLabel: TextLabel
local recordsPerfectLabel: TextLabel
local recordsHeaviestLabel: TextLabel
local recordsBestValLabel: TextLabel
local rebirthHeaderLabel: TextLabel
local rebirthBonusLabel: TextLabel
local rebirthReqLabel: TextLabel
local rebirthButton: TextButton
local rebirthConfirmPending = false

local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0

local function formatNumber(n: number): string
	local s = tostring(math.floor(n + 0.5))
	while true do
		local nextS, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		s = nextS
		if k == 0 then
			break
		end
	end
	return s
end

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

local function refreshUi()
	local state = EconomyStateStore.GetState()
	local lic = state.license
	local rankSpec = EconomyConstants.GetLicenseRank(lic.level)
	local isMax = lic.level >= lic.maxLevel or lic.xpToNext <= 0

	if levelBadgeLabel then
		levelBadgeLabel.Text = string.format("Lv. %d", lic.level)
		levelBadgeLabel.TextColor3 = rankSpec.Color
	end
	if rankLabel then
		rankLabel.Text = lic.rankTitle
	end
	if xpLabel then
		xpLabel.Text = if isMax then "MAX" else string.format("%s/%s", formatNumber(lic.xp), formatNumber(lic.xpToNext))
	end
	if xpFillBar then
		local ratio = if isMax then 1 else math.clamp(lic.xp / math.max(1, lic.xpToNext), 0, 1)
		if previousXpRatio ~= ratio then
			if xpTween then xpTween:Cancel() end
			if previousXpRatio ~= nil and localPlayer:GetAttribute("NauticalReducedMotion") ~= true then
				xpTween = TweenService:Create(xpFillBar, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = UDim2.new(ratio, 0, 1, 0) })
				xpTween:Play()
			else
				xpFillBar.Size = UDim2.new(ratio, 0, 1, 0)
			end
			previousXpRatio = ratio
		end
		xpFillBar.BackgroundColor3 = rankSpec.Color
	end

	if popoverFrame and popoverFrame.Visible then
		local rebirths = state.rebirths or 0
		local peakLv = math.max(lic.level, state.highestLicenseLevel or lic.level)
		if rebirths > 0 then
			popoverHeaderLabel.Text = string.format("Lv. %d • %s • R%d", lic.level, lic.rankTitle, rebirths)
		else
			popoverHeaderLabel.Text = string.format("Lv. %d • %s", lic.level, lic.rankTitle)
		end
		popoverHeaderLabel.TextColor3 = rankSpec.Color

		local bagBonus = math.max(0, state.bagCapacity - EconomyConstants.MAX_BAG_CAPACITY)
		if peakLv > lic.level then
			popoverBagLabel.Text = string.format("Bag Capacity: %d (+%d • Peak Lv. %d)", state.bagCapacity, bagBonus, peakLv)
		else
			popoverBagLabel.Text = string.format("Bag Capacity: %d (+%d)", state.bagCapacity, bagBonus)
		end

		local rebirthLuck = EconomyConstants.ComputeRebirthLuckBonus(rebirths)
		local totalLuckPct = (lic.luckBonus + rebirthLuck) * 100
		if rebirthLuck > 0 then
			popoverLuckLabel.Text = string.format(
				"Luck: +%.0f%% Rarity/Mut/Size (+%.0f%% Rebirth)",
				totalLuckPct,
				rebirthLuck * 100
			)
		else
			popoverLuckLabel.Text = string.format("Luck: +%.0f%% Rarity/Mut/Size", totalLuckPct)
		end

		local nextRank = EconomyConstants.GetNextLicenseRank(lic.level)
		if nextRank then
			popoverNextLabel.Text = string.format("Next Rank: %s (Lv. %d)", nextRank.Title, nextRank.MinLevel)
		else
			popoverNextLabel.Text = "Max Rank Reached!"
		end

		local rec = state.records
		recordsHeaderLabel.Text = "Career Records"
		recordsHaulsLabel.Text = string.format(
			"Hauls: %s  •  Catches: %s",
			formatNumber(rec.totalHauls),
			formatNumber(rec.totalCatches)
		)
		recordsPerfectLabel.Text = string.format("Perfect Challenges: %s", formatNumber(rec.perfectChallenges))
		if rec.heaviestWeightKg > 0 and rec.heaviestSpeciesId then
			local hSpec = FishConfig.Get(rec.heaviestSpeciesId)
			local hName = if hSpec then hSpec.DisplayName else rec.heaviestSpeciesId
			recordsHeaviestLabel.Text = string.format("Heaviest: %.2f kg (%s)", rec.heaviestWeightKg, hName)
		else
			recordsHeaviestLabel.Text = "Heaviest: —"
		end
		if rec.bestValueCoins > 0 then
			local label = rec.bestValueLabel or "Catch"
			recordsBestValLabel.Text = string.format("Best Catch: %s C (%s)", formatNumber(rec.bestValueCoins), label)
		else
			recordsBestValLabel.Text = "Best Catch: —"
		end

		local extraUpg = EconomyConstants.ComputeRebirthExtraUpgradeLevels(rebirths)
		local reqLv = EconomyConstants.GetRebirthRequiredLicenseLevel(rebirths)
		local reqCatches = EconomyConstants.GetRebirthRequiredTotalCatches(rebirths)
		local canRebirth = lic.level >= reqLv and rec.totalCatches >= reqCatches
		if not canRebirth then
			rebirthConfirmPending = false
		end

		rebirthHeaderLabel.Text = string.format("Rebirth %d → %d", rebirths, rebirths + 1)
		rebirthBonusLabel.Text = string.format(
			"Perks: +%.2fx Luck • +%d Max Upgrade Lv",
			rebirthLuck,
			extraUpg
		)
		rebirthReqLabel.Text = string.format(
			"Req: Lv. %d/%d  •  Catches %s/%s",
			lic.level,
			reqLv,
			formatNumber(rec.totalCatches),
			formatNumber(reqCatches)
		)
		rebirthReqLabel.TextColor3 = if canRebirth
			then Color3.fromRGB(145, 232, 180)
			else Color3.fromRGB(168, 184, 206)

		if canRebirth then
			rebirthButton.Active = true
			rebirthButton.AutoButtonColor = true
			if rebirthConfirmPending then
				rebirthButton.Text = "Confirm Rebirth? (Resets Coins & Lv.)"
				rebirthButton.BackgroundColor3 = Color3.fromRGB(204, 88, 62)
			else
				rebirthButton.Text = "Rebirth (+0.03x Luck • +1 Cap)"
				rebirthButton.BackgroundColor3 = Color3.fromRGB(54, 134, 212)
			end
			rebirthButton.TextColor3 = Color3.new(1, 1, 1)
		else
			rebirthButton.Active = false
			rebirthButton.AutoButtonColor = false
			rebirthButton.Text = string.format("Need Lv.%d & %s Catches", reqLv, formatNumber(reqCatches))
			rebirthButton.BackgroundColor3 = Color3.fromRGB(40, 48, 62)
			rebirthButton.TextColor3 = Color3.fromRGB(145, 160, 182)
		end
	end
end

local function closePopover()
	rebirthConfirmPending = false
	if popoverFrame then
		popoverFrame.Visible = false
	end
end

local function togglePopover()
	if not popoverFrame then
		return
	end
	popoverFrame.Visible = not popoverFrame.Visible
	if not popoverFrame.Visible then
		rebirthConfirmPending = false
	end
	if popoverFrame.Visible then
		refreshUi()
	end
end

function LicenseUiController.OpenPopover()
	if popoverFrame and not popoverFrame.Visible then togglePopover() end
end

local function showRebirthToast(res: EconomyStateStore.RebirthResultPayload)
	if not toastFrame or not toastLabel then
		return
	end
	if res.ok then
		local r = res.rebirths or 1
		local luck = res.rebirthLuckBonus or EconomyConstants.ComputeRebirthLuckBonus(r)
		local extra = res.extraUpgradeLevels or EconomyConstants.ComputeRebirthExtraUpgradeLevels(r)
		toastLabel.Text = string.format(
			"Rebirth %d Complete!  •  +%.2fx Luck  •  +%d Max Upgrade Lv",
			r,
			luck,
			extra
		)
	else
		toastLabel.Text = "Rebirth unavailable: " .. tostring(res.errorCode or "Requirements not met")
	end
	toastFrame.Visible = true
	toastExpiry = os.clock() + 4.0
end

local function showLevelUpToast(res: EconomyStateStore.LicenseLevelUpPayload)
	if not toastFrame or not toastLabel then
		return
	end
	local msg = string.format(
		"License Level %d!  •  +%s C  •  Bag %d",
		res.newLevel,
		formatNumber(res.coinsAwarded),
		res.newBagCapacity
	)
	if res.rankChanged then
		msg = msg .. string.format("  •  New Rank: %s!", res.rankTitle)
	end
	toastLabel.Text = msg
	toastFrame.Visible = true
	toastExpiry = os.clock() + 4.0
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("LicenseHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "LicenseHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Top-Left License Pill
	local pillBtn = Instance.new("TextButton")
	pillBtn.Name = "LicensePill"
	pillBtn.Position = UDim2.fromOffset(18, 16)
	pillBtn.Size = UDim2.fromOffset(204, 42)
	pillBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	pillBtn.BackgroundTransparency = 0.18
	pillBtn.Text = ""
	pillBtn.AutoButtonColor = true
	pillBtn.Parent = screenGui
	createCorner(pillBtn, UDim.new(0, 12))
	createStroke(pillBtn)
	local crest = Instance.new("Frame")
	crest.Name = "RankCrest"
	crest.Position = UDim2.fromOffset(6, 4)
	crest.Size = UDim2.fromOffset(46, 23)
	crest.BackgroundColor3 = Color3.fromRGB(34, 67, 82)
	crest.BorderSizePixel = 0
	crest.Parent = pillBtn
	createCorner(crest, UDim.new(0, 7))
	createStroke(crest, Color3.fromRGB(232, 174, 84), 0.25)

	levelBadgeLabel = Instance.new("TextLabel")
	levelBadgeLabel.Name = "LevelLabel"
	levelBadgeLabel.Position = UDim2.fromOffset(8, 6)
	levelBadgeLabel.Size = UDim2.fromOffset(42, 18)
	levelBadgeLabel.BackgroundTransparency = 1
	levelBadgeLabel.Font = Enum.Font.GothamBold
	levelBadgeLabel.TextSize = 13
	levelBadgeLabel.TextXAlignment = Enum.TextXAlignment.Center
	levelBadgeLabel.TextColor3 = Color3.fromRGB(165, 205, 238)
	levelBadgeLabel.Text = "Lv. 1"
	levelBadgeLabel.Parent = pillBtn

	rankLabel = Instance.new("TextLabel")
	rankLabel.Name = "RankLabel"
	rankLabel.Position = UDim2.fromOffset(54, 6)
	rankLabel.Size = UDim2.fromOffset(92, 18)
	rankLabel.BackgroundTransparency = 1
	rankLabel.Font = Enum.Font.GothamMedium
	rankLabel.TextSize = 11
	rankLabel.TextXAlignment = Enum.TextXAlignment.Left
	rankLabel.TextColor3 = Color3.fromRGB(232, 240, 252)
	rankLabel.Text = "Deckhand"
	rankLabel.TextTruncate = Enum.TextTruncate.AtEnd
	rankLabel.Parent = pillBtn

	xpLabel = Instance.new("TextLabel")
	xpLabel.Name = "XpLabel"
	xpLabel.AnchorPoint = Vector2.new(1, 0)
	xpLabel.Position = UDim2.new(1, -12, 0, 6)
	xpLabel.Size = UDim2.fromOffset(58, 18)
	xpLabel.BackgroundTransparency = 1
	xpLabel.Font = Enum.Font.GothamMedium
	xpLabel.TextSize = 11
	xpLabel.TextXAlignment = Enum.TextXAlignment.Right
	xpLabel.TextColor3 = Color3.fromRGB(178, 198, 222)
	xpLabel.Text = "0/240"
	xpLabel.Parent = pillBtn

	local xpTrack = Instance.new("Frame")
	xpTrack.Name = "XpTrack"
	xpTrack.AnchorPoint = Vector2.new(0.5, 1)
	xpTrack.Position = UDim2.new(0.5, 0, 1, -7)
	xpTrack.Size = UDim2.new(1, -24, 0, 4)
	xpTrack.BackgroundColor3 = Color3.fromRGB(36, 46, 62)
	xpTrack.BorderSizePixel = 0
	xpTrack.Parent = pillBtn
	createCorner(xpTrack, UDim.new(1, 0))

	xpFillBar = Instance.new("Frame")
	xpFillBar.Name = "XpFill"
	xpFillBar.Size = UDim2.new(0, 0, 1, 0)
	xpFillBar.BackgroundColor3 = Color3.fromRGB(165, 205, 238)
	xpFillBar.BorderSizePixel = 0
	xpFillBar.Parent = xpTrack
	createCorner(xpFillBar, UDim.new(1, 0))

	pillBtn.MouseButton1Click:Connect(togglePopover)

	-- Lightweight Perks Popover + Career Records + Rebirth
	popoverFrame = Instance.new("Frame")
	popoverFrame.Name = "LicensePopover"
	popoverFrame.Position = UDim2.fromOffset(18, 64)
	popoverFrame.Size = UDim2.fromOffset(266, 336)
	popoverFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	popoverFrame.BackgroundTransparency = 0.08
	popoverFrame.Visible = false
	popoverFrame.Parent = screenGui
	createCorner(popoverFrame, UDim.new(0, 12))
	createStroke(popoverFrame)

	popoverHeaderLabel = Instance.new("TextLabel")
	popoverHeaderLabel.Position = UDim2.fromOffset(14, 10)
	popoverHeaderLabel.Size = UDim2.new(1, -28, 0, 20)
	popoverHeaderLabel.BackgroundTransparency = 1
	popoverHeaderLabel.Font = Enum.Font.GothamBold
	popoverHeaderLabel.TextSize = 13
	popoverHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverHeaderLabel.TextColor3 = Color3.fromRGB(165, 205, 238)
	popoverHeaderLabel.Text = "Lv. 1 • Deckhand"
	popoverHeaderLabel.Parent = popoverFrame

	popoverBagLabel = Instance.new("TextLabel")
	popoverBagLabel.Position = UDim2.fromOffset(14, 36)
	popoverBagLabel.Size = UDim2.new(1, -28, 0, 18)
	popoverBagLabel.BackgroundTransparency = 1
	popoverBagLabel.Font = Enum.Font.GothamMedium
	popoverBagLabel.TextSize = 12
	popoverBagLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverBagLabel.TextColor3 = Color3.fromRGB(220, 232, 246)
	popoverBagLabel.Text = "Bag Capacity: 100 (+0)"
	popoverBagLabel.Parent = popoverFrame

	popoverLuckLabel = Instance.new("TextLabel")
	popoverLuckLabel.Position = UDim2.fromOffset(14, 58)
	popoverLuckLabel.Size = UDim2.new(1, -28, 0, 18)
	popoverLuckLabel.BackgroundTransparency = 1
	popoverLuckLabel.Font = Enum.Font.GothamMedium
	popoverLuckLabel.TextSize = 12
	popoverLuckLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverLuckLabel.TextColor3 = Color3.fromRGB(130, 225, 180)
	popoverLuckLabel.Text = "Passive Luck: +0%"
	popoverLuckLabel.Parent = popoverFrame

	popoverNextLabel = Instance.new("TextLabel")
	popoverNextLabel.Position = UDim2.fromOffset(14, 82)
	popoverNextLabel.Size = UDim2.new(1, -28, 0, 18)
	popoverNextLabel.BackgroundTransparency = 1
	popoverNextLabel.Font = Enum.Font.Gotham
	popoverNextLabel.TextSize = 11
	popoverNextLabel.TextXAlignment = Enum.TextXAlignment.Left
	popoverNextLabel.TextColor3 = Color3.fromRGB(152, 170, 195)
	popoverNextLabel.Text = "Next Rank: Netter (Lv. 3)"
	popoverNextLabel.Parent = popoverFrame

	local divider = Instance.new("Frame")
	divider.Name = "RecordsDivider"
	divider.Position = UDim2.fromOffset(14, 108)
	divider.Size = UDim2.new(1, -28, 0, 1)
	divider.BackgroundColor3 = Color3.fromRGB(115, 145, 178)
	divider.BackgroundTransparency = 0.72
	divider.BorderSizePixel = 0
	divider.Parent = popoverFrame

	recordsHeaderLabel = Instance.new("TextLabel")
	recordsHeaderLabel.Name = "RecordsHeaderLabel"
	recordsHeaderLabel.Position = UDim2.fromOffset(14, 116)
	recordsHeaderLabel.Size = UDim2.new(1, -28, 0, 18)
	recordsHeaderLabel.BackgroundTransparency = 1
	recordsHeaderLabel.Font = Enum.Font.GothamBold
	recordsHeaderLabel.TextSize = 12
	recordsHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
	recordsHeaderLabel.TextColor3 = Color3.fromRGB(255, 218, 122)
	recordsHeaderLabel.Text = "Career Records"
	recordsHeaderLabel.Parent = popoverFrame

	local function makeRecordLabel(name: string, yOffset: number, color: Color3): TextLabel
		local lbl = Instance.new("TextLabel")
		lbl.Name = name
		lbl.Position = UDim2.fromOffset(14, yOffset)
		lbl.Size = UDim2.new(1, -28, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 11
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextTruncate = Enum.TextTruncate.AtEnd
		lbl.TextColor3 = color
		lbl.Parent = popoverFrame
		return lbl
	end

	recordsHaulsLabel = makeRecordLabel("RecordsHaulsLabel", 138, Color3.fromRGB(220, 232, 246))
	recordsPerfectLabel = makeRecordLabel("RecordsPerfectLabel", 160, Color3.fromRGB(145, 224, 190))
	recordsHeaviestLabel = makeRecordLabel("RecordsHeaviestLabel", 182, Color3.fromRGB(165, 210, 250))
	recordsBestValLabel = makeRecordLabel("RecordsBestValLabel", 204, Color3.fromRGB(255, 224, 132))

	local rebirthDivider = Instance.new("Frame")
	rebirthDivider.Name = "RebirthDivider"
	rebirthDivider.Position = UDim2.fromOffset(14, 228)
	rebirthDivider.Size = UDim2.new(1, -28, 0, 1)
	rebirthDivider.BackgroundColor3 = Color3.fromRGB(115, 145, 178)
	rebirthDivider.BackgroundTransparency = 0.72
	rebirthDivider.BorderSizePixel = 0
	rebirthDivider.Parent = popoverFrame

	rebirthHeaderLabel = makeRecordLabel("RebirthHeaderLabel", 236, Color3.fromRGB(130, 218, 255))
	rebirthHeaderLabel.Font = Enum.Font.GothamBold
	rebirthHeaderLabel.TextSize = 12
	rebirthHeaderLabel.Text = "Rebirth 0 → 1"

	rebirthBonusLabel = makeRecordLabel("RebirthBonusLabel", 256, Color3.fromRGB(165, 224, 188))
	rebirthBonusLabel.TextSize = 10
	rebirthBonusLabel.Text = "Perks: +0.00x Luck • +0 Max Upgrade Lv"

	rebirthReqLabel = makeRecordLabel("RebirthReqLabel", 274, Color3.fromRGB(168, 184, 206))
	rebirthReqLabel.TextSize = 10
	rebirthReqLabel.Text = "Req: Lv. 1/10  •  Catches 0/120"

	rebirthButton = Instance.new("TextButton")
	rebirthButton.Name = "RebirthButton"
	rebirthButton.Position = UDim2.fromOffset(14, 296)
	rebirthButton.Size = UDim2.new(1, -28, 0, 28)
	rebirthButton.BackgroundColor3 = Color3.fromRGB(40, 48, 62)
	rebirthButton.Font = Enum.Font.GothamBold
	rebirthButton.TextSize = 11
	rebirthButton.TextColor3 = Color3.fromRGB(145, 160, 182)
	rebirthButton.Text = "Need Lv.10 & 120 Catches"
	rebirthButton.Active = false
	rebirthButton.AutoButtonColor = false
	rebirthButton.Parent = popoverFrame
	createCorner(rebirthButton, UDim.new(0, 8))

	rebirthButton.MouseButton1Click:Connect(function()
		if not rebirthButton.Active then
			return
		end
		if not rebirthConfirmPending then
			rebirthConfirmPending = true
			refreshUi()
			return
		end
		rebirthConfirmPending = false
		if remotes and remotes.RequestRebirth then
			remotes.RequestRebirth:FireServer()
		end
		refreshUi()
	end)

	-- Celebratory Level-Up Toast
	toastFrame = Instance.new("Frame")
	toastFrame.Name = "LicenseLevelUpToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 96)
	toastFrame.Size = UDim2.fromOffset(0, 34)
	toastFrame.AutomaticSize = Enum.AutomaticSize.X
	toastFrame.BackgroundColor3 = Color3.fromRGB(24, 48, 72)
	toastFrame.BackgroundTransparency = 0.08
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(1, 0))
	createStroke(toastFrame, Color3.fromRGB(255, 208, 72), 0.3)

	local tPad = Instance.new("UIPadding")
	tPad.PaddingLeft = UDim.new(0, 18)
	tPad.PaddingRight = UDim.new(0, 18)
	tPad.Parent = toastFrame

	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(0, 34)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = Color3.fromRGB(255, 236, 168)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame
end

function LicenseUiController.Init(licenseRemotes: LicenseUiRemotes?)
	remotes = licenseRemotes
	buildGui()

	EconomyStateStore.Subscribe(function()
		refreshUi()
	end)

	EconomyStateStore.OnLicenseLevelUp(function(payload: EconomyStateStore.LicenseLevelUpPayload)
		showLevelUpToast(payload)
		refreshUi()
	end)

	EconomyStateStore.OnRebirthResult(function(payload: EconomyStateStore.RebirthResultPayload)
		showRebirthToast(payload)
		refreshUi()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			closePopover()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if toastFrame and toastFrame.Visible and os.clock() >= toastExpiry then
			toastFrame.Visible = false
		end
	end)
end

return LicenseUiController
