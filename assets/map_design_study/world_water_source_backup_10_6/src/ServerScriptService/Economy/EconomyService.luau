--!strict
--[[
	Server-side Economy & Showcase controller:
	- Ensures ProximityPrompts exist on FishmongerNPC/SellingNpcAnchor and ShowcaseSlots.
	- Validates and routes RequestEconomySync, SellFish, SetShowcaseSlot, ClaimShowcaseCoins.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaitConfig = require(Shared:WaitForChild("BaitConfig"))
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local EnchantsConfig = require(Shared:WaitForChild("EnchantsConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local NpcQuestsConfig = require(Shared:WaitForChild("NpcQuestsConfig"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))
local MonetizationService = require(script.Parent:WaitForChild("MonetizationService"))
local PlayerInventoryService = require(script.Parent:WaitForChild("PlayerInventoryService"))

export type EconomyRemotes = {
	RequestEconomySync: RemoteEvent,
	EconomyStateChanged: RemoteEvent,
	SellFish: RemoteEvent,
	SellCompleted: RemoteEvent,
	SetShowcaseSlot: RemoteEvent,
	ClaimShowcaseCoins: RemoteEvent,
	BuyNet: RemoteEvent,
	EquipNet: RemoteEvent,
	NetShopResult: RemoteEvent,
	ClaimFishBookReward: RemoteEvent,
	FishBookRewardResult: RemoteEvent,
	LicenseLevelUp: RemoteEvent,
	ClaimDailyTaskReward: RemoteEvent,
	DailyTaskRewardResult: RemoteEvent,
	AcceptNpcQuest: RemoteEvent,
	TurnInNpcQuest: RemoteEvent,
	NpcQuestActionResult: RemoteEvent,
	BuyCosmetic: RemoteEvent,
	EquipCosmetic: RemoteEvent,
	CosmeticActionResult: RemoteEvent,
	BuyNetUpgrade: RemoteEvent,
	BuyBoatUpgrade: RemoteEvent,
	BuyShowcaseUpgrade: RemoteEvent,
	UpgradeActionResult: RemoteEvent,
	BuyBait: RemoteEvent,
	EquipBait: RemoteEvent,
	BaitActionResult: RemoteEvent,
	ClaimWeeklyTaskReward: RemoteEvent,
	WeeklyTaskRewardResult: RemoteEvent,
	UnlockNetEnchantSlot: RemoteEvent,
	RollNetEnchant: RemoteEvent,
	EnchantActionResult: RemoteEvent,
	RequestRebirth: RemoteEvent,
	RebirthResult: RemoteEvent,
}

local EconomyService = {}

local remotes: EconomyRemotes
local lastActionAt: { [Player]: number } = {}
local lastSyncAt: { [Player]: number } = {}

local function getAlivePlayerPos(player: Player): Vector3?
	local char = player.Character
	if not char then
		return nil
	end
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not humanoid or humanoid.Health <= 0 or not hrp or not hrp:IsA("BasePart") then
		return nil
	end
	return hrp.Position
end

local function resolveAnchorPart(inst: Instance?): BasePart?
	if not inst then
		return nil
	end
	if inst:IsA("BasePart") then
		local stallAnchor = inst:FindFirstChild("StallAnchor", true)
		if stallAnchor and stallAnchor:IsA("BasePart") then
			return stallAnchor
		end
		return inst
	end
	if inst:IsA("Model") or inst:IsA("Folder") then
		local sellingAnchor = inst:FindFirstChild("SellingNpcAnchor")
		if sellingAnchor and sellingAnchor:IsA("BasePart") then
			return sellingAnchor
		end
		local stallAnchor = inst:FindFirstChild("StallAnchor", true)
		if stallAnchor and stallAnchor:IsA("BasePart") then
			return stallAnchor
		end
		local npc = inst:FindFirstChild("FishmongerNPC")
		if npc and npc:IsA("Model") and npc.PrimaryPart then
			return npc.PrimaryPart
		end
		if inst:IsA("Model") and inst.PrimaryPart then
			return inst.PrimaryPart
		end
		local firstPart = inst:FindFirstChildWhichIsA("BasePart", true)
		if firstPart then
			return firstPart
		end
	end
	return nil
end

local function collectUniqueAnchors(candidates: { Instance? }): { BasePart }
	local anchors: { BasePart } = {}
	local seen: { [BasePart]: boolean } = {}
	for _, inst in ipairs(candidates) do
		local anchor = resolveAnchorPart(inst)
		if anchor and not seen[anchor] then
			seen[anchor] = true
			table.insert(anchors, anchor)
		end
	end
	return anchors
end

local function getSunnySellingPad(): Instance?
	local sunny = workspace:FindFirstChild("SunnyIsland")
	local reserved = sunny and sunny:FindFirstChild("ReservedPads")
	return reserved and reserved:FindFirstChild("SellingNpcPad")
end

local function getHarborPad(padName: string): Instance?
	local harbor = workspace:FindFirstChild("LanternHarbor")
	local reserved = harbor and harbor:FindFirstChild("ReservedPads")
	return reserved and reserved:FindFirstChild(padName)
end

local function getRegisteredFishBuyers(): { BasePart }
	local candidates: { Instance? } = {}
	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.FISH_BUYER_TAG)) do
		table.insert(candidates, tagged)
	end
	table.insert(candidates, getSunnySellingPad())
	table.insert(candidates, getHarborPad("HarborFishBuyerPad"))
	return collectUniqueAnchors(candidates)
end

local function getRegisteredGearStalls(): { BasePart }
	local candidates: { Instance? } = {}
	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.GEAR_STALL_TAG)) do
		table.insert(candidates, tagged)
	end
	table.insert(candidates, getSunnySellingPad())
	table.insert(candidates, getHarborPad("HarborGearStallPad"))
	return collectUniqueAnchors(candidates)
end

local function isNearAnyAnchor(player: Player, anchors: { BasePart }, maxDist: number): boolean
	local playerPos = getAlivePlayerPos(player)
	if not playerPos then
		return false
	end
	for _, anchor in ipairs(anchors) do
		if (playerPos - anchor.Position).Magnitude <= maxDist then
			return true
		end
	end
	return false
end

local OUTER_RAFT_FALLBACKS: { { name: string, zoneId: string, label: string } } = {
	{ name = "DriftshoreSupplyRaft", zoneId = "Driftshore", label = "Driftshore Supply Raft" },
	{ name = "BluewideSupplyRaft", zoneId = "Bluewide", label = "Bluewide Supply Raft" },
	{ name = "DeepReefSupplyRaft", zoneId = "DeepReef", label = "Deep Reef Supply Raft" },
	{ name = "SunkenReachSupplyRaft", zoneId = "SunkenReach", label = "Sunken Reach Supply Raft" },
}

type NetShopAnchorEntry = {
	part: BasePart,
	shopZoneId: string,
	maxDist: number,
}

local function readNetShopZoneAttr(inst: Instance): string?
	local z = inst:GetAttribute("ShopZoneId")
	if typeof(z) == "string" and #z > 0 then
		return z
	end
	return nil
end

local function readNetShopDistAttr(inst: Instance, defaultDist: number): number
	local d = inst:GetAttribute("MaxBuyDistance")
	if typeof(d) == "number" and d == d and math.abs(d) < math.huge then
		return math.clamp(d, 8, EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS)
	end
	return defaultDist
end

local function getRegisteredNetShopAnchors(): { NetShopAnchorEntry }
	local entries: { NetShopAnchorEntry } = {}
	local seen: { [BasePart]: boolean } = {}

	local function addCandidate(inst: Instance?, fallbackZoneId: string?, fallbackDist: number)
		if not inst then
			return
		end
		local anchor = resolveAnchorPart(inst)
		if not anchor or seen[anchor] then
			return
		end
		local zoneId = readNetShopZoneAttr(inst) or readNetShopZoneAttr(anchor) or fallbackZoneId
		if not zoneId then
			return
		end
		local defaultDist = if inst:GetAttribute("IsSupplyRaft") == true or anchor:GetAttribute("IsSupplyRaft") == true
			then EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS
			else fallbackDist
		local maxDist = readNetShopDistAttr(inst, readNetShopDistAttr(anchor, defaultDist))
		seen[anchor] = true
		table.insert(entries, {
			part = anchor,
			shopZoneId = zoneId,
			maxDist = maxDist,
		})
	end

	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.NET_SHOP_ANCHOR_TAG)) do
		addCandidate(tagged, nil, EconomyConstants.SHOP_PROXIMITY_STUDS)
	end
	addCandidate(getSunnySellingPad(), "SunnyIsland", EconomyConstants.SHOP_PROXIMITY_STUDS)
	addCandidate(getHarborPad("HarborGearStallPad"), "LanternHarbor", EconomyConstants.SHOP_PROXIMITY_STUDS)

	local outerWaters = workspace:FindFirstChild("OuterWaters")
	if outerWaters then
		for _, raftInfo in ipairs(OUTER_RAFT_FALLBACKS) do
			addCandidate(outerWaters:FindFirstChild(raftInfo.name), raftInfo.zoneId, EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS)
		end
	end

	return entries
end

function EconomyService.IsNearFishBuyer(player: Player): boolean
	return isNearAnyAnchor(player, getRegisteredFishBuyers(), EconomyConstants.SHOP_PROXIMITY_STUDS)
end

function EconomyService.IsNearGearStall(player: Player): boolean
	return isNearAnyAnchor(player, getRegisteredGearStalls(), EconomyConstants.SHOP_PROXIMITY_STUDS)
end

function EconomyService.ValidateNetShopZone(player: Player, requiredZoneId: string): (boolean, string?)
	local playerPos = getAlivePlayerPos(player)
	if not playerPos then
		return false, "TOO_FAR"
	end

	local nearOtherShop = false
	for _, entry in ipairs(getRegisteredNetShopAnchors()) do
		if (playerPos - entry.part.Position).Magnitude <= entry.maxDist then
			if entry.shopZoneId == requiredZoneId then
				return true, nil
			end
			nearOtherShop = true
		end
	end

	return false, if nearOtherShop then "WRONG_SHOP_ZONE" else "TOO_FAR"
end

local function resolveBoatDockAnchor(dock: Instance): BasePart?
	local sign = dock:FindFirstChild("BoatDockSign")
	if sign then
		if sign:IsA("Model") then
			if sign.PrimaryPart then
				return sign.PrimaryPart
			end
			local signPart = sign:FindFirstChildWhichIsA("BasePart")
			if signPart then
				return signPart
			end
		elseif sign:IsA("BasePart") then
			return sign
		end
	end

	local pier = dock:FindFirstChild("BoatPier")
	if pier and pier:IsA("BasePart") then
		return pier
	end

	local pad = dock:FindFirstChild("BoatDockPad")
	if pad and pad:IsA("BasePart") then
		return pad
	end

	if dock:IsA("Model") and dock.PrimaryPart then
		return dock.PrimaryPart
	end

	return dock:FindFirstChildWhichIsA("BasePart")
end

local function isNearBoatDock(player: Player): boolean
	local playerPos = getAlivePlayerPos(player)
	if not playerPos then
		return false
	end

	local docks: { Instance } = {}
	local seen: { [Instance]: boolean } = {}
	local function addDock(inst: Instance?)
		if inst and (inst:IsA("Model") or inst:IsA("Folder")) and not seen[inst] then
			seen[inst] = true
			table.insert(docks, inst)
		end
	end

	local sunny = workspace:FindFirstChild("SunnyIsland")
	local sunnyReserved = sunny and sunny:FindFirstChild("ReservedPads")
	addDock(sunnyReserved and sunnyReserved:FindFirstChild("BoatDockPad"))

	local harbor = workspace:FindFirstChild("LanternHarbor")
	addDock(harbor and harbor:FindFirstChild("HarborBoatDock"))

	for _, tagged in ipairs(CollectionService:GetTagged("BoatDock")) do
		addDock(tagged)
	end

	for _, dock in ipairs(docks) do
		local anchor = resolveBoatDockAnchor(dock)
		if anchor and (playerPos - anchor.Position).Magnitude <= EconomyConstants.SHOP_PROXIMITY_STUDS then
			return true
		end
	end
	return false
end

local function findQuestNpcAnchor(npcId: string): BasePart?
	for _, inst in ipairs(CollectionService:GetTagged(EconomyConstants.QUEST_NPC_TAG)) do
		if inst:GetAttribute("QuestNpcId") == npcId or inst.Name == npcId then
			local anchor = resolveAnchorPart(inst)
			if anchor then
				return anchor
			end
		end
	end

	for _, islandName in ipairs({ "SunnyIsland", "LanternHarbor" }) do
		local island = workspace:FindFirstChild(islandName)
		local folder = island and island:FindFirstChild("QuestNpcs")
		local npcInst = folder and folder:FindFirstChild(npcId)
		if npcInst then
			local anchor = resolveAnchorPart(npcInst)
			if anchor then
				return anchor
			end
		end
	end

	return nil
end

function EconomyService.IsNearQuestNpc(player: Player, npcId: string): boolean
	local anchor = findQuestNpcAnchor(npcId)
	if not anchor then
		return false
	end
	return isNearAnyAnchor(player, { anchor }, EconomyConstants.QUEST_PROXIMITY_STUDS)
end

local function findShowcaseSlotPart(slotIndex: number): BasePart?
	local sunny = workspace:FindFirstChild("SunnyIsland")
	if not sunny then
		return nil
	end
	local reserved = sunny:FindFirstChild("ReservedPads")
	if not reserved then
		return nil
	end
	local slotsFolder = reserved:FindFirstChild("ShowcaseSlots")
	if not slotsFolder then
		return nil
	end
	local slotModel = slotsFolder:FindFirstChild("Slot" .. tostring(slotIndex))
	if not slotModel then
		return nil
	end
	if slotModel:IsA("Model") then
		if slotModel.PrimaryPart then
			return slotModel.PrimaryPart
		end
		local poolFrame = slotModel:FindFirstChild("PoolFrame")
		if poolFrame and poolFrame:IsA("BasePart") then
			return poolFrame
		end
	elseif slotModel:IsA("BasePart") then
		return slotModel
	end
	return nil
end

local function ensureWorldPrompts()
	local sunny = workspace:FindFirstChild("SunnyIsland")
	local reserved = sunny and sunny:FindFirstChild("ReservedPads")

	-- 1. Sunny Island Selling NPC ProximityPrompt & Showcase Slots
	if reserved then
		local sellingPad = reserved:FindFirstChild("SellingNpcPad")
		if sellingPad then
			if not CollectionService:HasTag(sellingPad, EconomyConstants.NET_SHOP_ANCHOR_TAG) then
				CollectionService:AddTag(sellingPad, EconomyConstants.NET_SHOP_ANCHOR_TAG)
			end
			if sellingPad:GetAttribute("ShopZoneId") == nil then
				sellingPad:SetAttribute("ShopZoneId", "SunnyIsland")
			end
			if sellingPad:GetAttribute("MaxBuyDistance") == nil then
				sellingPad:SetAttribute("MaxBuyDistance", EconomyConstants.SHOP_PROXIMITY_STUDS)
			end
			local existingPrompt = sellingPad:FindFirstChild("SellFishPrompt", true)
			if not existingPrompt then
				local targetPart: BasePart? = nil
				local npc = sellingPad:FindFirstChild("FishmongerNPC")
				if npc and npc:IsA("Model") then
					targetPart = npc.PrimaryPart or npc:FindFirstChildWhichIsA("BasePart")
				end
				if not targetPart then
					local anchor = sellingPad:FindFirstChild("SellingNpcAnchor")
					if anchor and anchor:IsA("BasePart") then
						targetPart = anchor
					end
				end

				if targetPart then
					local prompt = Instance.new("ProximityPrompt")
					prompt.Name = "SellFishPrompt"
					prompt.ActionText = "Open Market"
					prompt.ObjectText = "Fishmonger"
					prompt.HoldDuration = 0
					prompt.MaxActivationDistance = 10
					prompt.RequiresLineOfSight = false
					prompt.Parent = targetPart
				end
			else
				existingPrompt.ObjectText = "Fishmonger"
			end
		end

		for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
			local slotPart = findShowcaseSlotPart(idx)
			if slotPart then
				local slotParent = slotPart.Parent
				local existing = if slotParent then slotParent:FindFirstChild("ShowcaseSlotPrompt", true) else nil
				if not existing then
					local prompt = Instance.new("ProximityPrompt")
					prompt.Name = "ShowcaseSlotPrompt"
					prompt.ActionText = "Place Fish"
					prompt.ObjectText = "Showcase Slot " .. tostring(idx)
					prompt.HoldDuration = 0
					prompt.MaxActivationDistance = 9
					prompt.RequiresLineOfSight = false
					prompt:SetAttribute("SlotIndex", idx)
					prompt.Parent = slotPart
				end
			end
		end
	end

	-- 2. Lantern Harbor & tagged FishBuyer stalls
	local buyerSources: { Instance } = {}
	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.FISH_BUYER_TAG)) do
		table.insert(buyerSources, tagged)
	end
	local harborBuyer = getHarborPad("HarborFishBuyerPad")
	if harborBuyer then
		table.insert(buyerSources, harborBuyer)
	end
	for _, srcInst in ipairs(buyerSources) do
		local existingPrompt = srcInst:FindFirstChild("SellFishPrompt", true)
		if existingPrompt and existingPrompt:IsA("ProximityPrompt") then
			existingPrompt.ObjectText = "Fishmonger"
			existingPrompt:SetAttribute("IsHarborBuyer", true)
		else
			local anchor = resolveAnchorPart(srcInst)
			if anchor then
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "SellFishPrompt"
				prompt.ActionText = "Sell Fish"
				prompt.ObjectText = "Fishmonger"
				prompt.HoldDuration = 0
				prompt.MaxActivationDistance = 12
				prompt.RequiresLineOfSight = false
				prompt:SetAttribute("IsHarborBuyer", true)
				prompt.Parent = anchor
			end
		end
	end

	-- 3. Lantern Harbor & tagged GearStall stands
	local gearSources: { Instance } = {}
	for _, tagged in ipairs(CollectionService:GetTagged(EconomyConstants.GEAR_STALL_TAG)) do
		table.insert(gearSources, tagged)
	end
	local harborGear = getHarborPad("HarborGearStallPad")
	if harborGear then
		if not CollectionService:HasTag(harborGear, EconomyConstants.NET_SHOP_ANCHOR_TAG) then
			CollectionService:AddTag(harborGear, EconomyConstants.NET_SHOP_ANCHOR_TAG)
		end
		if harborGear:GetAttribute("ShopZoneId") == nil then
			harborGear:SetAttribute("ShopZoneId", "LanternHarbor")
		end
		if harborGear:GetAttribute("MaxBuyDistance") == nil then
			harborGear:SetAttribute("MaxBuyDistance", EconomyConstants.SHOP_PROXIMITY_STUDS)
		end
		table.insert(gearSources, harborGear)
	end
	for _, srcInst in ipairs(gearSources) do
		local existingPrompt = srcInst:FindFirstChild("GearStallPrompt", true)
		if existingPrompt and existingPrompt:IsA("ProximityPrompt") then
			existingPrompt.ObjectText = "Pip"
		else
			local anchor = resolveAnchorPart(srcInst)
			if anchor then
				local prompt = Instance.new("ProximityPrompt")
				prompt.Name = "GearStallPrompt"
				prompt.ActionText = "Browse Nets"
				prompt.ObjectText = "Pip"
				prompt.HoldDuration = 0
				prompt.MaxActivationDistance = 12
				prompt.RequiresLineOfSight = false
				prompt.Parent = anchor
			end
		end
	end

	-- 3b. Outer-Zone Floating Supply Rafts (NetShopAnchor)
	local outerWaters = workspace:FindFirstChild("OuterWaters")
	if outerWaters then
		for _, raftInfo in ipairs(OUTER_RAFT_FALLBACKS) do
			local raft = outerWaters:FindFirstChild(raftInfo.name)
			if raft then
				if not CollectionService:HasTag(raft, EconomyConstants.NET_SHOP_ANCHOR_TAG) then
					CollectionService:AddTag(raft, EconomyConstants.NET_SHOP_ANCHOR_TAG)
				end
				if raft:GetAttribute("ShopZoneId") == nil then
					raft:SetAttribute("ShopZoneId", raftInfo.zoneId)
				end
				if raft:GetAttribute("MaxBuyDistance") == nil then
					raft:SetAttribute("MaxBuyDistance", EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS)
				end
				if raft:GetAttribute("IsSupplyRaft") == nil then
					raft:SetAttribute("IsSupplyRaft", true)
				end
				local existingPrompt = raft:FindFirstChild("NetShopPrompt", true)
				if existingPrompt and existingPrompt:IsA("ProximityPrompt") then
					existingPrompt.ObjectText = raftInfo.label
					existingPrompt:SetAttribute("ShopZoneId", raftInfo.zoneId)
					existingPrompt:SetAttribute("MaxBuyDistance", EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS)
				else
					local anchor = resolveAnchorPart(raft)
					if anchor then
						local prompt = Instance.new("ProximityPrompt")
						prompt.Name = "NetShopPrompt"
						prompt.ActionText = "Browse Nets"
						prompt.ObjectText = raftInfo.label
						prompt.HoldDuration = 0
						prompt.MaxActivationDistance = 30
						prompt.RequiresLineOfSight = false
						prompt:SetAttribute("ShopZoneId", raftInfo.zoneId)
						prompt:SetAttribute("MaxBuyDistance", EconomyConstants.RAFT_SHOP_PROXIMITY_STUDS)
						prompt.Parent = anchor
					end
				end
			end
		end
	end

	-- 4. Tagged Quest NPCs prompt sync & fallback creation
	for _, inst in ipairs(CollectionService:GetTagged(EconomyConstants.QUEST_NPC_TAG)) do
		local npcIdAttr = inst:GetAttribute("QuestNpcId")
		local npcId = if typeof(npcIdAttr) == "string" then npcIdAttr else inst.Name
		local npcSpec = NpcQuestsConfig.GetNpc(npcId)
		if npcSpec then
			local existingPrompt = inst:FindFirstChild("QuestNpcPrompt", true)
			if existingPrompt and existingPrompt:IsA("ProximityPrompt") then
				existingPrompt.ObjectText = npcSpec.DisplayName
				existingPrompt:SetAttribute("QuestNpcId", npcSpec.Id)
			else
				local anchor = resolveAnchorPart(inst)
				if anchor then
					local prompt = Instance.new("ProximityPrompt")
					prompt.Name = "QuestNpcPrompt"
					prompt.ActionText = "Talk"
					prompt.ObjectText = npcSpec.DisplayName
					prompt.HoldDuration = 0
					prompt.MaxActivationDistance = 10
					prompt.RequiresLineOfSight = false
					prompt:SetAttribute("QuestNpcId", npcSpec.Id)
					prompt.Parent = anchor
				end
			end
		end
	end
end

local function checkActionDebounce(player: Player): boolean
	local now = os.clock()
	local last = lastActionAt[player]
	if last and now - last < EconomyConstants.DEBOUNCE_SECONDS then
		return false
	end
	lastActionAt[player] = now
	return true
end

local function onRequestEconomySync(player: Player)
	local now = os.clock()
	local last = lastSyncAt[player]
	if last and now - last < EconomyConstants.SYNC_DEBOUNCE_SECONDS then
		return
	end
	lastSyncAt[player] = now
	PlayerInventoryService.SyncPlayer(player, true, true)
end

local function onSellFish(player: Player, payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	if payload.mode ~= "All" and payload.mode ~= "Selected" then
		return
	end
	if not checkActionDebounce(player) then
		return
	end

	if not EconomyService.IsNearFishBuyer(player) then
		return
	end

	local uids: { string }? = nil
	if payload.mode == "Selected" then
		if typeof(payload.fishUids) ~= "table" or #payload.fishUids == 0 then
			return
		end
		if #payload.fishUids > math.max(PlayerInventoryService.GetBagCapacity(player), 300) then
			return
		end
		uids = {}
		for _, rawUid in ipairs(payload.fishUids) do
			if typeof(rawUid) ~= "string" or #rawUid == 0 or #rawUid > 64 then
				return
			end
			table.insert(uids :: { string }, rawUid)
		end
	end

	local soldCount, coinsEarned, newCoins = PlayerInventoryService.SellFish(player, payload.mode, uids)
	if soldCount > 0 then
		remotes.SellCompleted:FireClient(player, {
			soldCount = soldCount,
			coinsEarned = coinsEarned,
			newCoins = newCoins,
		})
	end
end

local function onSetShowcaseSlot(player: Player, payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	local slotIndex = payload.slotIndex
	if typeof(slotIndex) ~= "number" or slotIndex ~= slotIndex or math.abs(slotIndex) == math.huge or math.floor(slotIndex) ~= slotIndex then
		return
	end
	if slotIndex < 1 or slotIndex > EconomyConstants.SHOWCASE_SLOT_COUNT then
		return
	end

	local fishUid: string? = nil
	if payload.fishUid ~= nil then
		if typeof(payload.fishUid) ~= "string" or #payload.fishUid == 0 or #payload.fishUid > 64 then
			return
		end
		fishUid = payload.fishUid
	end

	if not checkActionDebounce(player) then
		return
	end

	local playerPos = getAlivePlayerPos(player)
	local slotPart = findShowcaseSlotPart(slotIndex)
	if not playerPos or not slotPart then
		return
	end
	if (playerPos - slotPart.Position).Magnitude > EconomyConstants.SHOWCASE_PROXIMITY_STUDS then
		return
	end

	PlayerInventoryService.SetShowcaseSlot(player, slotIndex, fishUid)
end

local function onClaimShowcaseCoins(player: Player, payload: any)
	if typeof(payload) ~= "table" then
		return
	end
	local slotIndex = payload.slotIndex
	if typeof(slotIndex) ~= "number" or slotIndex ~= slotIndex or math.abs(slotIndex) == math.huge or math.floor(slotIndex) ~= slotIndex then
		return
	end
	if slotIndex < 1 or slotIndex > EconomyConstants.SHOWCASE_SLOT_COUNT then
		return
	end
	if not checkActionDebounce(player) then
		return
	end

	local playerPos = getAlivePlayerPos(player)
	local slotPart = findShowcaseSlotPart(slotIndex)
	if not playerPos or not slotPart then
		return
	end
	if (playerPos - slotPart.Position).Magnitude > EconomyConstants.SHOWCASE_PROXIMITY_STUDS then
		return
	end

	PlayerInventoryService.ClaimShowcaseCoins(player, slotIndex)
end

local function onBuyNet(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.netId) ~= "string" then
		return
	end
	if #payload.netId == 0 or #payload.netId > 32 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end

	local netSpec = NetConfig.Get(payload.netId)
	if not netSpec then
		remotes.NetShopResult:FireClient(player, {
			action = "Buy",
			ok = false,
			netId = payload.netId,
			errorCode = "INVALID_NET",
		})
		return
	end

	local zoneOk, zoneErr = EconomyService.ValidateNetShopZone(player, netSpec.ShopZoneId)
	if not zoneOk then
		remotes.NetShopResult:FireClient(player, {
			action = "Buy",
			ok = false,
			netId = netSpec.Id,
			errorCode = zoneErr or "TOO_FAR",
		})
		return
	end

	local ok, errCode, coinsSpent = PlayerInventoryService.BuyNet(player, netSpec.Id)
	remotes.NetShopResult:FireClient(player, {
		action = "Buy",
		ok = ok,
		netId = netSpec.Id,
		coinsSpent = if ok then coinsSpent else nil,
		errorCode = errCode,
	})
end

local function onEquipNet(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.netId) ~= "string" then
		return
	end
	if #payload.netId == 0 or #payload.netId > 32 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, errCode = PlayerInventoryService.EquipNet(player, payload.netId)
	remotes.NetShopResult:FireClient(player, {
		action = "Equip",
		ok = ok,
		netId = payload.netId,
		errorCode = errCode,
	})
end

local function onClaimFishBookReward(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.claimType) ~= "string" then
		return
	end
	local claimType = payload.claimType
	if claimType ~= "Species" and claimType ~= "Milestone" and claimType ~= "All" then
		return
	end

	local targetId: string? = nil
	if claimType ~= "All" then
		if typeof(payload.targetId) ~= "string" or #payload.targetId == 0 or #payload.targetId > 32 then
			return
		end
		targetId = payload.targetId
	end

	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, claimedCount, coinsEarned, newCoins, errCode =
		PlayerInventoryService.ClaimFishBookReward(player, claimType, targetId)
	remotes.FishBookRewardResult:FireClient(player, {
		ok = ok,
		claimType = claimType,
		targetId = targetId,
		claimedCount = claimedCount,
		coinsEarned = coinsEarned,
		newCoins = newCoins,
		errorCode = errCode,
	})
end

local function onClaimDailyTaskReward(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.claimType) ~= "string" then
		return
	end
	local claimType = payload.claimType
	if claimType ~= "Task" and claimType ~= "Bonus" and claimType ~= "All" then
		return
	end

	local targetId: string? = nil
	if claimType == "Task" then
		if typeof(payload.targetId) ~= "string" or #payload.targetId == 0 or #payload.targetId > 32 then
			return
		end
		targetId = payload.targetId
	end

	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, claimedCount, coinsEarned, xpEarned, newCoins, errCode =
		PlayerInventoryService.ClaimDailyTaskReward(player, claimType, targetId)
	remotes.DailyTaskRewardResult:FireClient(player, {
		ok = ok,
		claimType = claimType,
		targetId = targetId,
		claimedCount = claimedCount,
		coinsEarned = coinsEarned,
		xpEarned = xpEarned,
		newCoins = newCoins,
		errorCode = errCode,
	})
end

local function validateQuestAction(
	player: Player,
	payload: any,
	actionName: string
): NpcQuestsConfig.QuestSpec?
	if typeof(payload) ~= "table" or typeof(payload.questId) ~= "string" then
		return nil
	end
	local questId = payload.questId
	if #questId == 0 or #questId > 48 then
		return nil
	end
	if not checkActionDebounce(player) then
		return nil
	end

	local quest = NpcQuestsConfig.GetQuest(questId)
	if not quest then
		remotes.NpcQuestActionResult:FireClient(player, {
			action = actionName,
			ok = false,
			questId = questId,
			errorCode = "INVALID_QUEST",
		})
		return nil
	end

	if not EconomyService.IsNearQuestNpc(player, quest.NpcId) then
		remotes.NpcQuestActionResult:FireClient(player, {
			action = actionName,
			ok = false,
			questId = quest.Id,
			errorCode = "TOO_FAR",
		})
		return nil
	end

	return quest
end

local function onAcceptNpcQuest(player: Player, payload: any)
	local quest = validateQuestAction(player, payload, "Accept")
	if not quest then
		return
	end

	local ok, errCode = PlayerInventoryService.AcceptNpcQuest(player, quest.Id)
	remotes.NpcQuestActionResult:FireClient(player, {
		action = "Accept",
		ok = ok,
		questId = quest.Id,
		errorCode = errCode,
	})
end

local function onTurnInNpcQuest(player: Player, payload: any)
	local quest = validateQuestAction(player, payload, "TurnIn")
	if not quest then
		return
	end

	local ok, coinsEarned, xpEarned, consumedCount, errCode =
		PlayerInventoryService.TurnInNpcQuest(player, quest.Id)
	remotes.NpcQuestActionResult:FireClient(player, {
		action = "TurnIn",
		ok = ok,
		questId = quest.Id,
		coinsEarned = if ok then coinsEarned else nil,
		xpEarned = if ok then xpEarned else nil,
		consumedCount = if ok then consumedCount else nil,
		errorCode = errCode,
	})
end

local function onBuyCosmetic(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.cosmeticId) ~= "string" then
		return
	end
	local cosmeticId = payload.cosmeticId
	if #cosmeticId == 0 or #cosmeticId > 48 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local spec = CosmeticsConfig.Get(cosmeticId)
	if not spec then
		remotes.CosmeticActionResult:FireClient(player, {
			action = "Buy",
			ok = false,
			cosmeticId = cosmeticId,
			errorCode = "INVALID_COSMETIC",
		})
		return
	end

	if spec.Currency == "Coins" then
		local ok, coinsSpent, errCode = PlayerInventoryService.BuyCoinCosmetic(player, spec.Id)
		remotes.CosmeticActionResult:FireClient(player, {
			action = "Buy",
			ok = ok,
			cosmeticId = spec.Id,
			slot = spec.Slot,
			coinsSpent = if ok then coinsSpent else nil,
			errorCode = errCode,
		})
		return
	end

	local action, ok, gamePassId, isMockRobux, errCode = MonetizationService.RequestRobuxCosmetic(player, spec)
	remotes.CosmeticActionResult:FireClient(player, {
		action = action,
		ok = ok,
		cosmeticId = spec.Id,
		slot = spec.Slot,
		gamePassId = gamePassId,
		isMockRobux = isMockRobux,
		errorCode = errCode,
	})
end

local function onEquipCosmetic(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.slot) ~= "string" then
		return
	end
	local slot = payload.slot
	if not CosmeticsConfig.IsValidSlot(slot) then
		return
	end

	local cosmeticId: string? = nil
	if payload.cosmeticId ~= nil then
		if typeof(payload.cosmeticId) ~= "string" or #payload.cosmeticId == 0 or #payload.cosmeticId > 48 then
			return
		end
		cosmeticId = payload.cosmeticId
	end

	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, actionName, errCode = PlayerInventoryService.EquipCosmetic(player, slot, cosmeticId)
	remotes.CosmeticActionResult:FireClient(player, {
		action = actionName,
		ok = ok,
		cosmeticId = cosmeticId,
		slot = slot,
		errorCode = errCode,
	})
end

local function onBuyNetUpgrade(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.netId) ~= "string" or typeof(payload.statId) ~= "string" then
		return
	end
	local rawNetId = payload.netId
	local statId = payload.statId
	if #rawNetId == 0 or #rawNetId > 48 or #statId == 0 or #statId > 48 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end

	local currentLevel = PlayerInventoryService.GetNetUpgradeLevel(player, rawNetId, statId)
	if not (EconomyService.IsNearFishBuyer(player) or EconomyService.IsNearGearStall(player)) then
		remotes.UpgradeActionResult:FireClient(player, {
			category = "Net",
			action = "Buy",
			ok = false,
			targetId = rawNetId,
			upgradeId = statId,
			level = currentLevel,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, nextLevel, cost, errCode = PlayerInventoryService.BuyNetUpgrade(player, rawNetId, statId)
	remotes.UpgradeActionResult:FireClient(player, {
		category = "Net",
		action = "Buy",
		ok = ok,
		targetId = rawNetId,
		upgradeId = statId,
		level = nextLevel,
		cost = cost,
		errorCode = errCode,
	})
end

local function onBuyBoatUpgrade(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.boatId) ~= "string" or typeof(payload.upgradeId) ~= "string" then
		return
	end
	local boatId = payload.boatId
	local upgradeId = payload.upgradeId
	if #boatId == 0 or #boatId > 48 or #upgradeId == 0 or #upgradeId > 48 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end

	local currentLevel = PlayerInventoryService.GetBoatUpgradeLevel(player, boatId, upgradeId)
	if not isNearBoatDock(player) then
		remotes.UpgradeActionResult:FireClient(player, {
			category = "Boat",
			action = "Buy",
			ok = false,
			targetId = boatId,
			upgradeId = upgradeId,
			level = currentLevel,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, nextLevel, cost, errCode = PlayerInventoryService.BuyBoatUpgrade(player, boatId, upgradeId)
	remotes.UpgradeActionResult:FireClient(player, {
		category = "Boat",
		action = "Buy",
		ok = ok,
		targetId = boatId,
		upgradeId = upgradeId,
		level = nextLevel,
		cost = cost,
		errorCode = errCode,
	})
end

local function onBuyShowcaseUpgrade(player: Player)
	if not checkActionDebounce(player) then
		return
	end

	local currentLevel = PlayerInventoryService.GetShowcaseUpgradeLevel(player)
	if not (EconomyService.IsNearFishBuyer(player) or EconomyService.IsNearGearStall(player)) then
		remotes.UpgradeActionResult:FireClient(player, {
			category = "Showcase",
			action = "Buy",
			ok = false,
			upgradeId = UpgradesConfig.SHOWCASE_UPGRADE.Id,
			level = currentLevel,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, nextLevel, cost, errCode = PlayerInventoryService.BuyShowcaseUpgrade(player)
	remotes.UpgradeActionResult:FireClient(player, {
		category = "Showcase",
		action = "Buy",
		ok = ok,
		upgradeId = UpgradesConfig.SHOWCASE_UPGRADE.Id,
		level = nextLevel,
		cost = cost,
		errorCode = errCode,
	})
end

local function onBuyBait(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.baitId) ~= "string" then
		return
	end
	if #payload.baitId == 0 or #payload.baitId > 32 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local spec = BaitConfig.Get(payload.baitId)
	if not spec then
		remotes.BaitActionResult:FireClient(player, {
			action = "Buy",
			ok = false,
			baitId = payload.baitId,
			errorCode = "INVALID_BAIT",
		})
		return
	end

	if not (EconomyService.IsNearFishBuyer(player) or EconomyService.IsNearGearStall(player)) then
		remotes.BaitActionResult:FireClient(player, {
			action = "Buy",
			ok = false,
			baitId = spec.Id,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, newCharges, coinsSpent, errCode = PlayerInventoryService.BuyBait(player, spec.Id)
	remotes.BaitActionResult:FireClient(player, {
		action = "Buy",
		ok = ok,
		baitId = spec.Id,
		charges = newCharges,
		coinsSpent = coinsSpent,
		errorCode = errCode,
	})
end

local function onEquipBait(player: Player, payload: any)
	if payload ~= nil and typeof(payload) ~= "table" then
		return
	end
	local rawBaitId = if typeof(payload) == "table" then payload.baitId else nil
	if rawBaitId ~= nil and typeof(rawBaitId) ~= "string" then
		return
	end
	if typeof(rawBaitId) == "string" and (#rawBaitId == 0 or #rawBaitId > 32) then
		return
	end
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, actionName, charges, errCode = PlayerInventoryService.EquipBait(player, rawBaitId)
	remotes.BaitActionResult:FireClient(player, {
		action = actionName or (if rawBaitId == nil then "Unequip" else "Equip"),
		ok = ok,
		baitId = rawBaitId,
		charges = charges,
		errorCode = errCode,
	})
end

local function onClaimWeeklyTaskReward(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.claimType) ~= "string" then
		return
	end
	local claimType = payload.claimType
	if claimType ~= "Task" and claimType ~= "Bonus" and claimType ~= "All" then
		return
	end

	local targetId: string? = nil
	if claimType == "Task" then
		if typeof(payload.targetId) ~= "string" or #payload.targetId == 0 or #payload.targetId > 48 then
			return
		end
		targetId = payload.targetId
	end

	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end

	local ok, claimedCount, coinsEarned, xpEarned, newCoins, errCode =
		PlayerInventoryService.ClaimWeeklyTaskReward(player, claimType, targetId)
	remotes.WeeklyTaskRewardResult:FireClient(player, {
		ok = ok,
		claimType = claimType,
		targetId = targetId,
		claimedCount = claimedCount,
		coinsEarned = coinsEarned,
		xpEarned = xpEarned,
		newCoins = newCoins,
		errorCode = errCode,
	})
end

local function onUnlockNetEnchantSlot(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.netId) ~= "string" then
		return
	end
	local rawNetId = payload.netId
	if #rawNetId == 0 or #rawNetId > 48 then
		return
	end
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end
	if not (EconomyService.IsNearFishBuyer(player) or EconomyService.IsNearGearStall(player)) then
		remotes.EnchantActionResult:FireClient(player, {
			action = "UnlockSlot",
			ok = false,
			netId = rawNetId,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, unlockedSlots, coinsSpent, errCode = PlayerInventoryService.UnlockNetEnchantSlot(player, rawNetId)
	remotes.EnchantActionResult:FireClient(player, {
		action = "UnlockSlot",
		ok = ok,
		netId = rawNetId,
		slotIndex = if ok then unlockedSlots else nil,
		unlockedSlots = unlockedSlots,
		coinsSpent = coinsSpent,
		errorCode = errCode,
	})
end

local function onRollNetEnchant(player: Player, payload: any)
	if typeof(payload) ~= "table" or typeof(payload.netId) ~= "string" then
		return
	end
	local rawNetId = payload.netId
	local slotIndex = payload.slotIndex
	if #rawNetId == 0 or #rawNetId > 48 then
		return
	end
	if typeof(slotIndex) ~= "number"
		or slotIndex ~= slotIndex
		or math.abs(slotIndex) == math.huge
		or slotIndex ~= math.floor(slotIndex)
		or slotIndex < 1
		or slotIndex > EnchantsConfig.MAX_SLOTS
	then
		return
	end
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		return
	end
	if not (EconomyService.IsNearFishBuyer(player) or EconomyService.IsNearGearStall(player)) then
		remotes.EnchantActionResult:FireClient(player, {
			action = "Roll",
			ok = false,
			netId = rawNetId,
			slotIndex = slotIndex,
			errorCode = "TOO_FAR",
		})
		return
	end

	local ok, enchantId, unlockedSlots, coinsSpent, errCode =
		PlayerInventoryService.RollNetEnchant(player, rawNetId, slotIndex)
	remotes.EnchantActionResult:FireClient(player, {
		action = "Roll",
		ok = ok,
		netId = rawNetId,
		slotIndex = slotIndex,
		enchantId = enchantId,
		unlockedSlots = unlockedSlots,
		coinsSpent = coinsSpent,
		errorCode = errCode,
	})
end

local function onRequestRebirth(player: Player)
	if not checkActionDebounce(player) then
		return
	end
	if not getAlivePlayerPos(player) then
		remotes.RebirthResult:FireClient(player, {
			ok = false,
			errorCode = "NOT_ALIVE",
		})
		return
	end

	local _, resultPayload = PlayerInventoryService.PerformRebirth(player)
	remotes.RebirthResult:FireClient(player, resultPayload)
end

function EconomyService.Init(economyRemotes: EconomyRemotes)
	remotes = economyRemotes
	ensureWorldPrompts()

	remotes.RequestEconomySync.OnServerEvent:Connect(onRequestEconomySync)
	remotes.SellFish.OnServerEvent:Connect(onSellFish)
	remotes.SetShowcaseSlot.OnServerEvent:Connect(onSetShowcaseSlot)
	remotes.ClaimShowcaseCoins.OnServerEvent:Connect(onClaimShowcaseCoins)
	remotes.BuyNet.OnServerEvent:Connect(onBuyNet)
	remotes.EquipNet.OnServerEvent:Connect(onEquipNet)
	remotes.ClaimFishBookReward.OnServerEvent:Connect(onClaimFishBookReward)
	remotes.ClaimDailyTaskReward.OnServerEvent:Connect(onClaimDailyTaskReward)
	remotes.AcceptNpcQuest.OnServerEvent:Connect(onAcceptNpcQuest)
	remotes.TurnInNpcQuest.OnServerEvent:Connect(onTurnInNpcQuest)
	remotes.BuyCosmetic.OnServerEvent:Connect(onBuyCosmetic)
	remotes.EquipCosmetic.OnServerEvent:Connect(onEquipCosmetic)
	remotes.BuyNetUpgrade.OnServerEvent:Connect(onBuyNetUpgrade)
	remotes.BuyBoatUpgrade.OnServerEvent:Connect(onBuyBoatUpgrade)
	remotes.BuyShowcaseUpgrade.OnServerEvent:Connect(onBuyShowcaseUpgrade)
	remotes.BuyBait.OnServerEvent:Connect(onBuyBait)
	remotes.EquipBait.OnServerEvent:Connect(onEquipBait)
	remotes.ClaimWeeklyTaskReward.OnServerEvent:Connect(onClaimWeeklyTaskReward)
	remotes.UnlockNetEnchantSlot.OnServerEvent:Connect(onUnlockNetEnchantSlot)
	remotes.RollNetEnchant.OnServerEvent:Connect(onRollNetEnchant)
	remotes.RequestRebirth.OnServerEvent:Connect(onRequestRebirth)

	Players.PlayerRemoving:Connect(function(player: Player)
		lastActionAt[player] = nil
		lastSyncAt[player] = nil
	end)
end

return EconomyService
