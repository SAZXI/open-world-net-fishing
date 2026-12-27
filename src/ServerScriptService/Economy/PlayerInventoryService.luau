--!strict
--[[
	Server-authoritative inventory, Coins (mirrored to leaderstats.Coins),
	3 passive-income Showcase Slots, Net ownership, and DataStore hydration/flushing.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BaitConfig = require(Shared:WaitForChild("BaitConfig"))
local BoatConfig = require(Shared:WaitForChild("BoatConfig"))
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local CosmeticsConfig = require(Shared:WaitForChild("CosmeticsConfig"))
local DailyTasksConfig = require(Shared:WaitForChild("DailyTasksConfig"))
local EconomyConstants = require(Shared:WaitForChild("EconomyConstants"))
local EnchantsConfig = require(Shared:WaitForChild("EnchantsConfig"))
local FishConfig = require(Shared:WaitForChild("FishConfig"))
local NetConfig = require(Shared:WaitForChild("NetConfig"))
local NpcQuestsConfig = require(Shared:WaitForChild("NpcQuestsConfig"))
local SeasonRankConfig = require(Shared:WaitForChild("SeasonRankConfig"))
local StoryEpisodesConfig = require(Shared:WaitForChild("StoryEpisodesConfig"))
local UpgradesConfig = require(Shared:WaitForChild("UpgradesConfig"))
local WeeklyTasksConfig = require(Shared:WaitForChild("WeeklyTasksConfig"))

local DataStorePersistenceService = require(script.Parent:WaitForChild("DataStorePersistenceService"))
local InventoryTransactionRules = require(script.Parent:WaitForChild("InventoryTransactionRules"))
local ProfileFinalization = require(script.Parent:WaitForChild("ProfileFinalization"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))
local CRATE_CAPACITY = 20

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
	fractionalCoins: number,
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

export type LicenseState = {
	level: number,
	xp: number,
}

export type DailyTaskProgressEntry = {
	id: string,
	progress: number,
	claimed: boolean,
}

export type DailyTasksState = {
	dayKey: number,
	tasks: { DailyTaskProgressEntry },
	bonusClaimed: boolean,
}

export type WeeklyTasksState = {
	weekKey: number,
	tasks: { DailyTaskProgressEntry },
	bonusClaimed: boolean,
}

export type QuestsState = {
	activeQuestIds: { string },
	completedQuestIds: { string },
}

export type CosmeticsState = {
	ownedCosmetics: { [string]: boolean },
	equippedCosmetics: { [string]: string },
}

export type UpgradesMap = { [string]: number }
export type NestedUpgradesMap = { [string]: UpgradesMap }

export type NetEnchantRecord = {
	unlockedSlots: number,
	slots: { [number]: string },
}
export type NetEnchantsMap = { [string]: NetEnchantRecord }

export type NetEnchantEffects = {
	capacityBonus: number,
	reachBonus: number,
	intervalMult: number,
	deepZoneLuckBonus: number,
	mutationChanceMult: number,
	autoSellWeave: boolean,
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

export type PityState = {
	rarityDryStreak: number,
	mutationDryStreak: number,
}

export type StoryPersistenceState = {
	unlockedIds: { string },
	completedIds: { string },
}

export type SeasonRankHooks = {
	onProfileLoaded: ((Player) -> ())?,
	onProfileFlushed: ((Player, boolean) -> ())?,
	onTaskCompleted: ((Player, "Daily" | "Weekly", boolean) -> ())?,
}

export type CareerBoardSummary = {
	userId: number,
	playerName: string,
	displayName: string,
	licenseLevel: number,
	rankTitle: string,
	rebirths: number,
	discoveredCount: number,
	totalHauls: number,
	totalCatches: number,
	perfectChallenges: number,
	heaviestWeightKg: number,
	heaviestSpeciesId: string?,
	bestValueCoins: number,
	bestValueLabel: string?,
}

export type StoryEvalSnapshot = {
	fishBookEntries: { [string]: boolean },
	discoveredCount: number,
	ownedNets: { [string]: boolean },
	hasAnyBoat: boolean,
	hasShowcaseFish: boolean,
	licenseLevel: number,
	totalHauls: number,
}

type PlayerProfile = {
	player: Player,
	coins: number,
	coinsValueObj: IntValue?,
	fish: { FishInstance },
	crate: { FishInstance },
	pilotDisplay: boolean,
	showcase: { [number]: ShowcaseSlotState },
	ownedNets: { [string]: boolean },
	equippedNetId: string,
	ownedBoats: { [string]: boolean },
	equippedBoatId: string?,
	fishBook: FishBookState,
	license: LicenseState,
	highestLicenseLevel: number,
	rebirths: number,
	dailyTasks: DailyTasksState,
	weeklyTasks: WeeklyTasksState,
	quests: QuestsState,
	cosmetics: CosmeticsState,
	netUpgrades: NestedUpgradesMap,
	boatUpgrades: NestedUpgradesMap,
	showcaseUpgradeLevel: number,
	netEnchants: NetEnchantsMap,
	boatUpgradesVersion: number,
	baitCharges: { [string]: number },
	equippedBaitId: string?,
	records: CareerRecordsState,
	pity: PityState,
	story: StoryPersistenceState,
	seasonRank: SeasonRankConfig.SeasonRankPersistenceState,
	loaded: boolean,
	loadFailed: boolean,
	dirty: boolean,
	isSaving: boolean,
	isLoading: boolean,
	finalization: ProfileFinalization.State,
}

local VALID_MUTATIONS: { [string]: boolean } = {}
for _, mut in ipairs(FishConfig.Mutations) do
	VALID_MUTATIONS[mut.Id] = true
end

local PlayerInventoryService = {}

local profiles: { [Player]: PlayerProfile } = {}

local function getMutableProfile(player: Player): PlayerProfile?
	local profile = profiles[player]
	if profile and not ProfileFinalization.IsClosing(profile.finalization) then
		return profile
	end
	return nil
end
local stateChangedRemote: RemoteEvent? = nil
local licenseLevelUpRemote: RemoteEvent? = nil
local storyEventSink: ((Player, string) -> ())? = nil
local seasonRankHooks: SeasonRankHooks? = nil
local recordsChangedListeners: { (Player) -> () } = {}
local accrualThread: thread? = nil
local enchantRng = Random.new()

local function notifyStoryEvent(player: Player, reason: string)
	if storyEventSink then
		task.spawn(storyEventSink, player, reason)
	end
end

local function notifyRecordsChanged(player: Player)
	for _, fn in ipairs(recordsChangedListeners) do
		task.spawn(function()
			pcall(fn, player)
		end)
	end
end

local function cloneFish(fish: FishInstance): FishInstance
	return {
		uid = fish.uid,
		fishId = fish.fishId,
		rarity = fish.rarity,
		weight = fish.weight,
		sizeTier = fish.sizeTier,
		oddsDenom = fish.oddsDenom,
		mutations = table.clone(fish.mutations),
		value = fish.value,
	}
end

local function serializeFishList(list: { FishInstance }): { FishInstance }
	local out = table.create(#list)
	for i, fish in ipairs(list) do
		out[i] = cloneFish(fish)
	end
	return out
end

local function serializeShowcase(showcase: { [number]: ShowcaseSlotState }, showcaseUpgradeLevel: number?)
	local out = table.create(EconomyConstants.SHOWCASE_SLOT_COUNT)
	local yieldMult = UpgradesConfig.GetShowcaseYieldMultiplier(showcaseUpgradeLevel or 0)
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local slot = showcase[idx]
		if slot and slot.fish then
			local fishCopy = cloneFish(slot.fish)
			local rate = if typeof(slot.coinsPerSecond) == "number"
					and slot.coinsPerSecond == slot.coinsPerSecond
					and math.abs(slot.coinsPerSecond) < math.huge
					and slot.coinsPerSecond > 0
				then math.floor(slot.coinsPerSecond + 0.5)
				else math.max(
					1,
					math.floor(EconomyConstants.ComputeCoinsPerSecond(fishCopy.oddsDenom) * yieldMult + 0.5)
				)
			local maxCap = if typeof(slot.maxStoredCoins) == "number"
					and slot.maxStoredCoins == slot.maxStoredCoins
					and math.abs(slot.maxStoredCoins) < math.huge
					and slot.maxStoredCoins >= 500
				then math.floor(slot.maxStoredCoins + 0.5)
				else EconomyConstants.ComputeMaxStoredCoinsFromRate(rate)
			local stored = if typeof(slot.storedCoins) == "number"
					and slot.storedCoins == slot.storedCoins
					and math.abs(slot.storedCoins) < math.huge
					and slot.storedCoins > 0
				then math.clamp(math.floor(slot.storedCoins), 0, maxCap)
				else 0
			out[idx] = {
				slotIndex = idx,
				fish = fishCopy,
				coinsPerSecond = rate,
				coinsPerMinute = rate * 60,
				storedCoins = stored,
				maxStoredCoins = maxCap,
			}
		else
			out[idx] = {
				slotIndex = idx,
				fish = nil,
				coinsPerSecond = 0,
				coinsPerMinute = 0,
				storedCoins = 0,
				maxStoredCoins = 0,
			}
		end
	end
	return out
end

local function serializeOwnedNets(ownedNets: { [string]: boolean }): { string }
	local out: { string } = {}
	for _, netId in ipairs(NetConfig.Order) do
		if ownedNets[netId] then
			table.insert(out, netId)
		end
	end
	return out
end

local function serializeOwnedBoats(ownedBoats: { [string]: boolean }): { string }
	local out: { string } = {}
	for boatId, owned in pairs(ownedBoats) do
		if owned then
			table.insert(out, boatId)
		end
	end
	table.sort(out)
	return out
end

local function serializeFishBook(fishBook: FishBookState)
	local entries: { [string]: FishBookEntryState } = {}
	for fishId, entry in pairs(fishBook.entries) do
		entries[fishId] = {
			count = entry.count,
			bestWeight = entry.bestWeight,
			bestSizeTier = entry.bestSizeTier,
			mutations = table.clone(entry.mutations),
			rewardClaimed = entry.rewardClaimed,
		}
	end

	local claimedMilestones: { [string]: boolean } = {}
	for milestoneId, claimed in pairs(fishBook.claimedMilestones) do
		if claimed then
			claimedMilestones[milestoneId] = true
		end
	end

	return {
		entries = entries,
		claimedMilestones = claimedMilestones,
	}
end

local function serializeFishBookForSave(fishBook: FishBookState)
	local entries: { [string]: FishBookEntryState } = {}
	for fishId, entry in pairs(fishBook.entries) do
		entries[fishId] = {
			count = entry.count,
			bestWeight = entry.bestWeight,
			bestSizeTier = entry.bestSizeTier,
			mutations = table.clone(entry.mutations),
			rewardClaimed = entry.rewardClaimed,
		}
	end

	local claimedMilestones: { string } = {}
	for milestoneId, claimed in pairs(fishBook.claimedMilestones) do
		if claimed then
			table.insert(claimedMilestones, milestoneId)
		end
	end
	table.sort(claimedMilestones)

	return {
		entries = entries,
		claimedMilestones = claimedMilestones,
	}
end

local function getEquippedBoatCargoBonus(profile: PlayerProfile): number
	local boatId = profile.equippedBoatId
	if typeof(boatId) ~= "string" then
		return 0
	end
	local boatMap = profile.boatUpgrades[boatId]
	local lv = if boatMap then boatMap.CargoHold else 0
	return UpgradesConfig.GetBoatCargoBonus(lv)
end

local function getExtraUpgradeLevels(profile: PlayerProfile): number
	return EconomyConstants.ComputeRebirthExtraUpgradeLevels(profile.rebirths)
end

local function getProfileBagCapacity(profile: PlayerProfile): number
	local peakLevel = math.max(profile.license.level, profile.highestLicenseLevel)
	return EconomyConstants.ComputeBagCapacity(peakLevel) + getEquippedBoatCargoBonus(profile)
end

local function serializeLicense(license: LicenseState)
	local rank = EconomyConstants.GetLicenseRank(license.level)
	return {
		level = license.level,
		xp = license.xp,
		xpToNext = EconomyConstants.GetLicenseXpToNext(license.level),
		rankTitle = rank.Title,
		luckBonus = EconomyConstants.ComputeLicenseLuckBonus(license.level),
		maxLevel = EconomyConstants.MAX_LICENSE_LEVEL,
	}
end

local function createFreshDailyTasks(dayKey: number, licenseLevel: number?): DailyTasksState
	local taskIds = DailyTasksConfig.GetDailyTasksForDay(dayKey, licenseLevel)
	local tasks = table.create(#taskIds)
	for i, id in ipairs(taskIds) do
		tasks[i] = {
			id = id,
			progress = 0,
			claimed = false,
		}
	end
	return {
		dayKey = dayKey,
		tasks = tasks,
		bonusClaimed = false,
	}
end

local function ensureDailyTasksCurrent(profile: PlayerProfile): boolean
	local todayKey = DailyTasksConfig.GetUtcDayKey()
	if profile.dailyTasks.dayKey ~= todayKey then
		profile.dailyTasks = createFreshDailyTasks(todayKey, profile.license.level)
		profile.dirty = true
		return true
	end
	return false
end

local function serializeDailyTasks(dt: DailyTasksState)
	local outTasks = table.create(#dt.tasks)
	for i, t in ipairs(dt.tasks) do
		outTasks[i] = {
			id = t.id,
			progress = t.progress,
			claimed = t.claimed,
		}
	end
	return {
		dayKey = dt.dayKey,
		resetAtUnix = DailyTasksConfig.GetResetAtUnix(dt.dayKey),
		tasks = outTasks,
		bonusClaimed = dt.bonusClaimed,
	}
end

local function serializeDailyTasksForSave(dt: DailyTasksState)
	local outTasks = table.create(#dt.tasks)
	for i, t in ipairs(dt.tasks) do
		outTasks[i] = {
			id = t.id,
			progress = t.progress,
			claimed = t.claimed,
		}
	end
	return {
		dayKey = dt.dayKey,
		tasks = outTasks,
		bonusClaimed = dt.bonusClaimed,
	}
end

local function createFreshWeeklyTasks(weekKey: number, licenseLevel: number?): WeeklyTasksState
	local taskIds = WeeklyTasksConfig.GetWeeklyTasksForWeek(weekKey, licenseLevel)
	local tasks = table.create(#taskIds)
	for i, id in ipairs(taskIds) do
		tasks[i] = {
			id = id,
			progress = 0,
			claimed = false,
		}
	end
	return {
		weekKey = weekKey,
		tasks = tasks,
		bonusClaimed = false,
	}
end

local function ensureWeeklyTasksCurrent(profile: PlayerProfile): boolean
	local thisWeekKey = WeeklyTasksConfig.GetUtcWeekKey()
	if profile.weeklyTasks.weekKey ~= thisWeekKey then
		profile.weeklyTasks = createFreshWeeklyTasks(thisWeekKey, profile.license.level)
		profile.dirty = true
		return true
	end
	return false
end

local function serializeWeeklyTasks(wt: WeeklyTasksState)
	local outTasks = table.create(#wt.tasks)
	for i, t in ipairs(wt.tasks) do
		outTasks[i] = {
			id = t.id,
			progress = t.progress,
			claimed = t.claimed,
		}
	end
	return {
		weekKey = wt.weekKey,
		resetAtUnix = WeeklyTasksConfig.GetResetAtUnix(wt.weekKey),
		tasks = outTasks,
		bonusClaimed = wt.bonusClaimed,
	}
end

local function serializeWeeklyTasksForSave(wt: WeeklyTasksState)
	local outTasks = table.create(#wt.tasks)
	for i, t in ipairs(wt.tasks) do
		outTasks[i] = {
			id = t.id,
			progress = t.progress,
			claimed = t.claimed,
		}
	end
	return {
		weekKey = wt.weekKey,
		tasks = outTasks,
		bonusClaimed = wt.bonusClaimed,
	}
end

local function serializeBaitCharges(charges: { [string]: number }): { [string]: number }
	local out: { [string]: number } = {}
	for _, baitId in ipairs(BaitConfig.Order) do
		local c = charges[baitId]
		if typeof(c) == "number" and c > 0 then
			out[baitId] = math.floor(c)
		end
	end
	return out
end

local function serializeQuests(quests: QuestsState): QuestsState
	return {
		activeQuestIds = table.clone(quests.activeQuestIds),
		completedQuestIds = table.clone(quests.completedQuestIds),
	}
end

local function serializeCosmetics(cosmetics: CosmeticsState)
	local ownedList: { string } = {}
	for _, id in ipairs(CosmeticsConfig.Order) do
		if cosmetics.ownedCosmetics[id] then
			table.insert(ownedList, id)
		end
	end
	local equippedMap: { [string]: string } = {}
	for _, slot in ipairs(CosmeticsConfig.SLOTS) do
		local eqId = cosmetics.equippedCosmetics[slot]
		if typeof(eqId) == "string" and cosmetics.ownedCosmetics[eqId] then
			equippedMap[slot] = eqId
		end
	end
	return {
		ownedCosmetics = ownedList,
		equippedCosmetics = equippedMap,
	}
end

local function syncCosmeticAttributes(profile: PlayerProfile)
	for _, slot in ipairs(CosmeticsConfig.SLOTS) do
		local attrName = CosmeticsConfig.GetAttributeName(slot)
		if attrName then
			local eqId = profile.cosmetics.equippedCosmetics[slot]
			profile.player:SetAttribute(attrName, if typeof(eqId) == "string" then eqId else nil)
		end
	end
end

local function serializeNestedUpgrades(src: NestedUpgradesMap): NestedUpgradesMap
	local out: NestedUpgradesMap = {}
	for targetId, statsMap in pairs(src) do
		local cleanStats: UpgradesMap = {}
		for statId, lv in pairs(statsMap) do
			if typeof(lv) == "number" and lv > 0 then
				cleanStats[statId] = math.floor(lv)
			end
		end
		if next(cleanStats) ~= nil then
			out[targetId] = cleanStats
		end
	end
	return out
end

local function reconcileNetUpgrades(rawMap: any, extraLevels: number?): (NestedUpgradesMap, boolean)
	local clean: NestedUpgradesMap = {}
	local migrated = false
	if typeof(rawMap) == "table" then
		for rawNetId, rawStats in pairs(rawMap) do
			local resolvedNetId = if typeof(rawNetId) == "string" then NetConfig.ResolveId(rawNetId) else nil
			local tierCap = if resolvedNetId then UpgradesConfig.GetNetTierCap(resolvedNetId, extraLevels) else 0
			if resolvedNetId and tierCap > 0 and typeof(rawStats) == "table" then
				if resolvedNetId ~= rawNetId then
					migrated = true
				end
				local cleanStats = clean[resolvedNetId] or {}
				for statId, rawLevel in pairs(rawStats) do
					if typeof(statId) == "string"
						and UpgradesConfig.GetNetStat(statId)
						and typeof(rawLevel) == "number"
						and rawLevel == rawLevel
						and math.abs(rawLevel) < math.huge
					then
						local clamped = UpgradesConfig.ClampNetStatLevel(resolvedNetId, rawLevel, extraLevels)
						if clamped > 0 then
							cleanStats[statId] = math.max(cleanStats[statId] or 0, clamped)
						end
						if clamped ~= rawLevel then
							migrated = true
						end
					else
						migrated = true
					end
				end
				if next(cleanStats) ~= nil then
					clean[resolvedNetId] = cleanStats
				end
			else
				migrated = true
			end
		end
	elseif rawMap ~= nil then
		migrated = true
	end
	return clean, migrated
end

local function reconcileBoatUpgrades(rawMap: any, extraLevels: number?): (NestedUpgradesMap, boolean)
	local clean: NestedUpgradesMap = {}
	local migrated = false
	if typeof(rawMap) == "table" then
		for rawBoatId, rawUpgrades in pairs(rawMap) do
			local boatSpec = if typeof(rawBoatId) == "string" then BoatConfig.Get(rawBoatId) else nil
			local tierCap = if boatSpec then UpgradesConfig.GetBoatTierCap(boatSpec.Id, extraLevels) else 0
			if boatSpec and tierCap > 0 and typeof(rawUpgrades) == "table" then
				local cleanStats: UpgradesMap = {}
				for upgradeId, rawLevel in pairs(rawUpgrades) do
					if typeof(upgradeId) == "string"
						and UpgradesConfig.GetBoatUpgrade(upgradeId)
						and typeof(rawLevel) == "number"
						and rawLevel == rawLevel
						and math.abs(rawLevel) < math.huge
					then
						local clamped = UpgradesConfig.ClampBoatUpgradeLevel(boatSpec.Id, rawLevel, extraLevels)
						if clamped > 0 then
							cleanStats[upgradeId] = clamped
						end
						if clamped ~= rawLevel then
							migrated = true
						end
					else
						migrated = true
					end
				end
				if next(cleanStats) ~= nil then
					clean[boatSpec.Id] = cleanStats
				end
			else
				migrated = true
			end
		end
	elseif rawMap ~= nil then
		migrated = true
	end
	return clean, migrated
end

local function serializeNetEnchants(map: NetEnchantsMap): { [string]: any }
	local out: { [string]: any } = {}
	for netId, rec in pairs(map) do
		local maxSlots = EnchantsConfig.GetMaxSlotsForNet(netId)
		local unlocked = math.clamp(math.floor(rec.unlockedSlots or 0), 0, maxSlots)
		local stringSlots: { [string]: string } = {}
		if typeof(rec.slots) == "table" then
			for idx = 1, unlocked do
				local enchantId = rec.slots[idx]
				if typeof(enchantId) == "string" and EnchantsConfig.Get(enchantId) then
					stringSlots[tostring(idx)] = enchantId
				end
			end
		end
		if unlocked > 0 or next(stringSlots) ~= nil then
			out[netId] = {
				unlockedSlots = unlocked,
				slots = stringSlots,
			}
		end
	end
	return out
end

local function reconcileNetEnchants(rawMap: any): (NetEnchantsMap, boolean)
	local clean: NetEnchantsMap = {}
	local migrated = false
	if typeof(rawMap) == "table" then
		for rawNetId, rawRec in pairs(rawMap) do
			local resolvedNetId = if typeof(rawNetId) == "string" then NetConfig.ResolveId(rawNetId) else nil
			local maxSlots = if resolvedNetId then EnchantsConfig.GetMaxSlotsForNet(resolvedNetId) else 0
			if resolvedNetId and maxSlots > 0 and typeof(rawRec) == "table" then
				if resolvedNetId ~= rawNetId then
					migrated = true
				end
				local rawUnlocked = rawRec.unlockedSlots
				local unlocked = 0
				if typeof(rawUnlocked) == "number" and rawUnlocked == rawUnlocked and math.abs(rawUnlocked) < math.huge then
					unlocked = math.clamp(math.floor(rawUnlocked), 0, maxSlots)
					if unlocked ~= rawUnlocked then
						migrated = true
					end
				elseif rawUnlocked ~= nil then
					migrated = true
				end

				local rec = clean[resolvedNetId]
				if not rec then
					rec = {
						unlockedSlots = unlocked,
						slots = {},
					}
				elseif unlocked > rec.unlockedSlots then
					rec.unlockedSlots = unlocked
				end

				local seenEnchant: { [string]: boolean } = {}
				for idx = 1, rec.unlockedSlots do
					local existingId = rec.slots[idx]
					if existingId then
						seenEnchant[existingId] = true
					end
				end

				if typeof(rawRec.slots) == "table" then
					for rawSlotKey, rawEnchantId in pairs(rawRec.slots) do
						local slotIdx = tonumber(rawSlotKey)
						local spec = if typeof(rawEnchantId) == "string" then EnchantsConfig.Get(rawEnchantId) else nil
						if slotIdx
							and slotIdx == math.floor(slotIdx)
							and slotIdx >= 1
							and slotIdx <= rec.unlockedSlots
							and spec
							and not seenEnchant[spec.Id]
							and not rec.slots[slotIdx]
						then
							seenEnchant[spec.Id] = true
							rec.slots[slotIdx] = spec.Id
						else
							migrated = true
						end
					end
				elseif rawRec.slots ~= nil then
					migrated = true
				end

				if rec.unlockedSlots > 0 or next(rec.slots) ~= nil then
					clean[resolvedNetId] = rec
				end
			else
				migrated = true
			end
		end
	elseif rawMap ~= nil then
		migrated = true
	end
	return clean, migrated
end

local function computeNetEnchantEffects(profile: PlayerProfile, netId: string?): NetEnchantEffects
	local out: NetEnchantEffects = {
		capacityBonus = 0,
		reachBonus = 0,
		intervalMult = 1.0,
		deepZoneLuckBonus = 0,
		mutationChanceMult = 1.0,
		autoSellWeave = false,
	}
	local resolvedId = NetConfig.ResolveId(netId or profile.equippedNetId)
	if not resolvedId then
		return out
	end
	local rec = profile.netEnchants[resolvedId]
	if not rec then
		return out
	end
	local unlocked = math.clamp(math.floor(rec.unlockedSlots or 0), 0, EnchantsConfig.GetMaxSlotsForNet(resolvedId))
	for idx = 1, unlocked do
		local enchantId = rec.slots[idx]
		local spec = if enchantId then EnchantsConfig.Get(enchantId) else nil
		if spec then
			if spec.CapacityBonus then
				out.capacityBonus += spec.CapacityBonus
			end
			if spec.ReachBonus then
				out.reachBonus += spec.ReachBonus
			end
			if spec.IntervalMultiplier and spec.IntervalMultiplier > 0 then
				out.intervalMult *= spec.IntervalMultiplier
			end
			if spec.DeepZoneLuckBonus then
				out.deepZoneLuckBonus += spec.DeepZoneLuckBonus
			end
			if spec.MutationChanceMultiplier and spec.MutationChanceMultiplier > 0 then
				out.mutationChanceMult *= spec.MutationChanceMultiplier
			end
			if spec.AutoSellCommonUncommon then
				out.autoSellWeave = true
			end
		end
	end
	return out
end

local function syncUpgradeAttributes(profile: PlayerProfile)
	local netMap = profile.netUpgrades[profile.equippedNetId]
	local effects = computeNetEnchantEffects(profile, profile.equippedNetId)
	local sizeBonus = UpgradesConfig.GetNetSizeBonus(if netMap then netMap.Size else 0) + effects.capacityBonus
	local reachBonus = UpgradesConfig.GetNetReachBonus(if netMap then netMap.Reach else 0) + effects.reachBonus
	profile.player:SetAttribute("EquippedNetSizeBonus", sizeBonus)
	profile.player:SetAttribute("EquippedNetReachBonus", reachBonus)
	profile.player:SetAttribute("BoatUpgradesVersion", profile.boatUpgradesVersion)
end

local function computeShowcaseSlotMetrics(fish: FishInstance, showcaseLevel: number): (number, number)
	local oddsDenom = if typeof(fish.oddsDenom) == "number"
			and fish.oddsDenom == fish.oddsDenom
			and math.abs(fish.oddsDenom) < math.huge
			and fish.oddsDenom >= 1
		then fish.oddsDenom
		else FishConfig.ComputeCatchOdds(fish.rarity, fish.mutations, fish.sizeTier, fish.fishId)
	local mult = UpgradesConfig.GetShowcaseYieldMultiplier(showcaseLevel)
	local baseRate = EconomyConstants.ComputeCoinsPerSecond(oddsDenom)
	local rate = math.max(1, math.floor(baseRate * mult + 0.5))
	local maxCap = EconomyConstants.ComputeMaxStoredCoinsFromRate(rate)
	return rate, maxCap
end

local function recomputeShowcaseRates(profile: PlayerProfile)
	local yieldLv = profile.showcaseUpgradeLevel
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local slot = profile.showcase[idx]
		if slot and slot.fish then
			local rate, maxCap = computeShowcaseSlotMetrics(slot.fish, yieldLv)
			slot.coinsPerSecond = rate
			slot.maxStoredCoins = maxCap
			if slot.storedCoins > maxCap then
				slot.storedCoins = maxCap
			end
		end
	end
end

local function updateCoins(profile: PlayerProfile, newCoins: number)
	profile.coins = InventoryTransactionRules.NormalizeCoins(newCoins)
	if profile.coinsValueObj and profile.coinsValueObj.Parent then
		profile.coinsValueObj.Value = profile.coins
	end
end

local function createDefaultRecords(): CareerRecordsState
	return {
		totalHauls = 0,
		totalCatches = 0,
		perfectChallenges = 0,
		heaviestWeightKg = 0,
		heaviestSpeciesId = nil,
		bestValueCoins = 0,
		bestValueLabel = nil,
	}
end

local function serializeRecords(records: CareerRecordsState): CareerRecordsState
	return {
		totalHauls = records.totalHauls,
		totalCatches = records.totalCatches,
		perfectChallenges = records.perfectChallenges,
		heaviestWeightKg = records.heaviestWeightKg,
		heaviestSpeciesId = records.heaviestSpeciesId,
		bestValueCoins = records.bestValueCoins,
		bestValueLabel = records.bestValueLabel,
	}
end

local function formatBestValueLabel(speciesId: string, mutations: { string }?): string
	local spec = FishConfig.Get(speciesId)
	local baseName = if spec then spec.DisplayName else speciesId
	if typeof(mutations) == "table" and #mutations > 0 then
		local cleanMuts: { string } = {}
		for i = 1, math.min(2, #mutations) do
			if typeof(mutations[i]) == "string" and #mutations[i] > 0 then
				table.insert(cleanMuts, mutations[i])
			end
		end
		if #cleanMuts > 0 then
			local full = string.format("%s %s", table.concat(cleanMuts, " + "), baseName)
			if #full > 64 then
				return string.sub(full, 1, 64)
			end
			return full
		end
	end
	if #baseName > 64 then
		return string.sub(baseName, 1, 64)
	end
	return baseName
end

local function updateCareerRecordsForFish(
	records: CareerRecordsState,
	speciesId: string,
	weight: number,
	value: number,
	mutations: { string }?
): boolean
	local changed = false
	local spec = FishConfig.Get(speciesId)
	local resolvedId = if spec then spec.Id else nil
	if resolvedId then
		local cleanWeight = if typeof(weight) == "number" and weight == weight and math.abs(weight) < math.huge and weight > 0
			then math.floor(weight * 100 + 0.5) / 100
			else 0
		if cleanWeight > records.heaviestWeightKg then
			records.heaviestWeightKg = cleanWeight
			records.heaviestSpeciesId = resolvedId
			changed = true
		end
		local cleanVal = if typeof(value) == "number" and value == value and math.abs(value) < math.huge and value > 0
			then math.floor(value)
			else 0
		if cleanVal > records.bestValueCoins then
			records.bestValueCoins = cleanVal
			records.bestValueLabel = formatBestValueLabel(resolvedId, mutations)
			changed = true
		end
	end
	return changed
end

local function emitEconomyState(
	profile: PlayerProfile,
	includeFish: boolean,
	includeShowcase: boolean,
	includeNets: boolean?,
	includeBoats: boolean?,
	includeFishBook: boolean?,
	includeLicense: boolean?,
	includeDailyTasks: boolean?,
	includeQuests: boolean?,
	includeCosmetics: boolean?,
	includeUpgrades: boolean?,
	includeRecords: boolean?,
	includeWeeklyTasks: boolean?,
	includeBait: boolean?,
	includeNetEnchants: boolean?
)
	if not stateChangedRemote or not profile.player.Parent then
		return
	end
	local payload: { [string]: any } = {
		coins = profile.coins,
		bagCapacity = getProfileBagCapacity(profile),
	}
	if includeFish then
		payload.fish = serializeFishList(profile.fish)
		payload.crate = serializeFishList(profile.crate)
	end
	if includeShowcase then
		payload.showcase = serializeShowcase(profile.showcase, profile.showcaseUpgradeLevel)
		if profile.loaded then
			if profile.player:GetAttribute("ShowcasePlotId")==1 and not profile.pilotDisplay then
				profile.pilotDisplay=true
				profile.dirty=true
			end
			if profile.pilotDisplay then PlotService.PublishDisplay(profile.player,profile.showcase) end
		end
	end
	if includeNets then
		payload.ownedNets = serializeOwnedNets(profile.ownedNets)
		payload.equippedNetId = profile.equippedNetId
	end
	if includeBoats then
		payload.ownedBoats = serializeOwnedBoats(profile.ownedBoats)
		payload.equippedBoatId = profile.equippedBoatId
	end
	if includeFishBook then
		payload.fishBook = serializeFishBook(profile.fishBook)
	end
	if includeLicense then
		payload.license = serializeLicense(profile.license)
		payload.highestLicenseLevel = profile.highestLicenseLevel
		payload.rebirths = profile.rebirths
	end
	if includeDailyTasks then
		payload.dailyTasks = serializeDailyTasks(profile.dailyTasks)
	end
	if includeQuests then
		payload.quests = serializeQuests(profile.quests)
	end
	if includeCosmetics then
		payload.cosmetics = serializeCosmetics(profile.cosmetics)
	end
	if includeUpgrades then
		payload.netUpgrades = serializeNestedUpgrades(profile.netUpgrades)
		payload.boatUpgrades = serializeNestedUpgrades(profile.boatUpgrades)
		payload.showcaseUpgradeLevel = profile.showcaseUpgradeLevel
	end
	if includeRecords then
		payload.records = serializeRecords(profile.records)
	end
	if includeWeeklyTasks then
		payload.weeklyTasks = serializeWeeklyTasks(profile.weeklyTasks)
	end
	if includeBait then
		payload.baitCharges = serializeBaitCharges(profile.baitCharges)
		payload.equippedBaitId = profile.equippedBaitId
	end
	if includeNetEnchants then
		payload.netEnchants = serializeNetEnchants(profile.netEnchants)
	end
	stateChangedRemote:FireClient(profile.player, payload)
end

local function setupLeaderstats(player: Player, initialCoins: number): IntValue
	local leaderstats = player:FindFirstChild("leaderstats")
	if not leaderstats then
		local folder = Instance.new("Folder")
		folder.Name = "leaderstats"
		folder.Parent = player
		leaderstats = folder
	end

	local existing = leaderstats:FindFirstChild("Coins")
	if existing and existing:IsA("IntValue") then
		existing.Value = initialCoins
		return existing
	end

	local coinsVal = Instance.new("IntValue")
	coinsVal.Name = "Coins"
	coinsVal.Value = initialCoins
	coinsVal.Parent = leaderstats
	return coinsVal
end

local function isFinitePositive(n: any): boolean
	return typeof(n) == "number" and n == n and math.abs(n) < math.huge and n > 0
end

local function isFiniteNonNegative(n: any): boolean
	return typeof(n) == "number" and n == n and math.abs(n) < math.huge and n >= 0
end

local function sanitizeSavedFish(rawFish: any): (FishInstance?, boolean)
	if typeof(rawFish) ~= "table" or typeof(rawFish.fishId) ~= "string" then
		return nil, false
	end
	local spec = FishConfig.Get(rawFish.fishId)
	if not spec then
		return nil, false
	end

	local wasMigrated = rawFish.fishId ~= spec.Id

	local uid = if typeof(rawFish.uid) == "string" and #rawFish.uid > 0 and #rawFish.uid <= 64
		then rawFish.uid
		else HttpService:GenerateGUID(false)

	local minWeightBound = spec.MinWeight * FishConfig.SizeTiers.Small.WeightMultMin
	local maxWeightBound = spec.MaxWeight * FishConfig.SizeTiers.Colossal.WeightMultMax
	local weight = if isFinitePositive(rawFish.weight)
		then math.floor(math.clamp(rawFish.weight, minWeightBound, maxWeightBound) * 100 + 0.5) / 100
		else spec.MinWeight

	local sizeTierSpec = FishConfig.ResolveSizeTier(if typeof(rawFish.sizeTier) == "string" then rawFish.sizeTier else nil)
	local sizeTier = sizeTierSpec.Id

	local mutations: { string } = {}
	local seenMut: { [string]: boolean } = {}
	if typeof(rawFish.mutations) == "table" then
		for _, mutId in ipairs(rawFish.mutations) do
			if typeof(mutId) == "string" and VALID_MUTATIONS[mutId] and not seenMut[mutId] then
				seenMut[mutId] = true
				table.insert(mutations, mutId)
				if #mutations >= 2 then
					break
				end
			end
		end
	end

	local value = if isFinitePositive(rawFish.value) and rawFish.value >= 1
		then math.floor(rawFish.value + 0.5)
		else FishConfig.GetValue(spec.Id, weight, mutations, sizeTier)

	local oddsDenom = if isFinitePositive(rawFish.oddsDenom)
		then math.max(1, math.floor(rawFish.oddsDenom + 0.5))
		else FishConfig.ComputeCatchOdds(spec.Rarity, mutations, sizeTier, spec.Id)

	return {
		uid = uid,
		fishId = spec.Id,
		rarity = spec.Rarity,
		weight = weight,
		sizeTier = sizeTier,
		oddsDenom = oddsDenom,
		mutations = mutations,
		value = value,
	}, wasMigrated
end

local function applyLicenseXp(profile: PlayerProfile, amount: number): (boolean, boolean)
	if typeof(amount) ~= "number" or amount ~= amount or math.abs(amount) == math.huge or amount <= 0 then
		return false, false
	end
	local wholeAmount = math.floor(amount)
	if wholeAmount <= 0 then
		return false, false
	end

	local license = profile.license
	if license.level >= EconomyConstants.MAX_LICENSE_LEVEL then
		if license.xp ~= 0 then
			license.xp = 0
			return true, false
		end
		return false, false
	end

	local oldLevel = license.level
	local oldRank = EconomyConstants.GetLicenseRank(oldLevel)
	license.xp += wholeAmount

	local totalCoinsAwarded = 0
	while license.level < EconomyConstants.MAX_LICENSE_LEVEL do
		local needed = EconomyConstants.GetLicenseXpToNext(license.level)
		if needed <= 0 or license.xp < needed then
			break
		end
		license.xp -= needed
		license.level += 1
		totalCoinsAwarded += EconomyConstants.ComputeLicenseLevelUpCoins(license.level)
	end

	if license.level >= EconomyConstants.MAX_LICENSE_LEVEL then
		license.level = EconomyConstants.MAX_LICENSE_LEVEL
		license.xp = 0
	end

	local leveledUp = license.level > oldLevel
	if leveledUp then
		if license.level > profile.highestLicenseLevel then
			profile.highestLicenseLevel = license.level
			profile.player:SetAttribute("HighestLicenseLevel", profile.highestLicenseLevel)
		end
		if totalCoinsAwarded > 0 then
			updateCoins(profile, profile.coins + totalCoinsAwarded)
		end
		profile.player:SetAttribute("LicenseLevel", license.level)

		local newRank = EconomyConstants.GetLicenseRank(license.level)
		if licenseLevelUpRemote and profile.player.Parent then
			licenseLevelUpRemote:FireClient(profile.player, {
				oldLevel = oldLevel,
				newLevel = license.level,
				rankTitle = newRank.Title,
				rankChanged = newRank.Title ~= oldRank.Title,
				coinsAwarded = totalCoinsAwarded,
				newBagCapacity = getProfileBagCapacity(profile),
				luckBonus = EconomyConstants.ComputeLicenseLuckBonus(license.level),
			})
		end
	end

	return true, leveledUp
end

local function recordFishBookDiscovery(
	profile: PlayerProfile,
	fishId: string,
	weight: number,
	mutations: { string }?,
	incrementCount: boolean,
	sizeTier: string?
): (boolean, boolean)
	local spec = FishConfig.Get(fishId)
	if not spec then
		return false, false
	end

	local minWeightBound = spec.MinWeight * FishConfig.SizeTiers.Small.WeightMultMin
	local maxWeightBound = spec.MaxWeight * FishConfig.SizeTiers.Colossal.WeightMultMax
	local cleanWeight = if isFinitePositive(weight)
		then math.floor(math.clamp(weight, minWeightBound, maxWeightBound) * 100 + 0.5) / 100
		else spec.MinWeight

	local cleanSizeTier = FishConfig.ResolveSizeTier(sizeTier).Id
	local cleanSizeRank = FishConfig.GetSizeTierRank(cleanSizeTier)

	local changed = false
	local isNewDiscovery = false
	local entry = profile.fishBook.entries[spec.Id]
	if not entry then
		entry = {
			count = 1,
			bestWeight = cleanWeight,
			bestSizeTier = cleanSizeTier,
			mutations = {},
			rewardClaimed = false,
		}
		profile.fishBook.entries[spec.Id] = entry
		changed = true
		isNewDiscovery = true
	else
		if incrementCount then
			entry.count += 1
			changed = true
		end
		if cleanWeight > entry.bestWeight then
			entry.bestWeight = cleanWeight
			changed = true
		end
		local prevRank = if entry.bestSizeTier then FishConfig.GetSizeTierRank(entry.bestSizeTier) else 0
		if cleanSizeRank > prevRank then
			entry.bestSizeTier = cleanSizeTier
			changed = true
		end
	end

	if typeof(mutations) == "table" then
		local seenMut: { [string]: boolean } = {}
		for _, m in ipairs(entry.mutations) do
			seenMut[m] = true
		end
		for _, mutId in ipairs(mutations) do
			if typeof(mutId) == "string" and VALID_MUTATIONS[mutId] and not seenMut[mutId] then
				seenMut[mutId] = true
				table.insert(entry.mutations, mutId)
				changed = true
			end
		end
	end

	return changed, isNewDiscovery
end

local function buildSaveSnapshot(profile: PlayerProfile): { [string]: any }
	local nowUnix = os.time()
	local savedSlots = table.create(EconomyConstants.SHOWCASE_SLOT_COUNT)

	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local slot = profile.showcase[idx]
		savedSlots[idx] = {
			slotIndex = idx,
			fish = if slot.fish then cloneFish(slot.fish) else nil,
			storedCoins = slot.storedCoins,
			lastSavedAt = nowUnix,
		}
	end

	return {
		schemaVersion = DataStorePersistenceService.CURRENT_SCHEMA_VERSION,
		coins = profile.coins,
		fishBag = serializeFishList(profile.fish),
		catchCrate = serializeFishList(profile.crate),
		pilotDisplay = profile.pilotDisplay,
		showcaseSlots = savedSlots,
		ownedNets = serializeOwnedNets(profile.ownedNets),
		equippedNetId = profile.equippedNetId,
		ownedBoats = serializeOwnedBoats(profile.ownedBoats),
		equippedBoatId = profile.equippedBoatId,
		fishBook = serializeFishBookForSave(profile.fishBook),
		license = {
			level = profile.license.level,
			xp = profile.license.xp,
		},
		highestLicenseLevel = profile.highestLicenseLevel,
		rebirths = profile.rebirths,
		dailyTasks = serializeDailyTasksForSave(profile.dailyTasks),
		weeklyTasks = serializeWeeklyTasksForSave(profile.weeklyTasks),
		quests = serializeQuests(profile.quests),
		cosmetics = serializeCosmetics(profile.cosmetics),
		netUpgrades = serializeNestedUpgrades(profile.netUpgrades),
		boatUpgrades = serializeNestedUpgrades(profile.boatUpgrades),
		showcaseUpgradeLevel = profile.showcaseUpgradeLevel,
		netEnchants = serializeNetEnchants(profile.netEnchants),
		baitCharges = serializeBaitCharges(profile.baitCharges),
		equippedBaitId = profile.equippedBaitId,
		records = serializeRecords(profile.records),
		pity = {
			rarityDryStreak = profile.pity.rarityDryStreak,
			mutationDryStreak = profile.pity.mutationDryStreak,
		},
		story = {
			unlockedIds = table.clone(profile.story.unlockedIds),
			completedIds = table.clone(profile.story.completedIds),
		},
		seasonRank = {
			seasonKey = profile.seasonRank.seasonKey,
			rp = profile.seasonRank.rp,
			peakDivisionId = profile.seasonRank.peakDivisionId,
			missStreak = profile.seasonRank.missStreak,
			shieldCharges = profile.seasonRank.shieldCharges,
			claimedDivisions = table.clone(profile.seasonRank.claimedDivisions),
			careerBestDivisionId = profile.seasonRank.careerBestDivisionId,
			netmasterSeasons = profile.seasonRank.netmasterSeasons,
			lastRewardedSeasonKey = profile.seasonRank.lastRewardedSeasonKey,
			pendingResetRecap = if profile.seasonRank.pendingResetRecap
				then table.clone(profile.seasonRank.pendingResetRecap)
				else nil,
		},
		savedAt = nowUnix,
	}
end

local function hydrateProfile(profile: PlayerProfile, rawData: { [string]: any })
	profile.pilotDisplay=rawData.pilotDisplay==true
	local version = if typeof(rawData.schemaVersion) == "number" then rawData.schemaVersion else 1
	if version < DataStorePersistenceService.CURRENT_SCHEMA_VERSION then
		-- Forward migration hook for future schema versions
	end

	local migrated = false
	local savedCoins = 0
	if isFiniteNonNegative(rawData.coins) then
		savedCoins = rawData.coins
	elseif rawData.coins ~= nil then
		migrated = true
	end
	updateCoins(profile, savedCoins)

	-- Reconcile Fishing License first so level-scaled bagCapacity applies when hydrating fishBag
	local cleanLevel = 1
	local cleanXp = 0
	if typeof(rawData.license) == "table" then
		if typeof(rawData.license.level) == "number"
			and rawData.license.level == rawData.license.level
			and math.abs(rawData.license.level) < math.huge
		then
			cleanLevel = math.clamp(math.floor(rawData.license.level), 1, EconomyConstants.MAX_LICENSE_LEVEL)
		end
		local maxXpForLevel = math.max(0, EconomyConstants.GetLicenseXpToNext(cleanLevel) - 1)
		if typeof(rawData.license.xp) == "number"
			and rawData.license.xp == rawData.license.xp
			and math.abs(rawData.license.xp) < math.huge
		then
			cleanXp = math.clamp(math.floor(rawData.license.xp), 0, maxXpForLevel)
		end
	end
	profile.license = {
		level = cleanLevel,
		xp = cleanXp,
	}
	profile.player:SetAttribute("LicenseLevel", cleanLevel)

	local cleanRebirths = 0
	if typeof(rawData.rebirths) == "number"
		and rawData.rebirths == rawData.rebirths
		and math.abs(rawData.rebirths) < math.huge
		and rawData.rebirths >= 0
	then
		cleanRebirths = math.clamp(math.floor(rawData.rebirths), 0, 20)
		if cleanRebirths ~= rawData.rebirths then
			migrated = true
		end
	elseif rawData.rebirths ~= nil then
		migrated = true
	end
	profile.rebirths = cleanRebirths
	profile.player:SetAttribute("Rebirths", cleanRebirths)

	local rawHighest = rawData.highestLicenseLevel
	local cleanHighest = cleanLevel
	if typeof(rawHighest) == "number"
		and rawHighest == rawHighest
		and math.abs(rawHighest) < math.huge
	then
		cleanHighest = math.clamp(math.max(cleanLevel, math.floor(rawHighest)), 1, EconomyConstants.MAX_LICENSE_LEVEL)
		if cleanHighest ~= rawHighest then
			migrated = true
		end
	elseif rawHighest ~= nil then
		migrated = true
	end
	profile.highestLicenseLevel = cleanHighest
	profile.player:SetAttribute("HighestLicenseLevel", cleanHighest)

	local extraLevels = getExtraUpgradeLevels(profile)

	local ownedNets: { [string]: boolean } = {
		[NetConfig.DefaultNetId] = true,
	}
	if typeof(rawData.ownedNets) == "table" then
		for _, netId in ipairs(rawData.ownedNets) do
			if typeof(netId) == "string" then
				local resolvedNetId = NetConfig.ResolveId(netId)
				if resolvedNetId then
					ownedNets[resolvedNetId] = true
					if resolvedNetId ~= netId then
						migrated = true
					end
				end
			end
		end
	end
	profile.ownedNets = ownedNets

	local rawEquipped = if typeof(rawData.equippedNetId) == "string" then rawData.equippedNetId else nil
	local resolvedEquipped = NetConfig.ResolveId(rawEquipped)
	local equippedNet = if resolvedEquipped and ownedNets[resolvedEquipped]
		then resolvedEquipped
		else NetConfig.DefaultNetId
	if rawEquipped ~= nil and rawEquipped ~= equippedNet then
		migrated = true
	end
	profile.equippedNetId = equippedNet
	profile.player:SetAttribute("EquippedNet", equippedNet)

	local ownedBoats: { [string]: boolean } = {}
	if typeof(rawData.ownedBoats) == "table" then
		for _, boatId in ipairs(rawData.ownedBoats) do
			local boatSpec = if typeof(boatId) == "string" then BoatConfig.Get(boatId) else nil
			if boatSpec then
				ownedBoats[boatSpec.Id] = true
			elseif boatId ~= nil then
				migrated = true
			end
		end
	elseif rawData.ownedBoats ~= nil then
		migrated = true
	end
	profile.ownedBoats = ownedBoats
	if typeof(rawData.equippedBoatId) == "string" and ownedBoats[rawData.equippedBoatId] then
		profile.equippedBoatId = rawData.equippedBoatId
	else
		profile.equippedBoatId = nil
		if rawData.equippedBoatId ~= nil then
			migrated = true
		end
	end

	-- Reconcile per-net, per-boat, and Showcase Pools upgrades (plus legacy flat statUpgrades migration)
	local cleanNetUpgrades, netUpgMigrated = reconcileNetUpgrades(rawData.netUpgrades, extraLevels)
	local cleanBoatUpgrades, boatUpgMigrated = reconcileBoatUpgrades(rawData.boatUpgrades, extraLevels)
	if netUpgMigrated or boatUpgMigrated then
		migrated = true
	end

	local rawShowcaseLv = rawData.showcaseUpgradeLevel
	if rawShowcaseLv == nil and typeof(rawData.statUpgrades) == "table" then
		rawShowcaseLv = rawData.statUpgrades.ShowcaseYield
		migrated = true
	elseif rawData.statUpgrades ~= nil then
		migrated = true
	end
	local cleanShowcaseLv = UpgradesConfig.ClampShowcaseLevel(
		if typeof(rawShowcaseLv) == "number" then rawShowcaseLv else 0,
		extraLevels
	)
	if typeof(rawShowcaseLv) == "number" and cleanShowcaseLv ~= rawShowcaseLv then
		migrated = true
	end

	profile.netUpgrades = cleanNetUpgrades
	profile.boatUpgrades = cleanBoatUpgrades
	profile.showcaseUpgradeLevel = cleanShowcaseLv
	local cleanNetEnchants, enchantsMigrated = reconcileNetEnchants(rawData.netEnchants)
	if enchantsMigrated then
		migrated = true
	end
	profile.netEnchants = cleanNetEnchants
	profile.boatUpgradesVersion = 0
	syncUpgradeAttributes(profile)

	local bagCap = getProfileBagCapacity(profile)
	local loadBagCeiling = math.max(bagCap, 400)
	table.clear(profile.fish)
	if typeof(rawData.fishBag) == "table" then
		for _, rawFish in ipairs(rawData.fishBag) do
			if #profile.fish >= loadBagCeiling then
				break
			end
			local clean, wasMigrated = sanitizeSavedFish(rawFish)
			if clean then
				table.insert(profile.fish, clean)
				if wasMigrated then
					migrated = true
				end
			end
		end
	end

	local nowUnix = os.time()
	local fallbackSavedAt = nowUnix
	if isFiniteNonNegative(rawData.savedAt) then
		fallbackSavedAt = rawData.savedAt
	elseif rawData.savedAt ~= nil then
		migrated = true
	end

	if typeof(rawData.showcaseSlots) == "table" then
		for _, rawSlot in ipairs(rawData.showcaseSlots) do
			if typeof(rawSlot) == "table" and typeof(rawSlot.slotIndex) == "number" then
				local idx = rawSlot.slotIndex
				local slot = profile.showcase[idx]
				if slot then
					local cleanFish, wasMigrated = sanitizeSavedFish(rawSlot.fish)
					if cleanFish then
						if wasMigrated then
							migrated = true
						end
						local rate, maxCap = computeShowcaseSlotMetrics(
							cleanFish,
							profile.showcaseUpgradeLevel
						)
						local baseStored = 0
						if isFiniteNonNegative(rawSlot.storedCoins) then
							baseStored = math.floor(rawSlot.storedCoins)
						elseif rawSlot.storedCoins ~= nil then
							migrated = true
						end
						local slotSavedAt = fallbackSavedAt
						if isFiniteNonNegative(rawSlot.lastSavedAt) then
							slotSavedAt = rawSlot.lastSavedAt
						elseif rawSlot.lastSavedAt ~= nil then
							migrated = true
						end
						local elapsedSeconds = math.clamp(nowUnix - slotSavedAt, 0, EconomyConstants.SHOWCASE_MAX_OFFLINE_SECONDS)
						local offlineEarned = math.floor(rate * elapsedSeconds)

						slot.fish = cleanFish
						slot.coinsPerSecond = rate
						slot.maxStoredCoins = maxCap
						slot.storedCoins = math.clamp(baseStored + offlineEarned, 0, maxCap)
						slot.fractionalCoins = 0
					end
				end
			end
		end
	end

	-- Reconcile Fish Book entries & claimed milestones
	local fishBookEntries: { [string]: FishBookEntryState } = {}
	local claimedMilestones: { [string]: boolean } = {}
	if typeof(rawData.fishBook) == "table" then
		if typeof(rawData.fishBook.entries) == "table" then
			for rawId, rawEntry in pairs(rawData.fishBook.entries) do
				if typeof(rawId) == "string" and typeof(rawEntry) == "table" then
					local spec = FishConfig.Get(rawId)
					if spec then
						local cleanCount = if isFinitePositive(rawEntry.count)
							then math.max(1, math.floor(rawEntry.count))
							else 1
						local minWeightBound = spec.MinWeight * FishConfig.SizeTiers.Small.WeightMultMin
						local maxWeightBound = spec.MaxWeight * FishConfig.SizeTiers.Colossal.WeightMultMax
						local cleanWeight = if isFinitePositive(rawEntry.bestWeight)
							then math.floor(math.clamp(rawEntry.bestWeight, minWeightBound, maxWeightBound) * 100 + 0.5) / 100
							else spec.MinWeight
						local cleanSizeTier = FishConfig.ResolveSizeTier(
							if typeof(rawEntry.bestSizeTier) == "string" then rawEntry.bestSizeTier else nil
						).Id
						local claimed = rawEntry.rewardClaimed == true

						local existing = fishBookEntries[spec.Id]
						if rawId ~= spec.Id or existing ~= nil then
							migrated = true
						end

						if existing then
							existing.count += cleanCount
							existing.bestWeight = math.max(existing.bestWeight, cleanWeight)
							local prevRank = if existing.bestSizeTier then FishConfig.GetSizeTierRank(existing.bestSizeTier) else 0
							if FishConfig.GetSizeTierRank(cleanSizeTier) > prevRank then
								existing.bestSizeTier = cleanSizeTier
							end
							existing.rewardClaimed = existing.rewardClaimed or claimed
						else
							existing = {
								count = cleanCount,
								bestWeight = cleanWeight,
								bestSizeTier = cleanSizeTier,
								mutations = {},
								rewardClaimed = claimed,
							}
							fishBookEntries[spec.Id] = existing
						end

						if typeof(rawEntry.mutations) == "table" then
							local seenMut: { [string]: boolean } = {}
							for _, m in ipairs(existing.mutations) do
								seenMut[m] = true
							end
							for _, mutId in ipairs(rawEntry.mutations) do
								if typeof(mutId) == "string" and VALID_MUTATIONS[mutId] and not seenMut[mutId] then
									seenMut[mutId] = true
									table.insert(existing.mutations, mutId)
								end
							end
						end
					end
				end
			end
		end

		if typeof(rawData.fishBook.claimedMilestones) == "table" then
			for k, v in pairs(rawData.fishBook.claimedMilestones) do
				local mId = if typeof(k) == "number" and typeof(v) == "string"
					then v
					elseif typeof(k) == "string" and v == true then k
					else nil
				if mId and EconomyConstants.FISH_BOOK_MILESTONES[mId] then
					claimedMilestones[mId] = true
				end
			end
		end
	end

	profile.fishBook = {
		entries = fishBookEntries,
		claimedMilestones = claimedMilestones,
	}

	-- Legacy profiles have no crate. Reject duplicate UIDs across all containers.
	table.clear(profile.crate)
	if typeof(rawData.catchCrate)=="table" then
		local used: { [string]: boolean }={}
		for _,fish in profile.fish do used[fish.uid]=true end
		for _,slot in profile.showcase do if slot.fish then used[slot.fish.uid]=true end end
		for _,rawFish in ipairs(rawData.catchCrate) do
			if #profile.crate>=CRATE_CAPACITY then break end
			local fish,changed=sanitizeSavedFish(rawFish)
			if fish and not used[fish.uid] then
				used[fish.uid]=true
				table.insert(profile.crate,fish)
				if changed then migrated=true end
			else
				migrated=true
			end
		end
	end
	-- Backfill any existing bag or showcase fish into Fish Book discoveries
	for _, bagFish in ipairs(profile.fish) do
		if recordFishBookDiscovery(profile, bagFish.fishId, bagFish.weight, bagFish.mutations, false, bagFish.sizeTier) then
			migrated = true
		end
	end
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local slot = profile.showcase[idx]
		if slot and slot.fish then
			if recordFishBookDiscovery(profile, slot.fish.fishId, slot.fish.weight, slot.fish.mutations, false, slot.fish.sizeTier) then
				migrated = true
			end
		end
	end

	-- Reconcile Daily Tasks (reset cleanly if absent or stale UTC dayKey)
	local todayKey = DailyTasksConfig.GetUtcDayKey()
	local freshTasks = createFreshDailyTasks(todayKey, profile.license.level)
	if typeof(rawData.dailyTasks) == "table" and rawData.dailyTasks.dayKey == todayKey then
		local savedEntries: { DailyTaskProgressEntry } = {}
		local savedById: { [string]: { progress: number, claimed: boolean } } = {}
		if typeof(rawData.dailyTasks.tasks) == "table" then
			for _, rawTask in ipairs(rawData.dailyTasks.tasks) do
				if typeof(rawTask) == "table" and typeof(rawTask.id) == "string" and not savedById[rawTask.id] then
					local spec = DailyTasksConfig.Get(rawTask.id)
					if spec then
						local p = if typeof(rawTask.progress) == "number"
							and rawTask.progress == rawTask.progress
							and math.abs(rawTask.progress) < math.huge
							then math.clamp(math.floor(rawTask.progress), 0, spec.Target)
							else 0
						local cleanEntry: DailyTaskProgressEntry = {
							id = rawTask.id,
							progress = p,
							claimed = rawTask.claimed == true,
						}
						savedById[rawTask.id] = cleanEntry
						table.insert(savedEntries, cleanEntry)
					end
				end
			end
		end
		if #savedEntries == DailyTasksConfig.DAILY_TASK_COUNT then
			-- Preserve today's rolled task set across mid-day License level-ups
			freshTasks.tasks = savedEntries
		else
			for _, entry in ipairs(freshTasks.tasks) do
				local saved = savedById[entry.id]
				if saved then
					entry.progress = saved.progress
					entry.claimed = saved.claimed
				else
					migrated = true
				end
			end
		end
		freshTasks.bonusClaimed = rawData.dailyTasks.bonusClaimed == true
	elseif rawData.dailyTasks ~= nil then
		migrated = true
	end
	profile.dailyTasks = freshTasks

	-- Reconcile Weekly Tasks (reset cleanly if absent or stale UTC weekKey)
	local thisWeekKey = WeeklyTasksConfig.GetUtcWeekKey()
	local freshWeekly = createFreshWeeklyTasks(thisWeekKey, profile.license.level)
	if typeof(rawData.weeklyTasks) == "table" and rawData.weeklyTasks.weekKey == thisWeekKey then
		local savedEntries: { DailyTaskProgressEntry } = {}
		local savedById: { [string]: { progress: number, claimed: boolean } } = {}
		if typeof(rawData.weeklyTasks.tasks) == "table" then
			for _, rawTask in ipairs(rawData.weeklyTasks.tasks) do
				if typeof(rawTask) == "table" and typeof(rawTask.id) == "string" and not savedById[rawTask.id] then
					local spec = WeeklyTasksConfig.Get(rawTask.id)
					if spec then
						local p = if typeof(rawTask.progress) == "number"
							and rawTask.progress == rawTask.progress
							and math.abs(rawTask.progress) < math.huge
							then math.clamp(math.floor(rawTask.progress), 0, spec.Target)
							else 0
						local cleanEntry: DailyTaskProgressEntry = {
							id = rawTask.id,
							progress = p,
							claimed = rawTask.claimed == true,
						}
						savedById[rawTask.id] = cleanEntry
						table.insert(savedEntries, cleanEntry)
					end
				end
			end
		end
		if #savedEntries == WeeklyTasksConfig.WEEKLY_TASK_COUNT then
			freshWeekly.tasks = savedEntries
		else
			for _, entry in ipairs(freshWeekly.tasks) do
				local saved = savedById[entry.id]
				if saved then
					entry.progress = saved.progress
					entry.claimed = saved.claimed
				else
					migrated = true
				end
			end
		end
		freshWeekly.bonusClaimed = rawData.weeklyTasks.bonusClaimed == true
	elseif rawData.weeklyTasks ~= nil then
		migrated = true
	end
	profile.weeklyTasks = freshWeekly

	-- Reconcile Bait & Chum charges safely
	local cleanBaitCharges: { [string]: number } = {}
	if typeof(rawData.baitCharges) == "table" then
		for rawId, rawCount in pairs(rawData.baitCharges) do
			local bSpec = if typeof(rawId) == "string" then BaitConfig.Get(rawId) else nil
			if bSpec and isFiniteNonNegative(rawCount) then
				local clamped = math.clamp(math.floor(rawCount), 0, bSpec.MaxStack)
				if clamped > 0 then
					cleanBaitCharges[bSpec.Id] = clamped
				end
				if clamped ~= rawCount then
					migrated = true
				end
			elseif rawCount ~= nil then
				migrated = true
			end
		end
	elseif rawData.baitCharges ~= nil then
		migrated = true
	end
	profile.baitCharges = cleanBaitCharges

	local cleanEquippedBait: string? = nil
	if typeof(rawData.equippedBaitId) == "string" then
		local bSpec = BaitConfig.Get(rawData.equippedBaitId)
		if bSpec and (cleanBaitCharges[bSpec.Id] or 0) > 0 then
			cleanEquippedBait = bSpec.Id
		else
			migrated = true
		end
	elseif rawData.equippedBaitId ~= nil then
		migrated = true
	end
	profile.equippedBaitId = cleanEquippedBait

	-- Reconcile NPC Quests safely
	local cleanCompleted: { string } = {}
	local completedSet: { [string]: boolean } = {}
	local cleanActive: { string } = {}
	local activeByNpc: { [string]: boolean } = {}

	if typeof(rawData.quests) == "table" then
		if typeof(rawData.quests.completedQuestIds) == "table" then
			for _, qId in ipairs(rawData.quests.completedQuestIds) do
				if typeof(qId) == "string" and NpcQuestsConfig.GetQuest(qId) and not completedSet[qId] then
					completedSet[qId] = true
					table.insert(cleanCompleted, qId)
				else
					migrated = true
				end
			end
		end
		if typeof(rawData.quests.activeQuestIds) == "table" then
			for _, qId in ipairs(rawData.quests.activeQuestIds) do
				local spec = if typeof(qId) == "string" then NpcQuestsConfig.GetQuest(qId) else nil
				if spec and not completedSet[spec.Id] and not activeByNpc[spec.NpcId] then
					activeByNpc[spec.NpcId] = true
					table.insert(cleanActive, spec.Id)
				else
					migrated = true
				end
			end
		end
	end
	profile.quests = {
		activeQuestIds = cleanActive,
		completedQuestIds = cleanCompleted,
	}

	-- Reconcile Cosmetics safely
	local ownedCosmetics: { [string]: boolean } = {}
	local equippedCosmetics: { [string]: string } = {}
	if typeof(rawData.cosmetics) == "table" then
		if typeof(rawData.cosmetics.ownedCosmetics) == "table" then
			for _, id in ipairs(rawData.cosmetics.ownedCosmetics) do
				if typeof(id) == "string" and CosmeticsConfig.Get(id) and not ownedCosmetics[id] then
					ownedCosmetics[id] = true
				else
					migrated = true
				end
			end
		end
		if typeof(rawData.cosmetics.equippedCosmetics) == "table" then
			for slot, rawId in pairs(rawData.cosmetics.equippedCosmetics) do
				local spec = if typeof(rawId) == "string" then CosmeticsConfig.Get(rawId) else nil
				if CosmeticsConfig.IsValidSlot(slot) and spec and spec.Slot == slot and ownedCosmetics[spec.Id] then
					equippedCosmetics[slot] = spec.Id
				else
					migrated = true
				end
			end
		end
	end
	profile.cosmetics = {
		ownedCosmetics = ownedCosmetics,
		equippedCosmetics = equippedCosmetics,
	}
	syncCosmeticAttributes(profile)

	-- Reconcile Career Records safely
	local cleanRecords = createDefaultRecords()
	if typeof(rawData.records) == "table" then
		local r = rawData.records
		if isFiniteNonNegative(r.totalHauls) then
			cleanRecords.totalHauls = math.floor(r.totalHauls)
		elseif r.totalHauls ~= nil then
			migrated = true
		end
		if isFiniteNonNegative(r.totalCatches) then
			cleanRecords.totalCatches = math.floor(r.totalCatches)
		elseif r.totalCatches ~= nil then
			migrated = true
		end
		if isFiniteNonNegative(r.perfectChallenges) then
			cleanRecords.perfectChallenges = math.floor(r.perfectChallenges)
		elseif r.perfectChallenges ~= nil then
			migrated = true
		end
		if isFiniteNonNegative(r.heaviestWeightKg) then
			cleanRecords.heaviestWeightKg = math.floor(r.heaviestWeightKg * 100 + 0.5) / 100
		elseif r.heaviestWeightKg ~= nil then
			migrated = true
		end
		if typeof(r.heaviestSpeciesId) == "string" then
			local resolvedH = FishConfig.ResolveId(r.heaviestSpeciesId)
			if resolvedH then
				cleanRecords.heaviestSpeciesId = resolvedH
				if resolvedH ~= r.heaviestSpeciesId then
					migrated = true
				end
			else
				cleanRecords.heaviestWeightKg = 0
				migrated = true
			end
		end
		if isFiniteNonNegative(r.bestValueCoins) then
			cleanRecords.bestValueCoins = math.floor(r.bestValueCoins)
		elseif r.bestValueCoins ~= nil then
			migrated = true
		end
		if typeof(r.bestValueLabel) == "string" and #r.bestValueLabel > 0 and cleanRecords.bestValueCoins > 0 then
			cleanRecords.bestValueLabel = if #r.bestValueLabel > 64
				then string.sub(r.bestValueLabel, 1, 64)
				else r.bestValueLabel
		end
	else
		-- Backfill personal bests for legacy profiles
		for _, bagFish in ipairs(profile.fish) do
			if updateCareerRecordsForFish(cleanRecords, bagFish.fishId, bagFish.weight, bagFish.value, bagFish.mutations) then
				migrated = true
			end
		end
		for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
			local slot = profile.showcase[idx]
			if slot and slot.fish then
				if updateCareerRecordsForFish(cleanRecords, slot.fish.fishId, slot.fish.weight, slot.fish.value, slot.fish.mutations) then
					migrated = true
				end
			end
		end
	end
	profile.records = cleanRecords

	local cleanPity: PityState = {
		rarityDryStreak = 0,
		mutationDryStreak = 0,
	}
	if typeof(rawData.pity) == "table" then
		local rDry = rawData.pity.rarityDryStreak
		if isFiniteNonNegative(rDry) then
			local clamped = math.clamp(math.floor(rDry), 0, CastingConstants.PITY_MAX_STORED_STREAK)
			cleanPity.rarityDryStreak = clamped
			if clamped ~= rDry then
				migrated = true
			end
		elseif rDry ~= nil then
			migrated = true
		end

		local mDry = rawData.pity.mutationDryStreak
		if isFiniteNonNegative(mDry) then
			local clamped = math.clamp(math.floor(mDry), 0, CastingConstants.PITY_MAX_STORED_STREAK)
			cleanPity.mutationDryStreak = clamped
			if clamped ~= mDry then
				migrated = true
			end
		elseif mDry ~= nil then
			migrated = true
		end
	elseif rawData.pity ~= nil then
		migrated = true
	end
	profile.pity = cleanPity

	local unlockedSet: { [string]: boolean } = {}
	local completedSet: { [string]: boolean } = {}
	if typeof(rawData.story) == "table" then
		if typeof(rawData.story.unlockedIds) == "table" then
			for _, id in ipairs(rawData.story.unlockedIds) do
				if typeof(id) == "string" and StoryEpisodesConfig.ById[id] then
					if unlockedSet[id] then
						migrated = true
					end
					unlockedSet[id] = true
				elseif id ~= nil then
					migrated = true
				end
			end
		elseif rawData.story.unlockedIds ~= nil then
			migrated = true
		end

		if typeof(rawData.story.completedIds) == "table" then
			for _, id in ipairs(rawData.story.completedIds) do
				if typeof(id) == "string" and StoryEpisodesConfig.ById[id] then
					if completedSet[id] then
						migrated = true
					end
					completedSet[id] = true
					if not unlockedSet[id] then
						unlockedSet[id] = true
						migrated = true
					end
				elseif id ~= nil then
					migrated = true
				end
			end
		elseif rawData.story.completedIds ~= nil then
			migrated = true
		end
	elseif rawData.story ~= nil then
		migrated = true
	end

	local cleanUnlocked: { string } = {}
	local cleanCompleted: { string } = {}
	for _, epId in ipairs(StoryEpisodesConfig.Order) do
		if unlockedSet[epId] then
			table.insert(cleanUnlocked, epId)
		end
		if completedSet[epId] then
			table.insert(cleanCompleted, epId)
		end
	end
	profile.story = {
		unlockedIds = cleanUnlocked,
		completedIds = cleanCompleted,
	}

	-- Additive PlayerProfile_v1.seasonRank hydration (defaults cleanly for legacy profiles)
	local srDefault = SeasonRankConfig.CreateDefaultState()
	if typeof(rawData.seasonRank) == "table" then
		local rawSr = rawData.seasonRank
		if typeof(rawSr.seasonKey) == "string" and string.match(rawSr.seasonKey, "^%d%d%d%d%-%d%d$") then
			srDefault.seasonKey = rawSr.seasonKey
		end
		if typeof(rawSr.rp) == "number" and rawSr.rp == rawSr.rp and math.abs(rawSr.rp) < math.huge then
			srDefault.rp = math.max(0, math.floor(rawSr.rp))
		end
		local savedScale = SeasonRankConfig.ResolveSeasonRpScale(srDefault.seasonKey)
		local rawPeak = rawSr.peakDivisionId or rawSr.peakRankId
		if typeof(rawPeak) == "string" and SeasonRankConfig.RANKS_BY_ID[rawPeak] then
			srDefault.peakDivisionId = rawPeak
		else
			srDefault.peakDivisionId = SeasonRankConfig.ResolveRankFromRp(srDefault.rp, nil, savedScale).Id
		end
		if typeof(rawSr.missStreak) == "number" and rawSr.missStreak == rawSr.missStreak and math.abs(rawSr.missStreak) < math.huge then
			srDefault.missStreak = math.clamp(math.floor(rawSr.missStreak), 0, 99)
		end
		if typeof(rawSr.shieldCharges) == "number" and rawSr.shieldCharges == rawSr.shieldCharges and math.abs(rawSr.shieldCharges) < math.huge then
			srDefault.shieldCharges = math.clamp(math.floor(rawSr.shieldCharges), 0, SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE)
		end
		local cleanClaimed: { [string]: boolean } = {}
		if typeof(rawSr.claimedDivisions) == "table" then
			for divKey, flag in pairs(rawSr.claimedDivisions) do
				if typeof(divKey) == "string" and flag == true and SeasonRankConfig.DIVISION_REWARDS[divKey] then
					cleanClaimed[divKey] = true
				end
			end
		elseif typeof(rawSr.claimedTiers) == "table" then
			-- Migrate v1 tier keys (e.g., "Silver" -> "Silver1")
			for tierKey, flag in pairs(rawSr.claimedTiers) do
				if typeof(tierKey) == "string" and flag == true then
					local div1 = tierKey .. "1"
					if SeasonRankConfig.DIVISION_REWARDS[div1] then
						cleanClaimed[div1] = true
						migrated = true
					end
				end
			end
		end
		srDefault.claimedDivisions = cleanClaimed

		local rawCareer = rawSr.careerBestDivisionId or rawSr.careerBestRankId
		if typeof(rawCareer) == "string" and SeasonRankConfig.RANKS_BY_ID[rawCareer] then
			srDefault.careerBestDivisionId = rawCareer
		else
			srDefault.careerBestDivisionId = srDefault.peakDivisionId
		end
		if
			typeof(rawSr.netmasterSeasons) == "number"
			and rawSr.netmasterSeasons == rawSr.netmasterSeasons
			and math.abs(rawSr.netmasterSeasons) < math.huge
		then
			srDefault.netmasterSeasons = math.clamp(math.floor(rawSr.netmasterSeasons), 0, 999)
		end
		if typeof(rawSr.lastRewardedSeasonKey) == "string" and string.match(rawSr.lastRewardedSeasonKey, "^%d%d%d%d%-%d%d$") then
			srDefault.lastRewardedSeasonKey = rawSr.lastRewardedSeasonKey
		end
		if typeof(rawSr.pendingResetRecap) == "table" then
			local r = rawSr.pendingResetRecap
			if
				typeof(r.prevSeasonKey) == "string"
				and typeof(r.newSeasonKey) == "string"
				and typeof(r.prevPeakDivisionId) == "string"
				and typeof(r.newStartDivisionId) == "string"
				and typeof(r.prevFinalRp) == "number"
				and typeof(r.newStartRp) == "number"
			then
				srDefault.pendingResetRecap = {
					prevSeasonKey = r.prevSeasonKey,
					prevPeakDivisionId = SeasonRankConfig.GetRankSpec(r.prevPeakDivisionId).Id,
					prevFinalRp = math.max(0, math.floor(r.prevFinalRp)),
					prevGlobalRank = if typeof(r.prevGlobalRank) == "number" then math.max(1, math.floor(r.prevGlobalRank)) else nil,
					newSeasonKey = r.newSeasonKey,
					newStartDivisionId = SeasonRankConfig.GetRankSpec(r.newStartDivisionId).Id,
					newStartRp = math.max(0, math.floor(r.newStartRp)),
					newRpScale = if typeof(r.newRpScale) == "number" and r.newRpScale > 0 then r.newRpScale else 1.00,
					awardedNetmasterCrown = r.awardedNetmasterCrown == true,
					crownCoinsAwarded = if typeof(r.crownCoinsAwarded) == "number" then math.max(0, math.floor(r.crownCoinsAwarded)) else 0,
				}
			end
		end
	end
	profile.seasonRank = srDefault

	profile.loaded = true
	profile.dirty = migrated
end

local function createProfile(player: Player): PlayerProfile
	local existing = profiles[player]
	if existing then
		return existing
	end

	local showcase: { [number]: ShowcaseSlotState } = {}
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		showcase[idx] = {
			slotIndex = idx,
			fish = nil,
			coinsPerSecond = 0,
			storedCoins = 0,
			maxStoredCoins = 0,
			fractionalCoins = 0,
		}
	end

	local coinsVal = setupLeaderstats(player, 0)
	local ownedNets = {
		[NetConfig.DefaultNetId] = true,
	}
	player:SetAttribute("EquippedNet", NetConfig.DefaultNetId)
	player:SetAttribute("LicenseLevel", 1)
	player:SetAttribute("HighestLicenseLevel", 1)
	player:SetAttribute("Rebirths", 0)

	local profile: PlayerProfile = {
		player = player,
		coins = 0,
		coinsValueObj = coinsVal,
		fish = {},
		crate = {},
		pilotDisplay = false,
		showcase = showcase,
		ownedNets = ownedNets,
		equippedNetId = NetConfig.DefaultNetId,
		ownedBoats = {},
		equippedBoatId = nil,
		fishBook = {
			entries = {},
			claimedMilestones = {},
		},
		license = {
			level = 1,
			xp = 0,
		},
		highestLicenseLevel = 1,
		rebirths = 0,
		dailyTasks = createFreshDailyTasks(DailyTasksConfig.GetUtcDayKey()),
		weeklyTasks = createFreshWeeklyTasks(WeeklyTasksConfig.GetUtcWeekKey()),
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
		boatUpgradesVersion = 0,
		baitCharges = {},
		equippedBaitId = nil,
		records = createDefaultRecords(),
		pity = {
			rarityDryStreak = 0,
			mutationDryStreak = 0,
		},
		story = {
			unlockedIds = {},
			completedIds = {},
		},
		seasonRank = SeasonRankConfig.CreateDefaultState(),
		loaded = false,
		loadFailed = false,
		dirty = false,
		isSaving = false,
		isLoading = true,
		finalization = {},
	}
	profiles[player] = profile
	syncCosmeticAttributes(profile)
	syncUpgradeAttributes(profile)
	return profile
end

local finalizePlayer: (Player, number) -> ProfileFinalization.Result

local function setupPlayer(player: Player)
	local profile = createProfile(player)
	player:GetAttributeChangedSignal("ShowcasePlotId"):Connect(function()
		if profiles[player]~=profile or not profile.loaded then return end
		if player:GetAttribute("ShowcasePlotId")==1 and not profile.pilotDisplay then
			profile.pilotDisplay=true
			profile.dirty=true
		end
		if profile.pilotDisplay then PlotService.PublishDisplay(player,profile.showcase) end
	end)
	task.spawn(function()
		local ok, rawData = DataStorePersistenceService.LoadPlayerData(player.UserId)
		profile.isLoading = false
		if ProfileFinalization.IsClosing(profile.finalization) then
			return
		end
		if profiles[player] ~= profile then
			return
		end
		if not player.Parent then
			finalizePlayer(player, DataStorePersistenceService.GetFinalizationDeadline())
			return
		end

		if not ok then
			-- A failed load is never a playable default profile; preserve cloud data and end the session.
			profile.loadFailed = true
			profile.loaded = false
			warn(string.format("[PlayerInventory] Profile load failed for %d; ending session without unsaved progression", player.UserId))
			player:Kick("Your fishing data could not be loaded. Please reconnect in a moment; your saved progress is safe.")
			return
		end

		if rawData then
			hydrateProfile(profile, rawData)
		else
			profile.loaded = true
		end

		emitEconomyState(profile, true, true, true, true, true, true, true, true, true, true, true, true, true, true)
		notifyStoryEvent(player, "ProfileLoaded")
		if seasonRankHooks and seasonRankHooks.onProfileLoaded then
			task.spawn(seasonRankHooks.onProfileLoaded, player)
		end
		notifyRecordsChanged(player)
	end)
end

local function saveDirtyProfile(profile: PlayerProfile): boolean
	local player = profile.player
	profile.isSaving = true
	profile.dirty = false
	local snapshot = buildSaveSnapshot(profile)
	local saved = DataStorePersistenceService.SavePlayerData(player.UserId, snapshot)
	if not saved then
		profile.dirty = true
	end
	profile.isSaving = false
	if saved and seasonRankHooks and seasonRankHooks.onProfileFlushed then
		task.spawn(seasonRankHooks.onProfileFlushed, player, false)
	end
	return saved
end

function PlayerInventoryService.FlushPlayer(player: Player, waitIfBusy: boolean): boolean
	local profile = profiles[player]
	if not profile or not profile.loaded or profile.loadFailed then
		return true
	end

	if profile.isSaving then
		if not waitIfBusy then
			return false
		end
		local started = os.clock()
		local maxWait = if RunService:IsStudio() then 10 else 12
		while profile.isSaving and os.clock() - started < maxWait do
			task.wait(0.05)
		end
		if profile.isSaving then
			return false
		end
	end

	if ProfileFinalization.IsClosing(profile.finalization) then
		return false
	end
	return not profile.dirty or saveDirtyProfile(profile)
end

finalizePlayer = function(player: Player, deadline: number): ProfileFinalization.Result
	local profile = profiles[player]
	if not profile then
		return { saved = true, released = true }
	end

	return ProfileFinalization.Run(profile.finalization, deadline, function()
		return profile.isLoading or profile.isSaving
	end, function()
		return profile.loaded and not profile.loadFailed and profile.dirty
	end, function()
		return saveDirtyProfile(profile)
	end, function()
		return DataStorePersistenceService.ReleasePlayerSession(player.UserId)
	end)
end

local function cleanupPlayer(player: Player)
	local started = os.clock()
	local result = finalizePlayer(player, DataStorePersistenceService.GetFinalizationDeadline())
	if not result.saved then
		warn(string.format(
			"[PlayerInventory] Retaining the session lease for %d after PlayerRemoving flush failed; it will expire naturally",
			player.UserId
		))
	end
	if RunService:IsStudio() and not DataStorePersistenceService.IsMemoryOnly() then
		print(string.format(
			"[PlayerInventory][Studio] PlayerRemoving finished (flushCallSucceeded=%s, releaseCallSucceeded=%s, %.2fs)",
			tostring(result.saved),
			tostring(result.released),
			os.clock() - started
		))
	end
	profiles[player] = nil
	notifyRecordsChanged(player)
	if seasonRankHooks and seasonRankHooks.onProfileFlushed then
		pcall(seasonRankHooks.onProfileFlushed, player, true)
	end
end

local function runPassiveAccrualLoop()
	while true do
		task.wait(EconomyConstants.PASSIVE_TICK_SECONDS)
		local dtSeconds = EconomyConstants.PASSIVE_TICK_SECONDS

		for _, profile in pairs(profiles) do
			if profile.player.Parent and profile.loaded and not ProfileFinalization.IsClosing(profile.finalization) then
				local anyChanged = false
				for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
					local slot = profile.showcase[idx]
					if slot.fish and slot.coinsPerSecond > 0 and slot.storedCoins < slot.maxStoredCoins then
						slot.fractionalCoins += slot.coinsPerSecond * dtSeconds
						local whole = math.floor(slot.fractionalCoins)
						if whole >= 1 then
							slot.fractionalCoins -= whole
							local nextStored = math.min(slot.maxStoredCoins, slot.storedCoins + whole)
							if nextStored ~= slot.storedCoins then
								slot.storedCoins = nextStored
								anyChanged = true
							end
						end
					end
				end

				if anyChanged then
					profile.dirty = true
					emitEconomyState(profile, false, true)
				end

				local dailyRollover = ensureDailyTasksCurrent(profile)
				local weeklyRollover = ensureWeeklyTasksCurrent(profile)
				if dailyRollover or weeklyRollover then
					emitEconomyState(profile, false, false, false, false, false, false, dailyRollover, false, false, false, false, weeklyRollover, false)
				end
			end
		end
	end
end

function PlayerInventoryService.GetBagCapacity(player: Player): number
	local profile = profiles[player]
	if not profile then
		return EconomyConstants.MAX_BAG_CAPACITY
	end
	return getProfileBagCapacity(profile)
end

function PlayerInventoryService.GetLicenseLevel(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 1
	end
	return profile.license.level
end

function PlayerInventoryService.GetLicenseLuckBonus(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	return EconomyConstants.ComputeLicenseLuckBonus(profile.license.level)
end

function PlayerInventoryService.GetRebirths(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	return profile.rebirths
end

function PlayerInventoryService.GetRebirthLuckBonus(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	return EconomyConstants.ComputeRebirthLuckBonus(profile.rebirths)
end

function PlayerInventoryService.PerformRebirth(player: Player): (boolean, { [string]: any })
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, { ok = false, errorCode = "NO_PROFILE" }
	end

	local reqLevel = EconomyConstants.GetRebirthRequiredLicenseLevel(profile.rebirths)
	if profile.license.level < reqLevel then
		return false, {
			ok = false,
			errorCode = "LICENSE_LEVEL_TOO_LOW",
			requiredLicenseLevel = reqLevel,
		}
	end

	local reqCatches = EconomyConstants.GetRebirthRequiredTotalCatches(profile.rebirths)
	if profile.records.totalCatches < reqCatches then
		return false, {
			ok = false,
			errorCode = "TOTAL_CATCHES_TOO_LOW",
			requiredTotalCatches = reqCatches,
		}
	end

	profile.highestLicenseLevel = math.max(profile.highestLicenseLevel, profile.license.level)
	profile.rebirths += 1
	profile.license = {
		level = 1,
		xp = 0,
	}
	updateCoins(profile, 0)
	profile.player:SetAttribute("LicenseLevel", 1)
	profile.player:SetAttribute("HighestLicenseLevel", profile.highestLicenseLevel)
	profile.player:SetAttribute("Rebirths", profile.rebirths)
	recomputeShowcaseRates(profile)

	profile.dirty = true
	emitEconomyState(profile, false, true, false, false, false, true, false, false, false, true)
	notifyRecordsChanged(player)

	return true, {
		ok = true,
		rebirths = profile.rebirths,
		highestLicenseLevel = profile.highestLicenseLevel,
		rebirthLuckBonus = EconomyConstants.ComputeRebirthLuckBonus(profile.rebirths),
		extraUpgradeLevels = getExtraUpgradeLevels(profile),
		bagCapacity = getProfileBagCapacity(profile),
	}
end

function PlayerInventoryService.GetEffectiveNetRarityCapRank(player: Player, netId: string?): number
	local profile = profiles[player]
	if not profile then
		return 1
	end
	return NetConfig.GetEffectiveRarityCapRank(netId or profile.equippedNetId, profile.ownedNets)
end

function PlayerInventoryService.GrantLicenseXp(player: Player, amount: number): (boolean, boolean)
	local profile = getMutableProfile(player)
	if not profile then
		return false, false
	end
	local changed, leveledUp = applyLicenseXp(profile, amount)
	if changed then
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true)
		if leveledUp then
			notifyStoryEvent(player, "LicenseLevelUp")
		end
	end
	return changed, leveledUp
end

function PlayerInventoryService.IsInventoryFull(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	return #profile.fish >= getProfileBagCapacity(profile)
end

local function incrementDailyTasks(
	profile: PlayerProfile,
	matchAndDelta: (DailyTasksConfig.DailyTaskSpec) -> number
): boolean
	local changed = ensureDailyTasksCurrent(profile)
	local completedCountNow = 0
	local wasAllDone = true
	for _, entry in ipairs(profile.dailyTasks.tasks) do
		local spec = DailyTasksConfig.Get(entry.id)
		if not spec or entry.progress < spec.Target then
			wasAllDone = false
			break
		end
	end
	for _, entry in ipairs(profile.dailyTasks.tasks) do
		local spec = DailyTasksConfig.Get(entry.id)
		if spec and entry.progress < spec.Target then
			local delta = matchAndDelta(spec)
			if delta > 0 then
				local nextProgress = math.min(spec.Target, entry.progress + delta)
				if nextProgress ~= entry.progress then
					entry.progress = nextProgress
					changed = true
					if nextProgress >= spec.Target then
						completedCountNow += 1
					end
				end
			end
		end
	end
	if completedCountNow > 0 and seasonRankHooks and seasonRankHooks.onTaskCompleted then
		for _ = 1, completedCountNow do
			task.spawn(seasonRankHooks.onTaskCompleted, profile.player, "Daily", false)
		end
		if not wasAllDone then
			local nowAllDone = #profile.dailyTasks.tasks >= DailyTasksConfig.DAILY_TASK_COUNT
			if nowAllDone then
				for _, entry in ipairs(profile.dailyTasks.tasks) do
					local spec = DailyTasksConfig.Get(entry.id)
					if not spec or entry.progress < spec.Target then
						nowAllDone = false
						break
					end
				end
			end
			if nowAllDone then
				task.spawn(seasonRankHooks.onTaskCompleted, profile.player, "Daily", true)
			end
		end
	end
	return changed
end

local function incrementWeeklyTasks(
	profile: PlayerProfile,
	matchAndDelta: (WeeklyTasksConfig.WeeklyTaskSpec) -> number
): boolean
	local changed = ensureWeeklyTasksCurrent(profile)
	local completedCountNow = 0
	local wasAllDone = true
	for _, entry in ipairs(profile.weeklyTasks.tasks) do
		local spec = WeeklyTasksConfig.Get(entry.id)
		if not spec or entry.progress < spec.Target then
			wasAllDone = false
			break
		end
	end
	for _, entry in ipairs(profile.weeklyTasks.tasks) do
		local spec = WeeklyTasksConfig.Get(entry.id)
		if spec and entry.progress < spec.Target then
			local delta = matchAndDelta(spec)
			if delta > 0 then
				local nextProgress = math.min(spec.Target, entry.progress + delta)
				if nextProgress ~= entry.progress then
					entry.progress = nextProgress
					changed = true
					if nextProgress >= spec.Target then
						completedCountNow += 1
					end
				end
			end
		end
	end
	if completedCountNow > 0 and seasonRankHooks and seasonRankHooks.onTaskCompleted then
		for _ = 1, completedCountNow do
			task.spawn(seasonRankHooks.onTaskCompleted, profile.player, "Weekly", false)
		end
		if not wasAllDone then
			local nowAllDone = #profile.weeklyTasks.tasks >= WeeklyTasksConfig.WEEKLY_TASK_COUNT
			if nowAllDone then
				for _, entry in ipairs(profile.weeklyTasks.tasks) do
					local spec = WeeklyTasksConfig.Get(entry.id)
					if not spec or entry.progress < spec.Target then
						nowAllDone = false
						break
					end
				end
			end
			if nowAllDone then
				task.spawn(seasonRankHooks.onTaskCompleted, profile.player, "Weekly", true)
			end
		end
	end
	return changed
end

function PlayerInventoryService.AddCatches(
	player: Player,
	rawCatches: { { [string]: any } },
	zoneId: string?,
	castMode: string?,
	challengeGrade: string?,
	netId: string?
): ({ FishInstance }, number, number, { [string]: boolean }, { number })
	if not player.Parent then
		return {}, 0, 0, {}, {}
	end
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return {}, 0, 0, {}, {}
	end
	local added: { FishInstance } = {}
	local allCaught: { FishInstance } = {}
	local bagCap = getProfileBagCapacity(profile)
	local totalXp = 0
	local effects = computeNetEnchantEffects(profile, netId or profile.equippedNetId)
	local autoSoldCount = 0
	local autoSoldCoins = 0
	local acceptedInstances: { [string]: boolean } = {}
	local acceptedIndices: { number } = {}

	for index, raw in ipairs(rawCatches) do
		local rawRarity = tostring(raw.rarity)
		local rawMuts = if typeof(raw.mutations) == "table" then table.clone(raw.mutations) else {}
		local sizeTierSpec = FishConfig.ResolveSizeTier(if typeof(raw.sizeTier) == "string" then raw.sizeTier else nil)
		local oddsDenom = if typeof(raw.oddsDenom) == "number" and raw.oddsDenom == raw.oddsDenom and math.abs(raw.oddsDenom) < math.huge
			then math.max(1, math.floor(raw.oddsDenom + 0.5))
			else FishConfig.ComputeCatchOdds(rawRarity, rawMuts, sizeTierSpec.Id, tostring(raw.fishId))
		local entry: FishInstance = {
			uid = if typeof(raw.instanceId) == "string" and #raw.instanceId <= 64 and #raw.instanceId > 0
				then raw.instanceId else HttpService:GenerateGUID(false),
			fishId = tostring(raw.fishId),
			rarity = rawRarity,
			weight = tonumber(raw.weight) or 0,
			sizeTier = sizeTierSpec.Id,
			oddsDenom = oddsDenom,
			mutations = rawMuts,
			value = math.max(1, math.floor((tonumber(raw.estimatedValue) or 1) + 0.5)),
		}
		local shouldAutoSell = effects.autoSellWeave and EnchantsConfig.ShouldAutoSellFish(entry.rarity, entry.mutations)
		if shouldAutoSell then
			autoSoldCount += 1
			autoSoldCoins += entry.value
			table.insert(allCaught, cloneFish(entry))
		else
			if #profile.fish >= bagCap then
				continue
			end
			table.insert(profile.fish, entry)
			table.insert(added, cloneFish(entry))
			table.insert(allCaught, cloneFish(entry))
		end

		if typeof(raw.instanceId) == "string" then
			acceptedInstances[raw.instanceId] = true
		end
		table.insert(acceptedIndices, index)
		updateCareerRecordsForFish(profile.records, entry.fishId, entry.weight, entry.value, entry.mutations)
		local _, isNewDiscovery =
			recordFishBookDiscovery(profile, entry.fishId, entry.weight, entry.mutations, true, entry.sizeTier)
		totalXp += EconomyConstants.ComputeCatchXp(entry.rarity, #entry.mutations)
		if isNewDiscovery then
			totalXp += EconomyConstants.GetDiscoveryXp(entry.rarity)
		end
	end

	if #allCaught > 0 then
		profile.records.totalHauls += 1
		profile.records.totalCatches += #allCaught
		if castMode == "Challenge" and challengeGrade == "Perfect" then
			profile.records.perfectChallenges += 1
		end
	end

	if autoSoldCoins > 0 then
		updateCoins(profile, profile.coins + autoSoldCoins)
	end

	if totalXp > 0 then
		applyLicenseXp(profile, totalXp)
	end

	local dailyChanged = false
	local weeklyChanged = false
	if #allCaught > 0 then
		local function matchCatchSpec(spec: { Kind: string, ZoneId: string?, ZoneIds: { string }?, Rarity: string? }): number
			if spec.Kind == "CatchAny" then
				return #allCaught
			elseif spec.Kind == "HaulCount" then
				return 1
			elseif spec.Kind == "CatchZone" and zoneId and spec.ZoneId == zoneId then
				return #allCaught
			elseif spec.Kind == "CatchZones" and zoneId and spec.ZoneIds and table.find(spec.ZoneIds, zoneId) ~= nil then
				return #allCaught
			elseif spec.Kind == "CatchRarity" and spec.Rarity then
				local count = 0
				for _, fish in ipairs(allCaught) do
					if fish.rarity == spec.Rarity then
						count += 1
					end
				end
				return count
			elseif spec.Kind == "CatchMutated" then
				local count = 0
				for _, fish in ipairs(allCaught) do
					if #fish.mutations > 0 then
						count += 1
					end
				end
				return count
			elseif spec.Kind == "ChallengeCatch" and castMode == "Challenge" then
				return #allCaught
			end
			return 0
		end
		dailyChanged = incrementDailyTasks(profile, matchCatchSpec)
		weeklyChanged = incrementWeeklyTasks(profile, matchCatchSpec)
		if autoSoldCount > 0 then
			local function matchAutoSellSpec(spec: { Kind: string }): number
				if spec.Kind == "SellCount" then
					return autoSoldCount
				elseif spec.Kind == "SellCoins" then
					return autoSoldCoins
				end
				return 0
			end
			if incrementDailyTasks(profile, matchAutoSellSpec) then
				dailyChanged = true
			end
			if incrementWeeklyTasks(profile, matchAutoSellSpec) then
				weeklyChanged = true
			end
		end
	else
		dailyChanged = ensureDailyTasksCurrent(profile)
		weeklyChanged = ensureWeeklyTasksCurrent(profile)
	end

	if #allCaught > 0 or dailyChanged or weeklyChanged then
		profile.dirty = true
		emitEconomyState(
			profile,
			#added > 0,
			false,
			false,
			false,
			#allCaught > 0,
			#allCaught > 0,
			true,
			false,
			false,
			false,
			#allCaught > 0,
			weeklyChanged or #allCaught > 0,
			false,
			false
		)
	end

	if #allCaught > 0 then
		notifyRecordsChanged(player)
	end

	return added, autoSoldCount, autoSoldCoins, acceptedInstances, acceptedIndices
end

function PlayerInventoryService.SellFish(player: Player, mode: string, fishUids: { string }?): (number, number, number)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return 0, 0, 0
	end

	local selection = InventoryTransactionRules.SelectFishForSale(profile.fish, mode, fishUids)
	local soldCount = selection.soldCount
	local coinsEarned = selection.coinsEarned
	local remainingFish: { FishInstance } = {}
	for index, fish in ipairs(profile.fish) do
		if not selection.soldIndices[index] then
			table.insert(remainingFish, fish)
		end
	end
	profile.fish = remainingFish

	if soldCount > 0 then
		updateCoins(profile, profile.coins + coinsEarned)
		local function matchSellSpec(spec: { Kind: string }): number
			if spec.Kind == "SellCount" then
				return soldCount
			elseif spec.Kind == "SellCoins" then
				return coinsEarned
			end
			return 0
		end
		local dailyChanged = incrementDailyTasks(profile, matchSellSpec)
		local weeklyChanged = incrementWeeklyTasks(profile, matchSellSpec)
		profile.dirty = true
		emitEconomyState(profile, true, false, false, false, false, false, dailyChanged, false, false, false, false, weeklyChanged, false)
	end

	return soldCount, coinsEarned, profile.coins
end

-- Transfer the same server-owned fish object. No yielding occurs between validation and mutation.
function PlayerInventoryService.TransferPilotCrate(player: Player, action: string, uid: string): (boolean,string?)
	local profile=getMutableProfile(player)
	if not profile or not profile.loaded then return false,"NO_PROFILE" end
	if typeof(uid)~="string" or #uid==0 or #uid>64 then return false,"INVALID_UID" end
	local source: { FishInstance }
	local destination: { FishInstance }
	local capacity: number
	if action=="Deposit" then
		source=profile.fish; destination=profile.crate
		capacity=CRATE_CAPACITY
	elseif action=="Withdraw" then
		source=profile.crate; destination=profile.fish
		capacity=getProfileBagCapacity(profile)
	else
		return false,"INVALID_ACTION"
	end
	local ok,err=InventoryTransactionRules.TransferFish(source,destination,uid,capacity)
	if not ok then return false,err end
	profile.dirty=true
	emitEconomyState(profile,true,false)
	return true,nil
end

function PlayerInventoryService.SetShowcaseSlot(
	player: Player,
	slotIndex: number,
	fishUid: string?
): (boolean, number, string?)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, 0, "NO_PROFILE"
	end
	if slotIndex < 1 or slotIndex > EconomyConstants.SHOWCASE_SLOT_COUNT or math.floor(slotIndex) ~= slotIndex then
		return false, 0, "INVALID_SLOT"
	end

	local slot = profile.showcase[slotIndex]
	local previousFish = slot.fish

	-- Removing to bag
	if fishUid == nil then
		if not previousFish then
			return false, 0, "ALREADY_EMPTY"
		end
		if #profile.fish >= getProfileBagCapacity(profile) then
			return false, 0, "BAG_FULL"
		end

		local claimed = slot.storedCoins
		if claimed > 0 then
			updateCoins(profile, profile.coins + claimed)
		end

		table.insert(profile.fish, previousFish)
		slot.fish = nil
		slot.coinsPerSecond = 0
		slot.storedCoins = 0
		slot.maxStoredCoins = 0
		slot.fractionalCoins = 0

		profile.dirty = true
		emitEconomyState(profile, true, true)
		return true, claimed, nil
	end

	-- Placing or swapping
	local foundIdx: number? = nil
	for i, bagFish in ipairs(profile.fish) do
		if bagFish.uid == fishUid then
			foundIdx = i
			break
		end
	end
	if not foundIdx then
		return false, 0, "FISH_NOT_FOUND"
	end

	local chosenFish = table.remove(profile.fish, foundIdx) :: FishInstance
	if previousFish then
		table.insert(profile.fish, previousFish)
	end

	local claimed = slot.storedCoins
	if claimed > 0 then
		updateCoins(profile, profile.coins + claimed)
	end

	local rate, maxCap = computeShowcaseSlotMetrics(chosenFish, profile.showcaseUpgradeLevel)
	slot.fish = chosenFish
	slot.coinsPerSecond = rate
	slot.storedCoins = 0
	slot.maxStoredCoins = maxCap
	slot.fractionalCoins = 0

	profile.dirty = true
	emitEconomyState(profile, true, true)
	notifyStoryEvent(player, "ShowcasePlaced")
	return true, claimed, nil
end

function PlayerInventoryService.ClaimShowcaseCoins(player: Player, slotIndex: number): (boolean, number)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, 0
	end
	if slotIndex < 1 or slotIndex > EconomyConstants.SHOWCASE_SLOT_COUNT or math.floor(slotIndex) ~= slotIndex then
		return false, 0
	end

	local slot = profile.showcase[slotIndex]
	local claimed = slot.storedCoins
	if claimed <= 0 then
		return false, 0
	end

	slot.storedCoins = 0
	updateCoins(profile, profile.coins + claimed)
	profile.dirty = true
	emitEconomyState(profile, false, true)
	return true, claimed
end

function PlayerInventoryService.BuyNet(player: Player, netId: string): (boolean, string?, number)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, "NO_PROFILE", 0
	end
	local netSpec = NetConfig.Get(netId)
	if not netSpec then
		return false, "INVALID_NET", 0
	end
	local canonicalId = netSpec.Id
	if profile.ownedNets[canonicalId] then
		return false, "ALREADY_OWNED", 0
	end
	if profile.coins < netSpec.Price then
		return false, "INSUFFICIENT_COINS", 0
	end

	updateCoins(profile, profile.coins - netSpec.Price)
	profile.ownedNets[canonicalId] = true
	profile.equippedNetId = canonicalId
	player:SetAttribute("EquippedNet", canonicalId)
	syncUpgradeAttributes(profile)

	profile.dirty = true
	emitEconomyState(profile, false, false, true)
	notifyStoryEvent(player, "NetOwned")
	return true, nil, netSpec.Price
end

function PlayerInventoryService.EquipNet(player: Player, netId: string): (boolean, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, "NO_PROFILE"
	end
	local netSpec = NetConfig.Get(netId)
	if not netSpec then
		return false, "INVALID_NET"
	end
	local canonicalId = netSpec.Id
	if not profile.ownedNets[canonicalId] then
		return false, "NOT_OWNED"
	end

	profile.equippedNetId = canonicalId
	player:SetAttribute("EquippedNet", canonicalId)
	syncUpgradeAttributes(profile)
	profile.dirty = true
	emitEconomyState(profile, false, false, true)
	return true, nil
end

function PlayerInventoryService.HasBoat(player: Player, boatId: string): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	return profile.ownedBoats[boatId] == true
end

function PlayerInventoryService.GetEquippedBoatId(player: Player): string?
	local profile = profiles[player]
	if not profile then
		return nil
	end
	return profile.equippedBoatId
end

function PlayerInventoryService.BuyBoat(player: Player, boatId: string): (boolean, string?, number)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, "NO_PROFILE", 0
	end
	local boatSpec = BoatConfig.Get(boatId)
	if not boatSpec then
		return false, "INVALID_BOAT", 0
	end
	if profile.ownedBoats[boatId] then
		return false, "ALREADY_OWNED", 0
	end
	if profile.coins < boatSpec.Price then
		return false, "INSUFFICIENT_COINS", 0
	end

	updateCoins(profile, profile.coins - boatSpec.Price)
	profile.ownedBoats[boatId] = true
	profile.equippedBoatId = boatId
	syncUpgradeAttributes(profile)

	profile.dirty = true
	emitEconomyState(profile, false, false, false, true)
	notifyStoryEvent(player, "BoatOwned")
	return true, nil, boatSpec.Price
end

function PlayerInventoryService.EquipBoat(player: Player, boatId: string): (boolean, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, "NO_PROFILE"
	end
	local boatSpec = BoatConfig.Get(boatId)
	if not boatSpec then
		return false, "INVALID_BOAT"
	end
	if not profile.ownedBoats[boatId] then
		return false, "NOT_OWNED"
	end

	profile.equippedBoatId = boatId
	syncUpgradeAttributes(profile)
	profile.dirty = true
	emitEconomyState(profile, false, false, false, true)
	return true, nil
end

local function isMilestoneUnlocked(fishBook: FishBookState, milestoneId: string): boolean
	local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[milestoneId]
	if not mSpec then
		return false
	end

	if mSpec.Zones and #mSpec.Zones > 0 then
		local zoneSet: { [string]: boolean } = {}
		for _, z in ipairs(mSpec.Zones) do
			zoneSet[z] = true
		end
		local total = 0
		for _, fishId in ipairs(FishConfig.Order) do
			local spec = FishConfig.Get(fishId)
			if spec then
				local inMilestone = false
				for _, fz in ipairs(spec.Zones) do
					if zoneSet[fz] then
						inMilestone = true
						break
					end
				end
				if inMilestone then
					total += 1
					local entry = fishBook.entries[spec.Id]
					if not entry or entry.count < 1 then
						return false
					end
				end
			end
		end
		return total > 0
	end

	if mSpec.ZoneId then
		local zoneFish = FishConfig.GetZoneFish(mSpec.ZoneId)
		for _, spec in ipairs(zoneFish) do
			local entry = fishBook.entries[spec.Id]
			if not entry or entry.count < 1 then
				return false
			end
		end
		return #zoneFish > 0
	end

	for _, fishId in ipairs(FishConfig.Order) do
		local entry = fishBook.entries[fishId]
		if not entry or entry.count < 1 then
			return false
		end
	end
	return #FishConfig.Order > 0
end

function PlayerInventoryService.ClaimFishBookReward(
	player: Player,
	claimType: string,
	targetId: string?
): (boolean, number, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, 0, 0, "NO_PROFILE"
	end

	if claimType == "Species" then
		local spec = FishConfig.Get(targetId)
		if not spec then
			return false, 0, 0, profile.coins, "INVALID_TARGET"
		end
		local entry = profile.fishBook.entries[spec.Id]
		if not entry or entry.count < 1 then
			return false, 0, 0, profile.coins, "NOT_DISCOVERED"
		end
		if entry.rewardClaimed then
			return false, 0, 0, profile.coins, "ALREADY_CLAIMED"
		end

		local reward = EconomyConstants.GetFishBookDiscoveryReward(spec.Rarity)
		entry.rewardClaimed = true
		updateCoins(profile, profile.coins + reward)
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, true)
		return true, 1, reward, profile.coins, nil
	elseif claimType == "Milestone" then
		local mId = if typeof(targetId) == "string" then targetId else ""
		local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[mId]
		if not mSpec then
			return false, 0, 0, profile.coins, "INVALID_TARGET"
		end
		if profile.fishBook.claimedMilestones[mId] then
			return false, 0, 0, profile.coins, "ALREADY_CLAIMED"
		end
		if not isMilestoneUnlocked(profile.fishBook, mId) then
			return false, 0, 0, profile.coins, "NOT_DISCOVERED"
		end

		profile.fishBook.claimedMilestones[mId] = true
		updateCoins(profile, profile.coins + mSpec.Reward)
		local milestoneXp = EconomyConstants.LICENSE_MILESTONE_XP[mId] or 0
		if milestoneXp > 0 then
			applyLicenseXp(profile, milestoneXp)
		end
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, true, true)
		return true, 1, mSpec.Reward, profile.coins, nil
	elseif claimType == "All" then
		local claimedCount = 0
		local coinsEarned = 0
		local milestoneXpTotal = 0

		for _, fishId in ipairs(FishConfig.Order) do
			local entry = profile.fishBook.entries[fishId]
			if entry and entry.count >= 1 and not entry.rewardClaimed then
				local spec = FishConfig.Get(fishId)
				if spec then
					entry.rewardClaimed = true
					claimedCount += 1
					coinsEarned += EconomyConstants.GetFishBookDiscoveryReward(spec.Rarity)
				end
			end
		end

		for _, mId in ipairs(EconomyConstants.FISH_BOOK_MILESTONE_ORDER) do
			local mSpec = EconomyConstants.FISH_BOOK_MILESTONES[mId]
			if mSpec and not profile.fishBook.claimedMilestones[mId] and isMilestoneUnlocked(profile.fishBook, mId) then
				profile.fishBook.claimedMilestones[mId] = true
				claimedCount += 1
				coinsEarned += mSpec.Reward
				milestoneXpTotal += EconomyConstants.LICENSE_MILESTONE_XP[mId] or 0
			end
		end

		if claimedCount == 0 then
			return false, 0, 0, profile.coins, "NOTHING_TO_CLAIM"
		end

		updateCoins(profile, profile.coins + coinsEarned)
		if milestoneXpTotal > 0 then
			applyLicenseXp(profile, milestoneXpTotal)
		end
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, true, true)
		return true, claimedCount, coinsEarned, profile.coins, nil
	end

	return false, 0, 0, profile.coins, "INVALID_TARGET"
end

local function areAllDailyTasksCompleted(dt: DailyTasksState): boolean
	if #dt.tasks < DailyTasksConfig.DAILY_TASK_COUNT then
		return false
	end
	for _, entry in ipairs(dt.tasks) do
		local spec = DailyTasksConfig.Get(entry.id)
		if not spec or entry.progress < spec.Target then
			return false
		end
	end
	return true
end

function PlayerInventoryService.ClaimDailyTaskReward(
	player: Player,
	claimType: string,
	targetId: string?
): (boolean, number, number, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, 0, 0, 0, "NO_PROFILE"
	end

	if ensureDailyTasksCurrent(profile) then
		emitEconomyState(profile, false, false, false, false, false, false, true)
	end

	local dt = profile.dailyTasks
	if claimType == "Task" then
		if typeof(targetId) ~= "string" then
			return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
		end
		local spec = DailyTasksConfig.Get(targetId)
		if not spec then
			return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
		end
		local foundEntry: DailyTaskProgressEntry? = nil
		for _, entry in ipairs(dt.tasks) do
			if entry.id == targetId then
				foundEntry = entry
				break
			end
		end
		if not foundEntry then
			return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
		end
		if foundEntry.claimed then
			return false, 0, 0, 0, profile.coins, "ALREADY_CLAIMED"
		end
		if foundEntry.progress < spec.Target then
			return false, 0, 0, 0, profile.coins, "NOT_COMPLETED"
		end

		foundEntry.claimed = true
		updateCoins(profile, profile.coins + spec.RewardCoins)
		applyLicenseXp(profile, spec.RewardXp)
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true, true)
		return true, 1, spec.RewardCoins, spec.RewardXp, profile.coins, nil
	elseif claimType == "Bonus" then
		if dt.bonusClaimed then
			return false, 0, 0, 0, profile.coins, "ALREADY_CLAIMED"
		end
		if not areAllDailyTasksCompleted(dt) then
			return false, 0, 0, 0, profile.coins, "NOT_COMPLETED"
		end

		dt.bonusClaimed = true
		updateCoins(profile, profile.coins + DailyTasksConfig.DAILY_BONUS_COINS)
		applyLicenseXp(profile, DailyTasksConfig.DAILY_BONUS_XP)
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true, true)
		return true, 1, DailyTasksConfig.DAILY_BONUS_COINS, DailyTasksConfig.DAILY_BONUS_XP, profile.coins, nil
	elseif claimType == "All" then
		local claimedCount = 0
		local coinsEarned = 0
		local xpEarned = 0

		for _, entry in ipairs(dt.tasks) do
			if not entry.claimed then
				local spec = DailyTasksConfig.Get(entry.id)
				if spec and entry.progress >= spec.Target then
					entry.claimed = true
					claimedCount += 1
					coinsEarned += spec.RewardCoins
					xpEarned += spec.RewardXp
				end
			end
		end

		if not dt.bonusClaimed and areAllDailyTasksCompleted(dt) then
			dt.bonusClaimed = true
			claimedCount += 1
			coinsEarned += DailyTasksConfig.DAILY_BONUS_COINS
			xpEarned += DailyTasksConfig.DAILY_BONUS_XP
		end

		if claimedCount == 0 then
			return false, 0, 0, 0, profile.coins, "NOTHING_TO_CLAIM"
		end

		updateCoins(profile, profile.coins + coinsEarned)
		if xpEarned > 0 then
			applyLicenseXp(profile, xpEarned)
		end
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true, true)
		return true, claimedCount, coinsEarned, xpEarned, profile.coins, nil
	end

	return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
end

local function areAllWeeklyTasksCompleted(wt: WeeklyTasksState): boolean
	if #wt.tasks < WeeklyTasksConfig.WEEKLY_TASK_COUNT then
		return false
	end
	for _, entry in ipairs(wt.tasks) do
		local spec = WeeklyTasksConfig.Get(entry.id)
		if not spec or entry.progress < spec.Target then
			return false
		end
	end
	return true
end

function PlayerInventoryService.ClaimWeeklyTaskReward(
	player: Player,
	claimType: string,
	targetId: string?
): (boolean, number, number, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, 0, 0, 0, "NO_PROFILE"
	end

	if ensureWeeklyTasksCurrent(profile) then
		emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, true, false)
	end

	local wt = profile.weeklyTasks
	if claimType == "Task" then
		if typeof(targetId) ~= "string" then
			return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
		end
		local spec = WeeklyTasksConfig.Get(targetId)
		if not spec then
			return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
		end
		local foundEntry: DailyTaskProgressEntry? = nil
		for _, entry in ipairs(wt.tasks) do
			if entry.id == targetId then
				foundEntry = entry
				break
			end
		end
		if not foundEntry then
			return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
		end
		if foundEntry.claimed then
			return false, 0, 0, 0, profile.coins, "ALREADY_CLAIMED"
		end
		if foundEntry.progress < spec.Target then
			return false, 0, 0, 0, profile.coins, "NOT_COMPLETED"
		end

		foundEntry.claimed = true
		updateCoins(profile, profile.coins + spec.RewardCoins)
		applyLicenseXp(profile, spec.RewardXp)
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true, false, false, false, false, false, true, false)
		return true, 1, spec.RewardCoins, spec.RewardXp, profile.coins, nil
	elseif claimType == "Bonus" then
		if wt.bonusClaimed then
			return false, 0, 0, 0, profile.coins, "ALREADY_CLAIMED"
		end
		if not areAllWeeklyTasksCompleted(wt) then
			return false, 0, 0, 0, profile.coins, "NOT_COMPLETED"
		end

		wt.bonusClaimed = true
		updateCoins(profile, profile.coins + WeeklyTasksConfig.WEEKLY_BONUS_COINS)
		applyLicenseXp(profile, WeeklyTasksConfig.WEEKLY_BONUS_XP)
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true, false, false, false, false, false, true, false)
		return true, 1, WeeklyTasksConfig.WEEKLY_BONUS_COINS, WeeklyTasksConfig.WEEKLY_BONUS_XP, profile.coins, nil
	elseif claimType == "All" then
		local claimedCount = 0
		local coinsEarned = 0
		local xpEarned = 0

		for _, entry in ipairs(wt.tasks) do
			if not entry.claimed then
				local spec = WeeklyTasksConfig.Get(entry.id)
				if spec and entry.progress >= spec.Target then
					entry.claimed = true
					claimedCount += 1
					coinsEarned += spec.RewardCoins
					xpEarned += spec.RewardXp
				end
			end
		end

		if not wt.bonusClaimed and areAllWeeklyTasksCompleted(wt) then
			wt.bonusClaimed = true
			claimedCount += 1
			coinsEarned += WeeklyTasksConfig.WEEKLY_BONUS_COINS
			xpEarned += WeeklyTasksConfig.WEEKLY_BONUS_XP
		end

		if claimedCount == 0 then
			return false, 0, 0, 0, profile.coins, "NOTHING_TO_CLAIM"
		end

		updateCoins(profile, profile.coins + coinsEarned)
		if xpEarned > 0 then
			applyLicenseXp(profile, xpEarned)
		end
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, true, false, false, false, false, false, true, false)
		return true, claimedCount, coinsEarned, xpEarned, profile.coins, nil
	end

	return false, 0, 0, 0, profile.coins, "INVALID_TARGET"
end

function PlayerInventoryService.GetEquippedBaitSpec(player: Player): BaitConfig.BaitSpec?
	local profile = profiles[player]
	if not profile or not profile.equippedBaitId then
		return nil
	end
	local charges = profile.baitCharges[profile.equippedBaitId] or 0
	if charges <= 0 then
		return nil
	end
	return BaitConfig.Get(profile.equippedBaitId)
end

function PlayerInventoryService.ConsumeEquippedBaitCharge(player: Player): (boolean, string?, number)
	local profile = getMutableProfile(player)
	if not profile or not profile.equippedBaitId then
		return false, nil, 0
	end
	local baitId = profile.equippedBaitId
	local current = profile.baitCharges[baitId] or 0
	if current <= 0 then
		profile.equippedBaitId = nil
		profile.baitCharges[baitId] = nil
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, true)
		return false, nil, 0
	end

	local remaining = current - 1
	if remaining <= 0 then
		profile.baitCharges[baitId] = nil
		profile.equippedBaitId = nil
		remaining = 0
	else
		profile.baitCharges[baitId] = remaining
	end
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, true)
	return true, baitId, remaining
end

function PlayerInventoryService.BuyBait(player: Player, baitId: string): (boolean, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, 0, "NO_PROFILE"
	end
	local spec = BaitConfig.Get(baitId)
	if not spec then
		return false, 0, 0, "INVALID_BAIT"
	end
	local current = profile.baitCharges[spec.Id] or 0
	if current >= spec.MaxStack then
		return false, current, 0, "STACK_FULL"
	end
	if profile.coins < spec.Price then
		return false, current, 0, "INSUFFICIENT_COINS"
	end

	updateCoins(profile, profile.coins - spec.Price)
	local nextCharges = math.min(spec.MaxStack, current + spec.ChargesPerPurchase)
	profile.baitCharges[spec.Id] = nextCharges
	if profile.equippedBaitId == nil then
		profile.equippedBaitId = spec.Id
	end
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, true)
	return true, nextCharges, spec.Price, nil
end

function PlayerInventoryService.EquipBait(player: Player, baitId: string?): (boolean, string?, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, nil, 0, "NO_PROFILE"
	end
	if baitId == nil then
		profile.equippedBaitId = nil
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, true)
		return true, "Unequip", 0, nil
	end
	local spec = BaitConfig.Get(baitId)
	if not spec then
		return false, "Equip", 0, "INVALID_BAIT"
	end
	local charges = profile.baitCharges[spec.Id] or 0
	if charges <= 0 then
		return false, "Equip", 0, "NO_CHARGES"
	end
	profile.equippedBaitId = spec.Id
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, true)
	return true, "Equip", charges, nil
end

function PlayerInventoryService.AcceptNpcQuest(player: Player, questId: string): (boolean, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, "NO_PROFILE"
	end

	local quest = NpcQuestsConfig.GetQuest(questId)
	if not quest then
		return false, "INVALID_QUEST"
	end

	for _, completedId in ipairs(profile.quests.completedQuestIds) do
		if completedId == quest.Id then
			return false, "ALREADY_COMPLETED"
		end
	end

	for _, activeId in ipairs(profile.quests.activeQuestIds) do
		if activeId == quest.Id then
			return false, "ALREADY_ACTIVE"
		end
		local activeSpec = NpcQuestsConfig.GetQuest(activeId)
		if activeSpec and activeSpec.NpcId == quest.NpcId then
			return false, "ALREADY_ACTIVE"
		end
	end

	if quest.PrereqQuestId then
		local hasPrereq = false
		for _, completedId in ipairs(profile.quests.completedQuestIds) do
			if completedId == quest.PrereqQuestId then
				hasPrereq = true
				break
			end
		end
		if not hasPrereq then
			return false, "LOCKED"
		end
	end

	table.insert(profile.quests.activeQuestIds, quest.Id)
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, true)
	return true, nil
end

function PlayerInventoryService.TurnInNpcQuest(player: Player, questId: string): (boolean, number, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, 0, 0, "NO_PROFILE"
	end

	local quest = NpcQuestsConfig.GetQuest(questId)
	if not quest then
		return false, 0, 0, 0, "INVALID_QUEST"
	end

	for _, completedId in ipairs(profile.quests.completedQuestIds) do
		if completedId == quest.Id then
			return false, 0, 0, 0, "ALREADY_COMPLETED"
		end
	end

	local activeIndex: number? = nil
	for i, activeId in ipairs(profile.quests.activeQuestIds) do
		if activeId == quest.Id then
			activeIndex = i
			break
		end
	end
	if not activeIndex then
		return false, 0, 0, 0, "NOT_ACTIVE"
	end

	local selected = NpcQuestsConfig.SelectFishForTurnIn(profile.fish, quest)
	if not selected then
		return false, 0, 0, 0, "MISSING_FISH"
	end

	local removeUids: { [string]: boolean } = {}
	for _, entry in ipairs(selected) do
		removeUids[entry.uid] = true
	end

	local remaining: { FishInstance } = table.create(#profile.fish)
	for _, bagFish in ipairs(profile.fish) do
		if not removeUids[bagFish.uid] then
			table.insert(remaining, bagFish)
		end
	end
	profile.fish = remaining

	table.remove(profile.quests.activeQuestIds, activeIndex)
	table.insert(profile.quests.completedQuestIds, quest.Id)

	updateCoins(profile, profile.coins + quest.RewardCoins)
	if quest.RewardXp > 0 then
		applyLicenseXp(profile, quest.RewardXp)
	end

	profile.dirty = true
	emitEconomyState(profile, true, false, false, false, false, true, false, true)
	return true, quest.RewardCoins, quest.RewardXp, #selected, nil
end

function PlayerInventoryService.HasCosmetic(player: Player, cosmeticId: string): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	return profile.cosmetics.ownedCosmetics[cosmeticId] == true
end

function PlayerInventoryService.GrantCosmetic(
	player: Player,
	cosmeticId: string,
	autoEquip: boolean?
): (boolean, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, "NO_PROFILE"
	end
	local spec = CosmeticsConfig.Get(cosmeticId)
	if not spec then
		return false, "INVALID_COSMETIC"
	end

	profile.cosmetics.ownedCosmetics[spec.Id] = true
	if autoEquip ~= false then
		profile.cosmetics.equippedCosmetics[spec.Slot] = spec.Id
	end
	syncCosmeticAttributes(profile)
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, true)
	return true, nil
end

function PlayerInventoryService.BuyCoinCosmetic(player: Player, cosmeticId: string): (boolean, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, "NO_PROFILE"
	end
	local spec = CosmeticsConfig.Get(cosmeticId)
	if not spec or spec.Currency ~= "Coins" then
		return false, 0, "INVALID_COSMETIC"
	end
	if profile.cosmetics.ownedCosmetics[spec.Id] then
		return false, 0, "ALREADY_OWNED"
	end
	if profile.coins < spec.CoinPrice then
		return false, 0, "INSUFFICIENT_COINS"
	end

	updateCoins(profile, profile.coins - spec.CoinPrice)
	profile.cosmetics.ownedCosmetics[spec.Id] = true
	profile.cosmetics.equippedCosmetics[spec.Slot] = spec.Id
	syncCosmeticAttributes(profile)
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, true)
	return true, spec.CoinPrice, nil
end

function PlayerInventoryService.EquipCosmetic(
	player: Player,
	slot: string,
	cosmeticId: string?
): (boolean, string, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, "Equip", "NO_PROFILE"
	end
	if not CosmeticsConfig.IsValidSlot(slot) then
		return false, "Equip", "INVALID_SLOT"
	end

	if cosmeticId == nil then
		profile.cosmetics.equippedCosmetics[slot] = nil
		syncCosmeticAttributes(profile)
		profile.dirty = true
		emitEconomyState(profile, false, false, false, false, false, false, false, false, true)
		return true, "Unequip", nil
	end

	local spec = CosmeticsConfig.Get(cosmeticId)
	if not spec then
		return false, "Equip", "INVALID_COSMETIC"
	end
	if spec.Slot ~= slot then
		return false, "Equip", "INVALID_SLOT"
	end
	if not profile.cosmetics.ownedCosmetics[spec.Id] then
		return false, "Equip", "NOT_OWNED"
	end

	profile.cosmetics.equippedCosmetics[slot] = spec.Id
	syncCosmeticAttributes(profile)
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, true)
	return true, "Equip", nil
end

function PlayerInventoryService.HasAnyBoat(player: Player): boolean
	local profile = profiles[player]
	if not profile then
		return false
	end
	for _, owned in pairs(profile.ownedBoats) do
		if owned then
			return true
		end
	end
	return false
end

function PlayerInventoryService.GetNetUpgradeLevel(player: Player, netId: string, statId: string): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	local resolvedId = NetConfig.ResolveId(netId)
	if not resolvedId then
		return 0
	end
	local netMap = profile.netUpgrades[resolvedId]
	local raw = if netMap then netMap[statId] else 0
	return UpgradesConfig.ClampNetStatLevel(resolvedId, raw, getExtraUpgradeLevels(profile))
end

function PlayerInventoryService.GetBoatUpgradeLevel(player: Player, boatId: string, upgradeId: string): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	local boatSpec = BoatConfig.Get(boatId)
	if not boatSpec then
		return 0
	end
	local boatMap = profile.boatUpgrades[boatSpec.Id]
	local raw = if boatMap then boatMap[upgradeId] else 0
	return UpgradesConfig.ClampBoatUpgradeLevel(boatSpec.Id, raw, getExtraUpgradeLevels(profile))
end

function PlayerInventoryService.GetShowcaseUpgradeLevel(player: Player): number
	local profile = profiles[player]
	if not profile then
		return 0
	end
	return UpgradesConfig.ClampShowcaseLevel(profile.showcaseUpgradeLevel, getExtraUpgradeLevels(profile))
end

function PlayerInventoryService.GetEquippedNetBonuses(player: Player, netId: string?): (number, number, number, number, number)
	local profile = profiles[player]
	if not profile then
		return 0, 0, 0, 1, 1
	end
	local resolvedId = NetConfig.ResolveId(netId or profile.equippedNetId)
	if not resolvedId then
		return 0, 0, 0, 1, 1
	end
	local extraLevels = getExtraUpgradeLevels(profile)
	local netMap = profile.netUpgrades[resolvedId]
	local effects = computeNetEnchantEffects(profile, resolvedId)
	local sizeLv = UpgradesConfig.ClampNetStatLevel(resolvedId, if netMap then netMap.Size else 0, extraLevels)
	local reachLv = UpgradesConfig.ClampNetStatLevel(resolvedId, if netMap then netMap.Reach else 0, extraLevels)
	local haulLv = UpgradesConfig.ClampNetStatLevel(resolvedId, if netMap then netMap.HaulSpeed else 0, extraLevels)
	local luckLv = UpgradesConfig.ClampNetStatLevel(resolvedId, if netMap then netMap.Luck else 0, extraLevels)
	return UpgradesConfig.GetNetSizeBonus(sizeLv) + effects.capacityBonus,
		UpgradesConfig.GetNetReachBonus(reachLv) + effects.reachBonus,
		UpgradesConfig.GetNetLuckBonus(luckLv),
		UpgradesConfig.GetNetCatchIntervalMultiplier(haulLv),
		UpgradesConfig.GetNetHaulDurationMultiplier(haulLv)
end

function PlayerInventoryService.GetNetEnchantEffects(player: Player, netId: string?): NetEnchantEffects
	local profile = profiles[player]
	if not profile then
		return {
			capacityBonus = 0,
			reachBonus = 0,
			intervalMult = 1.0,
			deepZoneLuckBonus = 0,
			mutationChanceMult = 1.0,
			autoSellWeave = false,
		}
	end
	return computeNetEnchantEffects(profile, netId)
end

function PlayerInventoryService.UnlockNetEnchantSlot(player: Player, rawNetId: string): (boolean, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, 0, 0, "NO_PROFILE"
	end
	local netSpec = NetConfig.Get(rawNetId)
	if not netSpec then
		return false, 0, 0, "INVALID_NET"
	end
	local netId = netSpec.Id
	if not profile.ownedNets[netId] then
		return false, 0, 0, "NOT_OWNED"
	end
	local maxSlots = EnchantsConfig.GetMaxSlotsForNet(netId)
	if maxSlots <= 0 then
		return false, 0, 0, "MAX_SLOTS"
	end
	local rec = profile.netEnchants[netId]
	local currentUnlocked = if rec then rec.unlockedSlots else 0
	if currentUnlocked >= maxSlots then
		return false, currentUnlocked, 0, "MAX_SLOTS"
	end
	local nextSlot = currentUnlocked + 1
	local cost = EnchantsConfig.GetSlotUnlockCost(nextSlot)
	if not cost then
		return false, currentUnlocked, 0, "MAX_SLOTS"
	end
	if profile.coins < cost then
		return false, currentUnlocked, cost, "INSUFFICIENT_COINS"
	end

	updateCoins(profile, profile.coins - cost)
	if not rec then
		rec = {
			unlockedSlots = nextSlot,
			slots = {},
		}
		profile.netEnchants[netId] = rec
	else
		rec.unlockedSlots = nextSlot
	end
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, false, true)
	return true, nextSlot, cost, nil
end

function PlayerInventoryService.RollNetEnchant(
	player: Player,
	rawNetId: string,
	slotIndex: number
): (boolean, string?, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, nil, 0, 0, "NO_PROFILE"
	end
	local netSpec = NetConfig.Get(rawNetId)
	if not netSpec then
		return false, nil, 0, 0, "INVALID_NET"
	end
	local netId = netSpec.Id
	if not profile.ownedNets[netId] then
		return false, nil, 0, 0, "NOT_OWNED"
	end
	local maxSlots = EnchantsConfig.GetMaxSlotsForNet(netId)
	if typeof(slotIndex) ~= "number"
		or slotIndex ~= slotIndex
		or math.abs(slotIndex) == math.huge
		or slotIndex ~= math.floor(slotIndex)
		or slotIndex < 1
		or slotIndex > maxSlots
	then
		return false, nil, 0, 0, "INVALID_SLOT"
	end
	local rec = profile.netEnchants[netId]
	local unlockedSlots = if rec then rec.unlockedSlots else 0
	if not rec or slotIndex > unlockedSlots then
		return false, nil, unlockedSlots, 0, "SLOT_LOCKED"
	end
	local cost = EnchantsConfig.GetRollCost(netId)
	if profile.coins < cost then
		return false, rec.slots[slotIndex], unlockedSlots, cost, "INSUFFICIENT_COINS"
	end

	local excludeSet: { [string]: boolean } = {}
	for idx = 1, unlockedSlots do
		local existingId = rec.slots[idx]
		if existingId then
			excludeSet[existingId] = true
		end
	end
	local rolled = EnchantsConfig.RollRandomEnchant(excludeSet, enchantRng)
	if not rolled then
		return false, rec.slots[slotIndex], unlockedSlots, 0, "INVALID_SLOT"
	end

	updateCoins(profile, profile.coins - cost)
	rec.slots[slotIndex] = rolled.Id
	syncUpgradeAttributes(profile)
	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, false, false, false, false, true)
	return true, rolled.Id, unlockedSlots, cost, nil
end

function PlayerInventoryService.GetBoatFishingBonuses(player: Player, boatId: string): (number, number)
	local profile = profiles[player]
	if not profile then
		return 0, 1
	end
	local boatSpec = BoatConfig.Get(boatId)
	if not boatSpec or not profile.ownedBoats[boatSpec.Id] then
		return 0, 1
	end
	local boatMap = profile.boatUpgrades[boatSpec.Id]
	local cabinLv = UpgradesConfig.ClampBoatUpgradeLevel(
		boatSpec.Id,
		if boatMap then boatMap.Cabin else 0,
		getExtraUpgradeLevels(profile)
	)
	return UpgradesConfig.GetBoatCabinLuckBonus(cabinLv), UpgradesConfig.GetBoatCabinIntervalMultiplier(cabinLv)
end

function PlayerInventoryService.GetBoatDriveMultipliers(player: Player, boatId: string): (number, number)
	local profile = profiles[player]
	if not profile then
		return 1, 1
	end
	local boatSpec = BoatConfig.Get(boatId)
	if not boatSpec then
		return 1, 1
	end
	local boatMap = profile.boatUpgrades[boatSpec.Id]
	local engineLv = UpgradesConfig.ClampBoatUpgradeLevel(
		boatSpec.Id,
		if boatMap then boatMap.Engine else 0,
		getExtraUpgradeLevels(profile)
	)
	return UpgradesConfig.GetBoatSpeedMultiplier(engineLv), UpgradesConfig.GetBoatTurnMultiplier(engineLv)
end

function PlayerInventoryService.BuyNetUpgrade(
	player: Player,
	rawNetId: string,
	statId: string
): (boolean, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, 0, 0, "NO_PROFILE"
	end
	local netSpec = NetConfig.Get(rawNetId)
	local statSpec = UpgradesConfig.GetNetStat(statId)
	if not netSpec or not statSpec then
		return false, 0, 0, "INVALID_UPGRADE"
	end
	local netId = netSpec.Id
	local extraLevels = getExtraUpgradeLevels(profile)
	local tierCap = UpgradesConfig.GetNetTierCap(netId, extraLevels)
	if tierCap <= 0 then
		return false, 0, 0, "INVALID_UPGRADE"
	end
	if not profile.ownedNets[netId] then
		return false, 0, 0, "NOT_OWNED"
	end

	local netMap = profile.netUpgrades[netId]
	local currentLevel = UpgradesConfig.ClampNetStatLevel(netId, if netMap then netMap[statSpec.Id] else 0, extraLevels)
	if currentLevel >= tierCap then
		return false, currentLevel, 0, "TIER_CAPPED"
	end
	local price = UpgradesConfig.GetNextNetStatPrice(netId, statSpec.Id, currentLevel, extraLevels)
	if not price then
		return false, currentLevel, 0, "TIER_CAPPED"
	end
	if profile.coins < price then
		return false, currentLevel, price, "INSUFFICIENT_COINS"
	end

	local nextLevel = currentLevel + 1
	updateCoins(profile, profile.coins - price)
	if not netMap then
		netMap = {}
		profile.netUpgrades[netId] = netMap
	end
	netMap[statSpec.Id] = nextLevel
	syncUpgradeAttributes(profile)

	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, true)
	return true, nextLevel, price, nil
end

function PlayerInventoryService.BuyBoatUpgrade(
	player: Player,
	rawBoatId: string,
	upgradeId: string
): (boolean, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false, 0, 0, "NO_PROFILE"
	end
	local boatSpec = BoatConfig.Get(rawBoatId)
	local upgSpec = UpgradesConfig.GetBoatUpgrade(upgradeId)
	if not boatSpec or not upgSpec then
		return false, 0, 0, "INVALID_UPGRADE"
	end
	local boatId = boatSpec.Id
	local extraLevels = getExtraUpgradeLevels(profile)
	local tierCap = UpgradesConfig.GetBoatTierCap(boatId, extraLevels)
	if tierCap <= 0 then
		return false, 0, 0, "INVALID_UPGRADE"
	end
	if not profile.ownedBoats[boatId] then
		return false, 0, 0, "NOT_OWNED"
	end

	local boatMap = profile.boatUpgrades[boatId]
	local currentLevel = UpgradesConfig.ClampBoatUpgradeLevel(boatId, if boatMap then boatMap[upgSpec.Id] else 0, extraLevels)
	if currentLevel >= tierCap then
		return false, currentLevel, 0, "TIER_CAPPED"
	end
	local price = UpgradesConfig.GetNextBoatUpgradePrice(boatId, upgSpec.Id, currentLevel, extraLevels)
	if not price then
		return false, currentLevel, 0, "TIER_CAPPED"
	end
	if profile.coins < price then
		return false, currentLevel, price, "INSUFFICIENT_COINS"
	end

	local nextLevel = currentLevel + 1
	updateCoins(profile, profile.coins - price)
	if not boatMap then
		boatMap = {}
		profile.boatUpgrades[boatId] = boatMap
	end
	boatMap[upgSpec.Id] = nextLevel
	profile.boatUpgradesVersion += 1
	syncUpgradeAttributes(profile)

	profile.dirty = true
	emitEconomyState(profile, false, false, false, false, false, false, false, false, false, true)
	return true, nextLevel, price, nil
end

function PlayerInventoryService.BuyShowcaseUpgrade(player: Player): (boolean, number, number, string?)
	local profile = getMutableProfile(player)
	if not profile then
		return false, 0, 0, "NO_PROFILE"
	end
	local extraLevels = getExtraUpgradeLevels(profile)
	local showcaseMax = UpgradesConfig.GetShowcaseMaxLevel(extraLevels)
	local currentLevel = UpgradesConfig.ClampShowcaseLevel(profile.showcaseUpgradeLevel, extraLevels)
	if currentLevel >= showcaseMax then
		return false, currentLevel, 0, "MAX_LEVEL"
	end
	local price = UpgradesConfig.GetNextShowcasePrice(currentLevel, extraLevels)
	if not price then
		return false, currentLevel, 0, "MAX_LEVEL"
	end
	if profile.coins < price then
		return false, currentLevel, price, "INSUFFICIENT_COINS"
	end

	local nextLevel = currentLevel + 1
	updateCoins(profile, profile.coins - price)
	profile.showcaseUpgradeLevel = nextLevel
	recomputeShowcaseRates(profile)

	profile.dirty = true
	emitEconomyState(profile, false, true, false, false, false, false, false, false, false, true)
	return true, nextLevel, price, nil
end

function PlayerInventoryService.SyncPlayer(player: Player, includeFish: boolean?, includeShowcase: boolean?)
	if not player.Parent then
		return
	end
	local profile = getMutableProfile(player)
	if not profile then
		return
	end
	ensureDailyTasksCurrent(profile)
	ensureWeeklyTasksCurrent(profile)
	emitEconomyState(profile, includeFish ~= false, includeShowcase ~= false, true, true, true, true, true, true, true, true, true, true, true, true)
end

local function setupStudioDebugHook()
	if not RunService:IsStudio() then
		return
	end

	local existing = ServerStorage:FindFirstChild("EconomyDebug")
	local debugFn: BindableFunction
	if existing and existing:IsA("BindableFunction") then
		debugFn = existing
	else
		if existing then
			existing:Destroy()
		end
		debugFn = Instance.new("BindableFunction")
		debugFn.Name = "EconomyDebug"
		debugFn.Parent = ServerStorage
	end

	debugFn.OnInvoke = function(action: string, arg: any): any
		if typeof(arg) ~= "table" or typeof(arg.userId) ~= "number" then
			return nil
		end
		local plr = Players:GetPlayerByUserId(arg.userId)
		local profile = if plr then profiles[plr] else nil
		if not plr or not profile then
			return nil
		end
		if action ~= "GetProfileSummary" and ProfileFinalization.IsClosing(profile.finalization) then
			return nil
		end

		if action == "AddTestFish" then
			if not profile.loaded or profile.loadFailed then
				return nil
			end
			local spec = FishConfig.Get(arg.fishId)
			if not spec then
				return nil
			end
			if #profile.fish >= getProfileBagCapacity(profile) then
				return nil
			end
			local weight = if isFinitePositive(arg.weight)
				then math.clamp(arg.weight, spec.MinWeight, spec.MaxWeight)
				else spec.MinWeight
			local muts: { string } = {}
			if typeof(arg.mutations) == "table" then
				for _, m in ipairs(arg.mutations) do
					if typeof(m) == "string" and VALID_MUTATIONS[m] then
						table.insert(muts, m)
					end
				end
			end
			local sizeSpec = FishConfig.ResolveSizeTier(if typeof(arg.sizeTier) == "string" then arg.sizeTier else nil)
			local value = FishConfig.GetValue(spec.Id, weight, muts, sizeSpec.Id)
			local fishEntry: FishInstance = {
				uid = HttpService:GenerateGUID(false),
				fishId = spec.Id,
				rarity = spec.Rarity,
				weight = math.floor(weight * 100 + 0.5) / 100,
				sizeTier = sizeSpec.Id,
				oddsDenom = FishConfig.ComputeCatchOdds(spec.Rarity, muts, sizeSpec.Id, spec.Id),
				mutations = muts,
				value = value,
			}
			table.insert(profile.fish, fishEntry)
			recordFishBookDiscovery(profile, fishEntry.fishId, fishEntry.weight, fishEntry.mutations, false, fishEntry.sizeTier)
			profile.dirty = true
			emitEconomyState(profile, true, false, false, false, true, false, false, false)
			return cloneFish(fishEntry)
		elseif action == "AddTestCoins" then
			if not profile.loaded or profile.loadFailed then
				return nil
			end
			local amount = if isFinitePositive(arg.amount) then math.floor(arg.amount) else 0
			if amount <= 0 then
				return nil
			end
			updateCoins(profile, profile.coins + amount)
			profile.dirty = true
			emitEconomyState(profile, false, false, false, false, false, false, false, false, false)
			return profile.coins
		elseif action == "GrantTestXp" then
			if not profile.loaded or profile.loadFailed then
				return nil
			end
			local amount = if isFinitePositive(arg.amount) then math.floor(arg.amount) else 0
			if amount <= 0 then
				return nil
			end
			PlayerInventoryService.GrantLicenseXp(plr, amount)
			return {
				level = profile.license.level,
				xp = profile.license.xp,
			}
		elseif action == "GetProfileSummary" then
			return {
				loaded = profile.loaded,
				loadFailed = profile.loadFailed,
				dirty = profile.dirty,
				isSaving = profile.isSaving,
				memoryOnlyMode = DataStorePersistenceService.IsMemoryOnly(),
				coins = profile.coins,
				fishCount = #profile.fish,
				bagCapacity = getProfileBagCapacity(profile),
				ownedNets = serializeOwnedNets(profile.ownedNets),
				equippedNetId = profile.equippedNetId,
				ownedBoats = serializeOwnedBoats(profile.ownedBoats),
				equippedBoatId = profile.equippedBoatId,
				licenseLevel = profile.license.level,
				licenseXp = profile.license.xp,
				fish = serializeFishList(profile.fish),
				quests = serializeQuests(profile.quests),
				cosmetics = serializeCosmetics(profile.cosmetics),
				netUpgrades = serializeNestedUpgrades(profile.netUpgrades),
				boatUpgrades = serializeNestedUpgrades(profile.boatUpgrades),
				showcaseUpgradeLevel = profile.showcaseUpgradeLevel,
			}
		elseif action == "FillBagTo" then
			if not profile.loaded or profile.loadFailed then
				return nil
			end
			local bagCap = getProfileBagCapacity(profile)
			local targetCount = if isFiniteNonNegative(arg.targetCount)
				then math.clamp(math.floor(arg.targetCount), 0, bagCap)
				else bagCap
			local spec = FishConfig.Get(if typeof(arg.fishId) == "string" then arg.fishId else "Perch")
				or FishConfig.Get("Perch")
			if not spec then
				return #profile.fish
			end
			while #profile.fish > targetCount do
				table.remove(profile.fish)
			end
			while #profile.fish < targetCount do
				table.insert(profile.fish, {
					uid = HttpService:GenerateGUID(false),
					fishId = spec.Id,
					rarity = spec.Rarity,
					weight = spec.MinWeight,
					mutations = {},
					value = FishConfig.GetValue(spec.Id, spec.MinWeight, {}),
				})
			end
			profile.dirty = true
			emitEconomyState(profile, true, false)
			return #profile.fish
		elseif action == "ClearBag" then
			if not profile.loaded or profile.loadFailed then
				return nil
			end
			table.clear(profile.fish)
			profile.dirty = true
			emitEconomyState(profile, true, false)
			return 0
		elseif action == "TestPersistenceRoundTrip" then
			local dummyPlayer = Instance.new("Folder")
			dummyPlayer.Name = "PersistenceTestProxy"
			local scratchShowcase: { [number]: ShowcaseSlotState } = {}
			for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
				scratchShowcase[idx] = {
					slotIndex = idx,
					fish = nil,
					coinsPerSecond = 0,
					storedCoins = 0,
					maxStoredCoins = 0,
					fractionalCoins = 0,
				}
			end
			local tempProfile: PlayerProfile = {
				player = dummyPlayer :: any,
				coins = 0,
				coinsValueObj = nil,
				fish = {},
				crate = {},
				pilotDisplay = false,
				showcase = scratchShowcase,
				ownedNets = { [NetConfig.DefaultNetId] = true },
				equippedNetId = NetConfig.DefaultNetId,
				ownedBoats = {},
				equippedBoatId = nil,
				fishBook = { entries = {}, claimedMilestones = {} },
				license = { level = 1, xp = 0 },
				highestLicenseLevel = 1,
				rebirths = 0,
				dailyTasks = createFreshDailyTasks(DailyTasksConfig.GetUtcDayKey()),
				weeklyTasks = createFreshWeeklyTasks(WeeklyTasksConfig.GetUtcWeekKey()),
				quests = { activeQuestIds = {}, completedQuestIds = {} },
				cosmetics = { ownedCosmetics = {}, equippedCosmetics = {} },
				netUpgrades = {},
				boatUpgrades = {},
				showcaseUpgradeLevel = 0,
				netEnchants = {},
				boatUpgradesVersion = 0,
				baitCharges = {},
				equippedBaitId = nil,
				records = createDefaultRecords(),
				pity = { rarityDryStreak = 0, mutationDryStreak = 0 },
				story = { unlockedIds = {}, completedIds = {} },
				seasonRank = SeasonRankConfig.CreateDefaultState(),
				loaded = false,
				loadFailed = false,
				dirty = false,
				isSaving = false,
				isLoading = false,
				finalization = {},
			}
			local snapshot = buildSaveSnapshot(profile)
			hydrateProfile(tempProfile, {
				schemaVersion = 1,
				coins = 0 / 0,
				ownedNets = { "Twine", "Bamboo", "UnknownNet" },
				equippedNetId = "Bamboo",
				ownedBoats = { "Rowboat", "GhostShip" },
				equippedBoatId = "GhostShip",
				showcaseSlots = {
					{
						slotIndex = 1,
						fish = { fishId = "Perch", weight = 0.7, mutations = {}, value = 100 },
						storedCoins = 0 / 0,
						lastSavedAt = os.time() - 600,
					},
				},
			})
			-- Exercise the actual snapshot/hydration path on the disposable fixture.
			local fixture=sanitizeSavedFish({
				uid="crate-roundtrip-fixture",fishId="Perch",weight=0.7,
				sizeTier="Normal",mutations={"Gold"},value=100,
			})
			if fixture then table.insert(tempProfile.crate,fixture) end
			local roundTrip=buildSaveSnapshot(tempProfile)
			table.clear(tempProfile.crate)
			hydrateProfile(tempProfile,roundTrip)
			local restoredCrate=tempProfile.crate[1]
			dummyPlayer:Destroy()
			return {
				crateRoundTrip=restoredCrate~=nil and fixture~=nil
					and restoredCrate.uid==fixture.uid and restoredCrate.fishId==fixture.fishId
					and restoredCrate.weight==fixture.weight and restoredCrate.sizeTier==fixture.sizeTier
					and restoredCrate.rarity==fixture.rarity and restoredCrate.mutations[1]==fixture.mutations[1],
				snapshotSchema = snapshot.schemaVersion,
				coins = tempProfile.coins,
				equippedNetId = tempProfile.equippedNetId,
				hasBamboo = tempProfile.ownedNets["Bamboo"] == true,
				hasUnknownNet = tempProfile.ownedNets["UnknownNet"] == true,
				hasRowboat = tempProfile.ownedBoats["Rowboat"] == true,
				hasGhostShip = tempProfile.ownedBoats["GhostShip"] == true,
				equippedBoatId = tempProfile.equippedBoatId,
				slot1StoredCoins = tempProfile.showcase[1].storedCoins,
				slot1MaxStoredCoins = tempProfile.showcase[1].maxStoredCoins,
				migrated = tempProfile.dirty,
			}
		end

		return nil
	end
end

function PlayerInventoryService.GetPityState(player: Player): PityState
	local profile = profiles[player]
	if not profile then
		return { rarityDryStreak = 0, mutationDryStreak = 0 }
	end
	return {
		rarityDryStreak = profile.pity.rarityDryStreak,
		mutationDryStreak = profile.pity.mutationDryStreak,
	}
end

function PlayerInventoryService.RecordCatchPityOutcome(
	player: Player,
	evaluateRarity: boolean,
	hitHighRarity: boolean,
	hitMutation: boolean
)
	local profile = getMutableProfile(player)
	if not profile then
		return
	end

	local maxStreak = CastingConstants.PITY_MAX_STORED_STREAK
	if evaluateRarity then
		profile.pity.rarityDryStreak = if hitHighRarity
			then 0
			else math.min(maxStreak, profile.pity.rarityDryStreak + 1)
	end
	profile.pity.mutationDryStreak = if hitMutation
		then 0
		else math.min(maxStreak, profile.pity.mutationDryStreak + 1)
	profile.dirty = true
end

function PlayerInventoryService.SetStoryEventSink(sink: ((Player, string) -> ())?)
	storyEventSink = sink
end

function PlayerInventoryService.SetSeasonRankHooks(hooks: SeasonRankHooks?)
	seasonRankHooks = hooks
end

function PlayerInventoryService.GetSeasonRankState(player: Player): SeasonRankConfig.SeasonRankPersistenceState?
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return nil
	end
	local sr = profile.seasonRank
	return {
		seasonKey = sr.seasonKey,
		rp = sr.rp,
		peakDivisionId = sr.peakDivisionId,
		missStreak = sr.missStreak,
		shieldCharges = sr.shieldCharges,
		claimedDivisions = table.clone(sr.claimedDivisions),
		careerBestDivisionId = sr.careerBestDivisionId,
		netmasterSeasons = sr.netmasterSeasons,
		lastRewardedSeasonKey = sr.lastRewardedSeasonKey,
		pendingResetRecap = if sr.pendingResetRecap then table.clone(sr.pendingResetRecap) else nil,
	}
end

function PlayerInventoryService.SetSeasonRankState(
	player: Player,
	nextState: SeasonRankConfig.SeasonRankPersistenceState
): boolean
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false
	end
	profile.seasonRank = {
		seasonKey = nextState.seasonKey,
		rp = math.max(0, math.floor(nextState.rp)),
		peakDivisionId = nextState.peakDivisionId,
		missStreak = math.max(0, math.floor(nextState.missStreak)),
		shieldCharges = math.clamp(math.floor(nextState.shieldCharges), 0, SeasonRankConfig.SHIELD_CHARGES_ON_PROMOTE),
		claimedDivisions = table.clone(nextState.claimedDivisions),
		careerBestDivisionId = nextState.careerBestDivisionId,
		netmasterSeasons = math.max(0, math.floor(nextState.netmasterSeasons)),
		lastRewardedSeasonKey = nextState.lastRewardedSeasonKey,
		pendingResetRecap = if nextState.pendingResetRecap then table.clone(nextState.pendingResetRecap) else nil,
	}
	profile.dirty = true
	return true
end

function PlayerInventoryService.GrantSeasonMilestoneRewards(
	player: Player,
	coins: number,
	baitGrants: { SeasonRankConfig.BaitGrant }?,
	cosmeticIds: { string }?
): boolean
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false
	end
	local changedCoins = false
	local changedBait = false
	local changedCosmetics = false

	if typeof(coins) == "number" and coins > 0 and coins == coins and math.abs(coins) < math.huge then
		updateCoins(profile, profile.coins + math.floor(coins))
		changedCoins = true
	end

	if typeof(baitGrants) == "table" then
		for _, grant in ipairs(baitGrants) do
			if typeof(grant) == "table" and typeof(grant.baitId) == "string" and typeof(grant.charges) == "number" and grant.charges > 0 then
				local baitSpec = BaitConfig.Get(grant.baitId)
				if baitSpec then
					local cur = profile.baitCharges[baitSpec.Id] or 0
					local nextCharges = math.min(baitSpec.MaxStack, cur + math.floor(grant.charges))
					if nextCharges ~= cur then
						profile.baitCharges[baitSpec.Id] = nextCharges
						changedBait = true
					end
				end
			end
		end
	end

	if typeof(cosmeticIds) == "table" then
		for _, cid in ipairs(cosmeticIds) do
			local cSpec = CosmeticsConfig.Get(cid)
			if cSpec and not profile.cosmetics.ownedCosmetics[cSpec.Id] then
				profile.cosmetics.ownedCosmetics[cSpec.Id] = true
				changedCosmetics = true
			end
		end
		if changedCosmetics then
			syncCosmeticAttributes(profile)
		end
	end

	if changedCoins or changedBait or changedCosmetics then
		profile.dirty = true
		emitEconomyState(
			profile,
			false,
			false,
			false,
			false,
			false,
			false,
			false,
			false,
			changedCosmetics,
			false,
			changedBait,
			false,
			false,
			false
		)
	end
	return true
end

function PlayerInventoryService.GetStoryState(player: Player): StoryPersistenceState?
	local profile = profiles[player]
	if not profile or not profile.loaded then
		return nil
	end
	return {
		unlockedIds = table.clone(profile.story.unlockedIds),
		completedIds = table.clone(profile.story.completedIds),
	}
end

function PlayerInventoryService.UnlockStoryEpisode(player: Player, episodeId: string): boolean
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false
	end
	if not StoryEpisodesConfig.Get(episodeId) then
		return false
	end
	for _, existingId in ipairs(profile.story.unlockedIds) do
		if existingId == episodeId then
			return false
		end
	end

	local set: { [string]: boolean } = { [episodeId] = true }
	for _, id in ipairs(profile.story.unlockedIds) do
		set[id] = true
	end
	local ordered: { string } = {}
	for _, id in ipairs(StoryEpisodesConfig.Order) do
		if set[id] then
			table.insert(ordered, id)
		end
	end
	profile.story.unlockedIds = ordered
	profile.dirty = true
	return true
end

function PlayerInventoryService.MarkStoryEpisodeCompleted(player: Player, episodeId: string): boolean
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false
	end
	if not StoryEpisodesConfig.Get(episodeId) then
		return false
	end

	local isUnlocked = false
	for _, id in ipairs(profile.story.unlockedIds) do
		if id == episodeId then
			isUnlocked = true
			break
		end
	end
	if not isUnlocked then
		return false
	end

	for _, id in ipairs(profile.story.completedIds) do
		if id == episodeId then
			return false
		end
	end

	local set: { [string]: boolean } = { [episodeId] = true }
	for _, id in ipairs(profile.story.completedIds) do
		set[id] = true
	end
	local ordered: { string } = {}
	for _, id in ipairs(StoryEpisodesConfig.Order) do
		if set[id] then
			table.insert(ordered, id)
		end
	end
	profile.story.completedIds = ordered
	profile.dirty = true
	return true
end

function PlayerInventoryService.ResetStoryState(player: Player): boolean
	local profile = getMutableProfile(player)
	if not profile or not profile.loaded then
		return false
	end
	profile.story = {
		unlockedIds = {},
		completedIds = {},
	}
	profile.dirty = true
	return true
end

function PlayerInventoryService.GetStoryEvalSnapshot(player: Player): StoryEvalSnapshot?
	local profile = profiles[player]
	if not profile or not profile.loaded then
		return nil
	end

	local fishBookEntries: { [string]: boolean } = {}
	local discoveredCount = 0
	for fishId, entry in pairs(profile.fishBook.entries) do
		if entry and entry.count >= 1 then
			fishBookEntries[fishId] = true
			discoveredCount += 1
		end
	end

	local hasAnyBoat = false
	for _, owned in pairs(profile.ownedBoats) do
		if owned then
			hasAnyBoat = true
			break
		end
	end

	local hasShowcaseFish = false
	for idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do
		local slot = profile.showcase[idx]
		if slot and slot.fish ~= nil then
			hasShowcaseFish = true
			break
		end
	end

	return {
		fishBookEntries = fishBookEntries,
		discoveredCount = discoveredCount,
		ownedNets = table.clone(profile.ownedNets),
		hasAnyBoat = hasAnyBoat,
		hasShowcaseFish = hasShowcaseFish,
		licenseLevel = profile.license.level,
		totalHauls = profile.records.totalHauls,
	}
end

function PlayerInventoryService.IsProfileLoaded(player: Player): boolean
	local profile = getMutableProfile(player)
	return profile ~= nil and profile.loaded == true and profile.loadFailed == false
end

function PlayerInventoryService.RegisterRecordsChangedListener(fn: (Player) -> ())
	table.insert(recordsChangedListeners, fn)
end

function PlayerInventoryService.GetCareerBoardSummary(player: Player): CareerBoardSummary?
	local profile = profiles[player]
	if not profile or not profile.loaded then
		return nil
	end
	local discoveredCount = 0
	for _ in pairs(profile.fishBook.entries) do
		discoveredCount += 1
	end
	local rank = EconomyConstants.GetLicenseRank(profile.license.level)
	return {
		userId = player.UserId,
		playerName = player.Name,
		displayName = player.DisplayName,
		licenseLevel = profile.license.level,
		rankTitle = rank.Title,
		rebirths = profile.rebirths,
		discoveredCount = discoveredCount,
		totalHauls = profile.records.totalHauls,
		totalCatches = profile.records.totalCatches,
		perfectChallenges = profile.records.perfectChallenges,
		heaviestWeightKg = profile.records.heaviestWeightKg,
		heaviestSpeciesId = profile.records.heaviestSpeciesId,
		bestValueCoins = profile.records.bestValueCoins,
		bestValueLabel = profile.records.bestValueLabel,
	}
end

function PlayerInventoryService.Init(economyStateChangedRemote: RemoteEvent, levelUpRemote: RemoteEvent?)
	stateChangedRemote = economyStateChangedRemote
	licenseLevelUpRemote = levelUpRemote

	setupStudioDebugHook()

	DataStorePersistenceService.Init({
		getActivePlayers = function(): { Player }
			local list: { Player } = {}
			for plr in pairs(profiles) do
				table.insert(list, plr)
			end
			return list
		end,
		flushPlayer = PlayerInventoryService.FlushPlayer,
		finalizePlayer = finalizePlayer,
		isClosing = function(player: Player): boolean
			return getMutableProfile(player) == nil
		end,
		onSessionLost = function(player: Player)
			warn(string.format("[PlayerInventory] Persistence session lock lost for %d; ending session", player.UserId))
			player:Kick("Your data session moved to another server. Please reconnect so your progress stays safe.")
		end,
	})

	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(cleanupPlayer)

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end

	if accrualThread then
		pcall(task.cancel, accrualThread)
	end
	accrualThread = task.spawn(runPassiveAccrualLoop)
end

return PlayerInventoryService
