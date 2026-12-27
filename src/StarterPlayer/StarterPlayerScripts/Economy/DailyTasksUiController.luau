--!strict
--[[
	Client UI for Daily Tasks:
	- Top-right frosted HUD pill ("Tasks • X/3", shortcut T) with unclaimed indicator dot.
	- Frosted DailyTasksModal with live UTC reset countdown, 3 task cards with progress bars,
	  All-3 Daily Bonus card, Claim / Claim All buttons, and toast feedback.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DailyTasksConfig = require(Shared:WaitForChild("DailyTasksConfig"))
local WeeklyTasksConfig = require(Shared:WaitForChild("WeeklyTasksConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))
local Art = require(script.Parent.Parent:WaitForChild("HarborIllustration"))
local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local NauticalUi = require(script.Parent.Parent:WaitForChild("NauticalUi"))
local Glyphs = require(script.Parent.Parent:WaitForChild("HudGlyphs"))

export type DailyTasksRemotes = {
	ClaimDailyTaskReward: RemoteEvent,
	ClaimWeeklyTaskReward: RemoteEvent,
}

local ERROR_MESSAGES: { [string]: string } = {
	NOT_COMPLETED = "Complete this task first",
	ALREADY_CLAIMED = "Already claimed",
	INVALID_TARGET = "Invalid task target",
	NOTHING_TO_CLAIM = "No completed rewards to claim",
}

local DailyTasksUiController = {}

local localPlayer = Players.LocalPlayer
local remotes: DailyTasksRemotes

local pillTextLabel: TextLabel
local pillNotifyDot: Frame
local toastFrame: Frame
local toastLabel: TextLabel
local toastExpiry = 0

local modalFrame: Frame
local modalTitleLabel: TextLabel
local dailyTabBtn: TextButton
local weeklyTabBtn: TextButton
local activeTab: "Daily" | "Weekly" = "Daily"
local resetTimerLabel: TextLabel
local claimAllBtn: TextButton
local tasksListFrame: ScrollingFrame
local bonusCardFrame: Frame
local bonusTitleLabel: TextLabel
local bonusStatusLabel: TextLabel
local bonusClaimBtn: TextButton

local lastTimerSec = -1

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

local function showToast(msg: string, bgColor: Color3)
	if not toastFrame or not toastLabel then
		return
	end
	toastLabel.Text = msg
	toastFrame.BackgroundColor3 = bgColor
	toastFrame.Visible = true
	toastExpiry = os.clock() + 3.0
end

local function computeTasksSummary(
	tasksList: { EconomyStateStore.DailyTaskClientEntry },
	bonusClaimed: boolean,
	reqCount: number,
	getSpec: (string) -> { Target: number }?
): (number, number, boolean)
	local completedCount = 0
	local claimableCount = 0
	local total = #tasksList

	for _, entry in ipairs(tasksList) do
		local spec = getSpec(entry.id)
		if spec and entry.progress >= spec.Target then
			completedCount += 1
			if not entry.claimed then
				claimableCount += 1
			end
		end
	end

	local allCompleted = total >= reqCount and completedCount >= total
	if allCompleted and not bonusClaimed then
		claimableCount += 1
	end

	return completedCount, claimableCount, allCompleted
end

local function updateResetCountdown()
	if not modalFrame or not modalFrame.Visible or not resetTimerLabel then
		return
	end
	local state = EconomyStateStore.GetState()
	local nowUnix = math.floor(workspace:GetServerTimeNow())
	if nowUnix == lastTimerSec then
		return
	end
	lastTimerSec = nowUnix
	local targetReset = if activeTab == "Weekly" then state.weeklyTasks.resetAtUnix else state.dailyTasks.resetAtUnix
	local remaining = math.max(0, targetReset - nowUnix)
	local days = math.floor(remaining / 86400)
	local hrs = math.floor((remaining % 86400) / 3600)
	local mins = math.floor((remaining % 3600) / 60)
	local secs = remaining % 60
	if activeTab == "Weekly" and days > 0 then
		resetTimerLabel.Text = string.format("Resets in %dd %02d:%02d", days, hrs, mins)
	else
		resetTimerLabel.Text = string.format("Resets in %02d:%02d:%02d", hrs, mins, secs)
	end
end

local function refreshAll()
	local state = EconomyStateStore.GetState()
	local dt = state.dailyTasks
	local wt = state.weeklyTasks
	local dailyCompleted, dailyClaimable, dailyAllDone = computeTasksSummary(
		dt.tasks,
		dt.bonusClaimed,
		DailyTasksConfig.DAILY_TASK_COUNT,
		DailyTasksConfig.Get :: any
	)
	local weeklyCompleted, weeklyClaimable, weeklyAllDone = computeTasksSummary(
		wt.tasks,
		wt.bonusClaimed,
		WeeklyTasksConfig.WEEKLY_TASK_COUNT,
		WeeklyTasksConfig.Get :: any
	)

	if pillTextLabel then
		pillTextLabel.Text = string.format("Tasks • %d/%d", dailyCompleted, math.max(DailyTasksConfig.DAILY_TASK_COUNT, #dt.tasks))
	end
	if pillNotifyDot then
		pillNotifyDot.Visible = (dailyClaimable + weeklyClaimable) > 0
	end

	if not modalFrame or not modalFrame.Visible then
		return
	end

	local isWeekly = activeTab == "Weekly"
	dailyTabBtn.BackgroundColor3 = if not isWeekly then Harbor.Edge else Harbor.Raised
	weeklyTabBtn.BackgroundColor3 = if isWeekly then Harbor.Edge else Harbor.Raised

	lastTimerSec = -1
	updateResetCountdown()

	local activeClaimable = if isWeekly then weeklyClaimable else dailyClaimable
	local activeCompleted = if isWeekly then weeklyCompleted else dailyCompleted
	local activeAllDone = if isWeekly then weeklyAllDone else dailyAllDone
	local activeBonusClaimed = if isWeekly then wt.bonusClaimed else dt.bonusClaimed
	local activeEntries = if isWeekly then wt.tasks else dt.tasks
	local claimRemote = if isWeekly then remotes.ClaimWeeklyTaskReward else remotes.ClaimDailyTaskReward

	claimAllBtn.Visible = activeClaimable > 0
	local tabBar = dailyTabBtn.Parent
	if tabBar and tabBar:IsA("Frame") then
		tabBar.Size = UDim2.new(1, if claimAllBtn.Visible then -118 else -26, 0, 44)
	end
	if activeClaimable > 0 then
		claimAllBtn.Text = string.format("Claim All (%d)", activeClaimable)
	end

	clearFrames(tasksListFrame)
	for i, entry in ipairs(activeEntries) do
		local spec: any = if isWeekly then WeeklyTasksConfig.Get(entry.id) else DailyTasksConfig.Get(entry.id)
		if spec then
			local done = entry.progress >= spec.Target
			local isClaimed = entry.claimed

			local card = Instance.new("Frame")
			card.Name = "TaskCard_" .. spec.Id
			card.LayoutOrder = i
			card.Size = UDim2.new(1, -5, 0, 64)
			card.BackgroundColor3 = Harbor.Raised
			card.BackgroundTransparency = 0.08
			card.Parent = tasksListFrame
			Glyphs.Tile(card, "HarborTasks", UDim2.fromOffset(7, 9), 24)
			createCorner(card, UDim.new(0, 12))
			createStroke(
				card,
				if isClaimed
					then Color3.fromRGB(95, 225, 165)
					elseif done then Color3.fromRGB(255, 208, 72)
					else Color3.fromRGB(115, 148, 182),
				if isClaimed or done then 0.35 else 0.78
			)

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Position = UDim2.fromOffset(40, 7)
			titleLbl.Size = UDim2.new(1, -158, 0, 18)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamBold
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.TextColor3 = Color3.fromRGB(240, 246, 255)
			titleLbl.Text = spec.Title
			titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
			titleLbl.Parent = card

			local rewardLbl = Instance.new("TextLabel")
			rewardLbl.Position = UDim2.fromOffset(40, 24)
			rewardLbl.Size = UDim2.new(1, -158, 0, 14)
			rewardLbl.BackgroundTransparency = 1
			rewardLbl.Font = Enum.Font.GothamMedium
			rewardLbl.TextSize = 11
			rewardLbl.TextXAlignment = Enum.TextXAlignment.Left
			rewardLbl.TextColor3 = Harbor.Muted
			rewardLbl.Text = string.format("%s / %s  •  +%s C  •  +%d XP", formatNumber(entry.progress), formatNumber(spec.Target), formatNumber(spec.RewardCoins), spec.RewardXp)
			rewardLbl.TextTruncate = Enum.TextTruncate.AtEnd
			rewardLbl.Parent = card

			local barTrack = Instance.new("Frame")
			barTrack.Position = UDim2.fromOffset(40, 45)
			barTrack.Size = UDim2.new(1, -158, 0, 5)
			barTrack.BackgroundColor3 = Color3.fromRGB(36, 46, 62)
			barTrack.BorderSizePixel = 0
			barTrack.Parent = card
			createCorner(barTrack, UDim.new(1, 0))

			local barFill = Instance.new("Frame")
			barFill.Size = UDim2.new(math.clamp(entry.progress / math.max(1, spec.Target), 0, 1), 0, 1, 0)
			barFill.BackgroundColor3 = if isClaimed
				then Color3.fromRGB(95, 225, 165)
				elseif done then Color3.fromRGB(255, 208, 72)
				else Harbor.Sea
			barFill.BorderSizePixel = 0
			barFill.Parent = barTrack
			createCorner(barFill, UDim.new(1, 0))

			local btn = Instance.new("TextButton")
			btn.AnchorPoint = Vector2.new(1, 0.5)
			btn.Position = UDim2.new(1, -12, 0.5, 0)
			btn.Size = UDim2.fromOffset(96, 44)
			btn.Font = Enum.Font.GothamBold
			btn.TextSize = 12
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.Parent = card
			createCorner(btn, UDim.new(0, 9))

			if isClaimed then
				btn.Text = "Claimed"
				btn.BackgroundColor3 = Color3.fromRGB(36, 134, 92)
				btn.AutoButtonColor = false
				btn.Active = false
			elseif done then
				btn.Text = "Claim"
				btn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
				btn.Activated:Connect(function()
					claimRemote:FireServer({
						claimType = "Task",
						targetId = spec.Id,
					})
				end)
			else
				btn.Text = "In Progress"
				btn.TextSize = 11
				btn.BackgroundColor3 = Color3.fromRGB(44, 54, 68)
				btn.TextColor3 = Color3.fromRGB(148, 162, 182)
				btn.AutoButtonColor = false
				btn.Active = false
			end
		end
	end

	-- 3/3 Bonus Card
	local bonusCoins = if isWeekly then WeeklyTasksConfig.WEEKLY_BONUS_COINS else DailyTasksConfig.DAILY_BONUS_COINS
	local bonusXp = if isWeekly then WeeklyTasksConfig.WEEKLY_BONUS_XP else DailyTasksConfig.DAILY_BONUS_XP
	bonusTitleLabel.Text = if isWeekly then "All 3 Weekly Tasks Bonus" else "All 3 Daily Tasks Bonus"
	bonusStatusLabel.Text = string.format(
		"Complete all 3 tasks (%d/3)  •  +%s C  •  +%d XP",
		activeCompleted,
		formatNumber(bonusCoins),
		bonusXp
	)
	if activeBonusClaimed then
		bonusClaimBtn.Text = "Claimed"
		bonusClaimBtn.BackgroundColor3 = Color3.fromRGB(36, 134, 92)
		bonusClaimBtn.TextColor3 = Color3.new(1, 1, 1)
		bonusClaimBtn.AutoButtonColor = false
		bonusClaimBtn.Active = false
	elseif activeAllDone then
		bonusClaimBtn.Text = "Claim Bonus"
		bonusClaimBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
		bonusClaimBtn.TextColor3 = Color3.new(1, 1, 1)
		bonusClaimBtn.AutoButtonColor = true
		bonusClaimBtn.Active = true
	else
		bonusClaimBtn.Text = "Locked"
		bonusClaimBtn.BackgroundColor3 = Color3.fromRGB(44, 54, 68)
		bonusClaimBtn.TextColor3 = Color3.fromRGB(148, 162, 182)
		bonusClaimBtn.AutoButtonColor = false
		bonusClaimBtn.Active = false
	end
end

local function closeModal()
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

local function buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("DailyTasksHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "DailyTasksHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 25
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Top-Right Daily Tasks Pill cleanly beside FishBookPill (-200) and CoinPill (-18)
	local pillBtn = Instance.new("TextButton")
	pillBtn.Name = "DailyTasksPill"
	pillBtn.AnchorPoint = Vector2.new(1, 0)
	pillBtn.Position = UDim2.new(1, -332, 0, 16)
	pillBtn.Size = UDim2.fromOffset(122, 36)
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
	pillTextLabel.Text = "Tasks • 0/3"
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
	toastFrame.Name = "DailyTaskToast"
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

	-- Main Daily / Weekly Tasks Modal
	modalFrame = Instance.new("Frame")
	modalFrame.Name = "DailyTasksModal"
	modalFrame:SetAttribute("HarborSignalStyled", true)
	modalFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	modalFrame.Position = UDim2.fromScale(0.5, 0.5)
	modalFrame.Size = UDim2.new(1, -24, 1, -12)
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(444, 430)
	bounds.Parent = modalFrame
	modalFrame.BackgroundColor3 = Harbor.Panel
	modalFrame.BackgroundTransparency = 0
	modalFrame.BorderSizePixel = 0
	modalFrame.Visible = false
	modalFrame.Parent = screenGui
	createCorner(modalFrame, UDim.new(0, 11))
	createStroke(modalFrame, Harbor.Edge, 0.35)

	modalTitleLabel = Instance.new("TextLabel")
	Glyphs.Tile(modalFrame, "HarborTasks", UDim2.fromOffset(13, 14), 29)
	modalTitleLabel.Position = UDim2.fromOffset(54, 12)
	modalTitleLabel.Size = UDim2.fromOffset(92, 24)
	modalTitleLabel.BackgroundTransparency = 1
	modalTitleLabel.FontFace = NauticalUi.Fonts.Strong
	modalTitleLabel.TextSize = 19
	modalTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	modalTitleLabel.TextColor3 = Harbor.Shell
	modalTitleLabel.Text = "Tasks"
	modalTitleLabel.Parent = modalFrame

	resetTimerLabel = Instance.new("TextLabel")
	resetTimerLabel.Name = "ResetTimerLabel"
	resetTimerLabel.Position = UDim2.fromOffset(54, 38)
	resetTimerLabel.Size = UDim2.fromOffset(146, 20)
	resetTimerLabel.BackgroundTransparency = 1
	resetTimerLabel.FontFace = NauticalUi.Fonts.Text
	resetTimerLabel.TextSize = 11
	resetTimerLabel.TextXAlignment = Enum.TextXAlignment.Left
	resetTimerLabel.TextColor3 = Harbor.Muted
	resetTimerLabel.Text = "Resets in 00:00:00"
	resetTimerLabel.Parent = modalFrame

	claimAllBtn = Instance.new("TextButton")
	claimAllBtn.Name = "ClaimAllButton"
	claimAllBtn.AnchorPoint = Vector2.new(1, 0)
	claimAllBtn.Position = UDim2.new(1, -13, 0, 61)
	claimAllBtn.Size = UDim2.fromOffset(90, 44)
	claimAllBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
	claimAllBtn.FontFace = NauticalUi.Fonts.Strong
	claimAllBtn.TextSize = 12
	claimAllBtn.TextColor3 = Harbor.Panel
	claimAllBtn.Text = "Claim All"
	claimAllBtn.Visible = false
	claimAllBtn.Parent = modalFrame
	createCorner(claimAllBtn, UDim.new(0, 7))
	claimAllBtn.Activated:Connect(function()
		local targetRemote = if activeTab == "Weekly" then remotes.ClaimWeeklyTaskReward else remotes.ClaimDailyTaskReward
		targetRemote:FireServer({ claimType = "All" })
	end)

	local closeBtn = Instance.new("TextButton")
	closeBtn.AnchorPoint = Vector2.new(1, 0)
	closeBtn.Position = UDim2.new(1, -13, 0, 9)
	closeBtn.Size = UDim2.fromOffset(63, 44)
	closeBtn.BackgroundColor3 = Harbor.Raised
	closeBtn.FontFace = NauticalUi.Fonts.Strong
	closeBtn.TextSize = 13
	closeBtn.TextColor3 = Harbor.Shell
	closeBtn.Text = "×"
	closeBtn.Parent = modalFrame
	createCorner(closeBtn, UDim.new(0, 7))
	closeBtn.Activated:Connect(closeModal)
	ModalInput.Register(modalFrame, closeModal, closeBtn, true)

	local tabsRow = Instance.new("Frame")
	tabsRow.Name = "TaskTabs"
	tabsRow.Position = UDim2.fromOffset(13, 61)
	tabsRow.Size = UDim2.new(1, -118, 0, 44)
	tabsRow.BackgroundTransparency = 1
	tabsRow.Parent = modalFrame

	local tabsLayout = Instance.new("UIListLayout")
	tabsLayout.FillDirection = Enum.FillDirection.Horizontal
	tabsLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabsLayout.Padding = UDim.new(0, 6)
	tabsLayout.Parent = tabsRow

	dailyTabBtn = Instance.new("TextButton")
	dailyTabBtn.Name = "DailyTab"
	dailyTabBtn.LayoutOrder = 1
	dailyTabBtn.Size = UDim2.new(0.5, -3, 1, 0)
	dailyTabBtn.BackgroundColor3 = Harbor.Edge
	dailyTabBtn.FontFace = NauticalUi.Fonts.Strong
	dailyTabBtn.TextSize = 12
	dailyTabBtn.TextColor3 = Color3.new(1, 1, 1)
	dailyTabBtn.Text = "Daily tasks"
	dailyTabBtn.Parent = tabsRow
	createCorner(dailyTabBtn, UDim.new(0, 7))

	weeklyTabBtn = Instance.new("TextButton")
	weeklyTabBtn.Name = "WeeklyTab"
	weeklyTabBtn.LayoutOrder = 2
	weeklyTabBtn.Size = UDim2.new(0.5, -3, 1, 0)
	weeklyTabBtn.BackgroundColor3 = Harbor.Raised
	weeklyTabBtn.FontFace = NauticalUi.Fonts.Strong
	weeklyTabBtn.TextSize = 12
	weeklyTabBtn.TextColor3 = Color3.new(1, 1, 1)
	weeklyTabBtn.Text = "Weekly tasks"
	weeklyTabBtn.Parent = tabsRow
	createCorner(weeklyTabBtn, UDim.new(0, 7))

	dailyTabBtn.Activated:Connect(function()
		activeTab = "Daily"
		tasksListFrame.CanvasPosition = Vector2.zero
		refreshAll()
	end)
	weeklyTabBtn.Activated:Connect(function()
		activeTab = "Weekly"
		tasksListFrame.CanvasPosition = Vector2.zero
		refreshAll()
	end)

	tasksListFrame = Instance.new("ScrollingFrame")
	tasksListFrame.BorderSizePixel = 0
	tasksListFrame.CanvasSize = UDim2.new()
	tasksListFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	tasksListFrame.ScrollingDirection = Enum.ScrollingDirection.Y
	tasksListFrame.ScrollBarThickness = 3
	tasksListFrame.Name = "TasksList"
	tasksListFrame.Position = UDim2.fromOffset(13, 112)
	tasksListFrame.Size = UDim2.new(1, -26, 1, -188)
	tasksListFrame.BackgroundTransparency = 1
	tasksListFrame.Parent = modalFrame

	local listLayout = Instance.new("UIListLayout")
	listLayout.Padding = UDim.new(0, 7)
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Parent = tasksListFrame

	-- All 3 Completed Bonus Footer Card
	bonusCardFrame = Instance.new("Frame")
	bonusCardFrame.Name = "DailyBonusCard"
	bonusCardFrame.AnchorPoint = Vector2.new(0.5, 1)
	bonusCardFrame.Position = UDim2.new(0.5, 0, 1, -10)
	bonusCardFrame.Size = UDim2.new(1, -26, 0, 56)
	bonusCardFrame.BackgroundColor3 = Harbor.Raised
	bonusCardFrame.BackgroundTransparency = 0.08
	bonusCardFrame.Parent = modalFrame
	createCorner(bonusCardFrame, UDim.new(0, 12))
	createStroke(bonusCardFrame, Color3.fromRGB(255, 208, 72), 0.55)

	bonusTitleLabel = Instance.new("TextLabel")
	bonusTitleLabel.Position = UDim2.fromOffset(14, 7)
	bonusTitleLabel.Size = UDim2.new(1, -138, 0, 20)
	bonusTitleLabel.BackgroundTransparency = 1
	bonusTitleLabel.FontFace = NauticalUi.Fonts.Strong
	bonusTitleLabel.TextSize = 14
	bonusTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	bonusTitleLabel.TextColor3 = Harbor.Shell
	bonusTitleLabel.Text = "All 3 Daily Tasks Bonus"
	bonusTitleLabel.Parent = bonusCardFrame

	bonusStatusLabel = Instance.new("TextLabel")
	bonusStatusLabel.Position = UDim2.fromOffset(14, 29)
	bonusStatusLabel.Size = UDim2.new(1, -138, 0, 18)
	bonusStatusLabel.BackgroundTransparency = 1
	bonusStatusLabel.FontFace = NauticalUi.Fonts.Text
	bonusStatusLabel.TextSize = 11
	bonusStatusLabel.TextXAlignment = Enum.TextXAlignment.Left
	bonusStatusLabel.TextColor3 = Harbor.Muted
	bonusStatusLabel.Text = "Complete all 3 tasks (0/3)  •  +1,200 C  •  +90 XP"
	bonusStatusLabel.TextTruncate = Enum.TextTruncate.AtEnd
	bonusStatusLabel.Parent = bonusCardFrame

	bonusClaimBtn = Instance.new("TextButton")
	bonusClaimBtn.Name = "BonusClaimButton"
	bonusClaimBtn.AnchorPoint = Vector2.new(1, 0.5)
	bonusClaimBtn.Position = UDim2.new(1, -12, 0.5, 0)
	bonusClaimBtn.Size = UDim2.fromOffset(102, 44)
	bonusClaimBtn.BackgroundColor3 = Color3.fromRGB(44, 54, 68)
	bonusClaimBtn.FontFace = NauticalUi.Fonts.Strong
	bonusClaimBtn.TextSize = 12
	bonusClaimBtn.TextColor3 = Color3.fromRGB(148, 162, 182)
	bonusClaimBtn.Text = "Locked"
	bonusClaimBtn.Parent = bonusCardFrame
	createCorner(bonusClaimBtn, UDim.new(0, 10))
	bonusClaimBtn.Activated:Connect(function()
		local targetRemote = if activeTab == "Weekly" then remotes.ClaimWeeklyTaskReward else remotes.ClaimDailyTaskReward
		targetRemote:FireServer({ claimType = "Bonus" })
	end)
end

function DailyTasksUiController.OpenModal(tab: ("Daily" | "Weekly")?)
	if modalFrame then
		if tab then activeTab = tab end
		modalFrame.Visible = true
		refreshAll()
	end
end

function DailyTasksUiController.CloseModal()
	closeModal()
end

function DailyTasksUiController.Init(dailyRemotes: DailyTasksRemotes)
	remotes = dailyRemotes
	buildGui()

	EconomyStateStore.Subscribe(function()
		refreshAll()
	end)

	local function handleRewardResult(res: EconomyStateStore.DailyTaskRewardResultPayload)
		if res.ok and (res.coinsEarned > 0 or res.xpEarned > 0) then
			showToast(
				string.format("+%s C  •  +%d XP", formatNumber(res.coinsEarned), res.xpEarned),
				Color3.fromRGB(32, 92, 68)
			)
		elseif res.errorCode then
			local msg = ERROR_MESSAGES[res.errorCode] or res.errorCode
			showToast(msg, Color3.fromRGB(132, 46, 52))
		end
		refreshAll()
	end

	EconomyStateStore.OnDailyTaskRewardResult(handleRewardResult)
	EconomyStateStore.OnWeeklyTaskRewardResult(handleRewardResult)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.T then
			toggleModal()
		elseif input.KeyCode == Enum.KeyCode.Escape then
			if modalFrame then ModalInput.CloseIfActive(modalFrame, closeModal) end
		end
	end)

	RunService.RenderStepped:Connect(function()
		if toastFrame and toastFrame.Visible and os.clock() >= toastExpiry then
			toastFrame.Visible = false
		end
		updateResetCountdown()
	end)
end

return DailyTasksUiController
