--!strict
--[[
	Client UI & Overhead Indicators for Island NPC Quests:
	- Reactive overhead BillboardGui ("QuestIndicator") above Quest NPCs (! available, ? in progress / ready).
	- Dark-frosted QuestDialogModal (380x324) opened via QuestNpcPrompt, auto-closing on Escape or > 16 studs.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local NpcQuestsConfig = require(Shared:WaitForChild("NpcQuestsConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))

export type NpcQuestUiRemotes = {
	AcceptNpcQuest: RemoteEvent,
	TurnInNpcQuest: RemoteEvent,
}

type IndicatorEntry = {
	npcId: string,
	model: Instance,
	billboard: BillboardGui,
	badge: Frame,
	stroke: UIStroke,
	label: TextLabel,
}

type PendingTurnInSummary = {
	npcId: string,
	quest: NpcQuestsConfig.QuestSpec,
	coinsEarned: number,
	xpEarned: number,
}

local NpcQuestUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: NpcQuestUiRemotes

local modalFrame: Frame
local npcNameLabel: TextLabel
local npcSubtitleLabel: TextLabel
local rankAccentBar: Frame
local rankGreetingLabel: TextLabel
local questTitleLabel: TextLabel
local dialogueLabel: TextLabel
local progressCard: Frame
local progressCountLabel: TextLabel
local progressFill: Frame
local protectionNoteLabel: TextLabel
local rewardCoinsChip: TextLabel
local rewardXpChip: TextLabel
local actionButton: TextButton

local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0

local activeNpcId: string? = nil
local activeAnchorPos: Vector3? = nil
local currentButtonAction: ("Accept" | "TurnIn" | "ContinueTurnIn")? = nil
local currentQuestId: string? = nil
local pendingTurnInSummary: PendingTurnInSummary? = nil
local indicators: { [Instance]: IndicatorEntry } = {}
local initialized = false

-- Non-blocking hook for future voice line audio playback (never gates UI or quest flow).
local function tryPlayVoiceLine(_voiceLineId: string?)
end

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

local function createStroke(parent: Instance, color: Color3?, transparency: number?, thickness: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(130, 175, 210)
	s.Transparency = transparency or 0.72
	s.Thickness = thickness or 1
	s.Parent = parent
	return s
end

local function showToast(msg: string, isError: boolean)
	if not toastFrame or not toastLabel then
		return
	end
	toastLabel.Text = msg
	toastLabel.TextColor3 = if isError then Color3.fromRGB(255, 160, 150) else Color3.fromRGB(162, 240, 192)
	toastFrame.Visible = true
	toastExpiry = os.clock() + 3.2
end

local function refreshIndicators()
	local state = EconomyStateStore.GetState()
	for model, entry in pairs(indicators) do
		if not model.Parent then
			entry.billboard:Destroy()
			indicators[model] = nil
		else
			local status, quest = NpcQuestsConfig.GetNpcQuestState(
				entry.npcId,
				state.quests.activeQuestIds,
				state.quests.completedQuestIds
			)
			if status == "CompletedAll" or not quest then
				entry.billboard.Enabled = false
			elseif status == "Available" then
				entry.billboard.Enabled = true
				entry.label.Text = "!"
				entry.label.TextColor3 = Color3.fromRGB(255, 214, 88)
				entry.badge.BackgroundColor3 = Color3.fromRGB(34, 28, 16)
				entry.stroke.Color = Color3.fromRGB(255, 214, 88)
				entry.stroke.Transparency = 0.15
			else
				local bagCount = NpcQuestsConfig.CountMatchingFish(state.fish, quest)
				local ready = bagCount >= quest.RequiredCount
				entry.billboard.Enabled = true
				entry.label.Text = "?"
				if ready then
					entry.label.TextColor3 = Color3.fromRGB(108, 242, 158)
					entry.badge.BackgroundColor3 = Color3.fromRGB(18, 40, 28)
					entry.stroke.Color = Color3.fromRGB(108, 242, 158)
					entry.stroke.Transparency = 0.1
				else
					entry.label.TextColor3 = Color3.fromRGB(196, 210, 228)
					entry.badge.BackgroundColor3 = Color3.fromRGB(20, 26, 38)
					entry.stroke.Color = Color3.fromRGB(150, 175, 206)
					entry.stroke.Transparency = 0.35
				end
			end
		end
	end
end

local function refreshModal()
	if not modalFrame or not modalFrame.Visible or not activeNpcId then
		return
	end

	local npc = NpcQuestsConfig.GetNpc(activeNpcId)
	if not npc then
		modalFrame.Visible = false
		return
	end

	local state = EconomyStateStore.GetState()
	local rawLevelAttr = localPlayer:GetAttribute("LicenseLevel")
	local licenseLevel = if state.license and typeof(state.license.level) == "number"
		then state.license.level
		elseif typeof(rawLevelAttr) == "number" then rawLevelAttr
		else 1
	local greeting, rank = NpcQuestsConfig.GetNpcRankGreeting(npc.Id, licenseLevel)

	npcNameLabel.Text = npc.DisplayName
	npcSubtitleLabel.Text = string.format("%s • %s", npc.RoleTitle, npc.IslandName)
	rankGreetingLabel.Text = greeting
	rankAccentBar.BackgroundColor3 = rank.Color

	local status, quest = NpcQuestsConfig.GetNpcQuestState(
		npc.Id,
		state.quests.activeQuestIds,
		state.quests.completedQuestIds
	)

	if pendingTurnInSummary ~= nil and pendingTurnInSummary.npcId == npc.Id then
		local turnInQuest = pendingTurnInSummary.quest
		currentButtonAction = "ContinueTurnIn"
		currentQuestId = nil
		questTitleLabel.Text = string.format("Completed: %s", turnInQuest.Title)
		questTitleLabel.TextColor3 = Color3.fromRGB(142, 232, 180)
		dialogueLabel.Size = UDim2.new(1, -36, 0, 108)
		dialogueLabel.Text = turnInQuest.TurnInDialogue
		progressCard.Visible = false
		rewardCoinsChip.Visible = true
		rewardXpChip.Visible = true
		rewardCoinsChip.Text = string.format("+%s C", formatNumber(pendingTurnInSummary.coinsEarned))
		rewardXpChip.Text = string.format("+%d XP", pendingTurnInSummary.xpEarned)
		actionButton.Text = if status == "CompletedAll" then "Continue" else "Next Quest"
		actionButton.BackgroundColor3 = Color3.fromRGB(52, 132, 214)
		actionButton.TextColor3 = Color3.fromRGB(246, 250, 255)
		actionButton.AutoButtonColor = true
		return
	end

	if status == "CompletedAll" or not quest then
		currentButtonAction = nil
		currentQuestId = nil
		questTitleLabel.Text = "All Quests Complete!"
		questTitleLabel.TextColor3 = Color3.fromRGB(142, 232, 180)
		dialogueLabel.Size = UDim2.new(1, -36, 0, 108)
		dialogueLabel.Text = npc.CompletedDialogue
		progressCard.Visible = false
		rewardCoinsChip.Visible = false
		rewardXpChip.Visible = false
		actionButton.Text = "Done"
		actionButton.BackgroundColor3 = Color3.fromRGB(48, 62, 80)
		actionButton.TextColor3 = Color3.fromRGB(214, 226, 242)
		actionButton.AutoButtonColor = true
		return
	end

	local questIdx = table.find(npc.QuestIds, quest.Id) or 1
	currentQuestId = quest.Id
	questTitleLabel.Text = string.format("%s  (%d/%d)", quest.Title, questIdx, #npc.QuestIds)
	questTitleLabel.TextColor3 = Color3.fromRGB(255, 220, 134)
	dialogueLabel.Size = UDim2.new(1, -36, 0, 48)
	dialogueLabel.Text = quest.Dialogue

	progressCard.Visible = true
	rewardCoinsChip.Visible = true
	rewardXpChip.Visible = true
	rewardCoinsChip.Text = string.format("+%s C", formatNumber(quest.RewardCoins))
	rewardXpChip.Text = string.format("+%d XP", quest.RewardXp)

	local bagCount = NpcQuestsConfig.CountMatchingFish(state.fish, quest)
	local ratio = math.clamp(bagCount / math.max(1, quest.RequiredCount), 0, 1)
	local ready = bagCount >= quest.RequiredCount

	progressCountLabel.Text = string.format("%s in Bag: %d / %d", quest.ObjectiveLabel, bagCount, quest.RequiredCount)
	progressFill.Size = UDim2.new(ratio, 0, 1, 0)
	progressFill.BackgroundColor3 = if ready then Color3.fromRGB(98, 222, 148) else Color3.fromRGB(96, 174, 238)

	if quest.RequireMutated then
		protectionNoteLabel.Text = "Requires any mutated match (lowest-value match used first)"
	else
		protectionNoteLabel.Text = "Unmutated & lowest-value matches used first"
	end

	if status == "Available" then
		currentButtonAction = "Accept"
		actionButton.Text = "Accept Quest"
		actionButton.BackgroundColor3 = Color3.fromRGB(52, 132, 214)
		actionButton.TextColor3 = Color3.fromRGB(246, 250, 255)
		actionButton.AutoButtonColor = true
	elseif ready then
		currentButtonAction = "TurnIn"
		actionButton.Text = "Turn In"
		actionButton.BackgroundColor3 = Color3.fromRGB(48, 168, 108)
		actionButton.TextColor3 = Color3.fromRGB(246, 255, 248)
		actionButton.AutoButtonColor = true
	else
		currentButtonAction = nil
		local remaining = math.max(1, quest.RequiredCount - bagCount)
		actionButton.Text = string.format("Need %d more %s", remaining, quest.ObjectiveLabel)
		actionButton.BackgroundColor3 = Color3.fromRGB(46, 56, 74)
		actionButton.TextColor3 = Color3.fromRGB(168, 184, 206)
		actionButton.AutoButtonColor = false
	end
end

local function closeModal()
	if modalFrame then
		modalFrame.Visible = false
	end
	activeNpcId = nil
	activeAnchorPos = nil
	currentButtonAction = nil
	currentQuestId = nil
	pendingTurnInSummary = nil
end

local pendingAttach: { [Instance]: boolean } = {}

local function attachIndicatorToNpc(inst: Instance)
	if indicators[inst] or pendingAttach[inst] then
		return
	end
	local npcIdAttr = inst:GetAttribute("QuestNpcId")
	local npcId = if typeof(npcIdAttr) == "string" then npcIdAttr else inst.Name
	if not NpcQuestsConfig.GetNpc(npcId) then
		return
	end

	pendingAttach[inst] = true
	task.spawn(function()
		local head = inst:FindFirstChild("Head") or inst:WaitForChild("Head", 10)
		pendingAttach[inst] = nil
		if not inst.Parent or indicators[inst] then
			return
		end

		local adornee: BasePart? = nil
		if head and head:IsA("BasePart") then
			adornee = head
		elseif inst:IsA("Model") and inst.PrimaryPart then
			adornee = inst.PrimaryPart
		else
			adornee = inst:FindFirstChildWhichIsA("BasePart", true)
		end
		if not adornee then
			return
		end

		local existing = adornee:FindFirstChild("QuestIndicator")
		if existing then
			existing:Destroy()
		end

		local billboard = Instance.new("BillboardGui")
		billboard.Name = "QuestIndicator"
		billboard.Size = UDim2.fromOffset(40, 40)
		billboard.StudsOffset = Vector3.new(0, 2.75, 0)
		billboard.MaxDistance = 90
		billboard.AlwaysOnTop = false
		billboard.Enabled = true
		billboard.Adornee = adornee
		billboard.Parent = adornee

		local badge = Instance.new("Frame")
		badge.Name = "Badge"
		badge.AnchorPoint = Vector2.new(0.5, 0.5)
		badge.Position = UDim2.fromScale(0.5, 0.5)
		badge.Size = UDim2.fromOffset(32, 32)
		badge.BackgroundColor3 = Color3.fromRGB(34, 28, 16)
		badge.BackgroundTransparency = 0.12
		badge.Parent = billboard
		createCorner(badge, UDim.new(1, 0))
		local stroke = createStroke(badge, Color3.fromRGB(255, 214, 88), 0.15, 2)

		local lbl = Instance.new("TextLabel")
		lbl.Name = "Symbol"
		lbl.Size = UDim2.fromScale(1, 1)
		lbl.BackgroundTransparency = 1
		lbl.Font = Enum.Font.GothamBlack
		lbl.TextSize = 20
		lbl.Text = "!"
		lbl.TextColor3 = Color3.fromRGB(255, 214, 88)
		lbl.Parent = badge

		indicators[inst] = {
			npcId = npcId,
			model = inst,
			billboard = billboard,
			badge = badge,
			stroke = stroke,
			label = lbl,
		}
		refreshIndicators()
	end)
end

local function scanQuestNpcs()
	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.QUEST_NPC_TAG)) do
		attachIndicatorToNpc(tagged)
	end
	for _, islandName in ipairs({ "SunnyIsland", "LanternHarbor" }) do
		local island = workspace:FindFirstChild(islandName)
		local folder = island and island:FindFirstChild("QuestNpcs")
		if folder then
			for _, child in ipairs(folder:GetChildren()) do
				attachIndicatorToNpc(child)
			end
		end
	end
end

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("NpcQuestHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "NpcQuestHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 25
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	modalFrame = Instance.new("Frame")
	modalFrame.Name = "QuestDialogModal"
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.5)
	modalFrame.Size = UDim2.fromOffset(380, 324)
	modalFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	modalFrame.BackgroundTransparency = 0.08
	modalFrame.Visible = false
	modalFrame.Parent = screenGui
	createCorner(modalFrame, UDim.new(0, 14))
	createStroke(modalFrame, Color3.fromRGB(130, 175, 210), 0.55, 1)

	npcNameLabel = Instance.new("TextLabel")
	npcNameLabel.Name = "NpcNameLabel"
	npcNameLabel.Position = UDim2.fromOffset(18, 14)
	npcNameLabel.Size = UDim2.new(1, -64, 0, 22)
	npcNameLabel.BackgroundTransparency = 1
	npcNameLabel.Font = Enum.Font.GothamBold
	npcNameLabel.TextSize = 18
	npcNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	npcNameLabel.TextColor3 = Color3.fromRGB(242, 246, 255)
	npcNameLabel.Text = "Barnaby"
	npcNameLabel.Parent = modalFrame

	npcSubtitleLabel = Instance.new("TextLabel")
	npcSubtitleLabel.Name = "NpcSubtitleLabel"
	npcSubtitleLabel.Position = UDim2.fromOffset(18, 36)
	npcSubtitleLabel.Size = UDim2.new(1, -64, 0, 16)
	npcSubtitleLabel.BackgroundTransparency = 1
	npcSubtitleLabel.Font = Enum.Font.GothamMedium
	npcSubtitleLabel.TextSize = 11
	npcSubtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	npcSubtitleLabel.TextColor3 = Color3.fromRGB(150, 180, 212)
	npcSubtitleLabel.Text = "Sunny Island Angler • Sunny Island"
	npcSubtitleLabel.Parent = modalFrame

	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -10, 0, 8)
	closeBtn.Size = UDim2.fromOffset(44, 44)
	closeBtn.BackgroundColor3 = Color3.fromRGB(34, 44, 60)
	closeBtn.Font = Enum.Font.GothamBold
	closeBtn.TextSize = 16
	closeBtn.TextColor3 = Color3.fromRGB(220, 232, 248)
	closeBtn.Text = "×"
	closeBtn.ZIndex = 10
	closeBtn.Parent = modalFrame
	createCorner(closeBtn, UDim.new(0, 8))
	closeBtn.Activated:Connect(closeModal)
	ModalInput.Register(modalFrame, closeModal, closeBtn, true)

	local rankGreetingCard = Instance.new("Frame")
	rankGreetingCard.Name = "RankGreetingCard"
	rankGreetingCard.Position = UDim2.fromOffset(18, 56)
	rankGreetingCard.Size = UDim2.new(1, -36, 0, 44)
	rankGreetingCard.BackgroundColor3 = Color3.fromRGB(26, 35, 48)
	rankGreetingCard.BackgroundTransparency = 0.15
	rankGreetingCard.Parent = modalFrame
	createCorner(rankGreetingCard, UDim.new(0, 8))
	createStroke(rankGreetingCard, Color3.fromRGB(120, 160, 195), 0.72, 1)

	rankAccentBar = Instance.new("Frame")
	rankAccentBar.Name = "RankAccentBar"
	rankAccentBar.Position = UDim2.fromOffset(6, 5)
	rankAccentBar.Size = UDim2.new(0, 3, 1, -10)
	rankAccentBar.BackgroundColor3 = Color3.fromRGB(165, 205, 238)
	rankAccentBar.BorderSizePixel = 0
	rankAccentBar.Parent = rankGreetingCard
	createCorner(rankAccentBar, UDim.new(1, 0))

	rankGreetingLabel = Instance.new("TextLabel")
	rankGreetingLabel.Name = "RankGreetingLabel"
	rankGreetingLabel.Position = UDim2.fromOffset(16, 4)
	rankGreetingLabel.Size = UDim2.new(1, -24, 1, -8)
	rankGreetingLabel.BackgroundTransparency = 1
	rankGreetingLabel.Font = Enum.Font.GothamMedium
	rankGreetingLabel.TextSize = 11
	rankGreetingLabel.TextWrapped = true
	rankGreetingLabel.TextTruncate = Enum.TextTruncate.AtEnd
	rankGreetingLabel.TextXAlignment = Enum.TextXAlignment.Left
	rankGreetingLabel.TextYAlignment = Enum.TextYAlignment.Center
	rankGreetingLabel.TextColor3 = Color3.fromRGB(238, 226, 194)
	rankGreetingLabel.Text = ""
	rankGreetingLabel.Parent = rankGreetingCard

	questTitleLabel = Instance.new("TextLabel")
	questTitleLabel.Name = "QuestTitleLabel"
	questTitleLabel.Position = UDim2.fromOffset(18, 108)
	questTitleLabel.Size = UDim2.new(1, -36, 0, 20)
	questTitleLabel.BackgroundTransparency = 1
	questTitleLabel.Font = Enum.Font.GothamBold
	questTitleLabel.TextSize = 14
	questTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	questTitleLabel.TextColor3 = Color3.fromRGB(255, 220, 134)
	questTitleLabel.Text = "First Haul on the Cove"
	questTitleLabel.Parent = modalFrame

	dialogueLabel = Instance.new("TextLabel")
	dialogueLabel.Name = "DialogueLabel"
	dialogueLabel.Position = UDim2.fromOffset(18, 130)
	dialogueLabel.Size = UDim2.new(1, -36, 0, 48)
	dialogueLabel.BackgroundTransparency = 1
	dialogueLabel.Font = Enum.Font.Gotham
	dialogueLabel.TextSize = 12
	dialogueLabel.TextXAlignment = Enum.TextXAlignment.Left
	dialogueLabel.TextYAlignment = Enum.TextYAlignment.Top
	dialogueLabel.TextWrapped = true
	dialogueLabel.TextColor3 = Color3.fromRGB(218, 228, 244)
	dialogueLabel.Text = ""
	dialogueLabel.Parent = modalFrame

	progressCard = Instance.new("Frame")
	progressCard.Name = "ProgressCard"
	progressCard.Position = UDim2.fromOffset(18, 184)
	progressCard.Size = UDim2.new(1, -36, 0, 62)
	progressCard.BackgroundColor3 = Color3.fromRGB(24, 32, 46)
	progressCard.Parent = modalFrame
	createCorner(progressCard, UDim.new(0, 10))
	createStroke(progressCard, Color3.fromRGB(90, 128, 168), 0.72, 1)

	progressCountLabel = Instance.new("TextLabel")
	progressCountLabel.Name = "ProgressCountLabel"
	progressCountLabel.Position = UDim2.fromOffset(12, 8)
	progressCountLabel.Size = UDim2.new(1, -24, 0, 18)
	progressCountLabel.BackgroundTransparency = 1
	progressCountLabel.Font = Enum.Font.GothamBold
	progressCountLabel.TextSize = 12
	progressCountLabel.TextXAlignment = Enum.TextXAlignment.Left
	progressCountLabel.TextColor3 = Color3.fromRGB(234, 242, 255)
	progressCountLabel.Text = "Perch in Bag: 0 / 3"
	progressCountLabel.Parent = progressCard

	local track = Instance.new("Frame")
	track.Name = "ProgressTrack"
	track.Position = UDim2.fromOffset(12, 30)
	track.Size = UDim2.new(1, -24, 0, 6)
	track.BackgroundColor3 = Color3.fromRGB(38, 48, 66)
	track.BorderSizePixel = 0
	track.Parent = progressCard
	createCorner(track, UDim.new(1, 0))

	progressFill = Instance.new("Frame")
	progressFill.Name = "ProgressFill"
	progressFill.Size = UDim2.new(0, 0, 1, 0)
	progressFill.BackgroundColor3 = Color3.fromRGB(96, 174, 238)
	progressFill.BorderSizePixel = 0
	progressFill.Parent = track
	createCorner(progressFill, UDim.new(1, 0))

	protectionNoteLabel = Instance.new("TextLabel")
	protectionNoteLabel.Name = "ProtectionNoteLabel"
	protectionNoteLabel.Position = UDim2.fromOffset(12, 40)
	protectionNoteLabel.Size = UDim2.new(1, -24, 0, 16)
	protectionNoteLabel.BackgroundTransparency = 1
	protectionNoteLabel.Font = Enum.Font.GothamMedium
	protectionNoteLabel.TextSize = 10
	protectionNoteLabel.TextXAlignment = Enum.TextXAlignment.Left
	protectionNoteLabel.TextColor3 = Color3.fromRGB(154, 176, 204)
	protectionNoteLabel.Text = "Unmutated & lowest-value matches used first"
	protectionNoteLabel.Parent = progressCard

	rewardCoinsChip = Instance.new("TextLabel")
	rewardCoinsChip.Name = "RewardCoinsChip"
	rewardCoinsChip.AnchorPoint = Vector2.new(0, 1)
	rewardCoinsChip.Position = UDim2.new(0, 18, 1, -18)
	rewardCoinsChip.Size = UDim2.fromOffset(106, 32)
	rewardCoinsChip.BackgroundColor3 = Color3.fromRGB(34, 42, 32)
	rewardCoinsChip.Font = Enum.Font.GothamBold
	rewardCoinsChip.TextSize = 12
	rewardCoinsChip.TextColor3 = Color3.fromRGB(255, 218, 102)
	rewardCoinsChip.Text = "+650 C"
	rewardCoinsChip.Parent = modalFrame
	createCorner(rewardCoinsChip, UDim.new(0, 8))

	rewardXpChip = Instance.new("TextLabel")
	rewardXpChip.Name = "RewardXpChip"
	rewardXpChip.AnchorPoint = Vector2.new(0, 1)
	rewardXpChip.Position = UDim2.new(0, 130, 1, -18)
	rewardXpChip.Size = UDim2.fromOffset(66, 32)
	rewardXpChip.BackgroundColor3 = Color3.fromRGB(28, 38, 56)
	rewardXpChip.Font = Enum.Font.GothamBold
	rewardXpChip.TextSize = 12
	rewardXpChip.TextColor3 = Color3.fromRGB(132, 208, 255)
	rewardXpChip.Text = "+45 XP"
	rewardXpChip.Parent = modalFrame
	createCorner(rewardXpChip, UDim.new(0, 8))

	actionButton = Instance.new("TextButton")
	actionButton.Name = "ActionButton"
	actionButton.AnchorPoint = Vector2.new(1, 1)
	actionButton.Position = UDim2.new(1, -18, 1, -18)
	actionButton.Size = UDim2.fromOffset(158, 36)
	actionButton.BackgroundColor3 = Color3.fromRGB(52, 132, 214)
	actionButton.Font = Enum.Font.GothamBold
	actionButton.TextSize = 13
	actionButton.TextColor3 = Color3.fromRGB(246, 250, 255)
	actionButton.Text = "Accept Quest"
	actionButton.Parent = modalFrame
	createCorner(actionButton, UDim.new(0, 10))

	actionButton.MouseButton1Click:Connect(function()
		if currentButtonAction == "ContinueTurnIn" then
			pendingTurnInSummary = nil
			refreshModal()
			if modalFrame.Visible and activeNpcId then
				local state = EconomyStateStore.GetState()
				local npc = NpcQuestsConfig.GetNpc(activeNpcId)
				if npc then
					local status, nextQuest = NpcQuestsConfig.GetNpcQuestState(
						npc.Id,
						state.quests.activeQuestIds,
						state.quests.completedQuestIds
					)
					if status == "CompletedAll" or not nextQuest then
						tryPlayVoiceLine(npc.CompletedVoiceLineId)
					else
						tryPlayVoiceLine(nextQuest.PromptVoiceLineId)
					end
				end
			end
			return
		end
		if not currentQuestId or not currentButtonAction then
			if actionButton.Text == "Done" then
				closeModal()
			end
			return
		end
		if currentButtonAction == "Accept" then
			remotes.AcceptNpcQuest:FireServer({ questId = currentQuestId })
		elseif currentButtonAction == "TurnIn" then
			remotes.TurnInNpcQuest:FireServer({ questId = currentQuestId })
		end
	end)

	toastFrame = Instance.new("Frame")
	toastFrame.Name = "QuestToast"
	toastFrame.AnchorPoint = Vector2.new(0.5, 0)
	toastFrame.Position = UDim2.new(0.5, 0, 0, 72)
	toastFrame.Size = UDim2.fromOffset(360, 38)
	toastFrame.BackgroundColor3 = Color3.fromRGB(18, 26, 36)
	toastFrame.BackgroundTransparency = 0.08
	toastFrame.Visible = false
	toastFrame.Parent = screenGui
	createCorner(toastFrame, UDim.new(0, 12))
	createStroke(toastFrame, Color3.fromRGB(120, 210, 170), 0.45, 1)

	toastLabel = Instance.new("TextLabel")
	toastLabel.Name = "ToastLabel"
	toastLabel.Size = UDim2.fromScale(1, 1)
	toastLabel.BackgroundTransparency = 1
	toastLabel.Font = Enum.Font.GothamBold
	toastLabel.TextSize = 13
	toastLabel.TextColor3 = Color3.fromRGB(162, 240, 192)
	toastLabel.Text = ""
	toastLabel.Parent = toastFrame
end

function NpcQuestUiController.OpenNpcDialog(npcId: string, anchorPos: Vector3)
	local npc = NpcQuestsConfig.GetNpc(npcId)
	if not npc then
		return
	end
	activeNpcId = npcId
	activeAnchorPos = anchorPos
	pendingTurnInSummary = nil
	modalFrame.Visible = true
	refreshModal()

	local state = EconomyStateStore.GetState()
	local status, quest = NpcQuestsConfig.GetNpcQuestState(
		npc.Id,
		state.quests.activeQuestIds,
		state.quests.completedQuestIds
	)
	if status == "CompletedAll" or not quest then
		tryPlayVoiceLine(npc.CompletedVoiceLineId)
	else
		tryPlayVoiceLine(quest.PromptVoiceLineId)
	end
end

function NpcQuestUiController.Init(questRemotes: NpcQuestUiRemotes)
	if initialized then
		return
	end
	initialized = true
	remotes = questRemotes

	buildGui()
	scanQuestNpcs()

	CollectionService:GetInstanceAddedSignal(EconomyConstants.QUEST_NPC_TAG):Connect(attachIndicatorToNpc)

	EconomyStateStore.Subscribe(function()
		scanQuestNpcs()
		refreshIndicators()
		refreshModal()
	end)

	EconomyStateStore.OnNpcQuestActionResult(function(res: EconomyStateStore.NpcQuestActionResultPayload)
		local qSpec = NpcQuestsConfig.GetQuest(res.questId)
		local qTitle = if qSpec then qSpec.Title else res.questId
		if res.ok then
			if res.action == "Accept" then
				showToast(string.format("Quest Accepted: %s", qTitle), false)
			elseif res.action == "TurnIn" then
				local coinsEarned = res.coinsEarned or 0
				local xpEarned = res.xpEarned or 0
				if qSpec and modalFrame and modalFrame.Visible and activeNpcId == qSpec.NpcId then
					pendingTurnInSummary = {
						npcId = qSpec.NpcId,
						quest = qSpec,
						coinsEarned = coinsEarned,
						xpEarned = xpEarned,
					}
					tryPlayVoiceLine(qSpec.TurnInVoiceLineId)
				end
				showToast(
					string.format(
						"Completed %s! +%s C • +%d XP",
						qTitle,
						formatNumber(coinsEarned),
						xpEarned
					),
					false
				)
			end
			refreshModal()
			refreshIndicators()
		else
			if res.errorCode == "TOO_FAR" then
				showToast("Move closer to the NPC first!", true)
				closeModal()
			elseif res.errorCode == "MISSING_FISH" then
				showToast("You don't have the required fish in your bag yet.", true)
			elseif res.errorCode then
				showToast("Quest action unavailable: " .. tostring(res.errorCode), true)
			end
		end
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Escape and modalFrame and modalFrame.Visible then
			if modalFrame then ModalInput.CloseIfActive(modalFrame, closeModal) end
		end
	end)

	RunService.Heartbeat:Connect(function()
		if toastFrame and toastFrame.Visible and os.clock() >= toastExpiry then
			toastFrame.Visible = false
		end
		if modalFrame and modalFrame.Visible and activeAnchorPos then
			local char = localPlayer.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp or not hrp:IsA("BasePart") then
				closeModal()
				return
			end
			if (hrp.Position - activeAnchorPos).Magnitude > EconomyConstants.QUEST_PROXIMITY_STUDS then
				closeModal()
			end
		end
	end)
end

return NpcQuestUiController
