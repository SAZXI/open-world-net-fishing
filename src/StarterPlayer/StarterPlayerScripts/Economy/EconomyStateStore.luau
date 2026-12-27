--!strict
--[[
	Client-side mirror of player coins, fish bag, 3 showcase slots,
	owned/equipped nets, boats, Fish Book, Fishing License, and Daily Tasks state.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local DailyTasksConfig = require(Shared:WaitForChild("DailyTasksConfig"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))
local WeeklyTasksConfig = require(Shared:WaitForChild("WeeklyTasksConfig"))

export type FishInstance = {
	uid: string,
	fishId: string,
	rarity: string,
	weight: number,
	sizeTier: string,
	oddsDenom: number,
	mutations: { string },
	value: number,
}

export type ShowcaseSlotState = {
	slotIndex: number,
	fish: FishInstance?,
	coinsPerSecond: number,
	storedCoins: number,
	maxStoredCoins: number,
}

export type FishBookEntryState = {
	count: number,
	bestWeight: number,
	bestSizeTier: string?,
	mutations: { string },
	rewardClaimed: boolean,
}

export type FishBookState = {
	entries: { [string]: FishBookEntryState },
	claimedMilestones: { [string]: boolean },
}

export type LicenseClientState = {
	level: number,
	xp: number,
	xpToNext: number,
	rankTitle: string,
	luckBonus: number,
	maxLevel: number,
}

export type LicenseLevelUpPayload = {
	oldLevel: number,
	newLevel: number,
	rankTitle: string,
	rankChanged: boolean,
	coinsAwarded: number,
	newBagCapacity: number,
	luckBonus: number,
}

export type DailyTaskClientEntry = {
	id: string,
	progress: number,
	claimed: boolean,
}

export type DailyTasksClientState = {
	dayKey: number,
	resetAtUnix: number,
	tasks: { DailyTaskClientEntry },
	bonusClaimed: boolean,
}

export type WeeklyTasksClientState = {
	weekKey: number,
	resetAtUnix: number,
	tasks: { DailyTaskClientEntry },
	bonusClaimed: boolean,
}

export type DailyTaskRewardResultPayload = {
	ok: boolean,
	claimType: string,
	targetId: string?,
	claimedCount: number,
	coinsEarned: number,
	xpEarned: number,
	newCoins: number,
	errorCode: string?,
}

export type WeeklyTaskRewardResultPayload = DailyTaskRewardResultPayload

export type BaitActionResultPayload = {
	action: string,
	ok: boolean,
	baitId: string?,
	charges: number?,
	coinsSpent: number?,
	errorCode: string?,
}

export type NetShopResultPayload = {
	action: string,
	ok: boolean,
	netId: string,
	coinsSpent: number?,
	errorCode: string?,
}

export type FishBookRewardResultPayload = {
	ok: boolean,
	claimType: string,
	targetId: string?,
	claimedCount: number,
	coinsEarned: number,
	newCoins: number,
	errorCode: string?,
}

export type NpcQuestsClientState = {
	activeQuestIds: { string },
	completedQuestIds: { string },
}

export type NpcQuestActionResultPayload = {
	action: string,
	ok: boolean,
	questId: string,
	coinsEarned: number?,
	xpEarned: number?,
	consumedCount: number?,
	errorCode: string?,
}

export type CosmeticsClientState = {
	ownedCosmetics: { [string]: boolean },
	equippedCosmetics: { [string]: string },
}

export type CosmeticActionResultPayload = {
	action: string,
	ok: boolean,
	cosmeticId: string?,
	slot: string?,
	coinsSpent: number?,
	gamePassId: number?,
	isMockRobux: boolean?,
	errorCode: string?,
}

export type UpgradeActionResultPayload = {
	category: string,
	action: string,
	ok: boolean,
	targetId: string?,
	upgradeId: string,
	level: number,
	cost: number?,
	errorCode: string?,
}

export type RebirthResultPayload = {
	ok: boolean,
	rebirths: number?,
	highestLicenseLevel: number?,
	rebirthLuckBonus: number?,
	extraUpgradeLevels: number?,
	bagCapacity: number?,
	requiredLicenseLevel: number?,
	requiredTotalCatches: number?,
	errorCode: string?,
}

export type NestedUpgradesMap = { [string]: { [string]: number } }

export type NetEnchantRecord = {
	unlockedSlots: number,
	slots: { [number]: string },
}
export type NetEnchantsMap = { [string]: NetEnchantRecord }

export type EnchantActionResultPayload = {
	action: string,
	ok: boolean,
	netId: string,
	slotIndex: number?,
	enchantId: string?,
	unlockedSlots: number?,
	coinsSpent: number?,
	errorCode: string?,
}

export type CareerRecordsState = {
	totalHauls: number,
	totalCatches: number,
	perfectChallenges: number,
	heaviestWeightKg: number,
	heaviestSpeciesId: string?,
	bestValueCoins: number,
	bestValueLabel: string?,
}

export type EconomyClientState = {
	coins: number,
	bagCapacity: number,
	fish: { FishInstance },
	crate: { FishInstance },
	showcase: { [number]: ShowcaseSlotState },
	ownedNets: { [string]: boolean },
	equippedNetId: string,
	ownedBoats: { [string]: boolean },
	equippedBoatId: string?,
	hasActiveBoat: boolean,
	fishBook: FishBookState,
	license: LicenseClientState,
	highestLicenseLevel: number,
	rebirths: number,
	dailyTasks: DailyTasksClientState,
	weeklyTasks: WeeklyTasksClientState,
	quests: NpcQuestsClientState,
	cosmetics: CosmeticsClientState,
	netUpgrades: NestedUpgradesMap,
	boatUpgrades: NestedUpgradesMap,
	showcaseUpgradeLevel: number,
	netEnchants: NetEnchantsMap,
	baitCharges: { [string]: number },
	equippedBaitId: string?,
	records: CareerRecordsState,
}

export type EconomyClientRemotes = {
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
	RebirthResult: RemoteEvent,
}

local function buildInitialDailyTasks(): DailyTasksClientState
	local dayKey = DailyTasksConfig.GetUtcDayKey()
	local ids = DailyTasksConfig.GetDailyTasksForDay(dayKey)
	local tasks = table.create(#ids)
	for i, id in ipairs(ids) do
		tasks[i] = {
			id = id,
			progress = 0,
			claimed = false,
		}
	end
	return {
		dayKey = dayKey,
		resetAtUnix = DailyTasksConfig.GetResetAtUnix(dayKey),
		tasks = tasks,
		bonusClaimed = false,
	}
end

local function buildInitialWeeklyTasks(): WeeklyTasksClientState
	local weekKey = WeeklyTasksConfig.GetUtcWeekKey()
	local ids = WeeklyTasksConfig.GetWeeklyTasksForWeek(weekKey)
	local tasks = table.create(#ids)
	for i, id in ipairs(ids) do
		tasks[i] = {
			id = id,
			progress = 0,
			claimed = false,
		}
	end
	return {
		weekKey = weekKey,
		resetAtUnix = WeeklyTasksConfig.GetResetAtUnix(weekKey),
		tasks = tasks,
		bonusClaimed = false,
	}
end

local EconomyStateStore = {}

local state: EconomyClientState = {
	coins = 0,
	bagCapacity = 100,
	fish = {},
	crate = {},
	showcase = {
		[1] = { slotIndex = 1, fish = nil, coinsPerSecond = 0, storedCoins = 0, maxStoredCoins = 0 },
		[2] = { slotIndex = 2, fish = nil, coinsPerSecond = 0, storedCoins = 0, maxStoredCoins = 0 },
		[3] = { slotIndex = 3, fish = nil, coinsPerSecond = 0, storedCoins = 0, maxStoredCoins = 0 },
	},
	ownedNets = {
		Twine = true,
	},
	equippedNetId = "Twine",
	ownedBoats = {},
	equippedBoatId = nil,
	hasActiveBoat = false,
	fishBook = {
		entries = {},
		claimedMilestones = {},
	},
	license = {
		level = 1,
		xp = 0,
		xpToNext = 240,
		rankTitle = "Deckhand",
		luckBonus = 0,
		maxLevel = 50,
	},
	highestLicenseLevel = 1,
	rebirths = 0,
	dailyTasks = buildInitialDailyTasks(),
	weeklyTasks = buildInitialWeeklyTasks(),
	quests = {
		activeQuestIds = {},
		completedQuestIds = {},
	},
	cosmetics = {
		ownedCosmetics = {},
		equippedCosmetics = {},
	},
	netUpgrades = {},
	boatUpgrades = {},
	showcaseUpgradeLevel = 0,
	netEnchants = {},
	baitCharges = {},
	equippedBaitId = nil,
	records = {
		totalHauls = 0,
		totalCatches = 0,
		perfectChallenges = 0,
		heaviestWeightKg = 0,
		heaviestSpeciesId = nil,
		bestValueCoins = 0,
		bestValueLabel = nil,
	},
}

local stateListeners: { (EconomyClientState) -> () } = {}
local sellListeners: { ({ soldCount: number, coinsEarned: number, newCoins: number }) -> () } = {}
local netShopListeners: { (NetShopResultPayload) -> () } = {}
local fishBookRewardListeners: { (FishBookRewardResultPayload) -> () } = {}
local licenseLevelUpListeners: { (LicenseLevelUpPayload) -> () } = {}
local dailyTaskRewardListeners: { (DailyTaskRewardResultPayload) -> () } = {}
local npcQuestActionListeners: { (NpcQuestActionResultPayload) -> () } = {}
local cosmeticActionListeners: { (CosmeticActionResultPayload) -> () } = {}
local upgradeActionListeners: { (UpgradeActionResultPayload) -> () } = {}
local baitActionListeners: { (BaitActionResultPayload) -> () } = {}
local weeklyTaskRewardListeners: { (WeeklyTaskRewardResultPayload) -> () } = {}
local enchantActionListeners: { (EnchantActionResultPayload) -> () } = {}
local rebirthListeners: { (RebirthResultPayload) -> () } = {}

local function notifyState()
	for _, fn in ipairs(stateListeners) do
		fn(state)
	end
end

function EconomyStateStore.GetState(): EconomyClientState
	return state
end

function EconomyStateStore.Subscribe(fn: (EconomyClientState) -> ())
	table.insert(stateListeners, fn)
	fn(state)
end

function EconomyStateStore.OnSellCompleted(fn: ({ soldCount: number, coinsEarned: number, newCoins: number }) -> ())
	table.insert(sellListeners, fn)
end

function EconomyStateStore.OnNetShopResult(fn: (NetShopResultPayload) -> ())
	table.insert(netShopListeners, fn)
end

function EconomyStateStore.OnFishBookRewardResult(fn: (FishBookRewardResultPayload) -> ())
	table.insert(fishBookRewardListeners, fn)
end

function EconomyStateStore.OnLicenseLevelUp(fn: (LicenseLevelUpPayload) -> ())
	table.insert(licenseLevelUpListeners, fn)
end

function EconomyStateStore.OnDailyTaskRewardResult(fn: (DailyTaskRewardResultPayload) -> ())
	table.insert(dailyTaskRewardListeners, fn)
end

function EconomyStateStore.OnNpcQuestActionResult(fn: (NpcQuestActionResultPayload) -> ())
	table.insert(npcQuestActionListeners, fn)
end

function EconomyStateStore.OnCosmeticActionResult(fn: (CosmeticActionResultPayload) -> ())
	table.insert(cosmeticActionListeners, fn)
end

function EconomyStateStore.OnUpgradeActionResult(fn: (UpgradeActionResultPayload) -> ())
	table.insert(upgradeActionListeners, fn)
end

function EconomyStateStore.OnBaitActionResult(fn: (BaitActionResultPayload) -> ())
	table.insert(baitActionListeners, fn)
end

function EconomyStateStore.OnWeeklyTaskRewardResult(fn: (WeeklyTaskRewardResultPayload) -> ())
	table.insert(weeklyTaskRewardListeners, fn)
end

function EconomyStateStore.OnEnchantActionResult(fn: (EnchantActionResultPayload) -> ())
	table.insert(enchantActionListeners, fn)
end

function EconomyStateStore.OnRebirthResult(fn: (RebirthResultPayload) -> ())
	table.insert(rebirthListeners, fn)
end

function EconomyStateStore.SetHasActiveBoat(active: boolean)
	state.hasActiveBoat = active
	notifyState()
end

local function normalizeFishInstance(rawFish: any): FishInstance?
	if typeof(rawFish) ~= "table" or typeof(rawFish.fishId) ~= "string" then
		return nil
	end
	local rarity = if typeof(rawFish.rarity) == "string" then rawFish.rarity else "Common"
	local muts: { string } = {}
	if typeof(rawFish.mutations) == "table" then
		for _, m in ipairs(rawFish.mutations) do
			if typeof(m) == "string" then
				table.insert(muts, m)
			end
		end
	end
	local sizeTier = FishConfig.ResolveSizeTier(if typeof(rawFish.sizeTier) == "string" then rawFish.sizeTier else nil).Id
	local oddsDenom = if typeof(rawFish.oddsDenom) == "number" and rawFish.oddsDenom == rawFish.oddsDenom and rawFish.oddsDenom >= 1
		then math.floor(rawFish.oddsDenom + 0.5)
		else FishConfig.ComputeCatchOdds(rarity, muts, sizeTier, rawFish.fishId)
	return {
		uid = if typeof(rawFish.uid) == "string" then rawFish.uid else "",
		fishId = rawFish.fishId,
		rarity = rarity,
		weight = if typeof(rawFish.weight) == "number" then rawFish.weight else 0,
		sizeTier = sizeTier,
		oddsDenom = oddsDenom,
		mutations = muts,
		value = if typeof(rawFish.value) == "number" then rawFish.value else 0,
	}
end

function EconomyStateStore.Init(remotes: EconomyClientRemotes)
	remotes.EconomyStateChanged.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		if typeof(payload.coins) == "number" then
			state.coins = payload.coins
		end
		if typeof(payload.bagCapacity) == "number" then
			state.bagCapacity = payload.bagCapacity
		end
		if typeof(payload.fish) == "table" then
			local nextFish: { FishInstance } = {}
			for _, rawFish in ipairs(payload.fish) do
				local norm = normalizeFishInstance(rawFish)
				if norm then
					table.insert(nextFish, norm)
				end
			end
			state.fish = nextFish
		end
		if typeof(payload.crate) == "table" then
			local nextCrate: { FishInstance } = {}
			for _, rawFish in ipairs(payload.crate) do
				local fish = normalizeFishInstance(rawFish)
				if fish then table.insert(nextCrate, fish) end
			end
			state.crate = nextCrate
		end
		if typeof(payload.showcaseUpgradeLevel) == "number" then
			state.showcaseUpgradeLevel = payload.showcaseUpgradeLevel
		end
		if typeof(payload.showcase) == "table" then
			local yieldMult = UpgradesConfig.GetShowcaseYieldMultiplier(state.showcaseUpgradeLevel)
			for _, slotEntry in ipairs(payload.showcase) do
				if typeof(slotEntry) == "table" and typeof(slotEntry.slotIndex) == "number" then
					local idx = slotEntry.slotIndex
					if idx >= 1 and idx <= 3 then
						local normFish = normalizeFishInstance(slotEntry.fish)
						local ratePerSec = if typeof(slotEntry.coinsPerSecond) == "number"
								and slotEntry.coinsPerSecond == slotEntry.coinsPerSecond
								and math.abs(slotEntry.coinsPerSecond) < math.huge
								and slotEntry.coinsPerSecond > 0
							then slotEntry.coinsPerSecond
							elseif typeof(slotEntry.coinsPerMinute) == "number"
								and slotEntry.coinsPerMinute == slotEntry.coinsPerMinute
								and math.abs(slotEntry.coinsPerMinute) < math.huge
								and slotEntry.coinsPerMinute > 0
							then math.max(1, math.floor(slotEntry.coinsPerMinute / 60 + 0.5))
							elseif normFish
							then math.max(1, math.floor(EconomyConstants.ComputeCoinsPerSecond(normFish.oddsDenom) * yieldMult + 0.5))
							else 0
						local maxStored = if typeof(slotEntry.maxStoredCoins) == "number"
								and slotEntry.maxStoredCoins == slotEntry.maxStoredCoins
								and math.abs(slotEntry.maxStoredCoins) < math.huge
								and slotEntry.maxStoredCoins >= 500
							then slotEntry.maxStoredCoins
							elseif normFish
							then EconomyConstants.ComputeMaxStoredCoinsFromRate(ratePerSec)
							else 0
						local stored = if typeof(slotEntry.storedCoins) == "number"
								and slotEntry.storedCoins == slotEntry.storedCoins
								and math.abs(slotEntry.storedCoins) < math.huge
								and slotEntry.storedCoins > 0
							then (if maxStored > 0 then math.min(slotEntry.storedCoins, maxStored) else slotEntry.storedCoins)
							else 0
						state.showcase[idx] = {
							slotIndex = idx,
							fish = normFish,
							coinsPerSecond = ratePerSec,
							storedCoins = stored,
							maxStoredCoins = maxStored,
						}
					end
				end
			end
		end
		if typeof(payload.ownedNets) == "table" then
			local nextOwned: { [string]: boolean } = {}
			for _, netId in ipairs(payload.ownedNets) do
				if typeof(netId) == "string" then
					nextOwned[netId] = true
				end
			end
			state.ownedNets = nextOwned
		end
		if typeof(payload.equippedNetId) == "string" then
			state.equippedNetId = payload.equippedNetId
		end
		if typeof(payload.ownedBoats) == "table" then
			local nextBoats: { [string]: boolean } = {}
			for _, boatId in ipairs(payload.ownedBoats) do
				if typeof(boatId) == "string" then
					nextBoats[boatId] = true
				end
			end
			state.ownedBoats = nextBoats
		end
		if payload.equippedBoatId ~= nil then
			state.equippedBoatId = if typeof(payload.equippedBoatId) == "string" then payload.equippedBoatId else nil
		end
		if typeof(payload.fishBook) == "table" then
			local nextEntries: { [string]: FishBookEntryState } = {}
			if typeof(payload.fishBook.entries) == "table" then
				for fishId, rawEntry in pairs(payload.fishBook.entries) do
					if typeof(fishId) == "string" and typeof(rawEntry) == "table" then
						local muts: { string } = {}
						if typeof(rawEntry.mutations) == "table" then
							for _, m in ipairs(rawEntry.mutations) do
								if typeof(m) == "string" then
									table.insert(muts, m)
								end
							end
						end
						nextEntries[fishId] = {
							count = if typeof(rawEntry.count) == "number" then rawEntry.count else 0,
							bestWeight = if typeof(rawEntry.bestWeight) == "number" then rawEntry.bestWeight else 0,
							bestSizeTier = if typeof(rawEntry.bestSizeTier) == "string"
								then FishConfig.ResolveSizeTier(rawEntry.bestSizeTier).Id
								else nil,
							mutations = muts,
							rewardClaimed = rawEntry.rewardClaimed == true,
						}
					end
				end
			end

			local nextMilestones: { [string]: boolean } = {}
			if typeof(payload.fishBook.claimedMilestones) == "table" then
				for mId, claimed in pairs(payload.fishBook.claimedMilestones) do
					if typeof(mId) == "string" and claimed == true then
						nextMilestones[mId] = true
					end
				end
			end

			state.fishBook = {
				entries = nextEntries,
				claimedMilestones = nextMilestones,
			}
		end
		if typeof(payload.license) == "table" then
			local lic = payload.license
			state.license = {
				level = if typeof(lic.level) == "number" then lic.level else state.license.level,
				xp = if typeof(lic.xp) == "number" then lic.xp else state.license.xp,
				xpToNext = if typeof(lic.xpToNext) == "number" then lic.xpToNext else state.license.xpToNext,
				rankTitle = if typeof(lic.rankTitle) == "string" then lic.rankTitle else state.license.rankTitle,
				luckBonus = if typeof(lic.luckBonus) == "number" then lic.luckBonus else state.license.luckBonus,
				maxLevel = if typeof(lic.maxLevel) == "number" then lic.maxLevel else state.license.maxLevel,
			}
		end
		if typeof(payload.highestLicenseLevel) == "number" then
			state.highestLicenseLevel = payload.highestLicenseLevel
		end
		if typeof(payload.rebirths) == "number" then
			state.rebirths = payload.rebirths
		end
		if typeof(payload.dailyTasks) == "table" then
			local dt = payload.dailyTasks
			local nextTasks: { DailyTaskClientEntry } = {}
			if typeof(dt.tasks) == "table" then
				for _, rawTask in ipairs(dt.tasks) do
					if typeof(rawTask) == "table" and typeof(rawTask.id) == "string" then
						table.insert(nextTasks, {
							id = rawTask.id,
							progress = if typeof(rawTask.progress) == "number" then rawTask.progress else 0,
							claimed = rawTask.claimed == true,
						})
					end
				end
			end
			state.dailyTasks = {
				dayKey = if typeof(dt.dayKey) == "number" then dt.dayKey else state.dailyTasks.dayKey,
				resetAtUnix = if typeof(dt.resetAtUnix) == "number"
					then dt.resetAtUnix
					else DailyTasksConfig.GetResetAtUnix(state.dailyTasks.dayKey),
				tasks = nextTasks,
				bonusClaimed = dt.bonusClaimed == true,
			}
		end
		if typeof(payload.weeklyTasks) == "table" then
			local wt = payload.weeklyTasks
			local nextWeekly: { DailyTaskClientEntry } = {}
			if typeof(wt.tasks) == "table" then
				for _, rawTask in ipairs(wt.tasks) do
					if typeof(rawTask) == "table" and typeof(rawTask.id) == "string" then
						table.insert(nextWeekly, {
							id = rawTask.id,
							progress = if typeof(rawTask.progress) == "number" then rawTask.progress else 0,
							claimed = rawTask.claimed == true,
						})
					end
				end
			end
			state.weeklyTasks = {
				weekKey = if typeof(wt.weekKey) == "number" then wt.weekKey else state.weeklyTasks.weekKey,
				resetAtUnix = if typeof(wt.resetAtUnix) == "number"
					then wt.resetAtUnix
					else WeeklyTasksConfig.GetResetAtUnix(state.weeklyTasks.weekKey),
				tasks = nextWeekly,
				bonusClaimed = wt.bonusClaimed == true,
			}
		end
		if typeof(payload.quests) == "table" then
			local nextActive: { string } = {}
			if typeof(payload.quests.activeQuestIds) == "table" then
				for _, qId in ipairs(payload.quests.activeQuestIds) do
					if typeof(qId) == "string" then
						table.insert(nextActive, qId)
					end
				end
			end
			local nextCompleted: { string } = {}
			if typeof(payload.quests.completedQuestIds) == "table" then
				for _, qId in ipairs(payload.quests.completedQuestIds) do
					if typeof(qId) == "string" then
						table.insert(nextCompleted, qId)
					end
				end
			end
			state.quests = {
				activeQuestIds = nextActive,
				completedQuestIds = nextCompleted,
			}
		end
		if typeof(payload.cosmetics) == "table" then
			local nextOwned: { [string]: boolean } = {}
			if typeof(payload.cosmetics.ownedCosmetics) == "table" then
				for _, id in ipairs(payload.cosmetics.ownedCosmetics) do
					if typeof(id) == "string" then
						nextOwned[id] = true
					end
				end
			end
			local nextEquipped: { [string]: string } = {}
			if typeof(payload.cosmetics.equippedCosmetics) == "table" then
				for slot, id in pairs(payload.cosmetics.equippedCosmetics) do
					if typeof(slot) == "string" and typeof(id) == "string" then
						nextEquipped[slot] = id
					end
				end
			end
			state.cosmetics = {
				ownedCosmetics = nextOwned,
				equippedCosmetics = nextEquipped,
			}
		end
		if typeof(payload.netUpgrades) == "table" then
			local nextNets: NestedUpgradesMap = {}
			for netId, rawStats in pairs(payload.netUpgrades) do
				if typeof(netId) == "string" and typeof(rawStats) == "table" then
					local statsMap: { [string]: number } = {}
					for statId, lv in pairs(rawStats) do
						if typeof(statId) == "string" and typeof(lv) == "number" then
							statsMap[statId] = lv
						end
					end
					nextNets[netId] = statsMap
				end
			end
			state.netUpgrades = nextNets
		end
		if typeof(payload.boatUpgrades) == "table" then
			local nextBoats: NestedUpgradesMap = {}
			for boatId, rawUpgrades in pairs(payload.boatUpgrades) do
				if typeof(boatId) == "string" and typeof(rawUpgrades) == "table" then
					local upgMap: { [string]: number } = {}
					for upgId, lv in pairs(rawUpgrades) do
						if typeof(upgId) == "string" and typeof(lv) == "number" then
							upgMap[upgId] = lv
						end
					end
					nextBoats[boatId] = upgMap
				end
			end
			state.boatUpgrades = nextBoats
		end
		if typeof(payload.netEnchants) == "table" then
			local nextEnchants: NetEnchantsMap = {}
			for netId, rawRec in pairs(payload.netEnchants) do
				if typeof(netId) == "string" and typeof(rawRec) == "table" then
					local cleanSlots: { [number]: string } = {}
					if typeof(rawRec.slots) == "table" then
						for rawKey, enchantId in pairs(rawRec.slots) do
							local slotIdx = tonumber(rawKey)
							if slotIdx and typeof(enchantId) == "string" then
								cleanSlots[math.floor(slotIdx)] = enchantId
							end
						end
					end
					nextEnchants[netId] = {
						unlockedSlots = if typeof(rawRec.unlockedSlots) == "number"
							then math.max(0, math.floor(rawRec.unlockedSlots))
							else 0,
						slots = cleanSlots,
					}
				end
			end
			state.netEnchants = nextEnchants
		end
		if typeof(payload.baitCharges) == "table" then
			local nextCharges: { [string]: number } = {}
			for baitId, count in pairs(payload.baitCharges) do
				if typeof(baitId) == "string" and typeof(count) == "number" and count > 0 then
					nextCharges[baitId] = math.floor(count)
				end
			end
			state.baitCharges = nextCharges
			state.equippedBaitId = if typeof(payload.equippedBaitId) == "string" and (nextCharges[payload.equippedBaitId] or 0) > 0
				then payload.equippedBaitId
				else nil
		elseif typeof(payload.equippedBaitId) == "string" then
			state.equippedBaitId = payload.equippedBaitId
		end
		if typeof(payload.records) == "table" then
			local rec = payload.records
			state.records = {
				totalHauls = if typeof(rec.totalHauls) == "number" then rec.totalHauls else state.records.totalHauls,
				totalCatches = if typeof(rec.totalCatches) == "number" then rec.totalCatches else state.records.totalCatches,
				perfectChallenges = if typeof(rec.perfectChallenges) == "number"
					then rec.perfectChallenges
					else state.records.perfectChallenges,
				heaviestWeightKg = if typeof(rec.heaviestWeightKg) == "number"
					then rec.heaviestWeightKg
					else state.records.heaviestWeightKg,
				heaviestSpeciesId = if typeof(rec.heaviestSpeciesId) == "string" and #rec.heaviestSpeciesId > 0
					then rec.heaviestSpeciesId
					else nil,
				bestValueCoins = if typeof(rec.bestValueCoins) == "number"
					then rec.bestValueCoins
					else state.records.bestValueCoins,
				bestValueLabel = if typeof(rec.bestValueLabel) == "string" and #rec.bestValueLabel > 0
					then rec.bestValueLabel
					else nil,
			}
		end
		notifyState()
	end)

	remotes.SellCompleted.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(sellListeners) do
			fn(payload)
		end
	end)

	remotes.NetShopResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(netShopListeners) do
			fn(payload)
		end
	end)

	remotes.FishBookRewardResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(fishBookRewardListeners) do
			fn(payload)
		end
	end)

	remotes.LicenseLevelUp.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(licenseLevelUpListeners) do
			fn(payload)
		end
	end)

	remotes.DailyTaskRewardResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(dailyTaskRewardListeners) do
			fn(payload)
		end
	end)

	remotes.NpcQuestActionResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(npcQuestActionListeners) do
			fn(payload)
		end
	end)

	remotes.CosmeticActionResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(cosmeticActionListeners) do
			fn(payload)
		end
	end)

	remotes.UpgradeActionResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(upgradeActionListeners) do
			fn(payload)
		end
	end)

	remotes.BaitActionResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(baitActionListeners) do
			fn(payload)
		end
	end)

	remotes.WeeklyTaskRewardResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(weeklyTaskRewardListeners) do
			fn(payload)
		end
	end)

	remotes.EnchantActionResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(enchantActionListeners) do
			fn(payload)
		end
	end)

	remotes.RebirthResult.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" then
			return
		end
		for _, fn in ipairs(rebirthListeners) do
			fn(payload)
		end
	end)

	remotes.RequestEconomySync:FireServer()
end

return EconomyStateStore
