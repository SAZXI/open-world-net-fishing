--!strict
--[[
	Client bootstrap for Season 1 Story Episodes ("StoryHUD").
	Waits for ReplicatedStorage/Remotes/Story and initializes StoryUiController.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local StoryEpisodesConfig = require(Shared:WaitForChild("StoryEpisodesConfig"))

local StoryUiController = require(script.Parent:WaitForChild("StoryUiController"))

if not StoryUiController.IsEnabled() then return end

local remotesRoot = ReplicatedStorage:WaitForChild(StoryEpisodesConfig.REMOTES_ROOT)
local storyFolder = remotesRoot:WaitForChild(StoryEpisodesConfig.REMOTES_FOLDER)

local storyRemotes: StoryUiController.StoryRemotes = {
	RequestStorySync = storyFolder:WaitForChild(StoryEpisodesConfig.REMOTE_NAMES.RequestStorySync) :: RemoteEvent,
	StoryStateChanged = storyFolder:WaitForChild(StoryEpisodesConfig.REMOTE_NAMES.StoryStateChanged) :: RemoteEvent,
	CompleteStoryEpisode = storyFolder:WaitForChild(StoryEpisodesConfig.REMOTE_NAMES.CompleteStoryEpisode) :: RemoteEvent,
	ReplayStoryEpisode = storyFolder:WaitForChild(StoryEpisodesConfig.REMOTE_NAMES.ReplayStoryEpisode) :: RemoteEvent,
}

StoryUiController.Init(storyRemotes)
storyRemotes.RequestStorySync:FireServer()
