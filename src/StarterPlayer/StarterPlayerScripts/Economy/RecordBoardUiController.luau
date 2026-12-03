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

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))

export type RecordBoardUiRemotes = {
	RequestRecordBoardSync: RemoteEvent,
	RecordBoardUpdated: RemoteEvent,
}

local RecordBoardUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: RecordBoardUiRemotes? = nil
local latestSnapshot: { [string]: any }? = nil

local screenGui: ScreenGui
local modalFrame: Frame
local myTabBtn: TextButton
local serverTabBtn: TextButton
local myRecordsScroll: ScrollingFrame
local serverBoardScroll: ScrollingFrame
local activeTab: "Mine" | "Server" = "Mine"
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
	if not myTabBtn or not serverTabBtn or not myRecordsScroll or not serverBoardScroll then
		return
	end
	local mineActive = activeTab == "Mine"
	myTabBtn.BackgroundColor3 = if mineActive then Color3.fromRGB(54, 108, 156) else Color3.fromRGB(28, 38, 52)
	myTabBtn.TextColor3 = if mineActive then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(172, 190, 212)
	serverTabBtn.BackgroundColor3 = if not mineActive then Color3.fromRGB(54, 108, 156) else Color3.fromRGB(28, 38, 52)
	serverTabBtn.TextColor3 = if not mineActive then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(172, 190, 212)
	myRecordsScroll.Visible = mineActive
	serverBoardScroll.Visible = not mineActive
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

local function refreshAll()
	refreshTabStyles()
	refreshMyRecords()
	refreshServerBoard()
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
	end
	refreshAll()
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "RecordBoardHUD"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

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
	serverTabBtn.Size = UDim2.fromOffset(138, 30)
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
end

return RecordBoardUiController
