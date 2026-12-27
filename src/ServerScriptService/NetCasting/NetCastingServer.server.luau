--!strict
--[[
	Server startup bootstrap for Net Casting, Fish Spawner, Economy, Boats, and World Environment:
	1. Ensures ReplicatedStorage/Remotes/{NetCasting, FishShadows, Economy, Boats, World} exist.
	2. Initializes PlayerInventoryService, EconomyService, BoatService, WorldEnvironmentService, FishSpawnerService, and NetCastingService.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local StoryEpisodesConfig = require(Shared:WaitForChild("StoryEpisodesConfig"))
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))
local WorldEventConfig = require(Shared:WaitForChild("WorldEventConfig"))

local EconomyFolder = ServerScriptService:WaitForChild("Economy")
local PlayerInventoryService = require(EconomyFolder:WaitForChild("PlayerInventoryService"))
local EconomyService = require(EconomyFolder:WaitForChild("EconomyService"))
local MonetizationService = require(EconomyFolder:WaitForChild("MonetizationService"))
local RecordBoardService = require(EconomyFolder:WaitForChild("RecordBoardService"))
local SeasonRankService = require(EconomyFolder:WaitForChild("SeasonRankService"))

local BoatsFolder = ServerScriptService:WaitForChild("Boats")
local BoatService = require(BoatsFolder:WaitForChild("BoatService"))

local WorldFolder = ServerScriptService:WaitForChild("World")
local WorldEnvironmentService = require(WorldFolder:WaitForChild("WorldEnvironmentService"))
local WorldEventService = require(WorldFolder:WaitForChild("WorldEventService"))

local StoryFolder = ServerScriptService:WaitForChild("Story")
local StoryService = require(StoryFolder:WaitForChild("StoryService"))

local FishSpawnerService = require(script.Parent:WaitForChild("FishSpawnerService"))
local HeldFishService = require(script.Parent:WaitForChild("HeldFishService"))
local NetCastingService = require(script.Parent:WaitForChild("NetCastingService"))

local function ensureFolder(parent: Instance, name: string): Folder
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	return folder
end

local function ensureRemoteEvent(parent: Instance, name: string): RemoteEvent
	local existing = parent:FindFirstChild(name)
	if existing and existing:IsA("RemoteEvent") then
		return existing
	end
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = parent
	return remote
end

local remotesRoot = ensureFolder(ReplicatedStorage, CastingConstants.REMOTES_ROOT)
local netCastingFolder = ensureFolder(remotesRoot, CastingConstants.REMOTES_FOLDER)
local fishShadowsFolder = ensureFolder(remotesRoot, FishConfig.REMOTES_FOLDER)
local economyFolder = ensureFolder(remotesRoot, EconomyConstants.REMOTES_FOLDER)
local boatsFolder = ensureFolder(remotesRoot, BoatConfig.REMOTES_FOLDER)
local worldRemotesFolder = ensureFolder(remotesRoot, WorldEnvironmentConfig.REMOTES_FOLDER)
local storyRemotesFolder = ensureFolder(remotesRoot, StoryEpisodesConfig.REMOTES_FOLDER)

local economyRemotes: EconomyService.EconomyRemotes = {
	RequestEconomySync = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RequestEconomySync),
	EconomyStateChanged = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.EconomyStateChanged),
	SellFish = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.SellFish),
	SellCompleted = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.SellCompleted),
	SetShowcaseSlot = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.SetShowcaseSlot),
	ClaimShowcaseCoins = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.ClaimShowcaseCoins),
	BuyNet = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BuyNet),
	EquipNet = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.EquipNet),
	NetShopResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.NetShopResult),
	ClaimFishBookReward = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.ClaimFishBookReward),
	FishBookRewardResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.FishBookRewardResult),
	LicenseLevelUp = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.LicenseLevelUp),
	ClaimDailyTaskReward = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.ClaimDailyTaskReward),
	DailyTaskRewardResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.DailyTaskRewardResult),
	AcceptNpcQuest = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.AcceptNpcQuest),
	TurnInNpcQuest = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.TurnInNpcQuest),
	NpcQuestActionResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.NpcQuestActionResult),
	BuyCosmetic = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BuyCosmetic),
	EquipCosmetic = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.EquipCosmetic),
	CosmeticActionResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.CosmeticActionResult),
	BuyNetUpgrade = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BuyNetUpgrade),
	BuyBoatUpgrade = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BuyBoatUpgrade),
	BuyShowcaseUpgrade = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BuyShowcaseUpgrade),
	UpgradeActionResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.UpgradeActionResult),
	BuyBait = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BuyBait),
	EquipBait = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.EquipBait),
	BaitActionResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.BaitActionResult),
	ClaimWeeklyTaskReward = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.ClaimWeeklyTaskReward),
	WeeklyTaskRewardResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.WeeklyTaskRewardResult),
	UnlockNetEnchantSlot = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.UnlockNetEnchantSlot),
	RollNetEnchant = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RollNetEnchant),
	EnchantActionResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.EnchantActionResult),
	RequestRebirth = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RequestRebirth),
	RebirthResult = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RebirthResult),
}

local recordBoardRemotes: RecordBoardService.RecordBoardRemotes = {
	RequestRecordBoardSync = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RequestRecordBoardSync),
	RecordBoardUpdated = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RecordBoardUpdated),
}

local seasonRankRemotes: SeasonRankService.SeasonRankRemotes = {
	RequestSeasonRankSync = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.RequestSeasonRankSync),
	AcknowledgeSeasonRecap = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.AcknowledgeSeasonRecap),
	SeasonRankStateChanged = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.SeasonRankStateChanged),
	SeasonRankLeaderboardUpdated = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.SeasonRankLeaderboardUpdated),
	SeasonRankFeedback = ensureRemoteEvent(economyFolder, EconomyConstants.REMOTE_NAMES.SeasonRankFeedback),
}

local boatRemotes: BoatService.BoatRemotes = {
	BuyBoat = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.BuyBoat),
	EquipBoat = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.EquipBoat),
	SpawnBoat = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.SpawnBoat),
	DespawnBoat = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.DespawnBoat),
	FastTravelDock = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.FastTravelDock),
	TeleportNearestShop = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.TeleportNearestShop),
	BoatActionResult = ensureRemoteEvent(boatsFolder, BoatConfig.REMOTE_NAMES.BoatActionResult),
}

local fishShadowRemotes: FishSpawnerService.FishShadowRemotes = {
	RequestShadowSnapshot = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.RequestShadowSnapshot),
	ShadowSnapshot = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.ShadowSnapshot),
	ShadowSpawned = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.ShadowSpawned),
	ShadowUpdated = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.ShadowUpdated),
	ShadowDespawned = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.ShadowDespawned),
	HotspotSpawned = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.HotspotSpawned),
	HotspotDespawned = ensureRemoteEvent(fishShadowsFolder, FishConfig.REMOTE_NAMES.HotspotDespawned),
}

local netCastingRemotes: NetCastingService.RemotesTable = {
	RequestCast = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.RequestCast),
	RequestCancelCast = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.RequestCancelCast),
	SetAutoCast = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.SetAutoCast),
	SubmitChallengeTiming = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.SubmitChallengeTiming),
	CastStateChanged = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.CastStateChanged),
	HaulCompleted = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.HaulCompleted),
	NetVisualSync = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.NetVisualSync),
}

local heldFishRemotes: HeldFishService.HeldFishRemotes = {
	SetHeldFish = ensureRemoteEvent(netCastingFolder, CastingConstants.REMOTE_NAMES.SetHeldFish),
}

local worldRemotes: WorldEnvironmentService.WorldRemotes = {
	RequestWorldState = ensureRemoteEvent(worldRemotesFolder, WorldEnvironmentConfig.REMOTE_NAMES.RequestWorldState),
	WorldStateChanged = ensureRemoteEvent(worldRemotesFolder, WorldEnvironmentConfig.REMOTE_NAMES.WorldStateChanged),
}

local worldEventRemotes: WorldEventService.WorldEventRemotes = {
	RequestWorldEventSync = ensureRemoteEvent(worldRemotesFolder, WorldEventConfig.REMOTE_NAMES.RequestWorldEventSync),
	WorldEventStateChanged = ensureRemoteEvent(worldRemotesFolder, WorldEventConfig.REMOTE_NAMES.WorldEventStateChanged),
}

local storyRemotes: StoryService.StoryRemotes = {
	RequestStorySync = ensureRemoteEvent(storyRemotesFolder, StoryEpisodesConfig.REMOTE_NAMES.RequestStorySync),
	StoryStateChanged = ensureRemoteEvent(storyRemotesFolder, StoryEpisodesConfig.REMOTE_NAMES.StoryStateChanged),
	CompleteStoryEpisode = ensureRemoteEvent(storyRemotesFolder, StoryEpisodesConfig.REMOTE_NAMES.CompleteStoryEpisode),
	ReplayStoryEpisode = ensureRemoteEvent(storyRemotesFolder, StoryEpisodesConfig.REMOTE_NAMES.ReplayStoryEpisode),
}

PlayerInventoryService.Init(economyRemotes.EconomyStateChanged, economyRemotes.LicenseLevelUp)
EconomyService.Init(economyRemotes)
RecordBoardService.Init(recordBoardRemotes)
SeasonRankService.Init(seasonRankRemotes)
StoryService.Init(storyRemotes)
MonetizationService.Init(economyRemotes.CosmeticActionResult)
BoatService.Init(boatRemotes, {
	onBeforeFastTravel = function(player: Player)
		NetCastingService.CancelPlayerCast(player, "FastTravel")
	end,
	onBeforeBoatDespawn = function(occupant: Player)
		NetCastingService.CancelPlayerCast(occupant, "BoatDespawned")
	end,
})
WorldEnvironmentService.Init(worldRemotes)
FishSpawnerService.Init(fishShadowRemotes)
WorldEventService.Init(worldEventRemotes, {
	onSurgeActivated = function()
		FishSpawnerService.TriggerSurgeHotspotCheck()
	end,
})
NetCastingService.Init(netCastingRemotes)
HeldFishService.Init(heldFishRemotes)
