--!strict
--[[
	Client UI for the Fish Book collection log & rewards:
	- Top-right frosted HUD pill ("Book • X/N", shortcut B) with unclaimed indicator dot.
	- Frosted FishBookModal with Zone/Rarity filters, 3 milestone progress cards,
	  2-column species cards (silhouette/discovered, weights, mutation pips), and Claim / Claim All.
]]

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local StoryEpisodesConfig = require(Shared:WaitForChild("StoryEpisodesConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))
local ShopTheme = require(script.Parent:WaitForChild("ShopTheme"))
local Palette = ShopTheme.Colors
local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local StoryUiController = require(script.Parent.Parent:WaitForChild("Story"):WaitForChild("StoryUiController"))
local Art = require(script.Parent.Parent:WaitForChild("HarborIllustration"))
local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

export type FishBookRemotes = {
	ClaimFishBookReward: RemoteEvent,
}

local ERROR_MESSAGES: { [string]: string } = {
	NOT_DISCOVERED = "Discover this fish first",
	ALREADY_CLAIMED = "Already claimed",
	INVALID_TARGET = "Invalid reward target",
	NOTHING_TO_CLAIM = "No unclaimed rewards",
}

local ZONE_LABELS: { [string]: string } = {
	SunnyIsland = "Sunny Island",
	LanternHarbor = "Lantern Harbor",
	Driftshore = "Driftshore",
	Bluewide = "Bluewide",
	DeepReef = "Deep Reef",
	SunkenReach = "Sunken Reach",
}

local RARITY_COLORS: { [string]: Color3 } = {
	Common = Color3.fromRGB(165, 182, 204),
	Uncommon = Color3.fromRGB(92, 202, 232),
	Unusual = Color3.fromRGB(108, 224, 168),
	Fine = Color3.fromRGB(168, 146, 255),
	Rare = Color3.fromRGB(255, 206, 86),
	DoubleRare = Color3.fromRGB(255, 118, 148),
	SuperRare = Color3.fromRGB(255, 232, 142),
}

local RARITY_LABELS: { [string]: string } = {
	DoubleRare = "Double Rare",
	SuperRare = "Super Rare",
}

local FishBookUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: FishBookRemotes

local pillTextLabel: TextLabel
local pillNotifyDot: Frame
local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0

local modalFrame: Frame
local discoveredLabel: TextLabel
local claimAllBtn: TextButton
local fishTabBtn: TextButton
local journalTabBtn: TextButton
local journalTabDot: Frame
local zoneFilterRow: ScrollingFrame
local tierFilterRow: ScrollingFrame
local milestonesRow: ScrollingFrame
local speciesGrid: ScrollingFrame
local searchField: TextBox
local searchShell: Frame
local emptyState: TextLabel
local searchQuery = ""
local searchVersion = 0
local journalScroll: ScrollingFrame

local activeTab: "Fish" | "Journal" = "Fish"
local compactLayout = false
local showingRewards = false
local rewardsTab: TextButton
local detailPage: Frame? = nil
local zoneFilter = "All"
local rarityFilter = "All"
local zoneFilterButtons: { [string]: TextButton } = {}
local rarityFilterButtons: { [string]: TextButton } = {}
local seenClaimedMilestones: { [string]: boolean } = {}
local initializedSeenMilestones = false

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

local function clearFrames(parent: Instance)
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("Frame") then
			child:Destroy()
		end
	end
end

local function showToast(msg: string, bgColor: Color3, durationSeconds: number?)
	if not toastFrame or not toastLabel then
		return
	end
	toastLabel.Text = msg
	toastFrame.BackgroundColor3 = bgColor
	toastFrame.Visible = true
	toastExpiry = os.clock() + (durationSeconds or 3.0)
end

local function getZoneTag(spec: FishConfig.FishSpec): string
	if #spec.Zones >= 2 then
		if spec.Zones[1] == "SunnyIsland" and spec.Zones[2] == "LanternHarbor" then
			return "Both Starter"
		end
		local parts = table.create(#spec.Zones)
		for i, z in ipairs(spec.Zones) do
			parts[i] = ZONE_LABELS[z] or z
		end
		return table.concat(parts, " / ")
	end
	local z = spec.Zones[1]
	return ZONE_LABELS[z] or z or "Unknown"
end

local function fishMatchesZone(spec: FishConfig.FishSpec, filterZone: string): boolean
	if filterZone == "All" then
		return true
	end
	for _, z in ipairs(spec.Zones) do
		if z == filterZone then
			return true
		end
	end
	return false
end

local function isMilestoneUnlocked(fishBook: EconomyStateStore.FishBookState, milestoneId: string): (boolean, number, number)
	local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[milestoneId]
	if not mSpec then
		return false, 0, 0
	end

	if mSpec.Zones and #mSpec.Zones > 0 then
		local zoneSet: { [string]: boolean } = {}
		for _, z in ipairs(mSpec.Zones) do
			zoneSet[z] = true
		end
		local total = 0
		local count = 0
		for _, fishId in ipairs(FishConfig.Order) do
			local spec = FishConfig.Get(fishId)
			if spec then
				local inMilestone = false
				for _, fz in ipairs(spec.Zones) do
					if zoneSet[fz] then
						inMilestone = true
						break
					end
				end
				if inMilestone then
					total += 1
					local entry = fishBook.entries[spec.Id]
					if entry and entry.count >= 1 then
						count += 1
					end
				end
			end
		end
		return total > 0 and count >= total, count, total
	end

	local list = if mSpec.ZoneId then FishConfig.GetZoneFish(mSpec.ZoneId) else nil
	local total = if list then #list else #FishConfig.Order
	local count = 0

	if list then
		for _, spec in ipairs(list) do
			local entry = fishBook.entries[spec.Id]
			if entry and entry.count >= 1 then
				count += 1
			end
		end
	else
		for _, fishId in ipairs(FishConfig.Order) do
		local entry = fishBook.entries[fishId]
			if entry and entry.count >= 1 then
				count += 1
			end
		end
	end

	return total > 0 and count >= total, count, total
end

local function computeSummary(fishBook: EconomyStateStore.FishBookState): (number, number, number)
	local discovered = 0
	local claimableCoins = 0
	local total = #FishConfig.Order

	for _, fishId in ipairs(FishConfig.Order) do
		local entry = fishBook.entries[fishId]
		if entry and entry.count >= 1 then
			discovered += 1
			if not entry.rewardClaimed then
				local spec = FishConfig.Get(fishId)
				if spec then
					claimableCoins += EconomyConstants.GetFishBookDiscoveryReward(spec.Rarity)
				end
			end
		end
	end

	for _, mId in ipairs(EconomyConstants.FISH_BOOK_MILESTONE_ORDER) do
		local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[mId]
		if mSpec and not fishBook.claimedMilestones[mId] then
			local unlocked = isMilestoneUnlocked(fishBook, mId)
			if unlocked then
				claimableCoins += mSpec.Reward
			end
		end
	end

	return discovered, total, claimableCoins
end

local function inspectSpecimen(spec: FishConfig.FishSpec, entry: any, rarityColor: Color3, opener: GuiButton)
	local hadFocus = GuiService.SelectedObject == opener
	local page = Instance.new("Frame")
	page.Name = "SpecimenDetail"
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundColor3 = Color3.fromRGB(16, 41, 56)
	page.BorderSizePixel = 0
	page.Active = true
	page.ZIndex = 30
	page.Parent = modalFrame
	detailPage = page
	local suspended: { [GuiObject]: boolean } = {}
	local function suspendSelection(item: Instance)
		if item:IsA("GuiObject") and item ~= page and not item:IsDescendantOf(page) and item.Selectable then
			suspended[item] = true
			item.Selectable = false
		end
	end
	for _, item in modalFrame:GetDescendants() do suspendSelection(item) end
	local added = modalFrame.DescendantAdded:Connect(suspendSelection)
	local visibility: RBXScriptConnection? = nil
	visibility = modalFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not modalFrame.Visible then page:Destroy() end
	end)
	page.Destroying:Connect(function()
		if visibility then visibility:Disconnect() end
		added:Disconnect()
		ModalInput.SetFocusOverride(modalFrame, nil)
		for item in pairs(suspended) do
			if item.Parent then item.Selectable = true end
		end
		detailPage = nil
		if ModalInput.Owns(modalFrame) and ModalInput.CanFocus(opener)
			and (hadFocus or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad) then
			GuiService.SelectedObject = opener
		end
	end)
	createCorner(page, UDim.new(0, 14))
	createStroke(page, Color3.fromRGB(224, 164, 76), 0.25)

	local function label(parent: GuiObject, text: string, pos: UDim2, size: UDim2, font: Enum.Font, textSize: number, color: Color3): TextLabel
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Position = pos
		l.Size = size
		l.Font = font
		l.TextSize = textSize
		l.TextColor3 = color
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextWrapped = true
		l.Text = text
		l.ZIndex = parent.ZIndex + 1
		l.Parent = parent
		return l
	end
	label(page, "Field journal", UDim2.fromOffset(16, 8), UDim2.new(1, -90, 0, 36), Enum.Font.Garamond, 24, Color3.fromRGB(246, 225, 175))
	local back = Instance.new("TextButton")
	back.Name = "BackToBook"
	back.AnchorPoint = Vector2.new(1, 0)
	back.Position = UDim2.new(1, -10, 0, 6)
	back.Size = UDim2.fromOffset(68, 44)
	back.BackgroundColor3 = Color3.fromRGB(37, 76, 87)
	back.TextColor3 = Color3.fromRGB(246, 225, 175)
	back.Font = Enum.Font.GothamBold
	back.TextSize = 14
	back.Text = "Back"
	back.ZIndex = 32
	back.Parent = page
	createCorner(back, UDim.new(0, 9))
	back.Activated:Connect(function() page:Destroy() end)
	ModalInput.SetFocusOverride(modalFrame, back)
	if hadFocus or UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		GuiService.SelectedObject = back
	end

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "SpecimenPage"
	scroll.Position = UDim2.fromOffset(12, 56)
	scroll.Size = UDim2.new(1, -24, 1, -68)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.CanvasSize = UDim2.new()
	scroll.ZIndex = 31
	scroll.Parent = page
	local plate = Instance.new("Frame")
	plate.Size = UDim2.new(1, -8, 0, 176)
	plate.BackgroundColor3 = Color3.fromRGB(34, 71, 83)
	plate.BorderSizePixel = 0
	plate.ZIndex = 32
	plate.Parent = scroll
	createCorner(plate, UDim.new(0, 12))
	createStroke(plate, rarityColor, 0.35)
	-- Reserved for the approved fish artwork.
	label(scroll, spec.DisplayName, UDim2.fromOffset(4, 184), UDim2.new(1, -12, 0, 32), Enum.Font.Garamond, 24, Color3.fromRGB(246, 225, 175))
	label(
		scroll,
		(RARITY_LABELS[spec.Rarity] or spec.Rarity)
			.. "  •  "
			.. FishConfig.FormatOdds(FishConfig.GetSpeciesBaseOdds(spec.Id, spec.Rarity))
			.. "  •  "
			.. getZoneTag(spec),
		UDim2.fromOffset(4, 218),
		UDim2.new(1, -12, 0, 24),
		Enum.Font.GothamMedium,
		14,
		rarityColor
	)
	label(scroll, string.format("Caught: %d     Best: %.2f kg", entry.count, entry.bestWeight), UDim2.fromOffset(4, 248), UDim2.new(1, -12, 0, 28), Enum.Font.GothamBold, 15, Color3.fromRGB(244, 241, 223))
	label(scroll, spec.Flavor or "", UDim2.fromOffset(4, 280), UDim2.new(1, -12, 0, 54), Enum.Font.Gotham, 14, Color3.fromRGB(184, 204, 210))
	local mutations = if #entry.mutations > 0 then table.concat(entry.mutations, ", ") else "None recorded"
	label(scroll, "Mutations  •  " .. mutations, UDim2.fromOffset(4, 338), UDim2.new(1, -12, 0, 48), Enum.Font.GothamMedium, 13, Color3.fromRGB(184, 204, 210))
end

local function updateFilterButtonStyles()
	for id, btn in pairs(zoneFilterButtons) do
		local active = id == zoneFilter
		btn.BackgroundColor3 = if active then Harbor.Edge else Harbor.Raised
		btn.TextColor3 = if active then Color3.new(1, 1, 1) else Harbor.Muted
	end
	for id, btn in pairs(rarityFilterButtons) do
		local active = id == rarityFilter
		btn.BackgroundColor3 = if active then Harbor.Edge else Harbor.Raised
		btn.TextColor3 = if active then Color3.new(1, 1, 1) else Harbor.Muted
	end
end

local function updateTabStyles(storyState: StoryEpisodesConfig.StoryState)
	if not fishTabBtn or not journalTabBtn then
		return
	end
	local fishActive = activeTab == "Fish" and not showingRewards
	fishTabBtn.BackgroundColor3 = if fishActive then Harbor.Edge else Harbor.Raised
	fishTabBtn.TextColor3 = if fishActive then Color3.new(1, 1, 1) else Harbor.Muted

	local journalActive = activeTab == "Journal"
	journalTabBtn.BackgroundColor3 = if journalActive then Harbor.Edge else Harbor.Raised
	journalTabBtn.TextColor3 = if journalActive then Color3.new(1, 1, 1) else Harbor.Muted
	if rewardsTab then
		rewardsTab.BackgroundColor3 = if showingRewards then Harbor.Edge else Harbor.Raised
	end

	local completedCount = #storyState.completedIds
	local totalCount = #StoryEpisodesConfig.Order
	local pendingCount = #storyState.pendingIds
	if pendingCount > 0 then
		journalTabBtn.Text = string.format("Journal (%d/%d) • %d New", completedCount, totalCount, pendingCount)
	else
		journalTabBtn.Text = string.format("Journal (%d/%d)", completedCount, totalCount)
	end
	if journalTabDot then
		journalTabDot.Visible = pendingCount > 0
	end
	if compactLayout then journalTabBtn.Text = "Journal" end
end

local function renderJournal(storyState: StoryEpisodesConfig.StoryState)
	if not journalScroll then
		return
	end
	for _, child in ipairs(journalScroll:GetChildren()) do
		if child:IsA("Frame") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end

	local unlockedSet: { [string]: boolean } = {}
	for _, id in ipairs(storyState.unlockedIds) do
		unlockedSet[id] = true
	end
	local completedSet: { [string]: boolean } = {}
	for _, id in ipairs(storyState.completedIds) do
		completedSet[id] = true
	end

	local layoutOrder = 0
	local lastChapter = 0
	for _, epId in ipairs(StoryEpisodesConfig.Order) do
		local ep = StoryEpisodesConfig.Get(epId)
		if ep then
			if ep.chapter ~= lastChapter then
				lastChapter = ep.chapter
				layoutOrder += 1
				local chLabel = Instance.new("TextLabel")
				chLabel.Name = string.format("ChapterHeader_%02d", ep.chapter)
				chLabel.LayoutOrder = layoutOrder
				chLabel.Size = UDim2.new(1, -6, 0, 22)
				chLabel.BackgroundTransparency = 1
				chLabel.Font = Enum.Font.GothamBold
				chLabel.TextSize = 11
				chLabel.TextXAlignment = Enum.TextXAlignment.Left
				chLabel.TextColor3 = Color3.fromRGB(255, 212, 108)
				chLabel.Text = string.format("CHAPTER %d — %s", ep.chapter, string.upper(ep.chapterTitle))
				chLabel.Parent = journalScroll
			end

			local isUnlocked = unlockedSet[ep.id] == true
			local isCompleted = completedSet[ep.id] == true
			local isPending = isUnlocked and not isCompleted

			layoutOrder += 1
			local card = Instance.new("Frame")
			card.Name = "EpisodeCard_" .. ep.id
			card.LayoutOrder = layoutOrder
			card.Size = UDim2.new(1, -6, 0, if isUnlocked then 54 else 62)
			card.BackgroundColor3 = if isUnlocked then Harbor.Raised else Color3.fromRGB(18, 24, 34)
			card.BackgroundTransparency = if isUnlocked then 0.08 else 0.28
			card.Active = true
			card.Parent = journalScroll
			createCorner(card, UDim.new(0, 10))
			createStroke(
				card,
				if isPending
					then Color3.fromRGB(255, 208, 72)
					elseif isCompleted then Color3.fromRGB(95, 225, 165)
					else Color3.fromRGB(90, 115, 145),
				if isPending or isCompleted then 0.32 else 0.78
			)


			local titleLbl = Instance.new("TextLabel")
			titleLbl.Position = UDim2.fromOffset(12, 8)
			titleLbl.Size = UDim2.new(1, -124, 0, 18)
			titleLbl.BackgroundTransparency = 1
			titleLbl.FontFace = NauticalUi.Fonts.Strong
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
			titleLbl.TextColor3 = if isUnlocked then Color3.fromRGB(240, 246, 255) else Color3.fromRGB(130, 146, 168)
			titleLbl.Text = if isUnlocked
				then string.format("Ep. %02d — %s", ep.number, ep.title)
				else string.format("Ep. %02d — Locked", ep.number)
			titleLbl.Parent = card

			local subLbl = Instance.new("TextLabel")
			subLbl.Position = UDim2.fromOffset(12, 28)
			subLbl.Size = UDim2.new(1, -124, 0, if isUnlocked then 18 else 26)
			subLbl.BackgroundTransparency = 1
			subLbl.Font = Enum.Font.Gotham
			subLbl.TextSize = 11
			subLbl.TextWrapped = true
			subLbl.TextTruncate = Enum.TextTruncate.AtEnd
			subLbl.TextXAlignment = Enum.TextXAlignment.Left
			subLbl.TextYAlignment = Enum.TextYAlignment.Top
			subLbl.TextColor3 = if isPending
				then Color3.fromRGB(255, 214, 118)
				elseif isCompleted then Color3.fromRGB(145, 198, 178)
				else Color3.fromRGB(115, 134, 158)
			subLbl.Text = if isPending
				then "Unwatched • " .. ep.triggerSummary
				elseif isCompleted then "Watched • " .. ep.chapterTitle
				else ep.triggerSummary
			subLbl.Parent = card

			if isPending then
				local watchBtn = Instance.new("TextButton")
				watchBtn.AnchorPoint = Vector2.new(1, 0.5)
				watchBtn.Position = UDim2.new(1, -10, 0.5, 0)
				watchBtn.Size = UDim2.fromOffset(88, 28)
				watchBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
				watchBtn.Font = Enum.Font.GothamBold
				watchBtn.TextSize = 11
				watchBtn.TextColor3 = Color3.new(1, 1, 1)
				watchBtn.Text = "Watch"
				watchBtn.Active = true
				watchBtn.Parent = card
				createCorner(watchBtn, UDim.new(0, 8))
				watchBtn.Activated:Connect(function()
					if modalFrame then
						modalFrame.Visible = false
					end
					StoryUiController.WatchEpisode(ep.id)
				end)
			elseif isCompleted then
				local replayBtn = Instance.new("TextButton")
				replayBtn.AnchorPoint = Vector2.new(1, 0.5)
				replayBtn.Position = UDim2.new(1, -10, 0.5, 0)
				replayBtn.Size = UDim2.fromOffset(88, 28)
				replayBtn.BackgroundColor3 = Color3.fromRGB(40, 88, 128)
				replayBtn.Font = Enum.Font.GothamBold
				replayBtn.TextSize = 11
				replayBtn.TextColor3 = Color3.fromRGB(230, 242, 255)
				replayBtn.Text = "Replay"
				replayBtn.Active = true
				replayBtn.Parent = card
				createCorner(replayBtn, UDim.new(0, 8))
				replayBtn.Activated:Connect(function()
					if modalFrame then
						modalFrame.Visible = false
					end
					StoryUiController.RequestReplay(ep.id)
				end)
			end
		end
	end
end

local function refreshAll()
	local state = EconomyStateStore.GetState()
	local fishBook = state.fishBook
	local discovered, total, claimableCoins = computeSummary(fishBook)
	local storyState = StoryUiController.GetState()
	local pendingStoryCount = #storyState.pendingIds

	if pillTextLabel then
		pillTextLabel.Text = string.format("Book • %d/%d", discovered, total)
	end
	if pillNotifyDot then
		pillNotifyDot.Visible = (claimableCoins > 0) or (pendingStoryCount > 0)
	end

	if not modalFrame or not modalFrame.Visible then
		return
	end

	updateTabStyles(storyState)
	local isFishTab = activeTab == "Fish"
	if zoneFilterRow then
		zoneFilterRow.Visible = isFishTab and not showingRewards
	end
	if tierFilterRow then
		tierFilterRow.Visible = isFishTab and not showingRewards
	end
	if milestonesRow then
		milestonesRow.Visible = isFishTab and showingRewards
	end
	if searchField then
		searchShell.Visible = isFishTab and not showingRewards
	end
	if speciesGrid then
		speciesGrid.Visible = isFishTab and not showingRewards
	end
	if journalScroll then
		journalScroll.Visible = not isFishTab
	end

	if not isFishTab then
		discoveredLabel.Text = string.format("%d / %d Episodes", #storyState.completedIds, #StoryEpisodesConfig.Order)
		claimAllBtn.Visible = false
		renderJournal(storyState)
		return
	end

	discoveredLabel.Text = string.format("%d / %d Discovered", discovered, total)
	claimAllBtn.Visible = claimableCoins > 0 and showingRewards
	fishTabBtn.Text = if compactLayout then string.format("Fish %d/%d", discovered, total) else "Fish"
	if claimableCoins > 0 then
		claimAllBtn.Text = if compactLayout then "Claim All" else string.format("Claim All (+%s C)", formatNumber(claimableCoins))
	end

	updateFilterButtonStyles()

	-- Milestones row
	clearFrames(milestonesRow)
	for i, mId in ipairs(EconomyConstants.FISH_BOOK_MILESTONE_ORDER) do
		local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[mId]
		if mSpec then
			local unlocked, cur, target = isMilestoneUnlocked(fishBook, mId)
			local isClaimed = fishBook.claimedMilestones[mId] == true

			local mCard = Instance.new("Frame")
			mCard.Name = "MilestoneCard_" .. mId
			mCard.LayoutOrder = i
			mCard.Size = UDim2.new(1, -8, 0, 124)
			mCard.BackgroundColor3 = Harbor.Raised
			mCard.BackgroundTransparency = 0.1
			mCard.Parent = milestonesRow
			createCorner(mCard, UDim.new(0, 10))
			createStroke(
				mCard,
				if isClaimed
					then Color3.fromRGB(95, 225, 165)
					elseif unlocked then Color3.fromRGB(255, 208, 72)
					else Color3.fromRGB(120, 155, 190),
				if isClaimed or unlocked then 0.35 else 0.78
			)

			local mName = Instance.new("TextLabel")
			mName.Position = UDim2.fromOffset(8, 6)
			mName.Size = UDim2.new(1, -16, 0, 16)
			mName.BackgroundTransparency = 1
			mName.Font = Enum.Font.GothamBold
			mName.TextSize = 11
			mName.TextXAlignment = Enum.TextXAlignment.Left
			mName.TextColor3 = Color3.fromRGB(235, 242, 255)
			mName.Text = if mSpec.ZoneId then (ZONE_LABELS[mSpec.ZoneId] or mSpec.Label) else "All Starter"
			mName.TextTruncate = Enum.TextTruncate.AtEnd
			mName.Parent = mCard

			local mProg = Instance.new("TextLabel")
			mProg.Position = UDim2.fromOffset(8, 21)
			mProg.Size = UDim2.new(1, -16, 0, 14)
			mProg.BackgroundTransparency = 1
			mProg.Font = Enum.Font.GothamMedium
			mProg.TextSize = 10
			mProg.TextXAlignment = Enum.TextXAlignment.Left
			mProg.TextColor3 = Color3.fromRGB(168, 186, 210)
			mProg.Text = string.format("%d/%d • %s C", cur, target, formatNumber(mSpec.Reward))
			mProg.Parent = mCard

			local flavorLbl = Instance.new("TextLabel")
			flavorLbl.Name = "LanternFlavorLabel"
			flavorLbl.Position = UDim2.fromOffset(8, 36)
			flavorLbl.Size = UDim2.new(1, -16, 0, 28)
			flavorLbl.BackgroundTransparency = 1
			flavorLbl.Font = Enum.Font.Gotham
			flavorLbl.TextSize = 9
			flavorLbl.TextWrapped = true
			flavorLbl.TextTruncate = Enum.TextTruncate.AtEnd
			flavorLbl.TextXAlignment = Enum.TextXAlignment.Left
			flavorLbl.TextYAlignment = Enum.TextYAlignment.Top
			if isClaimed then
				flavorLbl.TextColor3 = Color3.fromRGB(255, 224, 138)
				flavorLbl.Text = mSpec.LanternFlavor or ""
			else
				flavorLbl.TextColor3 = Color3.fromRGB(145, 174, 204)
				flavorLbl.Text = "Harbor Light: " .. (mSpec.CardHint or "")
			end
			flavorLbl.Parent = mCard

			local mBtn = Instance.new("TextButton")
			mBtn.AnchorPoint = Vector2.new(0.5, 1)
			mBtn.Position = UDim2.new(0.5, 0, 1, -6)
				mBtn.Size = UDim2.new(1, -16, 0, 44)
			mBtn.Font = Enum.Font.GothamBold
			mBtn.TextSize = 11
			mBtn.TextColor3 = Color3.new(1, 1, 1)
			mBtn.Parent = mCard
			createCorner(mBtn, UDim.new(0, 7))

			if isClaimed then
				mBtn.Text = "Lit • Claimed"
				mBtn.BackgroundColor3 = Color3.fromRGB(38, 126, 88)
				mBtn.AutoButtonColor = false
				mBtn.Active = false
			elseif unlocked then
				mBtn.Text = string.format("Claim +%s C", formatNumber(mSpec.Reward))
				mBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
				mBtn.Activated:Connect(function()
					remotes.ClaimFishBookReward:FireServer({
						claimType = "Milestone",
						targetId = mId,
					})
				end)
			else
				mBtn.Text = "Locked"
				mBtn.BackgroundColor3 = Color3.fromRGB(46, 54, 68)
				mBtn.TextColor3 = Color3.fromRGB(145, 158, 178)
				mBtn.AutoButtonColor = false
				mBtn.Active = false
			end
		end
	end

	-- Species grid
	clearFrames(speciesGrid)
	local layoutOrder = 0
	for _, fishId in ipairs(FishConfig.Order) do
		local spec = FishConfig.Get(fishId)
			local entry = fishBook.entries[fishId]
		-- Searching cannot expose an undiscovered species' name.
		local searchable = if entry and entry.count >= 1 then string.lower(if spec then spec.DisplayName else "") else "unrecorded"
		local queryMatch = searchQuery == "" or string.find(searchable, searchQuery, 1, true) ~= nil
		if spec and queryMatch and fishMatchesZone(spec, zoneFilter) and (rarityFilter == "All" or spec.Rarity == rarityFilter) then
			layoutOrder += 1
			local isDiscovered = entry ~= nil and entry.count >= 1
			local isClaimed = isDiscovered and entry.rewardClaimed
			local rewardAmt = EconomyConstants.GetFishBookDiscoveryReward(spec.Rarity)
			local rarityColor = RARITY_COLORS[spec.Rarity] or Color3.fromRGB(165, 182, 204)

			local card = Instance.new("Frame")
			card.Name = "SpeciesCard_" .. fishId
			card.LayoutOrder = layoutOrder
			card.BackgroundColor3 = if isDiscovered then Palette.Card else Palette.Panel
			card.BackgroundTransparency = if isDiscovered then 0.08 else 0.22
			card.Parent = speciesGrid
			createCorner(card, UDim.new(0, 12))
			createStroke(
				card,
				if isDiscovered and not isClaimed
					then Color3.fromRGB(255, 208, 72)
					elseif isDiscovered and spec.Rarity ~= "Common" then rarityColor
					else Color3.fromRGB(115, 148, 182),
				if isDiscovered then 0.48 else 0.84
			)

			local artPlate = Instance.new("Frame")
			artPlate.Name = "SpecimenPlate"
			artPlate.Position = UDim2.fromOffset(7, 6)
			artPlate.Size = UDim2.new(1, -14, 0, 76)
			artPlate.BackgroundColor3 = if isDiscovered then Palette.Wallet:Lerp(rarityColor, 0.12) else Palette.Panel
			artPlate.BorderSizePixel = 0
			artPlate.Parent = card
			createCorner(artPlate, UDim.new(0, 9))
			-- Small field-guide decals, not live ViewportFrames or asset loads.
			ShopTheme.Tag(artPlate, ShopTheme.Tags.Panel)
			local ink = if isDiscovered then rarityColor:Lerp(Palette.Ink, 0.22) else Palette.Quiet
			local fishWidth = if not isDiscovered then 49 elseif spec.SizeClass == "L" then 63 elseif spec.SizeClass == "S" then 35 else 50
			local body = Instance.new("Frame")
			body.Name = "FishEmblem"
			body.AnchorPoint = Vector2.new(0.5, 0.5)
			body.Position = UDim2.fromScale(0.52, 0.50)
			body.Size = UDim2.fromOffset(fishWidth, if fishWidth >= 50 then 20 else 15)
			body.BackgroundColor3 = ink
			body.BorderSizePixel = 0
			body.Parent = artPlate
			createCorner(body, UDim.new(1, 0))
			local tail = Instance.new("Frame")
			tail.AnchorPoint = Vector2.new(0.5, 0.5)
			tail.Position = UDim2.new(0, -2, 0.5, 0)
			tail.Size = UDim2.fromOffset(11, 11)
			tail.BackgroundColor3 = ink
			tail.BorderSizePixel = 0
			tail.Rotation = 45
			tail.Parent = body
			if isDiscovered then
				local eye = Instance.new("Frame")
				eye.Position = UDim2.new(1, -9, 0.5, -2)
				eye.Size = UDim2.fromOffset(4, 4)
				eye.BackgroundColor3 = Palette.Panel
				eye.BorderSizePixel = 0
				createCorner(eye, UDim.new(1, 0))
				eye.Parent = body
			end
			local seal = Instance.new("Frame")
			seal.Name = "SpecimenSeal"
			seal.AnchorPoint = Vector2.new(1, 0)
			seal.Position = UDim2.new(1, -10, 0, 86)
			seal.Size = UDim2.fromOffset(24, 24)
			seal.Visible = isDiscovered
			seal.BackgroundColor3 = Color3.fromRGB(24, 55, 73)
			seal.BorderSizePixel = 0
			seal.Parent = card
			createCorner(seal, UDim.new(1, 0))
			createStroke(seal, if isDiscovered then rarityColor else Color3.fromRGB(75, 98, 112), 0.4)
			if isDiscovered then
				local mark = Instance.new("Frame")
				mark.AnchorPoint = Vector2.new(0.5, 0.5)
				mark.Position = UDim2.fromScale(0.5, 0.5)
				mark.Size = UDim2.fromOffset(10, 10)
				mark.BackgroundColor3 = rarityColor
				mark.BorderSizePixel = 0
				mark.Parent = seal
				createCorner(mark, UDim.new(1, 0))
			else
				local unknown = Instance.new("TextLabel")
				unknown.Size = UDim2.fromScale(1, 1)
				unknown.BackgroundTransparency = 1
				unknown.Font = Enum.Font.Garamond
				unknown.TextSize = 21
				unknown.TextColor3 = Color3.fromRGB(139, 159, 171)
				unknown.Text = "?"
				unknown.Parent = seal
			end

			local nameLbl = Instance.new("TextLabel")
			nameLbl.Position = UDim2.fromOffset(10, 86)
			nameLbl.Size = UDim2.new(1, -44, 0, 23)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Font = Enum.Font.Garamond
			nameLbl.TextSize = 19
			nameLbl.TextXAlignment = Enum.TextXAlignment.Left
			nameLbl.TextColor3 = if isDiscovered then Harbor.Shell else Color3.fromRGB(185, 202, 210)
			nameLbl.Text = if isDiscovered then spec.DisplayName else "Unrecorded"
			nameLbl.TextTruncate = Enum.TextTruncate.AtEnd
			nameLbl.Parent = card

			local metaLbl = Instance.new("TextLabel")
			metaLbl.Position = UDim2.fromOffset(10, 109)
			metaLbl.Size = UDim2.new(1, -20, 0, 16)
			metaLbl.TextTruncate = Enum.TextTruncate.AtEnd
			metaLbl.BackgroundTransparency = 1
			metaLbl.Font = Enum.Font.GothamMedium
			metaLbl.TextSize = 12
			metaLbl.TextXAlignment = Enum.TextXAlignment.Left
			metaLbl.TextColor3 = rarityColor
			metaLbl.Text = string.format("%s  •  %s", RARITY_LABELS[spec.Rarity] or spec.Rarity, getZoneTag(spec))
			metaLbl.Parent = card

			local statsLbl = Instance.new("TextLabel")
			statsLbl.Position = UDim2.fromOffset(10, 125)
			statsLbl.Size = UDim2.new(1, -20, 0, 18)
			statsLbl.BackgroundTransparency = 1
			statsLbl.Font = Enum.Font.Gotham
			statsLbl.TextSize = 13
			statsLbl.TextXAlignment = Enum.TextXAlignment.Left
			statsLbl.TextColor3 = if isDiscovered then Color3.fromRGB(190, 206, 226) else Color3.fromRGB(108, 120, 138)
			statsLbl.Text = if isDiscovered
				then (if entry.bestSizeTier
					then string.format("Caught: %d  •  Best: %.2f kg (%s)", entry.count, entry.bestWeight, entry.bestSizeTier)
					else string.format("Caught: %d  •  Best: %.2f kg", entry.count, entry.bestWeight))
				else "Not yet caught"
			statsLbl.Parent = card

			if isDiscovered then
				local inspect = Instance.new("TextButton")
				inspect.Name = "InspectSpecimen"
				inspect.AnchorPoint = Vector2.new(0, 1)
				inspect.Position = UDim2.new(0, 10, 1, -8)
				inspect.Size = UDim2.fromOffset(76, 44)
				inspect.BackgroundColor3 = Color3.fromRGB(37, 76, 87)
				inspect.TextColor3 = Color3.fromRGB(246, 225, 175)
				inspect.Font = Enum.Font.GothamBold
				inspect.TextSize = 13
				inspect.Text = "Inspect"
				inspect.Parent = card
				createCorner(inspect, UDim.new(0, 8))
				inspect.Activated:Connect(function()
					inspectSpecimen(spec, entry, rarityColor, inspect)
				end)
			end

			-- Claim / Claimed / Undiscovered badge (bottom-right)
			if isDiscovered then
				if isClaimed then
					local claimedLbl = Instance.new("TextLabel")
					claimedLbl.AnchorPoint = Vector2.new(1, 1)
					claimedLbl.Position = UDim2.new(1, -10, 1, -8)
					claimedLbl.Size = UDim2.fromOffset(74, 28)
					claimedLbl.BackgroundColor3 = Color3.fromRGB(34, 118, 82)
					claimedLbl.BackgroundTransparency = 0.2
					claimedLbl.Font = Enum.Font.GothamBold
					claimedLbl.TextSize = 10
					claimedLbl.TextColor3 = Color3.fromRGB(220, 250, 234)
					claimedLbl.Text = "Claimed"
					claimedLbl.Parent = card
					createCorner(claimedLbl, UDim.new(0, 7))
				else
					local claimBtn = Instance.new("TextButton")
					claimBtn.AnchorPoint = Vector2.new(1, 1)
					claimBtn.Position = UDim2.new(1, -10, 1, -8)
					claimBtn.Size = UDim2.fromOffset(104, 44)
					claimBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
					claimBtn.Font = Enum.Font.GothamBold
					claimBtn.TextSize = 12
					claimBtn.TextColor3 = Color3.new(1, 1, 1)
					claimBtn.Text = string.format("Claim +%s C", formatNumber(rewardAmt))
					claimBtn.Parent = card
					createCorner(claimBtn, UDim.new(0, 7))
					claimBtn.Activated:Connect(function()
						remotes.ClaimFishBookReward:FireServer({
							claimType = "Species",
							targetId = fishId,
						})
					end)
				end
			else
				local lockedLbl = Instance.new("TextLabel")
				lockedLbl.AnchorPoint = Vector2.new(1, 1)
				lockedLbl.Position = UDim2.new(1, -10, 1, -8)
				lockedLbl.Size = UDim2.fromOffset(78, 22)
				lockedLbl.BackgroundTransparency = 1
				lockedLbl.Font = Enum.Font.GothamMedium
				lockedLbl.TextSize = 10
				lockedLbl.TextXAlignment = Enum.TextXAlignment.Right
				lockedLbl.TextColor3 = Color3.fromRGB(108, 120, 138)
				lockedLbl.Text = "Undiscovered"
				lockedLbl.Parent = card
			end
		end
	end
	if emptyState then emptyState.Visible = layoutOrder == 0 and not showingRewards end
end

local function closeModal()
	if detailPage then
		detailPage:Destroy()
		detailPage = nil
	end
	if searchField and searchField:IsFocused() then
		searchField:ReleaseFocus()
	end
	if modalFrame then
		modalFrame.Visible = false
	end
end

local function toggleModal()
	if not modalFrame then
		return
	end
	modalFrame.Visible = not modalFrame.Visible
	if modalFrame.Visible then
		refreshAll()
	end
end

local function makeFilterPill(parent: Instance, text: string, width: number, onClick: () -> ()): TextButton
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(width, 24)
	btn.BackgroundColor3 = Harbor.Raised
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextColor3 = Harbor.Muted
	btn.Text = text
	btn.Parent = parent
	createCorner(btn, UDim.new(1, 0))
	btn.Activated:Connect(onClick)
	return btn
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("FishBookHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "FishBookHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 40
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Top-right Fish Book trigger pill next to CoinPill
	local pillBtn = Instance.new("TextButton")
	pillBtn.Name = "FishBookPill"
	pillBtn.AnchorPoint = Vector2.new(1, 0)
	pillBtn.Position = UDim2.new(1, -200, 0, 16)
	pillBtn.Size = UDim2.fromOffset(126, 36)
	pillBtn.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	pillBtn.BackgroundTransparency = 0.18
	pillBtn.Text = ""
	pillBtn.AutoButtonColor = true
	pillBtn.Parent = screenGui
	createCorner(pillBtn, UDim.new(1, 0))
	createStroke(pillBtn)

	pillTextLabel = Instance.new("TextLabel")
	pillTextLabel.Position = UDim2.fromOffset(14, 0)
	pillTextLabel.Size = UDim2.new(1, -28, 1, 0)
	pillTextLabel.BackgroundTransparency = 1
	pillTextLabel.Font = Enum.Font.GothamBold
	pillTextLabel.TextSize = 13
	pillTextLabel.TextXAlignment = Enum.TextXAlignment.Left
	pillTextLabel.TextColor3 = Color3.fromRGB(235, 243, 255)
	pillTextLabel.Text = string.format("Book • 0/%d", #FishConfig.Order)
	pillTextLabel.Parent = pillBtn

	pillNotifyDot = Instance.new("Frame")
	pillNotifyDot.Name = "NotifyDot"
	pillNotifyDot.AnchorPoint = Vector2.new(1, 0.5)
	pillNotifyDot.Position = UDim2.new(1, -12, 0.5, 0)
	pillNotifyDot.Size = UDim2.fromOffset(8, 8)
	pillNotifyDot.BackgroundColor3 = Color3.fromRGB(255, 208, 72)
	pillNotifyDot.BorderSizePixel = 0
	pillNotifyDot.Visible = false
	pillNotifyDot.Parent = pillBtn
	createCorner(pillNotifyDot, UDim.new(1, 0))

	pillBtn.Activated:Connect(toggleModal)

	-- Toast pill
	toastFrame = Instance.new("Frame")
	toastFrame.Name = "FishBookToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 56)
	toastFrame.Size = UDim2.fromOffset(0, 32)
	toastFrame.AutomaticSize = Enum.AutomaticSize.X
	toastFrame.BackgroundColor3 = Color3.fromRGB(32, 92, 68)
	toastFrame.BackgroundTransparency = 0.1
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(1, 0))
	createStroke(toastFrame, Color3.new(1, 1, 1), 0.78)

	local tPad = Instance.new("UIPadding")
	tPad.PaddingLeft = UDim.new(0, 16)
	tPad.PaddingRight = UDim.new(0, 16)
	tPad.Parent = toastFrame

	toastLabel = Instance.new("TextLabel")
	toastLabel.Size = UDim2.fromOffset(0, 32)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = Color3.fromRGB(245, 250, 255)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame

	-- Main Fish Book Modal
	local backdrop = Instance.new("TextButton")
	backdrop.Name = "FishBookBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(12, 28, 39)
	backdrop.BackgroundTransparency = 0.58
	backdrop.BorderSizePixel = 0
	backdrop.Text = ""
	backdrop.AutoButtonColor = false
	backdrop.Visible = false
	backdrop.ZIndex = 2
	backdrop.Parent = screenGui

	modalFrame = Instance.new("Frame")
	modalFrame.Name = "FishBookModal"
	modalFrame:SetAttribute("HarborSignalStyled", true)
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.5)
	modalFrame.Size = UDim2.fromOffset(500, 564)
	modalFrame.BackgroundColor3 = Palette.Panel
	modalFrame.BackgroundTransparency = 0
	modalFrame.BorderSizePixel = 0
	modalFrame.Active = true
	modalFrame.Visible = false
	modalFrame.ZIndex = 3
	modalFrame.Parent = screenGui
	ShopTheme.Start(playerGui)
	ShopTheme.WatchButtons(modalFrame)
	modalFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		backdrop.Visible = modalFrame.Visible
	end)
	backdrop.Activated:Connect(closeModal)
	createCorner(modalFrame, UDim.new(0, 11))
	createStroke(modalFrame, Harbor.Edge, 0.35)

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Position = UDim2.fromOffset(18, 12)
	titleLbl.Size = UDim2.fromOffset(120, 24)
	titleLbl.BackgroundTransparency = 1
	titleLbl.FontFace = NauticalUi.Fonts.Strong
	titleLbl.TextSize = 16
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextColor3 = Harbor.Shell
	titleLbl.Text = "Fish Book"
	titleLbl.Parent = modalFrame
	Glyphs.Tile(modalFrame, "HarborBook", UDim2.fromOffset(13, 14), 29)

	discoveredLabel = Instance.new("TextLabel")
	discoveredLabel.Position = UDim2.fromOffset(134, 15)
	discoveredLabel.Size = UDim2.new(1, -142, 0, 20)
	discoveredLabel.BackgroundTransparency = 1
	discoveredLabel.FontFace = NauticalUi.Fonts.Text
	discoveredLabel.TextSize = 12
	discoveredLabel.TextXAlignment = Enum.TextXAlignment.Left
	discoveredLabel.TextTruncate = Enum.TextTruncate.AtEnd
	discoveredLabel.TextColor3 = Harbor.Muted
	discoveredLabel.Text = string.format("0 / %d Discovered", #FishConfig.Order)
	discoveredLabel.Parent = modalFrame

	claimAllBtn = Instance.new("TextButton")
	claimAllBtn.Name = "ClaimAllButton"
	claimAllBtn.AnchorPoint = Vector2.new(1, 0)
	claimAllBtn.Position = UDim2.new(1, -50, 0, 12)
	claimAllBtn.Size = UDim2.fromOffset(136, 28)
	claimAllBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
	claimAllBtn.FontFace = NauticalUi.Fonts.Strong
	claimAllBtn.TextSize = 12
	claimAllBtn.TextColor3 = Color3.new(1, 1, 1)
	claimAllBtn.Text = "Claim All"
	claimAllBtn.Visible = false
	claimAllBtn.Parent = modalFrame
	createCorner(claimAllBtn, UDim.new(0, 7))
	claimAllBtn.Activated:Connect(function()
		remotes.ClaimFishBookReward:FireServer({ claimType = "All" })
	end)

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -13, 0, 8)
	closeBtn.Size = UDim2.fromOffset(63, 44)
	closeBtn.BackgroundColor3 = Harbor.Raised
	closeBtn.FontFace = NauticalUi.Fonts.Strong
	closeBtn.TextSize = 18
	closeBtn.TextColor3 = Color3.fromRGB(220, 230, 242)
	closeBtn.Text = "×"
	closeBtn.Active = true
	closeBtn.ZIndex = 20
	closeBtn.Parent = modalFrame
	createCorner(closeBtn, UDim.new(0, 8))
	closeBtn.Activated:Connect(closeModal)
	ModalInput.Register(modalFrame, function()
		if detailPage then detailPage:Destroy() else closeModal() end
	end, closeBtn, true)

	-- Tab switcher row (Fish List | Journal)
	local tabRow = Instance.new("Frame")
	tabRow.Name = "TabRow"
	tabRow.Position = UDim2.fromOffset(16, 44)
	tabRow.Size = UDim2.new(1, -32, 0, 26)
	tabRow.BackgroundTransparency = 1
	tabRow.Parent = modalFrame

	fishTabBtn = Instance.new("TextButton")
	fishTabBtn.Name = "FishTabButton"
	fishTabBtn.Position = UDim2.fromOffset(0, 0)
	fishTabBtn.Size = UDim2.fromOffset(112, 26)
	fishTabBtn.BackgroundColor3 = Harbor.Edge
	fishTabBtn.FontFace = NauticalUi.Fonts.Strong
	fishTabBtn.TextSize = 11
	fishTabBtn.TextColor3 = Color3.new(1, 1, 1)
	fishTabBtn.Text = "Fish"
	fishTabBtn.Active = true
	fishTabBtn.Parent = tabRow
	createCorner(fishTabBtn, UDim.new(0, 7))
	fishTabBtn.Activated:Connect(function()
		activeTab = "Fish"
		showingRewards = false
		refreshAll()
	end)

	journalTabBtn = Instance.new("TextButton")
	journalTabBtn.Name = "JournalTabButton"
	journalTabBtn.Position = UDim2.fromOffset(120, 0)
	journalTabBtn.Size = UDim2.fromOffset(188, 26)
	journalTabBtn.BackgroundColor3 = Harbor.Raised
	journalTabBtn.FontFace = NauticalUi.Fonts.Strong
	journalTabBtn.TextSize = 11
	journalTabBtn.TextColor3 = Harbor.Muted
	journalTabBtn.Text = string.format("Journal (0/%d)", #StoryEpisodesConfig.Order)
	journalTabBtn.Active = true
	journalTabBtn.Visible = StoryUiController.IsEnabled()
	journalTabBtn.Parent = tabRow
	createCorner(journalTabBtn, UDim.new(0, 7))
	journalTabBtn.Activated:Connect(function()
		if not StoryUiController.IsEnabled() then return end
		activeTab = "Journal"
		showingRewards = false
		refreshAll()
	end)

	rewardsTab = Instance.new("TextButton")
	rewardsTab.Name = "RewardsTab"
	rewardsTab.Position = UDim2.fromOffset(176, 0)
	rewardsTab.Size = UDim2.fromOffset(82, 44)
	rewardsTab.BackgroundColor3 = Harbor.Raised
	rewardsTab.TextColor3 = Color3.fromRGB(244, 241, 223)
	rewardsTab.FontFace = NauticalUi.Fonts.Strong
	rewardsTab.TextSize = 12
	rewardsTab.Text = ""
	rewardsTab.Visible = false
	rewardsTab.Parent = tabRow
	Glyphs.Tile(rewardsTab, "HarborBook", UDim2.fromOffset(7, 10), 24)
	local rewardsLabel = Instance.new("TextLabel")
	rewardsLabel.Position = UDim2.fromOffset(38, 0)
	rewardsLabel.Size = UDim2.new(1, -43, 1, 0)
	rewardsLabel.BackgroundTransparency = 1
	rewardsLabel.FontFace = NauticalUi.Fonts.Strong
	rewardsLabel.Text = "Species progress"
	rewardsLabel.TextSize = 12
	rewardsLabel.TextColor3 = Harbor.Shell
	rewardsLabel.TextTruncate = Enum.TextTruncate.AtEnd
	rewardsLabel.TextXAlignment = Enum.TextXAlignment.Left
	rewardsLabel.Parent = rewardsTab
	createCorner(rewardsTab, UDim.new(0, 9))
	rewardsTab.Activated:Connect(function()
		activeTab = "Fish"
		showingRewards = true
		refreshAll()
	end)

	journalTabDot = Instance.new("Frame")
	journalTabDot.Name = "JournalTabNotifyDot"
	journalTabDot.AnchorPoint = Vector2.new(1, 0.5)
	journalTabDot.Position = UDim2.new(1, -8, 0.5, 0)
	journalTabDot.Size = UDim2.fromOffset(7, 7)
	journalTabDot.BackgroundColor3 = Color3.fromRGB(255, 208, 72)
	journalTabDot.BorderSizePixel = 0
	journalTabDot.Visible = false
	journalTabDot.Parent = journalTabBtn
	createCorner(journalTabDot, UDim.new(1, 0))

	-- Zone filter row
	zoneFilterRow = Instance.new("ScrollingFrame")
	zoneFilterRow.Name = "ZoneFilterRow"
	zoneFilterRow.Position = UDim2.fromOffset(16, 76)
	zoneFilterRow.Size = UDim2.new(1, -32, 0, 24)
	zoneFilterRow.BackgroundTransparency = 1
	zoneFilterRow.BorderSizePixel = 0
	zoneFilterRow.ScrollingDirection = Enum.ScrollingDirection.X
	zoneFilterRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	zoneFilterRow.CanvasSize = UDim2.new()
	zoneFilterRow.ScrollBarThickness = 2
	zoneFilterRow.Parent = modalFrame

	local zoneFilterLayout = Instance.new("UIListLayout")
	zoneFilterLayout.FillDirection = Enum.FillDirection.Horizontal
	zoneFilterLayout.Padding = UDim.new(0, 4)
	zoneFilterLayout.Parent = zoneFilterRow

	zoneFilterButtons.All = makeFilterPill(zoneFilterRow, "All regions", 78, function()
		zoneFilter = "All"
		refreshAll()
	end)
	zoneFilterButtons.SunnyIsland = makeFilterPill(zoneFilterRow, "Sunny", 50, function()
		zoneFilter = "SunnyIsland"
		refreshAll()
	end)
	zoneFilterButtons.LanternHarbor = makeFilterPill(zoneFilterRow, "Harbor", 54, function()
		zoneFilter = "LanternHarbor"
		refreshAll()
	end)
	zoneFilterButtons.Driftshore = makeFilterPill(zoneFilterRow, "Drift", 46, function()
		zoneFilter = "Driftshore"
		refreshAll()
	end)
	zoneFilterButtons.Bluewide = makeFilterPill(zoneFilterRow, "Bluewide", 66, function()
		zoneFilter = "Bluewide"
		refreshAll()
	end)
	zoneFilterButtons.DeepReef = makeFilterPill(zoneFilterRow, "Deep Reef", 72, function()
		zoneFilter = "DeepReef"
		refreshAll()
	end)
	zoneFilterButtons.SunkenReach = makeFilterPill(zoneFilterRow, "Sunken", 58, function()
		zoneFilter = "SunkenReach"
		refreshAll()
	end)

	-- Tier filter row
	tierFilterRow = Instance.new("ScrollingFrame")
	tierFilterRow.Name = "TierFilterRow"
	tierFilterRow.Position = UDim2.fromOffset(16, 104)
	tierFilterRow.Size = UDim2.new(1, -32, 0, 24)
	tierFilterRow.BackgroundTransparency = 1
	tierFilterRow.BorderSizePixel = 0
	tierFilterRow.ScrollingDirection = Enum.ScrollingDirection.X
	tierFilterRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	tierFilterRow.CanvasSize = UDim2.new()
	tierFilterRow.ScrollBarThickness = 2
	tierFilterRow.Parent = modalFrame

	local tierFilterLayout = Instance.new("UIListLayout")
	tierFilterLayout.FillDirection = Enum.FillDirection.Horizontal
	tierFilterLayout.Padding = UDim.new(0, 4)
	tierFilterLayout.Parent = tierFilterRow

	rarityFilterButtons.All = makeFilterPill(tierFilterRow, "All rarities", 78, function()
		rarityFilter = "All"
		refreshAll()
	end)
	rarityFilterButtons.Common = makeFilterPill(tierFilterRow, "Common", 56, function()
		rarityFilter = "Common"
		refreshAll()
	end)
	rarityFilterButtons.Uncommon = makeFilterPill(tierFilterRow, "Uncommon", 68, function()
		rarityFilter = "Uncommon"
		refreshAll()
	end)
	rarityFilterButtons.Unusual = makeFilterPill(tierFilterRow, "Unusual", 54, function()
		rarityFilter = "Unusual"
		refreshAll()
	end)
	rarityFilterButtons.Fine = makeFilterPill(tierFilterRow, "Fine", 38, function()
		rarityFilter = "Fine"
		refreshAll()
	end)
	rarityFilterButtons.Rare = makeFilterPill(tierFilterRow, "Rare", 40, function()
		rarityFilter = "Rare"
		refreshAll()
	end)
	rarityFilterButtons.DoubleRare = makeFilterPill(tierFilterRow, "2x Rare", 54, function()
		rarityFilter = "DoubleRare"
		refreshAll()
	end)
	rarityFilterButtons.SuperRare = makeFilterPill(tierFilterRow, "Super", 48, function()
		rarityFilter = "SuperRare"
		refreshAll()
	end)

	-- Milestones strip
	milestonesRow = Instance.new("ScrollingFrame")
	milestonesRow.Name = "MilestonesRow"
	milestonesRow.Position = UDim2.fromOffset(16, 136)
	milestonesRow.Size = UDim2.new(1, -32, 0, 94)
	milestonesRow.BackgroundTransparency = 1
	milestonesRow.BorderSizePixel = 0
	milestonesRow.ScrollBarThickness = 3
	milestonesRow.CanvasSize = UDim2.new()
	milestonesRow.Parent = modalFrame

	local mLayout = Instance.new("UIListLayout")
	mLayout.FillDirection = Enum.FillDirection.Horizontal
	mLayout.Padding = UDim.new(0, 9)
	mLayout.SortOrder = Enum.SortOrder.LayoutOrder
	mLayout.Parent = milestonesRow

	searchShell = Instance.new("Frame")
	searchShell.Name = "FishBookSearchShell"
	searchShell.BackgroundColor3 = Harbor.Raised
	searchShell.BorderSizePixel = 0
	searchShell.ClipsDescendants = true
	searchShell.Parent = modalFrame
	createCorner(searchShell, UDim.new(0, 8))
	createStroke(searchShell, Palette.Edge, 0.65)
	Glyphs.Tile(searchShell, "HarborBook", UDim2.fromOffset(7, 8), 24)

	searchField = Instance.new("TextBox")
	searchField.Name = "FishBookSearch"
	searchField.ClearTextOnFocus = false
	searchField.BackgroundTransparency = 1
	searchField.TextColor3 = Harbor.Shell
	searchField.PlaceholderColor3 = Harbor.Muted
	searchField.PlaceholderText = "Search discovered fish"
	searchField.Text = ""
	searchField.TextSize = 13
	searchField.FontFace = NauticalUi.Fonts.Text
	searchField.TextXAlignment = Enum.TextXAlignment.Left
	searchField.Position = UDim2.fromOffset(41, 0)
	searchField.Size = UDim2.new(1, -51, 1, 0)
	searchField.Parent = searchShell
	searchField:GetPropertyChangedSignal("Text"):Connect(function()
		searchVersion += 1
		local version = searchVersion
		task.delay(0.18, function()
			if version ~= searchVersion or not modalFrame.Visible then return end
			searchQuery = string.lower(string.sub(string.match(searchField.Text, "^%s*(.-)%s*$") or "", 1, 52))
			if speciesGrid then speciesGrid.CanvasPosition = Vector2.zero end
			refreshAll()
		end)
	end)

	-- Species grid
	speciesGrid = Instance.new("ScrollingFrame")
	speciesGrid.Name = "SpeciesGrid"
	speciesGrid.Position = UDim2.fromOffset(16, 238)
	speciesGrid.Size = UDim2.new(1, -32, 1, -252)
	speciesGrid.BackgroundTransparency = 1
	speciesGrid.BorderSizePixel = 0
	speciesGrid.ScrollBarThickness = 4
	speciesGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	speciesGrid.CanvasSize = UDim2.fromOffset(0, 0)
	speciesGrid.Parent = modalFrame

	local gridLayout = Instance.new("UIGridLayout")
	gridLayout.CellSize = UDim2.fromOffset(226, 210)
	gridLayout.CellPadding = UDim2.fromOffset(10, 10)
	gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gridLayout.Parent = speciesGrid
	emptyState = Instance.new("TextLabel")
	emptyState.Name = "NoMatchingFish"
	emptyState.BackgroundTransparency = 1
	emptyState.TextColor3 = Palette.Muted
	emptyState.Text = "No fish match these filters."
	emptyState.TextSize = 13
	emptyState.Font = Enum.Font.GothamMedium
	emptyState.Size = UDim2.new(1, -32, 0, 32)
	emptyState.Visible = false
	emptyState.Parent = modalFrame
	speciesGrid:GetPropertyChangedSignal("Visible"):Connect(function()
		if not speciesGrid.Visible then emptyState.Visible = false end
	end)

	-- Story Journal scroll (Ep. 1-24 replay & status)
	journalScroll = Instance.new("ScrollingFrame")
	journalScroll.Name = "JournalScroll"
	journalScroll.Position = UDim2.fromOffset(16, 76)
	journalScroll.Size = UDim2.new(1, -32, 1, -90)
	journalScroll.BackgroundTransparency = 1
	journalScroll.BorderSizePixel = 0
	journalScroll.ScrollBarThickness = 4
	journalScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	journalScroll.CanvasSize = UDim2.fromOffset(0, 0)
	journalScroll.Active = true
	journalScroll.Visible = false
	journalScroll.Parent = modalFrame

	local journalLayout = Instance.new("UIListLayout")
	journalLayout.FillDirection = Enum.FillDirection.Vertical
	journalLayout.Padding = UDim.new(0, 8)
	journalLayout.SortOrder = Enum.SortOrder.LayoutOrder
	journalLayout.Parent = journalScroll

	-- Use the available safe area (DeviceSafeInsets) so the header and close button
	-- stay clear of notches, rounded corners, and compact phone edges.
	local function arrangeForViewport()
		local camera = workspace.CurrentCamera
		local safeSize = screenGui.AbsoluteSize
		local viewport = if safeSize.X > 0 and safeSize.Y > 0
			then safeSize
			elseif camera then camera.ViewportSize
			else Vector2.new(1024, 768)
		local wide = viewport.X >= 620 and viewport.Y >= 540 and UserInputService.PreferredInput ~= Enum.PreferredInput.Touch
		local previousCompact = compactLayout
		compactLayout = not wide
		local width = math.max(240, math.min(720, viewport.X - 24))
		local height = math.max(220, math.min(600, viewport.Y - (if viewport.Y < 460 then 20 else 72)))
		modalFrame.Size = UDim2.fromOffset(width, height)
		titleLbl.Position = UDim2.fromOffset(54, 12)
		titleLbl.Size = UDim2.new(1, -144, 0, 24)
		titleLbl.TextSize = 19
		discoveredLabel.Visible = true
		discoveredLabel.Position = UDim2.fromOffset(54, 35)
		closeBtn.Size = UDim2.fromOffset(63, 44)
		closeBtn.Position = UDim2.new(1, -13, 0, 8)
		claimAllBtn.Position = UDim2.new(1, -16, 1, -54)
		claimAllBtn.Size = UDim2.fromOffset(if wide then 164 else 96, 44)
		claimAllBtn.TextSize = if wide then 12 else 11
		tabRow.Position = UDim2.fromOffset(13, 57)
		tabRow.Size = UDim2.new(1, -26, 0, 44)
		local tabWidth = math.floor((width - 44) / (if StoryUiController.IsEnabled() then 3 else 2))
		fishTabBtn.Size = UDim2.fromOffset(tabWidth, 44)
		journalTabBtn.Position = UDim2.fromOffset(tabWidth + 6, 0)
		journalTabBtn.Size = UDim2.fromOffset(tabWidth, 44)
		rewardsTab.Visible = true
		rewardsTab.Position = UDim2.fromOffset((if StoryUiController.IsEnabled() then 2 else 1) * (tabWidth + 6), 0)
		rewardsTab.Size = UDim2.fromOffset(tabWidth, 44)
		local shortLandscape = viewport.Y < 460
		searchShell.Position = UDim2.fromOffset(13, 107)
		searchShell.Size = UDim2.new(1, -26, 0, 40)
		zoneFilterRow.Position = UDim2.fromOffset(13, 153)
		tierFilterRow.Position = if shortLandscape then UDim2.new(0.5, 4, 0, 153)
			else UDim2.fromOffset(13, if wide then 192 else 202)
		for _, row in ipairs({ zoneFilterRow, tierFilterRow }) do
			row.Size = if shortLandscape then UDim2.new(0.5, -20, 0, 44)
				else UDim2.new(1, -32, 0, if wide then 32 else 44)
			for _, child in ipairs(row:GetChildren()) do
				if child:IsA("TextButton") then
					child.Size = UDim2.fromOffset(math.max(44, child.Size.X.Offset), if wide then 32 else 44)
					child.TextSize = 12
				end
			end
		end
		milestonesRow.Position = UDim2.fromOffset(13, 107)
		milestonesRow.Size = UDim2.new(1, -26, 1, -167)
		milestonesRow.ScrollingEnabled = true
		milestonesRow.AutomaticCanvasSize = Enum.AutomaticSize.Y
		mLayout.FillDirection = Enum.FillDirection.Vertical
		local gridTop = if shortLandscape then 201 elseif wide then 230 else 251
		speciesGrid.Position = UDim2.fromOffset(16, gridTop)
		emptyState.Position = UDim2.fromOffset(16, gridTop)
		speciesGrid.Size = UDim2.new(1, -32, 1, -(gridTop + 14))
		local columns = math.max(1, math.floor((width - 32 + 10) / 230))
		gridLayout.CellSize = UDim2.fromOffset(math.floor((width - 36 - (columns - 1) * 10) / columns), if wide then 210 else 222)
		journalScroll.Position = UDim2.fromOffset(13, 107)
		journalScroll.Size = UDim2.new(1, -26, 1, -120)
		if previousCompact ~= compactLayout and modalFrame.Visible then refreshAll() end
	end
	arrangeForViewport()
	local cameraViewportConn: RBXScriptConnection? = nil
	local function bindCamera()
		if cameraViewportConn then cameraViewportConn:Disconnect(); cameraViewportConn = nil end
		local camera = workspace.CurrentCamera
		if camera then
			cameraViewportConn = camera:GetPropertyChangedSignal("ViewportSize"):Connect(arrangeForViewport)
		end
		arrangeForViewport()
	end
	bindCamera()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindCamera)
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrangeForViewport)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrangeForViewport)
end

function FishBookUiController.OpenModal(view: ("Search" | "Progress")?)
	if modalFrame then
		if view then activeTab = "Fish"; showingRewards = view == "Progress" end
		modalFrame.Visible = true
		refreshAll()
		if view == "Search" and searchField and searchField.Visible then searchField:CaptureFocus() end
	end
end

function FishBookUiController.CloseModal()
	closeModal()
end

function FishBookUiController.Init(bookRemotes: FishBookRemotes)
	remotes = bookRemotes
	buildGui()

	EconomyStateStore.Subscribe(function(econState)
		if not initializedSeenMilestones then
			for mId, claimed in pairs(econState.fishBook.claimedMilestones) do
				if claimed then
					seenClaimedMilestones[mId] = true
				end
			end
			initializedSeenMilestones = true
		end
		refreshAll()
	end)

	StoryUiController.Subscribe(function()
		refreshAll()
	end)

	EconomyStateStore.OnFishBookRewardResult(function(res: EconomyStateStore.FishBookRewardResultPayload)
		if res.ok and res.coinsEarned > 0 then
			if res.claimType == "Milestone" and typeof(res.targetId) == "string" then
				seenClaimedMilestones[res.targetId] = true
				local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[res.targetId]
				if mSpec and mSpec.LanternTitle and mSpec.LanternFlavor then
					showToast(
						string.format("+%s C • %s — %s", formatNumber(res.coinsEarned), mSpec.LanternTitle, mSpec.LanternFlavor),
						Color3.fromRGB(154, 106, 28),
						4.8
					)
				else
					showToast(string.format("+%s C • Fish Book Milestone!", formatNumber(res.coinsEarned)), Color3.fromRGB(154, 106, 28), 4.2)
				end
			elseif res.claimType == "All" then
				local currentClaimed = EconomyStateStore.GetState().fishBook.claimedMilestones
				local newlyLit: { string } = {}
				for _, mId in ipairs(EconomyConstants.FISH_BOOK_MILESTONE_ORDER) do
					if currentClaimed[mId] and not seenClaimedMilestones[mId] then
						seenClaimedMilestones[mId] = true
						local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[mId]
						table.insert(newlyLit, if mSpec and mSpec.LanternTitle then mSpec.LanternTitle else mId)
					end
				end
				if #newlyLit > 0 then
					showToast(
						string.format("+%s C • Harbor Light (%s)!", formatNumber(res.coinsEarned), table.concat(newlyLit, ", ")),
						Color3.fromRGB(154, 106, 28),
						4.5
					)
				elseif res.claimedCount > 1 then
					showToast(
						string.format("+%s C • Claimed %d rewards!", formatNumber(res.coinsEarned), res.claimedCount),
						Color3.fromRGB(32, 92, 68)
					)
				else
					showToast(string.format("+%s C • Fish Book Reward!", formatNumber(res.coinsEarned)), Color3.fromRGB(32, 92, 68))
				end
			elseif res.claimedCount > 1 then
				showToast(
					string.format("+%s C • Claimed %d rewards!", formatNumber(res.coinsEarned), res.claimedCount),
					Color3.fromRGB(32, 92, 68)
				)
			else
				showToast(string.format("+%s C • Fish Book Reward!", formatNumber(res.coinsEarned)), Color3.fromRGB(32, 92, 68))
			end
		elseif res.errorCode then
			local msg = ERROR_MESSAGES[res.errorCode] or res.errorCode
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
		refreshAll()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			local owner = ModalInput.GetOwner()
			if modalFrame and not modalFrame.Visible and owner and ModalInput.Owns(owner) then return end
			toggleModal()
		end
	end)

	RunService.RenderStepped:Connect(function()
		if toastFrame and toastFrame.Visible and os.clock() >= toastExpiry then
			toastFrame.Visible = false
		end
	end)
end

return FishBookUiController
