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
local GuiService = game:GetService("GuiService")
local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local Motion = require(script.Parent.Parent:WaitForChild("HudMotion"))
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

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
type RebirthResult = EconomyStateStore.RebirthResultPayload
type Page = "License" | "Requirements" | "Review" | "Complete"
type StatRow = { label: TextLabel, value: TextLabel }
type LicenseView = {
	title: TextLabel, intro: TextLabel, errorText: TextLabel, overview: Frame, rebirthBody: Frame,
	rows: { StatRow }, section: TextLabel, detail: TextLabel, detailSmall: TextLabel,
	action: TextButton, back: TextButton, close: TextButton, scroller: ScrollingFrame,
}
local view: LicenseView? = nil
local page: Page = "License"
local rebirthSubmitting = false
local rebirthRequestId = 0
local completed: RebirthResult? = nil
local errorMessage: string? = nil
local lastPage: Page? = nil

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


local function stat(row: StatRow, label: string, value: string, accent: Color3)
	row.label.Text = label
	row.value.Text = value
	row.value.TextColor3 = accent
end

local function focus(control: GuiObject)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad and control.Visible and control.Selectable then
		GuiService.SelectedObject = control
	end
end

local function setEnabled(button: TextButton, enabled: boolean)
	button.Active = enabled
	button.Interactable = enabled
	button.Selectable = enabled
	button.AutoButtonColor = enabled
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


		local panel = view
		if not panel then return end
		local reqLv = EconomyConstants.GetRebirthRequiredLicenseLevel(rebirths)
		local reqCatches = EconomyConstants.GetRebirthRequiredTotalCatches(rebirths)
		local levelMet = lic.level >= reqLv
		local catchesMet = rec.totalCatches >= reqCatches
		local ready = levelMet and catchesMet
		if page == "Review" and not ready and not rebirthSubmitting then page = "Requirements" end
		if lastPage ~= page then
			lastPage = page
			panel.scroller.CanvasPosition = Vector2.zero
		end

		panel.overview.Visible = page == "License"
		panel.rebirthBody.Visible = page ~= "License"
		local step = if page == "Complete" and completed then completed.rebirths or rebirths else rebirths + 1
		local showBack = page == "Requirements" or page == "Review"
		panel.back.Visible = showBack
		setEnabled(panel.back, showBack and not rebirthSubmitting)
		panel.back.Text = "Back"
		ModalInput.SetFocusOverride(popoverFrame, if showBack and not rebirthSubmitting then panel.back elseif page == "Complete" then panel.action else panel.close)
		panel.action.Position = UDim2.fromOffset(if showBack then 123 else 16, 0)
		panel.action.Size = UDim2.new(1, if showBack then -139 else -32, 1, 0)
		panel.errorText.Visible = errorMessage ~= nil and page ~= "License"
		panel.errorText.Text = errorMessage or ""
		panel.intro.TextColor3 = Harbor.Muted
		panel.action.BackgroundColor3 = Harbor.Sea
		panel.action.TextColor3 = Harbor.Panel
		panel.section.TextColor3 = Harbor.Sea
		setEnabled(panel.action, not rebirthSubmitting)

		local currentLuck = EconomyConstants.ComputeRebirthLuckBonus(rebirths)
		local currentUpgrade = EconomyConstants.ComputeRebirthExtraUpgradeLevels(rebirths)
		local nextLuck = EconomyConstants.ComputeRebirthLuckBonus(rebirths + 1) - currentLuck
		local nextUpgrade = EconomyConstants.ComputeRebirthExtraUpgradeLevels(rebirths + 1) - currentUpgrade
		if page == "License" then
			panel.title.Text = "Fishing License"
			panel.action.Text = "Rebirth"
		elseif page == "Review" then
			panel.title.Text = string.format("Confirm Rebirth %d?", step)
			panel.intro.Text = if rebirthSubmitting then "Waiting for server confirmation…" else "This can’t be undone."
			panel.intro.TextColor3 = Harbor.Warning
			stat(panel.rows[1], "Spendable Coins", formatNumber(state.coins) .. " C → 0 C", Harbor.Warning)
			stat(panel.rows[2], "Current License + XP", "Level 1 · 0 XP", Harbor.Warning)
			panel.section.Text = "YOU KEEP"
			panel.detail.Text = "Nets, boats, fish, Fish Book and records"
			panel.detailSmall.Text = "Highest License level remains on record."
			panel.action.Text = if rebirthSubmitting then "Submitting…" else "Confirm Rebirth"
			panel.action.BackgroundColor3 = if rebirthSubmitting then Harbor.Raised else Harbor.Coral
			panel.action.TextColor3 = if rebirthSubmitting then Harbor.Muted else Harbor.Panel
		elseif page == "Complete" then
			panel.title.Text = "Rebirth complete"
			panel.intro.Text = string.format("Rebirth %d unlocked.", step)
			panel.intro.TextColor3 = Harbor.Sea
			local success = completed
			local luck = if success and success.rebirthLuckBonus then success.rebirthLuckBonus else EconomyConstants.ComputeRebirthLuckBonus(step)
			local upgrades = if success and success.extraUpgradeLevels then success.extraUpgradeLevels else EconomyConstants.ComputeRebirthExtraUpgradeLevels(step)
			stat(panel.rows[1], "Luck multiplier bonus", string.format("+%.2f", luck), Harbor.Sea)
			stat(panel.rows[2], "Max upgrade level", string.format("+%d", upgrades), Harbor.Sea)
			panel.section.Text = "NEXT MILESTONE"
			panel.detail.Text = string.format("License %d · %s lifetime catches", EconomyConstants.GetRebirthRequiredLicenseLevel(step), formatNumber(EconomyConstants.GetRebirthRequiredTotalCatches(step)))
			panel.detailSmall.Text = "Your permanent perks are active."
			panel.action.Text = "Back to License"
			panel.action.BackgroundColor3 = Harbor.Raised
			panel.action.TextColor3 = Harbor.Shell
		else
			panel.title.Text = string.format("Rebirth %d → %d", rebirths, step)
			panel.intro.Text = if ready then "Both requirements met." else "Meet both requirements to unlock Rebirth."
			stat(panel.rows[1], "Fishing License", string.format("%d / %d", lic.level, reqLv), if levelMet then Harbor.Sea else Harbor.Gold)
			stat(panel.rows[2], "Lifetime catches", formatNumber(rec.totalCatches) .. " / " .. formatNumber(reqCatches), if catchesMet then Harbor.Sea else Harbor.Gold)
			panel.section.Text = "PERMANENT PERKS"
			panel.detail.Text = string.format("+%.2f to luck multiplier", nextLuck)
			panel.detailSmall.Text = string.format("+%d max upgrade level", nextUpgrade)
			panel.action.Text = if ready then "Review Rebirth" else "Requirements not met"
			panel.action.BackgroundColor3 = if ready then Harbor.Sea else Harbor.Raised
			panel.action.TextColor3 = if ready then Harbor.Panel else Harbor.Muted
			setEnabled(panel.action, ready and not rebirthSubmitting)
		end
	end
end

local function closePopover()
	if popoverFrame then popoverFrame.Visible = false end
	if not rebirthSubmitting then
		page = "License"
		completed = nil
		errorMessage = nil
	end
end

function LicenseUiController.OpenPopover()
	if not popoverFrame or popoverFrame.Visible then return end
	popoverFrame.Visible = true
	refreshUi()
	local panel = view
	if panel then focus(panel.close) end
end

local function togglePopover()
	if not popoverFrame then return end
	if popoverFrame.Visible then closePopover() else LicenseUiController.OpenPopover() end
end

local function back()
	if rebirthSubmitting then return end
	if page == "Review" then page = "Requirements" else page = "License"; completed = nil end
	errorMessage = nil
	refreshUi()
	local panel = view
	if panel then
		if panel.action.Selectable then focus(panel.action) else focus(panel.back) end
	end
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
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.DisplayOrder = 21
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
	pillBtn.Visible = false -- License opens from Explore rather than occupying another HUD slot.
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


	-- Harbor Signal board 03: four Rebirth states, inside the License panel only.
	popoverFrame = Instance.new("Frame")
	popoverFrame.Name = "LicensePopover"
	popoverFrame:SetAttribute("HarborSignalStyled", true)
	popoverFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	popoverFrame.Position = UDim2.fromScale(0.5, 0.5)
	popoverFrame.Size = UDim2.new(1, -24, 1, -20)
	popoverFrame.BackgroundColor3 = Harbor.Panel
	popoverFrame.BackgroundTransparency = 0
	popoverFrame.BorderSizePixel = 0
	popoverFrame.Active = true
	popoverFrame.Visible = false
	popoverFrame.Parent = screenGui
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(356, 383)
	bounds.Parent = popoverFrame
	createCorner(popoverFrame, UDim.new(0, 14))

	local function label(parent: Instance, name: string, x: number, y: number, right: number, height: number, px: number, ink: Color3, strong: boolean): TextLabel
		local text = Instance.new("TextLabel")
		text.Name = name
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromOffset(x, y)
		text.Size = UDim2.new(1, -x - right, 0, height)
		text.Font = if strong then Enum.Font.GothamBold else Enum.Font.GothamMedium
		text.TextSize = px
		text.TextColor3 = ink
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextTruncate = Enum.TextTruncate.AtEnd
		text.Text = ""
		text.Parent = parent
		return text
	end
	local function frame(parent: Instance, name: string, position: UDim2, size: UDim2, color: Color3?, radius: number?): Frame
		local f = Instance.new("Frame")
		f.Name = name
		f.Position = position
		f.Size = size
		f.BorderSizePixel = 0
		f.BackgroundTransparency = if color then 0 else 1
		if color then f.BackgroundColor3 = color end
		if radius then createCorner(f, UDim.new(0, radius)) end
		f.Parent = parent
		return f
	end
	local function button(parent: Instance, name: string, text: string, pos: UDim2, size: UDim2): TextButton
		local b = Instance.new("TextButton")
		b.Name = name
		b.Position = pos
		b.Size = size
		b.BackgroundColor3 = Harbor.Raised
		b.BorderSizePixel = 0
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.TextColor3 = Harbor.Shell
		b.Text = text
		b.Parent = parent
		createCorner(b, UDim.new(0, 9))
		Motion.Button(b)
		return b
	end
	local icon = frame(popoverFrame, "RebirthIconSlot", UDim2.fromOffset(16, 16), UDim2.fromOffset(32, 32), Harbor.Raised, 7)
	local plus = label(icon, "PlaceholderMark", 0, 0, 0, 32, 16, Harbor.Sea, true)
	plus.Text = "+"
	plus.TextXAlignment = Enum.TextXAlignment.Center
	local titleLabel = label(popoverFrame, "LicenseTitle", 58, 14, 61, 34, 20, Harbor.Shell, true)
	local close = button(popoverFrame, "Close", "×", UDim2.new(1, -51, 0, 6), UDim2.fromOffset(44, 44))
	close.TextSize = 23
	close.BackgroundTransparency = 0.45

	local footer = frame(popoverFrame, "Actions", UDim2.new(0, 0, 1, -70), UDim2.new(1, 0, 0, 46))
	local go = button(footer, "RebirthAction", "Rebirth", UDim2.fromOffset(16, 0), UDim2.new(1, -32, 1, 0))
	local previous = button(footer, "Back", "Back", UDim2.fromOffset(16, 0), UDim2.fromOffset(99, 46))
	previous.Visible = false

	local content = Instance.new("ScrollingFrame")
	content.Name = "LicenseScrollBody"
	content.Position = UDim2.fromOffset(0, 55)
	content.Size = UDim2.new(1, 0, 1, -131)
	content.BackgroundTransparency = 1
	content.BorderSizePixel = 0
	content.ScrollBarThickness = 3
	content.ScrollBarImageColor3 = Harbor.Edge
	content.ScrollingDirection = Enum.ScrollingDirection.Y
	content.CanvasSize = UDim2.fromOffset(0, 242)
	content.Parent = popoverFrame
	local overview = frame(content, "Overview", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 242))
	popoverHeaderLabel = label(overview, "LicenseRank", 16, 3, 16, 24, 16, Harbor.Sea, true)
	popoverBagLabel = label(overview, "BagCapacity", 16, 33, 16, 21, 13, Harbor.Shell, false)
	popoverLuckLabel = label(overview, "Luck", 16, 57, 16, 21, 13, Harbor.Shell, false)
	popoverNextLabel = label(overview, "NextRank", 16, 81, 16, 21, 12, Harbor.Muted, false)
	frame(overview, "CareerDivider", UDim2.fromOffset(16, 113), UDim2.new(1, -32, 0, 1), Harbor.Edge)
	recordsHeaderLabel = label(overview, "CareerRecords", 16, 124, 16, 16, 10, Harbor.Sea, true)
	recordsHaulsLabel = label(overview, "RecordHauls", 16, 145, 16, 20, 12, Harbor.Shell, false)
	recordsPerfectLabel = label(overview, "RecordPerfect", 16, 168, 16, 20, 12, Harbor.Shell, false)
	recordsHeaviestLabel = label(overview, "RecordWeight", 16, 191, 16, 20, 12, Harbor.Shell, false)
	recordsBestValLabel = label(overview, "RecordValue", 16, 214, 16, 20, 12, Harbor.Shell, false)

	local rebirthBody = frame(content, "RebirthBody", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 242))
	rebirthBody.Visible = false
	local intro = label(rebirthBody, "StateIntro", 16, 0, 16, 28, 13, Harbor.Muted, false)
	intro.TextWrapped = true
	intro.TextTruncate = Enum.TextTruncate.None
	local rows: { StatRow } = {}
	for i = 1, 2 do
		local row = frame(rebirthBody, "RebirthRow" .. i, UDim2.fromOffset(16, 36 + (i - 1) * 49), UDim2.new(1, -32, 0, 43), Harbor.Raised, 7)
		local caption = label(row, "Caption", 10, 0, 0, 43, 12, Harbor.Shell, true)
		caption.Size = UDim2.new(0.56, -12, 1, 0)
		local value = label(row, "Value", 0, 0, 9, 43, 12, Harbor.Sea, true)
		value.Position = UDim2.fromScale(0.54, 0)
		value.Size = UDim2.new(0.46, -9, 1, 0)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextScaled = true
		local sizeLimit = Instance.new("UITextSizeConstraint")
		sizeLimit.MinTextSize = 9
		sizeLimit.MaxTextSize = 13
		sizeLimit.Parent = value
		table.insert(rows, { label = caption, value = value })
	end
	local section = label(rebirthBody, "Section", 16, 151, 16, 18, 10, Harbor.Sea, true)
	local detail = label(rebirthBody, "Detail", 16, 173, 16, 21, 13, Harbor.Shell, true)
	local detailSmall = label(rebirthBody, "DetailSmall", 16, 199, 16, 18, 12, Harbor.Muted, false)
	local errorLabel = label(rebirthBody, "RequestMessage", 16, 218, 16, 20, 11, Harbor.Warning, false)
	errorLabel.Visible = false
	view = {
		title = titleLabel, intro = intro, errorText = errorLabel, overview = overview, rebirthBody = rebirthBody,
		rows = rows, section = section, detail = detail, detailSmall = detailSmall,
		action = go, back = previous, close = close, scroller = content,
	}

	ModalInput.Register(popoverFrame, closePopover, close, true)
	close.Activated:Connect(closePopover)
	previous.Activated:Connect(back)
	go.Activated:Connect(function()
		if not go.Active or rebirthSubmitting then return end
		errorMessage = nil
		if page == "License" then
			page = "Requirements"
			refreshUi()
			focus(previous)
		elseif page == "Requirements" then
			page = "Review"
			refreshUi()
			focus(previous)
		elseif page == "Complete" then
			back()
		elseif page == "Review" then
			local remote = if remotes then remotes.RequestRebirth else nil
			if not remote then errorMessage = "Rebirth is not available right now."; refreshUi(); return end
			rebirthSubmitting = true
			rebirthRequestId += 1
			local requestId = rebirthRequestId
			refreshUi()
			remote:FireServer()
			task.delay(8, function()
				if rebirthRequestId ~= requestId or not rebirthSubmitting then return end
				rebirthSubmitting = false
				errorMessage = "No server response. Check your License before trying again."
				refreshUi()
			end)
		end
	end)
	popoverFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not popoverFrame.Visible and not rebirthSubmitting then
			page = "License"
			completed = nil
			errorMessage = nil
			lastPage = nil
		end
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
		rebirthSubmitting = false
		rebirthRequestId += 1
		if popoverFrame and popoverFrame.Visible then
			if payload.ok then
				completed = payload
				errorMessage = nil
				page = "Complete"
			else
				page = "Requirements"
				errorMessage = if payload.errorCode == "REQUIREMENTS_NOT_MET"
					then "Both requirements must be met before rebirth." else "Rebirth didn’t go through. Please try again."
			end
			refreshUi()
			local panel = view
			if panel then
				if payload.ok then focus(panel.action) else focus(panel.back) end
			end
		else
			page = "License"
			showRebirthToast(payload)
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape then
			if popoverFrame then ModalInput.CloseIfActive(popoverFrame, closePopover) end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if toastFrame and toastFrame.Visible and os.clock() >= toastExpiry then
			toastFrame.Visible = false
		end
	end)
end

return LicenseUiController
