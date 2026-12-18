--!strict
--[[
	Client UI controller for Career Record Boards (D5).
	Opens on RecordBoardPrompt (auto-closes > 16 studs or Esc), displaying:
	1. My Records: personal career stats, dynamic Fish Book %, License rank & Rebirths.
	2. Server Board: live 4 Server Crowns + Top-5 server standings.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local SeasonRankConfig = require(Shared:WaitForChild("SeasonRankConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))

export type RecordBoardUiRemotes = {
	RequestRecordBoardSync: RemoteEvent,
	RecordBoardUpdated: RemoteEvent,
	RequestSeasonRankSync: RemoteEvent,
	AcknowledgeSeasonRecap: RemoteEvent,
	SeasonRankStateChanged: RemoteEvent,
	SeasonRankLeaderboardUpdated: RemoteEvent,
	SeasonRankFeedback: RemoteEvent,
}

local RecordBoardUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: RecordBoardUiRemotes? = nil
local latestSnapshot: { [string]: any }? = nil
local latestSeasonState: { [string]: any }? = nil
local latestSeasonBoard: { [string]: any }? = nil

local screenGui: ScreenGui
local modalFrame: Frame
local myTabBtn: TextButton
local serverTabBtn: TextButton
local seasonTabBtn: TextButton
local myRecordsScroll: ScrollingFrame
local serverBoardScroll: ScrollingFrame
local seasonRankScroll: ScrollingFrame
local toastFrame: Frame
local toastLabel: TextLabel
local toastStroke: UIStroke
local toastHideToken = 0
local recapModal: Frame
local recapTitleLbl: TextLabel
local recapBodyLbl: TextLabel
local recapHighlightLbl: TextLabel
local recapDismissedSeasonKey: string? = nil
local activeTab: "Mine" | "Server" | "Season" = "Mine"
local activeAnchorPos: Vector3? = nil

local function createCorner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
end

local function createStroke(parent: Instance, color: Color3?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(115, 145, 178)
	s.Transparency = transparency or 0.45
	s.Thickness = 1
	s.Parent = parent
	return s
end

local function formatCommas(n: number?): string
	local num = if typeof(n) == "number" and n == n and math.abs(n) < math.huge then math.floor(n + 0.5) else 0
	local s = tostring(num)
	local k
	while true do
		s, k = string.gsub(s, "^(-?%d+)(%d%d%d)", "%1,%2")
		if k == 0 then
			break
		end
	end
	return s
end

local function clearChildren(container: Instance)
	for _, child in ipairs(container:GetChildren()) do
		if not child:IsA("UIListLayout") and not child:IsA("UIPadding") then
			child:Destroy()
		end
	end
end

local function makeStatRow(parent: Instance, layoutOrder: number, title: string, valueText: string, accentColor: Color3?)
	local row = Instance.new("Frame")
	row.Name = "StatRow_" .. tostring(layoutOrder)
	row.LayoutOrder = layoutOrder
	row.Size = UDim2.new(1, 0, 0, 38)
	row.BackgroundColor3 = Color3.fromRGB(24, 33, 46)
	row.BackgroundTransparency = 0.2
	row.Parent = parent
	createCorner(row, UDim.new(0, 8))
	createStroke(row, Color3.fromRGB(92, 120, 152), 0.7)

	local leftLbl = Instance.new("TextLabel")
	leftLbl.Position = UDim2.fromOffset(12, 0)
	leftLbl.Size = UDim2.new(0.45, -12, 1, 0)
	leftLbl.BackgroundTransparency = 1
	leftLbl.Font = Enum.Font.GothamMedium
	leftLbl.TextSize = 12
	leftLbl.TextXAlignment = Enum.TextXAlignment.Left
	leftLbl.TextColor3 = Color3.fromRGB(168, 186, 208)
	leftLbl.Text = title
	leftLbl.Parent = row

	local rightLbl = Instance.new("TextLabel")
	rightLbl.Position = UDim2.new(0.45, 0, 0, 0)
	rightLbl.Size = UDim2.new(0.55, -12, 1, 0)
	rightLbl.BackgroundTransparency = 1
	rightLbl.Font = Enum.Font.GothamBold
	rightLbl.TextSize = 12
	rightLbl.TextXAlignment = Enum.TextXAlignment.Right
	rightLbl.TextTruncate = Enum.TextTruncate.AtEnd
	rightLbl.TextColor3 = accentColor or Color3.fromRGB(236, 244, 255)
	rightLbl.Text = valueText
	rightLbl.Parent = row
end

local function refreshTabStyles()
	if not myTabBtn or not serverTabBtn or not seasonTabBtn or not myRecordsScroll or not serverBoardScroll or not seasonRankScroll then
		return
	end
	local mineActive = activeTab == "Mine"
	local serverActive = activeTab == "Server"
	local seasonActive = activeTab == "Season"

	myTabBtn.BackgroundColor3 = if mineActive then Color3.fromRGB(54, 108, 156) else Color3.fromRGB(28, 38, 52)
	myTabBtn.TextColor3 = if mineActive then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(172, 190, 212)
	serverTabBtn.BackgroundColor3 = if serverActive then Color3.fromRGB(54, 108, 156) else Color3.fromRGB(28, 38, 52)
	serverTabBtn.TextColor3 = if serverActive then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(172, 190, 212)
	seasonTabBtn.BackgroundColor3 = if seasonActive then Color3.fromRGB(148, 108, 38) else Color3.fromRGB(28, 38, 52)
	seasonTabBtn.TextColor3 = if seasonActive then Color3.fromRGB(255, 242, 196) else Color3.fromRGB(228, 206, 154)

	myRecordsScroll.Visible = mineActive
	serverBoardScroll.Visible = serverActive
	seasonRankScroll.Visible = seasonActive
end

local function refreshMyRecords()
	if not myRecordsScroll then
		return
	end
	clearChildren(myRecordsScroll)

	local state = EconomyStateStore.GetState()
	local totalSpecies = math.max(1, #FishConfig.Order)
	local discoveredCount = 0
	if state and state.fishBook and typeof(state.fishBook.entries) == "table" then
		for _ in pairs(state.fishBook.entries) do
			discoveredCount += 1
		end
	end
	local pct = math.floor((discoveredCount / totalSpecies) * 100 + 0.5)

	local lic = if state then state.license else nil
	local rankTitle = if lic and typeof(lic.rankTitle) == "string" then lic.rankTitle else "Deckhand"
	local licenseLv = if lic and typeof(lic.level) == "number" then lic.level else 1
	local rebirths = if state and typeof(state.rebirths) == "number" then state.rebirths else 0
	local licenseText = if rebirths > 0
		then string.format("Lv. %d • %s • R%d", licenseLv, rankTitle, rebirths)
		else string.format("Lv. %d • %s", licenseLv, rankTitle)

	local rec = if state then state.records else nil
	local totalHauls = if rec and typeof(rec.totalHauls) == "number" then rec.totalHauls else 0
	local totalCatches = if rec and typeof(rec.totalCatches) == "number" then rec.totalCatches else 0
	local perfects = if rec and typeof(rec.perfectChallenges) == "number" then rec.perfectChallenges else 0
	local heaviestKg = if rec and typeof(rec.heaviestWeightKg) == "number" then rec.heaviestWeightKg else 0
	local heaviestId = if rec and typeof(rec.heaviestSpeciesId) == "string" then rec.heaviestSpeciesId else nil
	local bestCoins = if rec and typeof(rec.bestValueCoins) == "number" then rec.bestValueCoins else 0
	local bestLabel = if rec and typeof(rec.bestValueLabel) == "string" and #rec.bestValueLabel > 0 then rec.bestValueLabel else "Catch"

	local heaviestText = "—"
	if heaviestKg > 0 then
		local spec = if heaviestId then FishConfig.Get(heaviestId) else nil
		local speciesName = if spec then spec.DisplayName elseif heaviestId then heaviestId else "Fish"
		heaviestText = string.format("%.2f kg • %s", heaviestKg, speciesName)
	end

	local bestCatchText = if bestCoins > 0
		then string.format("%s C • %s", formatCommas(bestCoins), bestLabel)
		else "—"

	makeStatRow(myRecordsScroll, 1, "Fishing License", licenseText, Color3.fromRGB(145, 206, 255))
	makeStatRow(myRecordsScroll, 2, "Nori's List (Fish Book)", string.format("%d / %d (%d%%)", discoveredCount, totalSpecies, pct), Color3.fromRGB(255, 222, 118))
	makeStatRow(myRecordsScroll, 3, "Total Hauls", formatCommas(totalHauls))
	makeStatRow(myRecordsScroll, 4, "Total Fish Caught", formatCommas(totalCatches))
	makeStatRow(myRecordsScroll, 5, "Perfect Challenges", formatCommas(perfects), Color3.fromRGB(132, 232, 186))
	makeStatRow(myRecordsScroll, 6, "Heaviest Catch", heaviestText, Color3.fromRGB(152, 214, 255))
	makeStatRow(myRecordsScroll, 7, "Best Single Catch", bestCatchText, Color3.fromRGB(255, 214, 112))
end

local function makeSectionHeader(parent: Instance, layoutOrder: number, text: string)
	local lbl = Instance.new("TextLabel")
	lbl.Name = "SectionHeader_" .. tostring(layoutOrder)
	lbl.LayoutOrder = layoutOrder
	lbl.Size = UDim2.new(1, 0, 0, 22)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(255, 218, 122)
	lbl.Text = text
	lbl.Parent = parent
end

local function makeCrownRow(parent: Instance, layoutOrder: number, title: string, crown: { [string]: any }?)
	local holderText = "No record yet"
	local color = Color3.fromRGB(156, 174, 198)
	if typeof(crown) == "table" and typeof(crown.displayName) == "string" and typeof(crown.valueText) == "string" then
		holderText = string.format("%s • %s", crown.displayName, crown.valueText)
		color = Color3.fromRGB(246, 232, 168)
	end
	makeStatRow(parent, layoutOrder, title, holderText, color)
end

local function refreshServerBoard()
	if not serverBoardScroll then
		return
	end
	clearChildren(serverBoardScroll)

	local snap = latestSnapshot
	local crowns = if snap and typeof(snap.crowns) == "table" then snap.crowns else {}
	local totalSpecies = if snap and typeof(snap.totalSpecies) == "number" and snap.totalSpecies > 0
		then snap.totalSpecies
		else math.max(1, #FishConfig.Order)

	makeSectionHeader(serverBoardScroll, 1, "Live Server Crowns")
	makeCrownRow(serverBoardScroll, 2, "Heaviest Catch", crowns.heaviest)
	makeCrownRow(serverBoardScroll, 3, "Best Value Catch", crowns.bestValue)
	makeCrownRow(serverBoardScroll, 4, "Most Perfect Challenges", crowns.perfectChallenges)
	makeCrownRow(serverBoardScroll, 5, "Top Fish Book Collector", crowns.fishBook)

	makeSectionHeader(serverBoardScroll, 10, "Top Anglers in Server")

	local standings = if snap and typeof(snap.standings) == "table" then snap.standings else {}
	if #standings == 0 then
		makeStatRow(serverBoardScroll, 11, "Standings", "No active anglers loaded yet", Color3.fromRGB(156, 174, 198))
		return
	end

	for idx, entry in ipairs(standings) do
		if typeof(entry) == "table" then
			local name = if typeof(entry.displayName) == "string" then entry.displayName else "Angler"
			local rankTitle = if typeof(entry.rankTitle) == "string" then entry.rankTitle else "Deckhand"
			local lv = if typeof(entry.licenseLevel) == "number" then entry.licenseLevel else 1
			local disc = if typeof(entry.discoveredCount) == "number" then entry.discoveredCount else 0
			local catches = if typeof(entry.totalCatches) == "number" then entry.totalCatches else 0
			local pct = math.floor((disc / totalSpecies) * 100 + 0.5)
			local leftTitle = string.format("#%d %s (Lv.%d %s)", idx, name, lv, rankTitle)
			local rightVal = string.format("%d/%d (%d%%) • %s fish", disc, totalSpecies, pct, formatCommas(catches))
			local color = if idx == 1 then Color3.fromRGB(255, 224, 128) else Color3.fromRGB(218, 232, 248)
			makeStatRow(serverBoardScroll, 10 + idx, leftTitle, rightVal, color)
		end
	end
end

local function formatShortRp(rp: number): string
	if rp >= 1000 then
		if rp % 1000 == 0 then
			return string.format("%dk", math.floor(rp / 1000))
		end
		return string.format("%.1fk", rp / 1000)
	end
	return tostring(math.floor(rp))
end

local function refreshRecapModal()
	if not recapModal or not recapTitleLbl or not recapBodyLbl or not recapHighlightLbl then
		return
	end
	local st = latestSeasonState
	local recap = if st and typeof(st.pendingResetRecap) == "table" then st.pendingResetRecap else nil
	if not recap then
		recapModal.Visible = false
		return
	end
	local newKey = tostring(recap.newSeasonKey or "")
	if recapDismissedSeasonKey == newKey then
		recapModal.Visible = false
		return
	end

	local prevName = tostring(recap.prevSeasonName or ("Season " .. tostring(recap.prevSeasonKey or "")))
	local newName = tostring(recap.newSeasonName or ("Season " .. newKey))
	local prevPeak = tostring(recap.prevPeakDivisionName or "Bronze 1")
	local prevRp = if typeof(recap.prevFinalRp) == "number" then recap.prevFinalRp else 0
	local startDiv = tostring(recap.newStartDivisionName or "Bronze 1")
	local startRp = if typeof(recap.newStartRp) == "number" then recap.newStartRp else 0
	local newScale = if typeof(recap.newRpScale) == "number" then recap.newRpScale else 1.00
	local awardedCrown = recap.awardedNetmasterCrown == true
	local crownCoins = if typeof(recap.crownCoinsAwarded) == "number" then recap.crownCoinsAwarded else 0

	recapTitleLbl.Text = string.format("New Ranked Season • %s", newName)
	if awardedCrown then
		recapHighlightLbl.Visible = true
		recapHighlightLbl.TextColor3 = Color3.fromRGB(255, 228, 128)
		recapHighlightLbl.Text = string.format(
			"👑 Final Top 100 Netmaster (#%d)! Unlocked Netmaster Crown + %s Coins!",
			tonumber(recap.prevGlobalRank) or 1,
			formatCommas(crownCoins)
		)
	else
		recapHighlightLbl.Visible = true
		recapHighlightLbl.TextColor3 = Color3.fromRGB(132, 228, 192)
		recapHighlightLbl.Text = if startRp > 0
			then "Veteran Bonus: Complete 1 haul this month to auto-claim all lower tier rewards!"
			else "Climb Bronze 1 -> Netmaster for monthly Coins, Bait packs, Titles & Cosmetics!"
	end

	recapBodyLbl.Text = string.format(
		"Last Month (%s):\nPeak: %s  •  Final RP: %s\n\nNew Month Soft Reset (%s UTC • %.2fx RP Scale):\nStarting Division: %s (%s RP)\nLicense, Rebirths, Nets, Boats, Upgrades & Fish Book are untouched.",
		prevName,
		prevPeak,
		formatCommas(prevRp),
		newKey,
		newScale,
		startDiv,
		formatCommas(startRp)
	)
	recapModal.Visible = true
end

local function refreshSeasonRank()
	if not seasonRankScroll then
		return
	end
	clearChildren(seasonRankScroll)

	local st = latestSeasonState
	local bd = latestSeasonBoard
	local seasonKey = if st and typeof(st.seasonKey) == "string"
		then st.seasonKey
		elseif bd and typeof(bd.seasonKey) == "string" then bd.seasonKey
		else SeasonRankConfig.GetUtcMonthKey()
	local seasonName = if st and typeof(st.seasonName) == "string" then st.seasonName else ("Season " .. seasonKey)
	local rpScale = if st and typeof(st.rpScale) == "number" and st.rpScale > 0 then st.rpScale else 1.00
	local platFloor = if st and typeof(st.platinumFloorRp) == "number"
		then st.platinumFloorRp
		else SeasonRankConfig.GetPlatinumFloorRp(rpScale)
	local netmasterMin = if st and typeof(st.netmasterMinRp) == "number"
		then st.netmasterMinRp
		else SeasonRankConfig.GetNetmasterMinRp(rpScale)

	local rp = if st and typeof(st.rp) == "number" then st.rp else 0
	local rankName = if st and typeof(st.displayName) == "string" then st.displayName else "Bronze 1"
	local minRp = if st and typeof(st.minRankRp) == "number" then st.minRankRp else 0
	local nextRp = if st and typeof(st.nextRankRp) == "number" then st.nextRankRp else nil
	local peakName = if st and typeof(st.peakDivisionName) == "string" then st.peakDivisionName else rankName
	local careerBest = if st and typeof(st.careerBestDivisionName) == "string" then st.careerBestDivisionName else rankName
	local nmSeasons = if st and typeof(st.netmasterSeasons) == "number" then st.netmasterSeasons else 0
	local shields = if st and typeof(st.shieldCharges) == "number" then st.shieldCharges else 0
	local maxShields = if st and typeof(st.maxShieldCharges) == "number" then st.maxShieldCharges else 0
	local isAutoFrozen = st ~= nil and st.isAutoFrozen == true
	local isGoldClamped = st ~= nil and st.isGoldClamped == true
	local gRank = if st and typeof(st.globalRank) == "number" then st.globalRank else nil
	local cutoffRp = if bd and typeof(bd.cutoffRp) == "number"
		then bd.cutoffRp
		elseif st and typeof(st.top100CutoffRp) == "number" then st.top100CutoffRp
		else netmasterMin

	local rankColor = Color3.fromRGB(196, 134, 86)
	if st and typeof(st.colorRGB) == "table" and #st.colorRGB >= 3 then
		rankColor = Color3.fromRGB(st.colorRGB[1], st.colorRGB[2], st.colorRGB[3])
	end

	-- Personal Season Rank Summary Card with Progress Bar
	local card = Instance.new("Frame")
	card.Name = "PersonalRankCard"
	card.LayoutOrder = 1
	card.Size = UDim2.new(1, 0, 0, 122)
	card.BackgroundColor3 = Color3.fromRGB(22, 30, 44)
	card.BackgroundTransparency = 0.12
	card.Parent = seasonRankScroll
	createCorner(card, UDim.new(0, 10))
	createStroke(card, rankColor, 0.35)

	local topTitle = Instance.new("TextLabel")
	topTitle.Position = UDim2.fromOffset(12, 8)
	topTitle.Size = UDim2.new(0.56, -12, 0, 22)
	topTitle.BackgroundTransparency = 1
	topTitle.Font = Enum.Font.GothamBold
	topTitle.TextSize = 15
	topTitle.TextXAlignment = Enum.TextXAlignment.Left
	topTitle.TextColor3 = rankColor
	topTitle.Text = if gRank then string.format("%s  (#%d Global)", rankName, gRank) else rankName
	topTitle.Parent = card

	local seasonLbl = Instance.new("TextLabel")
	seasonLbl.Position = UDim2.new(0.56, 0, 0, 9)
	seasonLbl.Size = UDim2.new(0.44, -12, 0, 18)
	seasonLbl.BackgroundTransparency = 1
	seasonLbl.Font = Enum.Font.GothamMedium
	seasonLbl.TextSize = 11
	seasonLbl.TextXAlignment = Enum.TextXAlignment.Right
	seasonLbl.TextColor3 = Color3.fromRGB(172, 190, 212)
	seasonLbl.Text = string.format("%s • %.2fx", seasonKey, rpScale)
	seasonLbl.Parent = card

	local themeLbl = Instance.new("TextLabel")
	themeLbl.Position = UDim2.fromOffset(12, 29)
	themeLbl.Size = UDim2.new(1, -24, 0, 14)
	themeLbl.BackgroundTransparency = 1
	themeLbl.Font = Enum.Font.GothamMedium
	themeLbl.TextSize = 11
	themeLbl.TextXAlignment = Enum.TextXAlignment.Left
	themeLbl.TextColor3 = Color3.fromRGB(154, 178, 206)
	local crownText = if nmSeasons > 0 then string.format("  •  👑 %dx Netmaster", nmSeasons) else ""
	themeLbl.Text = seasonName .. crownText
	themeLbl.Parent = card

	local rpLbl = Instance.new("TextLabel")
	rpLbl.Position = UDim2.fromOffset(12, 46)
	rpLbl.Size = UDim2.new(1, -24, 0, 16)
	rpLbl.BackgroundTransparency = 1
	rpLbl.Font = Enum.Font.GothamBold
	rpLbl.TextSize = 12
	rpLbl.TextXAlignment = Enum.TextXAlignment.Left
	rpLbl.TextColor3 = Color3.fromRGB(234, 242, 255)
	rpLbl.Text = if nextRp
		then string.format("%s / %s RP", formatCommas(rp), formatCommas(nextRp))
		else string.format("%s RP  (Netmaster Live)", formatCommas(rp))
	rpLbl.Parent = card

	local barBg = Instance.new("Frame")
	barBg.Position = UDim2.fromOffset(12, 66)
	barBg.Size = UDim2.new(1, -24, 0, 10)
	barBg.BackgroundColor3 = Color3.fromRGB(14, 20, 30)
	barBg.BorderSizePixel = 0
	barBg.Parent = card
	createCorner(barBg, UDim.new(1, 0))

	local pct = if nextRp and nextRp > minRp
		then math.clamp((rp - minRp) / (nextRp - minRp), 0, 1)
		else 1
	local barFill = Instance.new("Frame")
	barFill.Size = UDim2.fromScale(pct, 1)
	barFill.BackgroundColor3 = rankColor
	barFill.BorderSizePixel = 0
	barFill.Parent = barBg
	createCorner(barFill, UDim.new(1, 0))

	local statusParts: { string } = {}
	if isAutoFrozen then
		table.insert(statusParts, "AUTO FROZEN (Switch to Challenge for RP)")
	elseif isGoldClamped then
		table.insert(statusParts, string.format("GOLD 4 CAP (%s) — Challenge Catch for Platinum", formatCommas(platFloor - 1)))
	elseif maxShields > 0 then
		table.insert(statusParts, string.format("Demotion Shield: %d/%d", shields, maxShields))
	elseif rp >= platFloor then
		table.insert(statusParts, "Challenge Mode Active (No Shield)")
	else
		table.insert(statusParts, "Protected Tier (Zero RP Loss)")
	end

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Position = UDim2.fromOffset(12, 82)
	statusLbl.Size = UDim2.new(1, -24, 0, 32)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Font = Enum.Font.GothamMedium
	statusLbl.TextSize = 11
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left
	statusLbl.TextWrapped = true
	statusLbl.TextColor3 = if isAutoFrozen or isGoldClamped
		then Color3.fromRGB(255, 206, 108)
		else Color3.fromRGB(168, 192, 218)
	statusLbl.Text = string.format("%s  •  Peak: %s  •  Best: %s", table.concat(statusParts, " • "), peakName, careerBest)
	statusLbl.Parent = card

	-- Active Month Tier Thresholds Strip (dynamically scaled by active rpScale)
	local tierSummaries = if st and typeof(st.tierThresholds) == "table"
		then st.tierThresholds
		else SeasonRankConfig.BuildTierThresholdsSummary(rpScale)
	local thresholdParts: { string } = {}
	for _, item in ipairs(tierSummaries) do
		if typeof(item) == "table" and item.tierId ~= "Bronze" and typeof(item.minRp) == "number" then
			local shortTag = if item.tierId == "Netmaster" then "NM" else string.sub(tostring(item.tierId), 1, 3)
			table.insert(thresholdParts, string.format("%s %s", shortTag, formatShortRp(item.minRp)))
		end
	end
	makeStatRow(
		seasonRankScroll,
		2,
		string.format("Month Thresholds (%.2fx)", rpScale),
		table.concat(thresholdParts, " • "),
		Color3.fromRGB(178, 206, 232)
	)

	makeSectionHeader(
		seasonRankScroll,
		10,
		string.format("Global Top 100 Netmaster  •  #100 Cutoff: %s RP", formatCommas(cutoffRp))
	)

	local entries = if bd and typeof(bd.entries) == "table" then bd.entries else {}
	if #entries == 0 then
		makeStatRow(seasonRankScroll, 11, "Leaderboard", "No ranked catches recorded yet this month", Color3.fromRGB(156, 174, 198))
		return
	end

	for idx, row in ipairs(entries) do
		if typeof(row) == "table" then
			local rankNum = if typeof(row.rank) == "number" then row.rank else idx
			local name = if typeof(row.displayName) == "string" then row.displayName else "Angler"
			local rowRp = if typeof(row.rp) == "number" then row.rp else 0
			local isMe = row.userId == localPlayer.UserId
			local rSpec = SeasonRankConfig.ResolveRankFromRp(
				rowRp,
				if rowRp >= netmasterMin then rankNum else nil,
				rpScale
			)
			local leftTitle = string.format("#%d  %s%s", rankNum, name, if isMe then " (You)" else "")
			local rightVal = string.format("%s RP • %s", formatCommas(rowRp), rSpec.DisplayName)
			local color = if isMe
				then Color3.fromRGB(128, 238, 196)
				elseif rankNum <= 3 then Color3.fromRGB(255, 226, 128)
				else rSpec.Color
			makeStatRow(seasonRankScroll, 10 + idx, leftTitle, rightVal, color)
		end
	end
end

local function showSeasonToast(kind: string, message: string)
	if not toastFrame or not toastLabel or not toastStroke then
		return
	end
	local color = Color3.fromRGB(132, 228, 192)
	if kind == "Loss" or kind == "Demote" then
		color = Color3.fromRGB(246, 118, 112)
	elseif kind == "Shield" or kind == "GoldCap" or kind == "AutoFrozen" then
		color = Color3.fromRGB(255, 208, 106)
	elseif kind == "Promote" or kind == "Milestone" or kind == "Top100Reward" or kind == "SoftReset" then
		color = Color3.fromRGB(255, 228, 128)
	end
	toastLabel.Text = message
	toastLabel.TextColor3 = color
	toastStroke.Color = color
	toastFrame.Visible = true

	toastHideToken += 1
	local myToken = toastHideToken
	task.delay(3.4, function()
		if toastHideToken == myToken and toastFrame then
			toastFrame.Visible = false
		end
	end)
end

local function refreshAll()
	refreshTabStyles()
	refreshMyRecords()
	refreshServerBoard()
	refreshSeasonRank()
end

function RecordBoardUiController.CloseModal()
	activeAnchorPos = nil
	if modalFrame then
		modalFrame.Visible = false
	end
end

function RecordBoardUiController.OpenModal(anchorPos: Vector3?)
	if not modalFrame then
		return
	end
	activeAnchorPos = anchorPos
	modalFrame.Visible = true
	if remotes then
		remotes.RequestRecordBoardSync:FireServer()
		remotes.RequestSeasonRankSync:FireServer()
	end
	refreshAll()
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RecordBoardHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 15
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Compact non-blocking RP feedback toast (zero top-HUD clutter)
	toastFrame = Instance.new("Frame")
	toastFrame.Name = "SeasonRankToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 1)
	toastFrame.Position = UDim2.new(0.5, 0, 1, -76)
	toastFrame.Size = UDim2.fromOffset(0, 30)
	toastFrame.AutomaticSize = Enum.AutomaticSize.X
	toastFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	toastFrame.BackgroundTransparency = 0.12
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(1, 0))
	toastStroke = createStroke(toastFrame, Color3.fromRGB(132, 228, 192), 0.3)

	local toastPad = Instance.new("UIPadding")
	toastPad.PaddingLeft = UDim.new(0, 14)
	toastPad.PaddingRight = UDim.new(0, 14)
	toastPad.Parent = toastFrame

	toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "ToastLabel"
	toastLabel.Size = UDim2.fromOffset(0, 30)
	toastLabel.AutomaticSize = Enum.AutomaticSize.X
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 12
	toastLabel.TextColor3 = Color3.fromRGB(238, 246, 255)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame

	modalFrame = Instance.new("Frame")
	modalFrame.Name = "RecordBoardModal"
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.5)
	modalFrame.Size = UDim2.fromOffset(540, 430)
	modalFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	modalFrame.BackgroundTransparency = 0.06
	modalFrame.Visible = false
	modalFrame.Parent = screenGui
	createCorner(modalFrame, UDim.new(0, 14))
	createStroke(modalFrame)

	local headerLbl = Instance.new("TextLabel")
	headerLbl.Position = UDim2.fromOffset(18, 14)
	headerLbl.Size = UDim2.new(1, -68, 0, 24)
	headerLbl.BackgroundTransparency = 1
	headerLbl.Font = Enum.Font.GothamBold
	headerLbl.TextSize = 16
	headerLbl.TextXAlignment = Enum.TextXAlignment.Left
	headerLbl.TextColor3 = Color3.fromRGB(238, 244, 255)
	headerLbl.Text = "Career Record Board"
	headerLbl.Parent = modalFrame

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -14, 0, 12)
	closeBtn.Size = UDim2.fromOffset(28, 28)
	closeBtn.BackgroundColor3 = Color3.fromRGB(36, 46, 62)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 14
	closeBtn.TextColor3 = Color3.fromRGB(220, 232, 246)
	closeBtn.Text = "×"
	closeBtn.Parent = modalFrame
	createCorner(closeBtn, UDim.new(0, 8))
	closeBtn.MouseButton1Click:Connect(RecordBoardUiController.CloseModal)

	myTabBtn = Instance.new("TextButton")
	myTabBtn.Name = "MyRecordsTab"
	myTabBtn.Position = UDim2.fromOffset(18, 48)
	myTabBtn.Size = UDim2.fromOffset(128, 30)
	myTabBtn.Font = Enum.Font.GothamBold
	myTabBtn.TextSize = 12
	myTabBtn.Text = "My Records"
	myTabBtn.Parent = modalFrame
	createCorner(myTabBtn, UDim.new(0, 8))
	myTabBtn.MouseButton1Click:Connect(function()
		activeTab = "Mine"
		refreshAll()
	end)

	serverTabBtn = Instance.new("TextButton")
	serverTabBtn.Name = "ServerBoardTab"
	serverTabBtn.Position = UDim2.fromOffset(154, 48)
	serverTabBtn.Size = UDim2.fromOffset(132, 30)
	serverTabBtn.Font = Enum.Font.GothamBold
	serverTabBtn.TextSize = 12
	serverTabBtn.Text = "Server Board"
	serverTabBtn.Parent = modalFrame
	createCorner(serverTabBtn, UDim.new(0, 8))
	serverTabBtn.MouseButton1Click:Connect(function()
		activeTab = "Server"
		if remotes then
			remotes.RequestRecordBoardSync:FireServer()
		end
		refreshAll()
	end)

	seasonTabBtn = Instance.new("TextButton")
	seasonTabBtn.Name = "SeasonRankTab"
	seasonTabBtn.Position = UDim2.fromOffset(294, 48)
	seasonTabBtn.Size = UDim2.fromOffset(136, 30)
	seasonTabBtn.Font = Enum.Font.GothamBold
	seasonTabBtn.TextSize = 12
	seasonTabBtn.Text = "Season Rank"
	seasonTabBtn.Parent = modalFrame
	createCorner(seasonTabBtn, UDim.new(0, 8))
	seasonTabBtn.MouseButton1Click:Connect(function()
		activeTab = "Season"
		if remotes then
			remotes.RequestSeasonRankSync:FireServer()
		end
		refreshAll()
	end)

	local function createScrollPane(name: string): ScrollingFrame
		local sf = Instance.new("ScrollingFrame")
		sf.Name = name
		sf.Position = UDim2.fromOffset(18, 88)
		sf.Size = UDim2.new(1, -36, 1, -104)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 5
		sf.CanvasSize = UDim2.fromOffset(0, 0)
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.Parent = modalFrame

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 8)
		layout.Parent = sf

		local pad = Instance.new("UIPadding")
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = sf

		return sf
	end

	myRecordsScroll = createScrollPane("MyRecordsScroll")
	serverBoardScroll = createScrollPane("ServerBoardScroll")
	seasonRankScroll = createScrollPane("SeasonRankScroll")

	-- New Season Recap Modal (shown once per monthly rollover until acknowledged)
	recapModal = Instance.new("Frame")
	recapModal.Name = "SeasonResetRecapModal"
	recapModal.AnchorPoint = Vector2.new(0.5, 0.5)
	recapModal.Position = UDim2.fromScale(0.5, 0.5)
	recapModal.Size = UDim2.fromOffset(420, 270)
	recapModal.BackgroundColor3 = Color3.fromRGB(16, 22, 34)
	recapModal.BackgroundTransparency = 0.04
	recapModal.ZIndex = 20
	recapModal.Visible = false
	recapModal.Parent = screenGui
	createCorner(recapModal, UDim.new(0, 14))
	createStroke(recapModal, Color3.fromRGB(255, 224, 128), 0.25)

	recapTitleLbl = Instance.new("TextLabel")
	recapTitleLbl.Position = UDim2.fromOffset(18, 14)
	recapTitleLbl.Size = UDim2.new(1, -36, 0, 26)
	recapTitleLbl.BackgroundTransparency = 1
	recapTitleLbl.Font = Enum.Font.GothamBold
	recapTitleLbl.TextSize = 15
	recapTitleLbl.TextXAlignment = Enum.TextXAlignment.Left
	recapTitleLbl.TextColor3 = Color3.fromRGB(255, 228, 134)
	recapTitleLbl.ZIndex = 21
	recapTitleLbl.Text = "New Ranked Season"
	recapTitleLbl.Parent = recapModal

	recapHighlightLbl = Instance.new("TextLabel")
	recapHighlightLbl.Position = UDim2.fromOffset(18, 44)
	recapHighlightLbl.Size = UDim2.new(1, -36, 0, 32)
	recapHighlightLbl.BackgroundTransparency = 1
	recapHighlightLbl.Font = Enum.Font.GothamBold
	recapHighlightLbl.TextSize = 12
	recapHighlightLbl.TextWrapped = true
	recapHighlightLbl.TextXAlignment = Enum.TextXAlignment.Left
	recapHighlightLbl.TextColor3 = Color3.fromRGB(132, 228, 192)
	recapHighlightLbl.ZIndex = 21
	recapHighlightLbl.Text = ""
	recapHighlightLbl.Parent = recapModal

	recapBodyLbl = Instance.new("TextLabel")
	recapBodyLbl.Position = UDim2.fromOffset(18, 80)
	recapBodyLbl.Size = UDim2.new(1, -36, 0, 128)
	recapBodyLbl.BackgroundTransparency = 1
	recapBodyLbl.Font = Enum.Font.GothamMedium
	recapBodyLbl.TextSize = 12
	recapBodyLbl.TextWrapped = true
	recapBodyLbl.TextXAlignment = Enum.TextXAlignment.Left
	recapBodyLbl.TextYAlignment = Enum.TextYAlignment.Top
	recapBodyLbl.TextColor3 = Color3.fromRGB(218, 232, 248)
	recapBodyLbl.ZIndex = 21
	recapBodyLbl.Text = ""
	recapBodyLbl.Parent = recapModal

	local recapContinueBtn = Instance.new("TextButton")
	recapContinueBtn.Name = "ContinueButton"
	recapContinueBtn.AnchorPoint = Vector2.new(0.5, 1)
	recapContinueBtn.Position = UDim2.new(0.5, 0, 1, -14)
	recapContinueBtn.Size = UDim2.fromOffset(160, 34)
	recapContinueBtn.BackgroundColor3 = Color3.fromRGB(52, 132, 118)
	recapContinueBtn.Font = Enum.Font.GothamBold
	recapContinueBtn.TextSize = 13
	recapContinueBtn.TextColor3 = Color3.fromRGB(244, 252, 250)
	recapContinueBtn.ZIndex = 21
	recapContinueBtn.Text = "Continue"
	recapContinueBtn.Parent = recapModal
	createCorner(recapContinueBtn, UDim.new(0, 8))
	recapContinueBtn.MouseButton1Click:Connect(function()
		if latestSeasonState and typeof(latestSeasonState.pendingResetRecap) == "table" then
			recapDismissedSeasonKey = tostring(latestSeasonState.pendingResetRecap.newSeasonKey or "")
		end
		recapModal.Visible = false
		if remotes then
			remotes.AcknowledgeSeasonRecap:FireServer()
		end
	end)

	refreshAll()
end

function RecordBoardUiController.Init(uiRemotes: RecordBoardUiRemotes)
	remotes = uiRemotes
	buildUi()

	uiRemotes.RecordBoardUpdated.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		latestSnapshot = payload
		if modalFrame and modalFrame.Visible then
			refreshServerBoard()
		end
	end)

	uiRemotes.SeasonRankStateChanged.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		latestSeasonState = payload
		refreshRecapModal()
		if modalFrame and modalFrame.Visible then
			refreshSeasonRank()
		end
	end)

	uiRemotes.SeasonRankLeaderboardUpdated.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		latestSeasonBoard = payload
		if modalFrame and modalFrame.Visible then
			refreshSeasonRank()
		end
	end)

	uiRemotes.SeasonRankFeedback.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		if typeof(payload.kind) == "string" and typeof(payload.message) == "string" then
			showSeasonToast(payload.kind, payload.message)
		end
	end)

	EconomyStateStore.Subscribe(function()
		if modalFrame and modalFrame.Visible then
			refreshMyRecords()
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if gameProcessedEvent then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape and modalFrame and modalFrame.Visible then
			RecordBoardUiController.CloseModal()
		end
	end)

	RunService.Heartbeat:Connect(function()
		if not modalFrame or not modalFrame.Visible or not activeAnchorPos then
			return
		end
		local char = localPlayer.Character
		local hrp = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if not hrp or not hrp:IsA("BasePart") then
			RecordBoardUiController.CloseModal()
			return
		end
		if (hrp.Position - activeAnchorPos).Magnitude > EconomyConstants.RECORD_BOARD_PROXIMITY_STUDS then
			RecordBoardUiController.CloseModal()
		end
	end)

	uiRemotes.RequestRecordBoardSync:FireServer()
	uiRemotes.RequestSeasonRankSync:FireServer()
end

return RecordBoardUiController
