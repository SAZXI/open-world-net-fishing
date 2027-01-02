--!strict
--[[
	Client bootstrap for Economy, Showcase, and Net Shop.
]]

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))

local EconomyStateStore = require(script.Parent:WaitForChild("EconomyStateStore"))
local Feedback = require(script.Parent.Parent:WaitForChild("NauticalFeedback"))
local ShowcaseVisualController = require(script.Parent:WaitForChild("ShowcaseVisualController"))
local EconomyUiController = require(script.Parent:WaitForChild("EconomyUiController"))
local FishBookUiController = require(script.Parent:WaitForChild("FishBookUiController"))
local LicenseUiController = require(script.Parent:WaitForChild("LicenseUiController"))
local DailyTasksUiController = require(script.Parent:WaitForChild("DailyTasksUiController"))
local NpcQuestUiController = require(script.Parent:WaitForChild("NpcQuestUiController"))
local CosmeticShopUiController = require(script.Parent:WaitForChild("CosmeticShopUiController"))
local RecordBoardUiController = require(script.Parent:WaitForChild("RecordBoardUiController"))
local PhotoModeController = require(script.Parent:WaitForChild("PhotoModeController"))

local remotesRoot = ReplicatedStorage:WaitForChild(EconomyConstants.REMOTES_ROOT)
local economyFolder = remotesRoot:WaitForChild(EconomyConstants.REMOTES_FOLDER)

local RequestEconomySync = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RequestEconomySync) :: RemoteEvent
local EconomyStateChanged = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.EconomyStateChanged) :: RemoteEvent
local SellFish = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.SellFish) :: RemoteEvent
local SellCompleted = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.SellCompleted) :: RemoteEvent
local SetShowcaseSlot = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.SetShowcaseSlot) :: RemoteEvent
SetShowcaseSlot.OnClientEvent:Connect(function(result: any)
	if typeof(result)~="table" or (result.kind~="Crate" and result.kind~="Showcase") then return end
	if result.ok==false then
		local message=if result.errorCode=="DESTINATION_FULL" or result.errorCode=="BAG_FULL" then "Destination full."
			elseif result.errorCode=="FISH_NOT_FOUND" then "That fish is no longer available."
			else "Please check your selection and try again."
		Feedback.Show("Story","Fish not moved",message)
	elseif result.ok==true and result.kind=="Crate" then
		Feedback.Show("Reward",if result.action=="Deposit" then "Fish stored" else "Fish withdrawn",nil)
	end
end)
local ClaimShowcaseCoins = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.ClaimShowcaseCoins) :: RemoteEvent
local BuyNet = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyNet) :: RemoteEvent
local EquipNet = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.EquipNet) :: RemoteEvent
local NetShopResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.NetShopResult) :: RemoteEvent
local ClaimFishBookReward = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.ClaimFishBookReward) :: RemoteEvent
local FishBookRewardResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.FishBookRewardResult) :: RemoteEvent
local LicenseLevelUp = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.LicenseLevelUp) :: RemoteEvent
local ClaimDailyTaskReward = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.ClaimDailyTaskReward) :: RemoteEvent
local DailyTaskRewardResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.DailyTaskRewardResult) :: RemoteEvent
local AcceptNpcQuest = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.AcceptNpcQuest) :: RemoteEvent
local TurnInNpcQuest = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.TurnInNpcQuest) :: RemoteEvent
local NpcQuestActionResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.NpcQuestActionResult) :: RemoteEvent
local BuyCosmetic = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyCosmetic) :: RemoteEvent
local EquipCosmetic = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.EquipCosmetic) :: RemoteEvent
local CosmeticActionResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.CosmeticActionResult) :: RemoteEvent
local BuyNetUpgrade = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyNetUpgrade) :: RemoteEvent
local BuyBoatUpgrade = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyBoatUpgrade) :: RemoteEvent
local BuyShowcaseUpgrade = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyShowcaseUpgrade) :: RemoteEvent
local UpgradeActionResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.UpgradeActionResult) :: RemoteEvent
local BuyBait = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BuyBait) :: RemoteEvent
local EquipBait = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.EquipBait) :: RemoteEvent
local BaitActionResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.BaitActionResult) :: RemoteEvent
local ClaimWeeklyTaskReward = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.ClaimWeeklyTaskReward) :: RemoteEvent
local WeeklyTaskRewardResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.WeeklyTaskRewardResult) :: RemoteEvent
local UnlockNetEnchantSlot = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.UnlockNetEnchantSlot) :: RemoteEvent
local RollNetEnchant = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RollNetEnchant) :: RemoteEvent
local EnchantActionResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.EnchantActionResult) :: RemoteEvent
local RequestRebirth = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RequestRebirth) :: RemoteEvent
local RebirthResult = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RebirthResult) :: RemoteEvent
local RequestRecordBoardSync = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RequestRecordBoardSync) :: RemoteEvent
local RecordBoardUpdated = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RecordBoardUpdated) :: RemoteEvent
local RequestSeasonRankSync = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.RequestSeasonRankSync) :: RemoteEvent
local AcknowledgeSeasonRecap = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.AcknowledgeSeasonRecap) :: RemoteEvent
local SeasonRankStateChanged = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.SeasonRankStateChanged) :: RemoteEvent
local SeasonRankLeaderboardUpdated = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.SeasonRankLeaderboardUpdated) :: RemoteEvent
local SeasonRankFeedback = economyFolder:WaitForChild(EconomyConstants.REMOTE_NAMES.SeasonRankFeedback) :: RemoteEvent

EconomyStateStore.Init({
	RequestEconomySync = RequestEconomySync,
	EconomyStateChanged = EconomyStateChanged,
	SellFish = SellFish,
	SellCompleted = SellCompleted,
	SetShowcaseSlot = SetShowcaseSlot,
	ClaimShowcaseCoins = ClaimShowcaseCoins,
	BuyNet = BuyNet,
	EquipNet = EquipNet,
	NetShopResult = NetShopResult,
	ClaimFishBookReward = ClaimFishBookReward,
	FishBookRewardResult = FishBookRewardResult,
	LicenseLevelUp = LicenseLevelUp,
	ClaimDailyTaskReward = ClaimDailyTaskReward,
	DailyTaskRewardResult = DailyTaskRewardResult,
	AcceptNpcQuest = AcceptNpcQuest,
	TurnInNpcQuest = TurnInNpcQuest,
	NpcQuestActionResult = NpcQuestActionResult,
	BuyCosmetic = BuyCosmetic,
	EquipCosmetic = EquipCosmetic,
	CosmeticActionResult = CosmeticActionResult,
	BuyNetUpgrade = BuyNetUpgrade,
	BuyBoatUpgrade = BuyBoatUpgrade,
	BuyShowcaseUpgrade = BuyShowcaseUpgrade,
	UpgradeActionResult = UpgradeActionResult,
	BuyBait = BuyBait,
	EquipBait = EquipBait,
	BaitActionResult = BaitActionResult,
	ClaimWeeklyTaskReward = ClaimWeeklyTaskReward,
	WeeklyTaskRewardResult = WeeklyTaskRewardResult,
	UnlockNetEnchantSlot = UnlockNetEnchantSlot,
	RollNetEnchant = RollNetEnchant,
	EnchantActionResult = EnchantActionResult,
	RebirthResult = RebirthResult,
})

ShowcaseVisualController.Init()
local lastPlotStatus: string? = nil
local function showPlotStatus()
 local player=Players.LocalPlayer
 local id=player:GetAttribute("ShowcasePlotId")
 local queued=player:GetAttribute("ShowcasePlotQueued")==true
 local status=if typeof(id)=="number" then "Plot "..id elseif queued then "Queued" else nil
 if not status or status==lastPlotStatus then return end
 lastPlotStatus=status
 if status=="Queued" then
  Feedback.Show("Story","Showcase plot waitlist","A plot will be assigned when one opens.")
 else
  Feedback.Show("Reward","Showcase plot assigned",status)
 end
end
Players.LocalPlayer:GetAttributeChangedSignal("ShowcasePlotId"):Connect(showPlotStatus)
Players.LocalPlayer:GetAttributeChangedSignal("ShowcasePlotQueued"):Connect(showPlotStatus)
showPlotStatus()

EconomyStateStore.OnLicenseLevelUp(function(p)
	Feedback.Show("Level", "Fishing license leveled up", string.format("Level %d • %s", p.newLevel, p.rankTitle))
end)
EconomyStateStore.OnSellCompleted(function(p)
	if p.coinsEarned > 0 then Feedback.Show("Reward", "Fish sold", string.format("+%d Coins", p.coinsEarned)) end
end)
EconomyStateStore.OnFishBookRewardResult(function(p)
	if p.ok then Feedback.Show("Reward", "Fish Book reward", string.format("+%d Coins", p.coinsEarned)) end
end)
EconomyStateStore.OnDailyTaskRewardResult(function(p)
	if p.ok then Feedback.Show("Reward", "Daily reward claimed", string.format("+%d Coins • +%d XP", p.coinsEarned, p.xpEarned)) end
end)
EconomyStateStore.OnWeeklyTaskRewardResult(function(p)
	if p.ok then Feedback.Show("Reward", "Weekly reward claimed", string.format("+%d Coins • +%d XP", p.coinsEarned, p.xpEarned)) end
end)
EconomyStateStore.OnNpcQuestActionResult(function(p)
	if p.ok and p.action == "TurnIn" then Feedback.Show("Reward", "Quest complete", string.format("+%d Coins", p.coinsEarned or 0)) end
end)
EconomyStateStore.OnUpgradeActionResult(function(p)
	if p.ok then Feedback.Show("Upgrade", p.category .. " upgraded", string.format("Level %d", p.level)) end
end)
EconomyStateStore.OnEnchantActionResult(function(p)
	if p.ok then Feedback.Show("Upgrade", "Net enchantment updated", nil) end
end)
EconomyStateStore.OnCosmeticActionResult(function(p)
	if p.ok and p.action == "Equip" then
		local spec = CosmeticsConfig.Get(p.cosmeticId)
		Feedback.Show("Cosmetic", "Cosmetic equipped", if spec then spec.DisplayName else p.cosmeticId)
	end
end)
EconomyStateStore.OnRebirthResult(function(p)
	if p.ok then Feedback.Show("Level", "Rebirth complete", string.format("Rebirth %d", p.rebirths or 0)) end
end)

EconomyUiController.Init({
	SellFish = SellFish,
	SetShowcaseSlot = SetShowcaseSlot,
	ClaimShowcaseCoins = ClaimShowcaseCoins,
	BuyNet = BuyNet,
	EquipNet = EquipNet,
	BuyNetUpgrade = BuyNetUpgrade,
	BuyShowcaseUpgrade = BuyShowcaseUpgrade,
	BuyBait = BuyBait,
	EquipBait = EquipBait,
	UnlockNetEnchantSlot = UnlockNetEnchantSlot,
	RollNetEnchant = RollNetEnchant,
})

FishBookUiController.Init({
	ClaimFishBookReward = ClaimFishBookReward,
})

LicenseUiController.Init({
	RequestRebirth = RequestRebirth,
})

DailyTasksUiController.Init({
	ClaimDailyTaskReward = ClaimDailyTaskReward,
	ClaimWeeklyTaskReward = ClaimWeeklyTaskReward,
})

NpcQuestUiController.Init({
	AcceptNpcQuest = AcceptNpcQuest,
	TurnInNpcQuest = TurnInNpcQuest,
})

CosmeticShopUiController.Init({
	BuyCosmetic = BuyCosmetic,
	EquipCosmetic = EquipCosmetic,
})

RecordBoardUiController.Init({
	RequestRecordBoardSync = RequestRecordBoardSync,
	RecordBoardUpdated = RecordBoardUpdated,
	RequestSeasonRankSync = RequestSeasonRankSync,
	AcknowledgeSeasonRecap = AcknowledgeSeasonRecap,
	SeasonRankStateChanged = SeasonRankStateChanged,
	SeasonRankLeaderboardUpdated = SeasonRankLeaderboardUpdated,
	SeasonRankFeedback = SeasonRankFeedback,
})

PhotoModeController.Init()

local function resolveNetShopMeta(prompt: ProximityPrompt): (string?, number?)
	local foundZone: string? = nil
	local foundDist: number? = nil
	local cur: Instance? = prompt
	while cur and cur ~= game do
		if not foundZone then
			local z = cur:GetAttribute("ShopZoneId")
			if typeof(z) == "string" and #z > 0 then
				foundZone = z
			end
		end
		if not foundDist then
			local d = cur:GetAttribute("MaxBuyDistance")
			if typeof(d) == "number" and d == d and math.abs(d) < math.huge then
				foundDist = d
			end
		end
		if foundZone and foundDist then
			break
		end
		cur = cur.Parent
	end
	return foundZone, foundDist
end

ProximityPromptService.PromptTriggered:Connect(function(prompt: ProximityPrompt)
	local parent = prompt.Parent
	local anchorPos: Vector3? = nil
	if parent then
		if parent:IsA("BasePart") then
			anchorPos = parent.Position
		elseif parent:IsA("Attachment") then
			anchorPos = parent.WorldPosition
		elseif parent:IsA("Model") then
			anchorPos = parent:GetPivot().Position
		end
	end
	if not anchorPos then
		return
	end

	if prompt.Name == "NetShedStationPrompt" then
		local sunny=workspace:FindFirstChild("SunnyIsland")
		local plots=sunny and sunny:FindFirstChild("Plots")
		local plotId = Players.LocalPlayer:GetAttribute("ShowcasePlotId")
		local plot = if plots and typeof(plotId) == "number" then plots:FindFirstChild(string.format("Plot_%02d",plotId)) else nil
		if not plot or not prompt:IsDescendantOf(plot) or plot:GetAttribute("OwnerUserId")~=Players.LocalPlayer.UserId then return end
		if prompt:GetAttribute("Station")=="NetBench" then
			EconomyUiController.OpenNetQuickSwitcher()
		elseif prompt:GetAttribute("Station")=="CatchCrate" then
			EconomyUiController.OpenCatchCrate(anchorPos)
		end
	elseif prompt.Name == "IslandMarketPrompt" then
  local shopZoneId,maxDist=resolveNetShopMeta(prompt)
  EconomyUiController.OpenMarketModal(anchorPos,"Sell",prompt.ObjectText,false,false,false,shopZoneId,maxDist)
 elseif prompt.Name == "SellFishPrompt" then
		local title = if #prompt.ObjectText > 0 then prompt.ObjectText else "Fishmonger"
		if prompt:GetAttribute("IsHarborBuyer") == true then
			EconomyUiController.OpenMarketModal(anchorPos, "Sell", title, true, false, true, nil, EconomyConstants.SHOP_PROXIMITY_STUDS)
		else
			local shopZoneId, maxDist = resolveNetShopMeta(prompt)
			EconomyUiController.OpenMarketModal(
				anchorPos,
				"Sell",
				title,
				false,
				false,
				false,
				shopZoneId or "SunnyIsland",
				maxDist or EconomyConstants.SHOP_PROXIMITY_STUDS
			)
		end
	elseif prompt.Name == "GearStallPrompt" then
		local title = if #prompt.ObjectText > 0 then prompt.ObjectText else "Pip"
		local shopZoneId, maxDist = resolveNetShopMeta(prompt)
		EconomyUiController.OpenMarketModal(
			anchorPos,
			"Nets",
			title,
			false,
			true,
			false,
			shopZoneId or "LanternHarbor",
			maxDist or EconomyConstants.SHOP_PROXIMITY_STUDS
		)
	elseif prompt.Name == "AquariumManagePrompt" or prompt.Name == "PlotCareerPrompt" then
		local sunny = workspace:FindFirstChild("SunnyIsland")
		local plots = sunny and sunny:FindFirstChild("Plots")
		local plotId = Players.LocalPlayer:GetAttribute("ShowcasePlotId")
		local plot = if plots and typeof(plotId) == "number" then plots:FindFirstChild(string.format("Plot_%02d",plotId)) else nil
		if not plot or not prompt:IsDescendantOf(plot) or plot:GetAttribute("OwnerUserId") ~= Players.LocalPlayer.UserId then return end
		if prompt.Name == "AquariumManagePrompt" then
			EconomyUiController.OpenShowcaseSlot(1, anchorPos, true)
		else
			RecordBoardUiController.OpenModal(anchorPos, "Career & Stats")
		end
	elseif prompt.Name == "ShowcaseSlotPrompt" then
		if prompt:GetAttribute("PlotId") ~= Players.LocalPlayer:GetAttribute("ShowcasePlotId") then return end
		local slotIndex = prompt:GetAttribute("SlotIndex")
		if typeof(slotIndex) == "number" then
			EconomyUiController.OpenShowcaseSlot(slotIndex, anchorPos)
		end
	elseif prompt.Name == "QuestNpcPrompt" then
		local npcIdAttr = prompt:GetAttribute("QuestNpcId")
		local npcId = if typeof(npcIdAttr) == "string"
			then npcIdAttr
			elseif prompt.Parent and prompt.Parent.Parent and typeof(prompt.Parent.Parent:GetAttribute("QuestNpcId")) == "string" then prompt.Parent.Parent:GetAttribute("QuestNpcId") :: string
			elseif prompt.Parent and prompt.Parent.Parent then prompt.Parent.Parent.Name
			else nil
		if typeof(npcId) == "string" and #npcId > 0 then
			NpcQuestUiController.OpenNpcDialog(npcId, anchorPos)
		end
	elseif prompt.Name == "CosmeticShopPrompt" then
		CosmeticShopUiController.OpenModal()
	elseif prompt.Name == "RecordBoardPrompt" then
		RecordBoardUiController.OpenModal(anchorPos)
	end
end)
