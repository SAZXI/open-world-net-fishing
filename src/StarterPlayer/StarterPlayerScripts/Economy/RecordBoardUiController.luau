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
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))
local SeasonRankConfig = require(Shared:WaitForChild("SeasonRankConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))
local SeasonRankHud = require(script.Parent:WaitForChild("SeasonRankHud"))
local root = script.Parent.Parent
local Ui = require(root:WaitForChild("NauticalUi"))
local Motion = require(root:WaitForChild("HudMotion"))
local Glyphs = require(root:WaitForChild("HudGlyphs"))
local GuiService = game:GetService("GuiService")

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
local seasonModal: Frame
local seasonClose: TextButton
local seasonSubtitle: TextLabel
local myRecordsScroll: ScrollingFrame
local serverBoardScroll: ScrollingFrame
local seasonRankScroll: ScrollingFrame
local seasonCardContent: Frame
local seasonFooter: Frame
local standingLabel: TextLabel
local cutoffLabel: TextLabel
local seasonScale: UIScale
local claimRemote: RemoteEvent?
local seasonTab: "Leaderboard" | "Rewards" | "Rules & RP" = "Leaderboard"
local seasonTabs: { [string]: TextButton } = {}
local rewardsDot: Frame
local pendingClaims: { [string]: boolean } = {}
local toastFrame: Frame
local toastLabel: TextLabel
local toastStroke: UIStroke
local toastHideToken = 0
local recapModal: Frame
local recapTitleLbl: TextLabel
local recapBodyLbl: TextLabel
local recapHighlightLbl: TextLabel
local recapDismissedSeasonKey: string? = nil
local activeTab: "Mine" | "Server" = "Mine"
local plotCareerMode = false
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
	leftLbl.TextTruncate = Enum.TextTruncate.AtEnd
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
	if not myTabBtn or not serverTabBtn or not myRecordsScroll or not serverBoardScroll then
		return
	end
	myTabBtn.Text = if plotCareerMode then "Career" else "My Records"
	serverTabBtn.Text = if plotCareerMode then "Stats" else "Server Board"
	local mineActive = activeTab == "Mine"
	local serverActive = activeTab == "Server"

	myTabBtn.BackgroundColor3 = if mineActive then Color3.fromRGB(54, 108, 156) else Color3.fromRGB(28, 38, 52)
	myTabBtn.TextColor3 = if mineActive then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(172, 190, 212)
	serverTabBtn.BackgroundColor3 = if serverActive then Color3.fromRGB(54, 108, 156) else Color3.fromRGB(28, 38, 52)
	serverTabBtn.TextColor3 = if serverActive then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(172, 190, 212)

	myRecordsScroll.Visible = mineActive
	serverBoardScroll.Visible = serverActive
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

	if plotCareerMode then
		local season = latestSeasonState
		local rank = if season and typeof(season.displayName) == "string" then season.displayName else "Loading"
		makeStatRow(myRecordsScroll, 1, "Season Rank", rank, Ui.Colors.LightBrass)
		makeStatRow(myRecordsScroll, 2, "Lifetime Fish Caught", formatCommas(totalCatches))
		makeStatRow(myRecordsScroll, 3, "Biggest Fish", heaviestText, Color3.fromRGB(152, 214, 255))
		makeStatRow(myRecordsScroll, 4, "Most Valuable Catch", bestCatchText, Ui.Colors.LightBrass)
		makeStatRow(myRecordsScroll, 5, "Fishing License", licenseText)
		makeStatRow(myRecordsScroll, 6, "Fish Book Discovered", string.format("%d / %d (%d%%)", discoveredCount, totalSpecies, pct))
		makeStatRow(myRecordsScroll, 7, "Lifetime Hauls", formatCommas(totalHauls))
		makeStatRow(myRecordsScroll, 8, "Perfect Challenges", formatCommas(perfects))
		return
	end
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

local function seasonPanel(parent: Instance, position: UDim2, size: UDim2): Frame
	local frame = Instance.new("Frame")
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = Ui.Colors.Panel
	frame.BorderSizePixel = 0
	frame.Parent = parent
	createCorner(frame, UDim.new(0, 10))
	createStroke(frame, Ui.Colors.Brass, 0.58)
	return frame
end

local function seasonText(
	parent: Instance, text: string, position: UDim2, size: UDim2,
	textSize: number, color: Color3, strong: boolean?
): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.FontFace = if strong then Ui.Fonts.Strong else Ui.Fonts.Text
	label.TextSize = textSize
	label.TextColor3 = color
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Text = text
	label.Parent = parent
	return label
end

local function updateSeasonHeader()
	local now = workspace:GetServerTimeNow()
	local utc = os.date("!*t", math.floor(now)) :: any
	local year = if utc.month == 12 then utc.year + 1 else utc.year
	local month = if utc.month == 12 then 1 else utc.month + 1
	local reset = DateTime.fromUniversalTime(year, month, 1, 0, 0, 0).UnixTimestamp
	local hours = math.max(0, math.ceil((reset - now) / 3600))
	local name = if latestSeasonState and typeof(latestSeasonState.seasonName) == "string"
		then latestSeasonState.seasonName else "Monthly season"
	seasonSubtitle.Text = string.format("%s  •  Ends in %02dd %02dh UTC", name, math.floor(hours / 24), hours % 24)
end

local function updateSeasonViewport()
	local camera = workspace.CurrentCamera
	if camera and seasonScale then
		local viewport = camera.ViewportSize
		seasonScale.Scale = math.min(1, viewport.X * 0.94 / 560, viewport.Y * 0.90 / 480)
	end
end

local function hasClaimableReward(st: { [string]: any }?): boolean
	if not st or typeof(st.peakDivisionId) ~= "string" or typeof(st.claimedDivisions) ~= "table" then
		return false
	end
	for _, id in ipairs(SeasonRankConfig.REWARD_DIVISION_ORDER) do
		if SeasonRankConfig.IsDivisionRewardClaimable(id, st.peakDivisionId, st.claimedDivisions) then
			return true
		end
	end
	return false
end

local function refreshSeasonRank()
	if not seasonRankScroll then
		return
	end
	updateSeasonHeader()
	local st = latestSeasonState
	local bd = latestSeasonBoard
	rewardsDot.Visible = hasClaimableReward(st)
	for name, button in pairs(seasonTabs) do
		local selected = name == seasonTab
		button.BackgroundColor3 = if selected then Ui.Colors.Brass else Ui.Colors.Deep
		button.TextColor3 = if selected then Ui.Colors.Deep else Ui.Colors.Cream
	end
	clearChildren(seasonCardContent)
	seasonRankScroll.Position = UDim2.fromOffset(18, 222)
	seasonRankScroll.Size = UDim2.new(1, -36, 1, if seasonTab == "Leaderboard" then -294 else -238)
	seasonFooter.Visible = seasonTab == "Leaderboard"
	local previousPosition = seasonRankScroll.CanvasPosition
	clearChildren(seasonRankScroll)
	if not st then
		makeStatRow(seasonRankScroll, 1, "Season Rank", "Loading rank data…")
		return
	end

	local rp = if typeof(st.rp) == "number" then st.rp else 0
	local scale = if typeof(st.rpScale) == "number" and st.rpScale > 0 then st.rpScale else 1
	local floorRp = SeasonRankConfig.GetPlatinumFloorRp(scale)
	local minRp = if typeof(st.minRankRp) == "number" then st.minRankRp else 0
	local nextRp = if typeof(st.nextRankRp) == "number" then st.nextRankRp else nil
	local rankColor = if typeof(st.colorRGB) == "table" and #st.colorRGB >= 3
		then Color3.fromRGB(st.colorRGB[1], st.colorRGB[2], st.colorRGB[3]) else Ui.Colors.LightBrass
	local rank = tostring(st.displayName or "Bronze 1")
	Ui.Icon(seasonCardContent, "Star", UDim2.fromOffset(10, 9), 34)
	seasonText(seasonCardContent, rank, UDim2.fromOffset(51, 6), UDim2.new(1, -160, 0, 27), 20, rankColor, true)
	seasonText(seasonCardContent, string.format("%s RP", formatCommas(rp)),
		UDim2.new(1, -112, 0, 8), UDim2.fromOffset(102, 24), 15, Ui.Colors.Cream, true).TextXAlignment = Enum.TextXAlignment.Right
	local auto = localPlayer:GetAttribute("SeasonRankAutoCastEnabled")
	local modeText = if auto == nil then "Checking casting mode…"
		elseif auto == true and rp >= floorRp then "Auto · RP frozen at Platinum+ · Use Challenge"
		elseif auto == true then "Auto · Safe RP through Gold 4"
		elseif rp >= floorRp then "Auto off · Challenge earns RP"
		else "Auto off · Challenge available"
	seasonText(seasonCardContent, modeText, UDim2.fromOffset(12, 34), UDim2.new(1, -24, 0, 21),
		13, if auto == true and rp >= floorRp then Ui.Colors.Coral else Ui.Colors.Muted, false)
	local bar = Instance.new("Frame")
	bar.Position = UDim2.fromOffset(12, 60)
	bar.Size = UDim2.new(1, -24, 0, 8)
	bar.BackgroundColor3 = Ui.Colors.Deep
	bar.BorderSizePixel = 0
	bar.Parent = seasonCardContent
	createCorner(bar, UDim.new(1, 0))
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(if nextRp and nextRp > minRp then math.clamp((rp - minRp) / (nextRp - minRp), 0, 1) else 1, 1)
	fill.BackgroundColor3 = rankColor
	fill.BorderSizePixel = 0
	fill.Parent = bar
	createCorner(fill, UDim.new(1, 0))
	local progress = if nextRp then string.format("Next division  •  %s RP", formatCommas(nextRp)) else "Netmaster · Live Top 100"
	local shields = if typeof(st.shieldCharges) == "number" and st.shieldCharges > 0
		then string.format("  •  Shield %d/%d", st.shieldCharges, SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE) else ""
	seasonText(seasonCardContent, progress .. shields, UDim2.fromOffset(12, 72), UDim2.new(1, -24, 0, 18), 12, Ui.Colors.Muted)

	if seasonTab == "Leaderboard" then
		makeSectionHeader(seasonRankScroll, 1, "Global Top 100")
		local entries = if bd and bd.seasonKey == st.seasonKey and typeof(bd.entries) == "table" then bd.entries else {}
		local cutoff = if #entries >= SeasonRankConfig.NETMASTER_TOP_COUNT and bd and typeof(bd.cutoffRp) == "number"
			then bd.cutoffRp else nil
		local myRank: number? = if typeof(st.globalRank) == "number" and st.globalRank >= 1 then st.globalRank else nil
		if not myRank then
			for idx, row in ipairs(entries) do
				if typeof(row) == "table" and row.userId == localPlayer.UserId then
					myRank = if typeof(row.rank) == "number" then row.rank else idx
					break
				end
			end
		end
		standingLabel.Text = if myRank
			then string.format("Your Standing  •  #%d  •  %s RP", myRank, formatCommas(rp))
			else string.format("Your Standing  •  %s RP", formatCommas(rp))
		local netmasterMin = SeasonRankConfig.GetNetmasterMinRp(scale)
		if cutoff then
			cutoffLabel.Text = string.format(
				"#100 Cutoff  •  %s RP  |  Gap %s RP",
				formatCommas(cutoff),
				formatCommas(math.max(0, cutoff - rp))
			)
		elseif #entries > 0 and typeof(entries[1]) == "table" then
			local leader = entries[1]
			local leaderName = tostring(leader.displayName or "Player")
			local leaderRp = if typeof(leader.rp) == "number" then leader.rp else 0
			cutoffLabel.Text = string.format(
				"Leader: %s (%s RP)  •  Netmaster at %s RP",
				leaderName,
				formatCommas(leaderRp),
				formatCommas(netmasterMin)
			)
		else
			cutoffLabel.Text = string.format("No ranked catches yet  •  Netmaster minimum %s RP", formatCommas(netmasterMin))
		end
		if #entries == 0 then
			local empty = seasonPanel(seasonRankScroll, UDim2.new(), UDim2.new(1, -6, 0, 104))
			empty.LayoutOrder = 2
			seasonText(empty, "No standings available yet", UDim2.fromOffset(12, 8), UDim2.new(1, -24, 0, 22), 16, Ui.Colors.Cream, true)
			seasonText(empty, "Complete a ranked haul or refresh the standings.", UDim2.fromOffset(12, 30), UDim2.new(1, -24, 0, 22), 13, Ui.Colors.Muted)
			local refresh = Instance.new("TextButton")
			refresh.Position = UDim2.fromOffset(12, 58)
			refresh.Size = UDim2.fromOffset(140, 34)
			refresh.BackgroundColor3 = Ui.Colors.Brass
			refresh.TextColor3 = Ui.Colors.Deep
			refresh.FontFace = Ui.Fonts.Strong
			refresh.TextSize = 13
			refresh.Text = "Refresh standings"
			refresh.Parent = empty
			createCorner(refresh, UDim.new(0, 7))
			refresh.Activated:Connect(function()
				if remotes then remotes.RequestSeasonRankSync:FireServer() end
			end)
		else
			for idx, row in ipairs(entries) do
				if typeof(row) == "table" then
					local rowRank = if typeof(row.rank) == "number" then row.rank else idx
					local rowRp = if typeof(row.rp) == "number" then row.rp else 0
					local rowSpec = SeasonRankConfig.ResolveRankFromRp(rowRp, rowRank, scale)
					local mine = row.userId == localPlayer.UserId
					local color = if mine then Ui.Colors.Sea else rowSpec.Color:Lerp(Ui.Colors.Cream, 0.25)
					makeStatRow(
						seasonRankScroll,
						idx + 1,
						string.format("#%d  %s", rowRank, tostring(row.displayName or "Player")),
						string.format("%s  •  %s RP", rowSpec.DisplayName, formatCommas(rowRp)),
						color
					)
				end
			end
		end
	elseif seasonTab == "Rewards" then
		makeSectionHeader(seasonRankScroll, 1, "Division milestones")
		for idx, spec in ipairs(SeasonRankConfig.RANKS_ORDERED) do
			local reward = SeasonRankConfig.DIVISION_REWARDS[spec.Id]
			local final = spec.Id == "Netmaster"
			local card = seasonPanel(seasonRankScroll, UDim2.new(), UDim2.new(1, -6, 0, if final then 100 else 72))
			card.LayoutOrder = idx + 1
			local threshold = SeasonRankConfig.GetScaledMinRp(spec.Id, scale)
			seasonText(card, spec.DisplayName .. "  •  " .. formatCommas(threshold) .. " RP",
				UDim2.fromOffset(10, 4), UDim2.new(1, -120, 0, 23), 15, spec.Color, true)
			if final then
				seasonText(card, "Final Top 100 · Netmaster Title & Glowing Crown",
					UDim2.fromOffset(10, 30), UDim2.new(1, -20, 0, 24), 15, Ui.Colors.LightBrass, true)
				seasonText(card, formatCommas(SeasonRankConfig.NETMASTER_SEASON_REWARD.Coins) .. " C · Awarded automatically at season end",
					UDim2.fromOffset(10, 55), UDim2.new(1, -20, 0, 25), 13, Ui.Colors.Muted)
			elseif reward then
				local parts: { string } = { formatCommas(reward.Coins) .. " C" }
				for _, bait in ipairs(reward.Baits) do table.insert(parts, bait.baitId .. " ×" .. tostring(bait.charges)) end
				for _, id in ipairs(reward.CosmeticIds) do table.insert(parts, id) end
				local detail = seasonText(card, table.concat(parts, " · "), UDim2.fromOffset(10, 29),
					UDim2.new(1, -120, 0, 36), 12, Ui.Colors.Muted)
				detail.TextWrapped = true
				local claimed = typeof(st.claimedDivisions) == "table" and st.claimedDivisions[spec.Id] == true
				local claimable = typeof(st.peakDivisionId) == "string" and typeof(st.claimedDivisions) == "table"
					and SeasonRankConfig.IsDivisionRewardClaimable(spec.Id, st.peakDivisionId, st.claimedDivisions)
				local button = Instance.new("TextButton")
				button.Position = UDim2.new(1, -104, 0, 15)
				button.Size = UDim2.fromOffset(94, 40)
				button.BackgroundColor3 = if claimable then Ui.Colors.Brass else Ui.Colors.Deep
				button.TextColor3 = if claimable then Ui.Colors.Deep else Ui.Colors.Muted
				button.FontFace = Ui.Fonts.Strong
				button.TextSize = 13
				button.Text = if pendingClaims[spec.Id] then "Claiming…" elseif claimed then "Claimed" elseif claimable then "Claim" else "Locked"
				button.Active = claimable and not pendingClaims[spec.Id]
				button.Selectable = button.Active
				button.Parent = card
				createCorner(button, UDim.new(0, 7))
				local id = spec.Id
				button.Activated:Connect(function()
					if not claimRemote or pendingClaims[id] or not claimable then return end
					pendingClaims[id] = true
					claimRemote:FireServer(id)
					refreshSeasonRank()
					task.delay(2, function()
						if pendingClaims[id] then
							pendingClaims[id] = nil
							if seasonModal.Visible and seasonTab == "Rewards" then refreshSeasonRank() end
						end
					end)
				end)
			else
				seasonText(card, "Entry milestone · No division reward", UDim2.fromOffset(10, 29),
					UDim2.new(1, -20, 0, 32), 13, Ui.Colors.Muted)
			end
		end
	else
		local rules = {
			{ "Auto & Challenge", "Auto earns safe RP through Gold 4 and stops at the Platinum floor. Platinum+ RP is frozen in Auto. Use Challenge to advance." },
			{ "Haul RP", "100% of the best fish + 20% per extra fish, plus active bonuses. Challenge grades and event bonuses can increase the haul." },
			{ "Penalties & shields", "Challenge misses cost RP at Platinum+. Consecutive misses escalate. Platinum 1, Diamond 1 and Master 1 grant 3 demotion shield charges." },
			{ "Monthly soft reset", "At 00:00 UTC on the first of each month, drop one rank tier while keeping the division. Bronze bottoms out at Bronze 1." },
		}
		for idx, rule in ipairs(rules) do
			local card = seasonPanel(seasonRankScroll, UDim2.new(), UDim2.new(1, -6, 0, 86))
			card.LayoutOrder = idx
			seasonText(card, rule[1], UDim2.fromOffset(12, 5), UDim2.new(1, -24, 0, 22), 16, Ui.Colors.LightBrass, true)
			local body = seasonText(card, rule[2], UDim2.fromOffset(12, 27), UDim2.new(1, -24, 0, 53), 13, Ui.Colors.Cream)
			body.TextWrapped = true
			body.TextYAlignment = Enum.TextYAlignment.Top
		end
	end
	seasonRankScroll.CanvasPosition = previousPosition
end

local function buildSeasonShell()
	seasonScale = Instance.new("UIScale")
	seasonScale.Parent = seasonModal
	updateSeasonViewport()
	local card = seasonPanel(seasonModal, UDim2.fromOffset(18, 63), UDim2.new(1, -36, 0, 94))
	seasonCardContent = Instance.new("Frame")
	seasonCardContent.BackgroundTransparency = 1
	seasonCardContent.Size = UDim2.fromScale(1, 1)
	seasonCardContent.Parent = card
	for idx, name in ipairs({ "Leaderboard", "Rewards", "Rules & RP" }) do
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.new((idx - 1) / 3, 18 - (idx - 1) * 12, 0, 168)
		button.Size = UDim2.new(1 / 3, -16, 0, 42)
		button.BackgroundColor3 = Ui.Colors.Deep
		button.TextColor3 = Ui.Colors.Cream
		button.FontFace = Ui.Fonts.Strong
		button.TextSize = 15
		button.Text = name
		button.Parent = seasonModal
		createCorner(button, UDim.new(0, 8))
		seasonTabs[name] = button
		if name == "Rewards" then
			rewardsDot = Instance.new("Frame")
			rewardsDot.Name = "Unclaimed"
			rewardsDot.AnchorPoint = Vector2.new(1, 0)
			rewardsDot.Position = UDim2.new(1, -7, 0, 7)
			rewardsDot.Size = UDim2.fromOffset(8, 8)
			rewardsDot.BackgroundColor3 = Ui.Colors.Sea
			rewardsDot.BorderSizePixel = 0
			rewardsDot.Visible = false
			rewardsDot.Parent = button
			createCorner(rewardsDot, UDim.new(1, 0))
		end
		button.Activated:Connect(function()
			seasonTab = name :: any
			seasonRankScroll.CanvasPosition = Vector2.zero
			refreshSeasonRank()
		end)
	end
	seasonFooter = seasonPanel(seasonModal, UDim2.new(0, 18, 1, -64), UDim2.new(1, -36, 0, 48))
	standingLabel = seasonText(seasonFooter, "", UDim2.fromOffset(10, 2), UDim2.new(1, -20, 0, 22), 15, Ui.Colors.Cream, true)
	cutoffLabel = seasonText(seasonFooter, "", UDim2.fromOffset(10, 24), UDim2.new(1, -20, 0, 20), 12, Ui.Colors.Muted)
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

local function refreshPlotStats()
	clearChildren(serverBoardScroll)
	local state = EconomyStateStore.GetState()
	local net = NetConfig.Get(state.equippedNetId)
	local upgrades = state.netUpgrades[state.equippedNetId]
	local upgradeLuck = UpgradesConfig.GetNetLuckBonus(if upgrades then upgrades.Luck else nil)
	local netLuck = if net then ("%.2fx"):format(net.Luck + upgradeLuck) else "-"
	local equippedCount = 0
	for _, slot in pairs(state.showcase) do
		if slot.fish then equippedCount += 1 end
	end
	makeStatRow(serverBoardScroll, 1, "Coins on Hand", formatCommas(state.coins) .. " C", Ui.Colors.LightBrass)
	makeStatRow(serverBoardScroll, 2, "Equipped Net Luck", netLuck)
	makeStatRow(serverBoardScroll, 3, "License Luck Bonus", string.format("+%.2f", EconomyConstants.ComputeLicenseLuckBonus(state.license.level)))
	makeStatRow(serverBoardScroll, 4, "Rebirth Luck Bonus", string.format("+%.2f", EconomyConstants.ComputeRebirthLuckBonus(state.rebirths)))
	makeStatRow(serverBoardScroll, 5, "Season Rating", if latestSeasonState and typeof(latestSeasonState.rp) == "number" then formatCommas(latestSeasonState.rp) .. " RP" else "-")
	makeStatRow(serverBoardScroll, 6, "License Level", formatCommas(state.license.level))
	makeStatRow(serverBoardScroll, 7, "Rebirths", formatCommas(state.rebirths))
	makeStatRow(serverBoardScroll, 8, "Fish Bag", ("%d / %d"):format(#state.fish, state.bagCapacity))
	makeStatRow(serverBoardScroll, 9, "Aquarium Fish Equipped", ("%d / %d"):format(equippedCount, EconomyConstants.SHOWCASE_SLOT_COUNT))
	makeSectionHeader(serverBoardScroll, 10, "Bait, events and fishing conditions can add luck.")
end

local function refreshAll()
	refreshTabStyles()
	refreshMyRecords()
	if plotCareerMode then refreshPlotStats() else refreshServerBoard() end
end

function RecordBoardUiController.CloseModal()
	activeAnchorPos = nil
	if modalFrame then
		modalFrame.Visible = false
	end
end

function RecordBoardUiController.CloseSeasonRank()
 if seasonModal then Motion.SetOpen(seasonModal, false) end
end

function RecordBoardUiController.OpenSeasonRank()
 if not seasonModal then return end
 RecordBoardUiController.CloseModal()
 Motion.SetOpen(seasonModal, true)
 if remotes then remotes.RequestSeasonRankSync:FireServer() end
 refreshSeasonRank()
 if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then GuiService.SelectedObject = seasonClose end
end

function RecordBoardUiController.OpenModal(anchorPos: Vector3?, titleOverride: string?)
	if not modalFrame then
		return
	end
	RecordBoardUiController.CloseSeasonRank()
	activeTab = "Mine"
	activeAnchorPos = anchorPos
	plotCareerMode = titleOverride == "Career & Stats"
	if plotCareerMode then
		local size = screenGui.AbsoluteSize
		modalFrame.Size = UDim2.fromOffset(math.clamp(size.X - 20, 300, 540), math.clamp(size.Y - 20, 210, 430))
	else
		modalFrame.Size = UDim2.fromOffset(540, 430)
	end
	myRecordsScroll.CanvasPosition = Vector2.zero
	serverBoardScroll.CanvasPosition = Vector2.zero
	local heading = modalFrame:FindFirstChild("RecordBoardHeading")
	if heading and heading:IsA("TextLabel") then heading.Text = titleOverride or "Career Record Board" end
	modalFrame.Visible = true
	if remotes then
		if plotCareerMode then remotes.RequestSeasonRankSync:FireServer()
		else remotes.RequestRecordBoardSync:FireServer() end
	end
	refreshAll()
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RecordBoardHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 25
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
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
	modalFrame.BackgroundColor3 = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors.Panel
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
	headerLbl.Name = "RecordBoardHeading"
	headerLbl.Text = "Career Record Board"
	headerLbl.Parent = modalFrame

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -10, 0, 8)
	closeBtn.Size = UDim2.fromOffset(44, 44)
	closeBtn.BackgroundColor3 = Color3.fromRGB(36, 46, 62)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 18
	closeBtn.TextColor3 = Color3.fromRGB(220, 232, 246)
	closeBtn.Text = "×"
	closeBtn.ZIndex = 10
	closeBtn.Parent = modalFrame
	createCorner(closeBtn, UDim.new(0, 8))
	closeBtn.Activated:Connect(RecordBoardUiController.CloseModal)
	ModalInput.Register(modalFrame, RecordBoardUiController.CloseModal, closeBtn, true)

	myTabBtn = Instance.new("TextButton")
	myTabBtn.Name = "MyRecordsTab"
	myTabBtn.Position = UDim2.fromOffset(18, 48)
	myTabBtn.Size = UDim2.fromOffset(128, 30)
	myTabBtn.Font = Enum.Font.GothamBold
	myTabBtn.TextSize = 12
	myTabBtn.Text = "My Records"
	myTabBtn.Parent = modalFrame
	createCorner(myTabBtn, UDim.new(0, 8))
	myTabBtn.Activated:Connect(function()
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
	serverTabBtn.Activated:Connect(function()
		activeTab = "Server"
		if remotes and not plotCareerMode then
			remotes.RequestRecordBoardSync:FireServer()
		end
		refreshAll()
	end)

	local function createScrollPane(name: string, parent: GuiObject): ScrollingFrame
		local sf = Instance.new("ScrollingFrame")
		sf.Name = name
		sf.Position = UDim2.fromOffset(18, 88)
		sf.Size = UDim2.new(1, -36, 1, -104)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 5
		sf.CanvasSize = UDim2.fromOffset(0, 0)
		sf.AutomaticCanvasSize = Enum.AutomaticSize.Y
		sf.Parent = parent

		local layout = Instance.new("UIListLayout")
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Padding = UDim.new(0, 8)
		layout.Parent = sf

		local pad = Instance.new("UIPadding")
		pad.PaddingRight = UDim.new(0, 6)
		pad.Parent = sf

		return sf
	end

	myRecordsScroll = createScrollPane("MyRecordsScroll", modalFrame)
	serverBoardScroll = createScrollPane("ServerBoardScroll", modalFrame)
	screenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		if plotCareerMode and modalFrame.Visible then
			local size = screenGui.AbsoluteSize
			if size.X > 0 and size.Y > 0 then
				modalFrame.Size = UDim2.fromOffset(math.clamp(size.X - 20, 300, 540), math.clamp(size.Y - 20, 210, 430))
			end
		end
	end)

	-- Seasonal competition has its own screen, independent of Career.
	seasonModal = Instance.new("Frame")
	seasonModal.Name = "SeasonRankModal"
	seasonModal.AnchorPoint = Vector2.new(0.5, 0.5)
	seasonModal.Position = UDim2.fromScale(0.5, 0.5)
	seasonModal.Size = UDim2.fromOffset(560, 480)
	seasonModal.Visible = false
	seasonModal.Active = true
	seasonModal.Parent = screenGui
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(600, 510)
	bounds.Parent = seasonModal
	createCorner(seasonModal, UDim.new(0, 16))
	Ui.Surface(seasonModal, true)
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Position = UDim2.fromOffset(18, 10)
	title.Size = UDim2.new(1, -78, 0, 30)
	title.FontFace = Ui.Fonts.Display
	title.TextSize = 22
	title.TextColor3 = Ui.Colors.Cream
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Text = "Seasonal Ranked"
	title.Parent = seasonModal
	seasonSubtitle = Instance.new("TextLabel")
	seasonSubtitle.BackgroundTransparency = 1
	seasonSubtitle.Position = UDim2.fromOffset(18, 41)
	seasonSubtitle.Size = UDim2.new(1, -76, 0, 22)
	seasonSubtitle.FontFace = Ui.Fonts.Text
	seasonSubtitle.TextSize = 14
	seasonSubtitle.TextColor3 = Ui.Colors.Muted
	seasonSubtitle.TextXAlignment = Enum.TextXAlignment.Left
	seasonSubtitle.TextTruncate = Enum.TextTruncate.AtEnd
	seasonSubtitle.Text = "Current season"
	seasonSubtitle.Parent = seasonModal
	seasonClose = Instance.new("TextButton")
	seasonClose.Name = "Close"
	seasonClose.AnchorPoint = Vector2.new(1, 0)
	seasonClose.Position = UDim2.new(1, -12, 0, 10)
	seasonClose.Size = UDim2.fromOffset(44, 44)
	seasonClose.BackgroundColor3 = Ui.Colors.Deep
	seasonClose.Text = ""
	seasonClose.Parent = seasonModal
	createCorner(seasonClose, UDim.new(0, 10))
	Ui.Button(seasonClose)
	Glyphs.Draw(seasonClose, "Close", UDim2.fromOffset(11, 11), 22)
	Motion.Button(seasonClose)
	seasonClose.Activated:Connect(RecordBoardUiController.CloseSeasonRank)
	ModalInput.Register(seasonModal, RecordBoardUiController.CloseSeasonRank, seasonClose, true)
	seasonRankScroll = createScrollPane("SeasonRankScroll", seasonModal)
	seasonRankScroll.Visible = true
	buildSeasonShell()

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
	local remoteFolder = uiRemotes.RequestSeasonRankSync.Parent
	if remoteFolder then
		claimRemote = remoteFolder:WaitForChild("RequestSeasonRankRewardClaim") :: RemoteEvent
	end
	buildUi()
	SeasonRankHud.Init(RecordBoardUiController.OpenSeasonRank)

	uiRemotes.RecordBoardUpdated.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		latestSnapshot = payload
		if not plotCareerMode and modalFrame and modalFrame.Visible then
			refreshServerBoard()
		end
	end)

	uiRemotes.SeasonRankStateChanged.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		latestSeasonState = payload
		if plotCareerMode and modalFrame and modalFrame.Visible then refreshAll() end
		if typeof(payload.claimedDivisions) == "table" then
			for id in pairs(pendingClaims) do
				if payload.claimedDivisions[id] == true then pendingClaims[id] = nil end
			end
		end
		SeasonRankHud.Update(payload)
		refreshRecapModal()
		if seasonModal and seasonModal.Visible then
			refreshSeasonRank()
		end
	end)

	uiRemotes.SeasonRankLeaderboardUpdated.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		latestSeasonBoard = payload
		if seasonModal and seasonModal.Visible then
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

	localPlayer:GetAttributeChangedSignal("SeasonRankAutoCastEnabled"):Connect(function()
		if seasonModal.Visible then refreshSeasonRank() end
	end)

	EconomyStateStore.Subscribe(function()
		if modalFrame and modalFrame.Visible then
			if plotCareerMode and activeTab == "Server" then refreshPlotStats() else refreshMyRecords() end
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if seasonModal and ModalInput.Owns(seasonModal) and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then
			ModalInput.CloseIfActive(seasonModal, RecordBoardUiController.CloseSeasonRank)
			return
		end
		if gameProcessedEvent then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape and modalFrame and modalFrame.Visible then
			if modalFrame then ModalInput.CloseIfActive(modalFrame, RecordBoardUiController.CloseModal) end
		end
	end)

	local seasonUpdateElapsed = 0
	RunService.Heartbeat:Connect(function(dt: number)
		if seasonModal.Visible then
			seasonUpdateElapsed += dt
			if seasonUpdateElapsed >= 1 then
				seasonUpdateElapsed = 0
				updateSeasonHeader()
				updateSeasonViewport()
			end
		else
			seasonUpdateElapsed = 0
		end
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
