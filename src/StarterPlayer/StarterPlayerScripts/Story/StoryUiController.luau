--!strict
--[[
	Client UI controller for Season 1 Story Episodes ("StoryHUD"):
	- Non-blocking bottom-center Unlock Banner ([Watch] / [Later]).
	- Compact Dialogue Modal (advance by clicking dialogue box, Next button, or Return; Skip button).
	- Active=true click-through protection; zero Space/Escape bindings; zero audio playback code (D1 parked).
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Art = require(script.Parent.Parent:WaitForChild("HarborIllustration"))
local ModalInput = require(script.Parent.Parent:WaitForChild("NauticalModalInput"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StoryEpisodesConfig = require(Shared:WaitForChild("StoryEpisodesConfig"))

export type StoryRemotes = {
	RequestStorySync: RemoteEvent,
	StoryStateChanged: RemoteEvent,
	CompleteStoryEpisode: RemoteEvent,
	ReplayStoryEpisode: RemoteEvent,
}

export type StateListener = (StoryEpisodesConfig.StoryState) -> ()

local SPEAKER_COLORS: { [string]: Color3 } = {
	Nori = Color3.fromRGB(255, 206, 86),
	Pip = Color3.fromRGB(96, 214, 198),
	Barnaby = Color3.fromRGB(232, 186, 132),
	Mira = Color3.fromRGB(116, 214, 152),
	Hollis = Color3.fromRGB(178, 198, 152),
	Wren = Color3.fromRGB(142, 198, 232),
	Juno = Color3.fromRGB(255, 148, 168),
	Tam = Color3.fromRGB(128, 212, 136),
	Ash = Color3.fromRGB(184, 198, 224),
	Luma = Color3.fromRGB(168, 182, 255),
	Brisk = Color3.fromRGB(168, 228, 255),
	["Captain Ro"] = Color3.fromRGB(244, 168, 96),
	Sable = Color3.fromRGB(142, 174, 214),
}

local StoryUiController = {}

-- Set to true to restore player-facing Story for a later release.
local STORY_ENABLED = false

function StoryUiController.IsEnabled(): boolean
	return STORY_ENABLED
end

local localPlayer = Players.LocalPlayer
local remotes: StoryRemotes? = nil

local currentState: StoryEpisodesConfig.StoryState = {
	unlockedIds = {},
	completedIds = {},
	pendingIds = {},
}

local subscribers: { [number]: StateListener } = {}
local nextSubscriberId = 0

local bannerFrame: Frame
local bannerTagLabel: TextLabel
local bannerTitleLabel: TextLabel
local bannerEpisodeId: string? = nil
local bannerScale: UIScale? = nil
local bannerTween: Tween? = nil

local modalFrame: Frame
local modalHeaderLabel: TextLabel
local modalCounterLabel: TextLabel
local speakerBadge: Frame
local speakerNameLabel: TextLabel
local speakerRoleLabel: TextLabel
local dialogueBodyBtn: TextButton
local nextBtn: TextButton
local storyProgress: Frame? = nil
local progressTween: Tween? = nil

local activeEpisodeId: string? = nil
local activeLineIndex = 1
local activeIsReplay = false
local built = false

local function createCorner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
	return c
end

local function createStroke(parent: Instance, color: Color3?, transparency: number?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(130, 175, 210)
	s.Transparency = transparency or 0.65
	s.Thickness = 1
	s.Parent = parent
	return s
end

local function cloneState(state: StoryEpisodesConfig.StoryState): StoryEpisodesConfig.StoryState
	return {
		unlockedIds = table.clone(state.unlockedIds),
		completedIds = table.clone(state.completedIds),
		pendingIds = table.clone(state.pendingIds),
		newlyUnlockedId = state.newlyUnlockedId,
		replayEpisodeId = state.replayEpisodeId,
	}
end

local function notifySubscribers()
	local snapshot = cloneState(currentState)
	for _, cb in pairs(subscribers) do
		task.spawn(cb, snapshot)
	end
end

local function isEpisodeCompleted(episodeId: string): boolean
	for _, id in ipairs(currentState.completedIds) do
		if id == episodeId then
			return true
		end
	end
	return false
end

local function isEpisodeUnlocked(episodeId: string): boolean
	for _, id in ipairs(currentState.unlockedIds) do
		if id == episodeId then
			return true
		end
	end
	return false
end

local function showUnlockBanner(episodeId: string)
	if not bannerFrame then
		return
	end
	local spec = StoryEpisodesConfig.Get(episodeId)
	if not spec then
		return
	end
	bannerEpisodeId = episodeId
	bannerTagLabel.Text = string.format("NEW EPISODE • EP %02d", spec.number)
	bannerTitleLabel.Text = spec.title
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	bannerFrame.Visible = not (playerGui and (playerGui:GetAttribute("NauticalModalOpen") == true
		or playerGui:GetAttribute("NauticalCatchReveal") == true))
	if bannerFrame.Visible and bannerScale then
		if bannerTween then bannerTween:Cancel() end
		bannerScale.Scale = 0.94
		bannerTween = TweenService:Create(bannerScale, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 })
		bannerTween:Play()
	end
end

local function hideUnlockBanner()
	if bannerFrame then
		bannerFrame.Visible = false
	end
	bannerEpisodeId = nil
end

local function renderActiveLine()
	if not activeEpisodeId or not modalFrame then
		return
	end
	local spec = StoryEpisodesConfig.Get(activeEpisodeId)
	if not spec or #spec.lines == 0 then
		modalFrame.Visible = false
		activeEpisodeId = nil
		return
	end

	local totalLines = #spec.lines
	local idx = math.clamp(activeLineIndex, 1, totalLines)
	activeLineIndex = idx
	local line = spec.lines[idx]

	modalHeaderLabel.Text = string.format("Ch. %d • Ep. %d — %s", spec.chapter, spec.number, spec.title)
	modalCounterLabel.Text = string.format("%d / %d", idx, totalLines)

	local accent = SPEAKER_COLORS[line.speaker] or Color3.fromRGB(255, 206, 86)
	speakerBadge.BackgroundColor3 = accent
	speakerNameLabel.Text = line.speaker
	speakerNameLabel.TextColor3 = accent
	if storyProgress then
		if progressTween then progressTween:Cancel() end
		storyProgress.BackgroundColor3 = accent
		progressTween = TweenService:Create(storyProgress, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.new(idx / totalLines, -12 * idx / totalLines, 0, 3),
		})
		progressTween:Play()
	end
	speakerRoleLabel.Text = if line.role ~= "" then ("• " .. line.role) else ""

	dialogueBodyBtn.Text = line.text
	nextBtn.Text = if idx >= totalLines then "Finish" else "Next"
end

local pendingDialogue: { episodeId: string, replayMode: boolean }? = nil

local function openEpisodeModal(episodeId: string, replayMode: boolean)
	local spec = StoryEpisodesConfig.Get(episodeId)
	if not spec or #spec.lines == 0 or not modalFrame then
		return
	end
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui and playerGui:GetAttribute("NauticalStoryBlocked") == true then
		pendingDialogue = { episodeId = episodeId, replayMode = replayMode }
		return
	end
	pendingDialogue = nil
	hideUnlockBanner()
	activeEpisodeId = episodeId
	activeLineIndex = 1
	activeIsReplay = replayMode
	modalFrame.Visible = true
	renderActiveLine()
end

local function finishActiveEpisode(wasSkipped: boolean, dismissed: boolean?)
	local finishedId = activeEpisodeId
	local replay = activeIsReplay
	activeEpisodeId = nil
	activeLineIndex = 1
	activeIsReplay = false
	if modalFrame then
		modalFrame.Visible = false
	end

	if dismissed then
		if finishedId and not replay then showUnlockBanner(finishedId) end
	elseif finishedId and not replay and remotes then
		remotes.CompleteStoryEpisode:FireServer({
			episodeId = finishedId,
			skipped = wasSkipped,
		})
	end
end

local function advanceDialogue()
	if not modalFrame or not ModalInput.Owns(modalFrame) or not activeEpisodeId then
		return
	end
	local spec = StoryEpisodesConfig.Get(activeEpisodeId)
	if not spec then
		finishActiveEpisode(false)
		return
	end
	if activeLineIndex < #spec.lines then
		activeLineIndex += 1
		renderActiveLine()
	else
		finishActiveEpisode(false)
	end
end

local function buildGui()
	if built then
		return
	end
	built = true

	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local existing = playerGui:FindFirstChild("StoryHUD")
	if existing then
		existing:Destroy()
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "StoryHUD"
	screenGui.ResetOnSpawn = false
	screenGui.DisplayOrder = 12
	screenGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = playerGui

	-- Non-blocking bottom-center unlock banner
	bannerFrame = Instance.new("Frame")
	bannerFrame.Name = "StoryUnlockBanner"
	bannerFrame.AnchorPoint = Vector2.new(0.5, 1)
	bannerFrame.Position = UDim2.new(0.5, 0, 1, -112)
	bannerFrame.Size = UDim2.fromOffset(370, 58)
	bannerFrame.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	bannerFrame.BackgroundTransparency = 0.08
	bannerFrame.Active = true
	bannerFrame.Visible = false
	bannerFrame.Parent = screenGui
	createCorner(bannerFrame, UDim.new(0, 14))
	createStroke(bannerFrame, Color3.fromRGB(235, 186, 84), 0.35)
	local unlockScale = Instance.new("UIScale")
	unlockScale.Parent = bannerFrame
	bannerScale = unlockScale

	local bannerAccent = Instance.new("Frame")
	bannerAccent.Position = UDim2.fromOffset(8, 10)
	bannerAccent.Size = UDim2.fromOffset(4, 38)
	bannerAccent.BackgroundColor3 = Color3.fromRGB(244, 186, 68)
	bannerAccent.BorderSizePixel = 0
	bannerAccent.Active = true
	bannerAccent.Parent = bannerFrame
	createCorner(bannerAccent, UDim.new(1, 0))

	bannerTagLabel = Instance.new("TextLabel")
	bannerTagLabel.Position = UDim2.fromOffset(20, 9)
	bannerTagLabel.Size = UDim2.fromOffset(180, 14)
	bannerTagLabel.BackgroundTransparency = 1
	bannerTagLabel.Font = Enum.Font.GothamBold
	bannerTagLabel.TextSize = 10
	bannerTagLabel.TextXAlignment = Enum.TextXAlignment.Left
	bannerTagLabel.TextColor3 = Color3.fromRGB(255, 212, 108)
	bannerTagLabel.Text = "NEW EPISODE"
	bannerTagLabel.Parent = bannerFrame

	bannerTitleLabel = Instance.new("TextLabel")
	bannerTitleLabel.Position = UDim2.fromOffset(20, 24)
	bannerTitleLabel.Size = UDim2.fromOffset(186, 22)
	bannerTitleLabel.BackgroundTransparency = 1
	bannerTitleLabel.Font = Enum.Font.GothamBold
	bannerTitleLabel.TextSize = 14
	bannerTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	bannerTitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	bannerTitleLabel.TextColor3 = Color3.fromRGB(242, 247, 255)
	bannerTitleLabel.Text = ""
	bannerTitleLabel.Parent = bannerFrame

	local watchBtn = Instance.new("TextButton")
	watchBtn.Name = "WatchButton"
	watchBtn.AnchorPoint = Vector2.new(1, 0.5)
	watchBtn.Position = UDim2.new(1, -78, 0.5, 0)
	watchBtn.Size = UDim2.fromOffset(72, 30)
	watchBtn.BackgroundColor3 = Color3.fromRGB(214, 154, 48)
	watchBtn.Font = Enum.Font.GothamBold
	watchBtn.TextSize = 12
	watchBtn.TextColor3 = Color3.new(1, 1, 1)
	watchBtn.Text = "Watch"
	watchBtn.Active = true
	watchBtn.Parent = bannerFrame
	createCorner(watchBtn, UDim.new(0, 9))
	watchBtn.MouseButton1Click:Connect(function()
		local epId = bannerEpisodeId
		if epId then
			openEpisodeModal(epId, isEpisodeCompleted(epId))
		end
	end)

	local laterBtn = Instance.new("TextButton")
	laterBtn.Name = "LaterButton"
	laterBtn.AnchorPoint = Vector2.new(1, 0.5)
	laterBtn.Position = UDim2.new(1, -10, 0.5, 0)
	laterBtn.Size = UDim2.fromOffset(60, 30)
	laterBtn.BackgroundColor3 = Color3.fromRGB(36, 46, 62)
	laterBtn.Font = Enum.Font.GothamBold
	laterBtn.TextSize = 12
	laterBtn.TextColor3 = Color3.fromRGB(205, 218, 236)
	laterBtn.Text = "Later"
	laterBtn.Active = true
	laterBtn.Parent = bannerFrame
	createCorner(laterBtn, UDim.new(0, 9))
	laterBtn.MouseButton1Click:Connect(hideUnlockBanner)

	-- Compact Dialogue Modal (bottom-center, click-safe)
	modalFrame = Instance.new("Frame")
	modalFrame.Name = "StoryDialogueModal"
	modalFrame.AnchorPoint = Vector2.new(0.5, 1)
	modalFrame.Position = UDim2.new(0.5, 0, 1, -28)
	modalFrame.Size = UDim2.fromOffset(440, 176)
	modalFrame.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	modalFrame.BackgroundTransparency = 0.06
	modalFrame.Active = true
	modalFrame.Visible = false
	modalFrame.Parent = screenGui
	createCorner(modalFrame, UDim.new(0, 16))
	createStroke(modalFrame, Color3.fromRGB(235, 186, 84), 0.45)
	local progress = Instance.new("Frame")
	progress.Name = "StoryProgress"
	progress.Position = UDim2.fromOffset(6, 0)
	progress.Size = UDim2.fromOffset(0, 3)
	progress.BorderSizePixel = 0
	progress.BackgroundColor3 = Color3.fromRGB(235, 186, 84)
	progress.Parent = modalFrame
	createCorner(progress, UDim.new(1, 0))
	storyProgress = progress

	modalHeaderLabel = Instance.new("TextLabel")
	Art.Draw(modalFrame, "Book", UDim2.fromOffset(9, 3), Vector2.new(32, 28))
	modalHeaderLabel.Position = UDim2.fromOffset(44, 11)
	modalHeaderLabel.Size = UDim2.fromOffset(260, 18)
	modalHeaderLabel.BackgroundTransparency = 1
	modalHeaderLabel.Font = Enum.Font.GothamBold
	modalHeaderLabel.TextSize = 11
	modalHeaderLabel.TextXAlignment = Enum.TextXAlignment.Left
	modalHeaderLabel.TextTruncate = Enum.TextTruncate.AtEnd
	modalHeaderLabel.TextColor3 = Color3.fromRGB(165, 190, 220)
	modalHeaderLabel.Text = ""
	modalHeaderLabel.Parent = modalFrame

	modalCounterLabel = Instance.new("TextLabel")
	modalCounterLabel.AnchorPoint = Vector2.new(1, 0)
	modalCounterLabel.Position = UDim2.new(1, -74, 0, 11)
	modalCounterLabel.Size = UDim2.fromOffset(52, 18)
	modalCounterLabel.BackgroundTransparency = 1
	modalCounterLabel.Font = Enum.Font.GothamMedium
	modalCounterLabel.TextSize = 11
	modalCounterLabel.TextXAlignment = Enum.TextXAlignment.Right
	modalCounterLabel.TextColor3 = Color3.fromRGB(145, 168, 196)
	modalCounterLabel.Text = "1 / 4"
	modalCounterLabel.Parent = modalFrame

	local skipBtn = Instance.new("TextButton")
	skipBtn.Name = "SkipButton"
	skipBtn.AnchorPoint = Vector2.new(1, 0)
	skipBtn.Position = UDim2.new(1, -12, 0, 9)
	skipBtn.Size = UDim2.fromOffset(54, 22)
	skipBtn.BackgroundColor3 = Color3.fromRGB(36, 46, 62)
	skipBtn.Font = Enum.Font.GothamBold
	skipBtn.TextSize = 11
	skipBtn.TextColor3 = Color3.fromRGB(205, 218, 236)
	skipBtn.Text = "Skip"
	skipBtn.Active = true
	skipBtn.Parent = modalFrame
	createCorner(skipBtn, UDim.new(0, 7))
	skipBtn.MouseButton1Click:Connect(function()
		if ModalInput.Owns(modalFrame) then finishActiveEpisode(true) end
	end)

	speakerBadge = Instance.new("Frame")
	speakerBadge.Position = UDim2.fromOffset(16, 36)
	speakerBadge.Size = UDim2.fromOffset(4, 18)
	speakerBadge.BackgroundColor3 = Color3.fromRGB(255, 206, 86)
	speakerBadge.BorderSizePixel = 0
	speakerBadge.Active = true
	speakerBadge.Parent = modalFrame
	createCorner(speakerBadge, UDim.new(1, 0))

	speakerNameLabel = Instance.new("TextLabel")
	speakerNameLabel.Position = UDim2.fromOffset(26, 34)
	speakerNameLabel.Size = UDim2.fromOffset(120, 22)
	speakerNameLabel.BackgroundTransparency = 1
	speakerNameLabel.AutomaticSize = Enum.AutomaticSize.X
	speakerNameLabel.Font = Enum.Font.GothamBold
	speakerNameLabel.TextSize = 14
	speakerNameLabel.TextXAlignment = Enum.TextXAlignment.Left
	speakerNameLabel.TextColor3 = Color3.fromRGB(255, 206, 86)
	speakerNameLabel.Text = "Nori"
	speakerNameLabel.Parent = modalFrame

	speakerRoleLabel = Instance.new("TextLabel")
	speakerRoleLabel.Position = UDim2.fromOffset(150, 36)
	speakerRoleLabel.Size = UDim2.fromOffset(180, 18)
	speakerRoleLabel.BackgroundTransparency = 1
	speakerRoleLabel.Font = Enum.Font.GothamMedium
	speakerRoleLabel.TextSize = 11
	speakerRoleLabel.TextXAlignment = Enum.TextXAlignment.Left
	speakerRoleLabel.TextColor3 = Color3.fromRGB(142, 164, 192)
	speakerRoleLabel.Text = ""
	speakerRoleLabel.Parent = modalFrame

	dialogueBodyBtn = Instance.new("TextButton")
	dialogueBodyBtn.Name = "DialogueBody"
	dialogueBodyBtn.Position = UDim2.fromOffset(16, 62)
	dialogueBodyBtn.Size = UDim2.new(1, -32, 0, 72)
	dialogueBodyBtn.BackgroundColor3 = Color3.fromRGB(24, 32, 46)
	dialogueBodyBtn.BackgroundTransparency = 0.35
	dialogueBodyBtn.AutoButtonColor = false
	dialogueBodyBtn.Font = Enum.Font.Gotham
	dialogueBodyBtn.TextSize = 13
	dialogueBodyBtn.TextWrapped = true
	dialogueBodyBtn.TextXAlignment = Enum.TextXAlignment.Left
	dialogueBodyBtn.TextYAlignment = Enum.TextYAlignment.Top
	dialogueBodyBtn.TextColor3 = Color3.fromRGB(236, 242, 252)
	dialogueBodyBtn.Text = ""
	dialogueBodyBtn.Active = true
	dialogueBodyBtn.Parent = modalFrame
	createCorner(dialogueBodyBtn, UDim.new(0, 10))

	local bodyPad = Instance.new("UIPadding")
	bodyPad.PaddingLeft = UDim.new(0, 10)
	bodyPad.PaddingRight = UDim.new(0, 10)
	bodyPad.PaddingTop = UDim.new(0, 8)
	bodyPad.PaddingBottom = UDim.new(0, 8)
	bodyPad.Parent = dialogueBodyBtn

	dialogueBodyBtn.MouseButton1Click:Connect(advanceDialogue)

	local hintLbl = Instance.new("TextLabel")
	hintLbl.Position = UDim2.fromOffset(16, 144)
	hintLbl.Size = UDim2.fromOffset(230, 18)
	hintLbl.BackgroundTransparency = 1
	hintLbl.Font = Enum.Font.Gotham
	hintLbl.TextSize = 10
	hintLbl.TextXAlignment = Enum.TextXAlignment.Left
	hintLbl.TextColor3 = Color3.fromRGB(130, 150, 178)
	hintLbl.Text = "Click text or press Enter to continue"
	hintLbl.Parent = modalFrame

	nextBtn = Instance.new("TextButton")
	nextBtn.Name = "NextButton"
	nextBtn.AnchorPoint = Vector2.new(1, 1)
	nextBtn.Position = UDim2.new(1, -14, 1, -10)
	nextBtn.Size = UDim2.fromOffset(88, 28)
	nextBtn.BackgroundColor3 = Color3.fromRGB(46, 128, 188)
	nextBtn.Font = Enum.Font.GothamBold
	nextBtn.TextSize = 12
	nextBtn.TextColor3 = Color3.new(1, 1, 1)
	nextBtn.Text = "Next"
	nextBtn.Active = true
	nextBtn.Parent = modalFrame
	createCorner(nextBtn, UDim.new(0, 9))
	nextBtn.MouseButton1Click:Connect(advanceDialogue)
end

function StoryUiController.GetState(): StoryEpisodesConfig.StoryState
	return cloneState(currentState)
end

function StoryUiController.Subscribe(listener: StateListener): () -> ()
	nextSubscriberId += 1
	local id = nextSubscriberId
	subscribers[id] = listener
	return function()
		subscribers[id] = nil
	end
end

function StoryUiController.WatchEpisode(episodeId: string)
	if not STORY_ENABLED then return end
	if not isEpisodeUnlocked(episodeId) then
		return
	end
	openEpisodeModal(episodeId, isEpisodeCompleted(episodeId))
end

function StoryUiController.RequestReplay(episodeId: string)
	if not STORY_ENABLED then return end
	if not isEpisodeUnlocked(episodeId) or not remotes then
		return
	end
	remotes.ReplayStoryEpisode:FireServer({
		episodeId = episodeId,
	})
end

function StoryUiController.Init(storyRemotes: StoryRemotes)
	if not STORY_ENABLED then return end
	remotes = storyRemotes
	buildGui()
	local playerGui = localPlayer:WaitForChild("PlayerGui")
	local function openPendingDialogue()
		local pending = pendingDialogue
		if pending and not activeEpisodeId and playerGui:GetAttribute("NauticalStoryBlocked") ~= true then
			openEpisodeModal(pending.episodeId, pending.replayMode)
		end
	end
	ModalInput.Register(modalFrame, function()
		finishActiveEpisode(false, true)
	end, nextBtn)
	playerGui:GetAttributeChangedSignal("NauticalStoryBlocked"):Connect(function()
		if playerGui:GetAttribute("NauticalStoryBlocked") == true then
			if activeEpisodeId then modalFrame.Visible = false end
		else
			task.defer(function()
				if playerGui:GetAttribute("NauticalStoryBlocked") == true then return end
				if activeEpisodeId then
					modalFrame.Visible = true
				else
					openPendingDialogue()
				end
			end)
		end
	end)
	modalFrame:GetPropertyChangedSignal("Visible"):Connect(function()
		if not modalFrame.Visible then task.defer(openPendingDialogue) end
	end)
	local function updateBannerVisibility()
		if bannerFrame and bannerEpisodeId then
			bannerFrame.Visible = playerGui:GetAttribute("NauticalModalOpen") ~= true
				and playerGui:GetAttribute("NauticalCatchReveal") ~= true and not (modalFrame and modalFrame.Visible)
		end
	end
	playerGui:GetAttributeChangedSignal("NauticalModalOpen"):Connect(updateBannerVisibility)
	playerGui:GetAttributeChangedSignal("NauticalCatchReveal"):Connect(updateBannerVisibility)

	storyRemotes.StoryStateChanged.OnClientEvent:Connect(function(payload: StoryEpisodesConfig.StoryState)
		if typeof(payload) ~= "table" then
			return
		end
		currentState = {
			unlockedIds = if typeof(payload.unlockedIds) == "table" then table.clone(payload.unlockedIds) else {},
			completedIds = if typeof(payload.completedIds) == "table" then table.clone(payload.completedIds) else {},
			pendingIds = if typeof(payload.pendingIds) == "table" then table.clone(payload.pendingIds) else {},
			newlyUnlockedId = payload.newlyUnlockedId,
			replayEpisodeId = payload.replayEpisodeId,
		}
		notifySubscribers()

		if typeof(payload.replayEpisodeId) == "string" and StoryEpisodesConfig.Get(payload.replayEpisodeId) then
			openEpisodeModal(payload.replayEpisodeId, true)
		elseif typeof(payload.newlyUnlockedId) == "string" and StoryEpisodesConfig.Get(payload.newlyUnlockedId) then
			if not (modalFrame and modalFrame.Visible) then
				showUnlockBanner(payload.newlyUnlockedId)
			end
		end
	end)

	-- Only bind Return while modal is visible; never bind Escape or Space.
	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
		if gameProcessed then
			return
		end
		if input.KeyCode == Enum.KeyCode.Return or input.KeyCode == Enum.KeyCode.KeypadEnter then
			advanceDialogue()
		end
	end)
end

return StoryUiController
