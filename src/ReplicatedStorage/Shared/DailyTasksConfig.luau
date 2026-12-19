--!strict
--[[
	Shared read-only configuration for Daily Tasks:
	- 16 Starter, Stretch, Mid, and Endgame task templates gated by LicenseLevel
	- Deterministic UTC day-key rotation (3 distinct tasks per day)
	- All-3 completion bonus constants
]]

export type DailyTaskSpec = {
	Id: string,
	Title: string,
	Pool: "Starter" | "Stretch" | "Mid" | "Endgame",
	Kind: "CatchAny"
		| "HaulCount"
		| "SellCount"
		| "SellCoins"
		| "CatchZone"
		| "CatchZones"
		| "CatchRarity"
		| "CatchMutated"
		| "ChallengeCatch",
	ZoneId: string?,
	ZoneIds: { string }?,
	Rarity: string?,
	Target: number,
	RewardCoins: number,
	RewardXp: number,
	MinLicenseLevel: number,
}

local Tasks: { [string]: DailyTaskSpec } = {
	CatchAny_8 = table.freeze({
		Id = "CatchAny_8",
		Title = "Catch 8 Fish",
		Pool = "Starter",
		Kind = "CatchAny",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 8,
		RewardCoins = 1750,
		RewardXp = 35,
		MinLicenseLevel = 1,
	}),
	HaulNets_3 = table.freeze({
		Id = "HaulNets_3",
		Title = "Haul 3 Nets",
		Pool = "Starter",
		Kind = "HaulCount",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 3,
		RewardCoins = 1500,
		RewardXp = 30,
		MinLicenseLevel = 1,
	}),
	SellFish_5 = table.freeze({
		Id = "SellFish_5",
		Title = "Sell 5 Fish",
		Pool = "Starter",
		Kind = "SellCount",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 5,
		RewardCoins = 1625,
		RewardXp = 35,
		MinLicenseLevel = 1,
	}),
	EarnCoins_120 = table.freeze({
		Id = "EarnCoins_120",
		Title = "Earn 6,000 Coins from Sales",
		Pool = "Starter",
		Kind = "SellCoins",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 6000,
		RewardCoins = 2250,
		RewardXp = 40,
		MinLicenseLevel = 1,
	}),
	CatchSunny_6 = table.freeze({
		Id = "CatchSunny_6",
		Title = "Catch 6 Fish at Sunny Island",
		Pool = "Starter",
		Kind = "CatchZone",
		ZoneId = "SunnyIsland",
		ZoneIds = nil,
		Rarity = nil,
		Target = 6,
		RewardCoins = 1875,
		RewardXp = 35,
		MinLicenseLevel = 1,
	}),
	CatchHarbor_5 = table.freeze({
		Id = "CatchHarbor_5",
		Title = "Catch 5 Fish at Lantern Harbor",
		Pool = "Stretch",
		Kind = "CatchZone",
		ZoneId = "LanternHarbor",
		ZoneIds = nil,
		Rarity = nil,
		Target = 5,
		RewardCoins = 3500,
		RewardXp = 55,
		MinLicenseLevel = 1,
	}),
	CatchUncommon_2 = table.freeze({
		Id = "CatchUncommon_2",
		Title = "Catch 2 Uncommon Fish",
		Pool = "Stretch",
		Kind = "CatchRarity",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = "Uncommon",
		Target = 2,
		RewardCoins = 3250,
		RewardXp = 50,
		MinLicenseLevel = 1,
	}),
	CatchMutated_1 = table.freeze({
		Id = "CatchMutated_1",
		Title = "Catch 1 Mutated Fish",
		Pool = "Stretch",
		Kind = "CatchMutated",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 1,
		RewardCoins = 4000,
		RewardXp = 60,
		MinLicenseLevel = 1,
	}),
	CatchUnusual_3 = table.freeze({
		Id = "CatchUnusual_3",
		Title = "Catch 3 Unusual Fish",
		Pool = "Mid",
		Kind = "CatchRarity",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = "Unusual",
		Target = 3,
		RewardCoins = 25000,
		RewardXp = 85,
		MinLicenseLevel = 5,
	}),
	ChallengeCatch_4 = table.freeze({
		Id = "ChallengeCatch_4",
		Title = "Catch 4 Fish in Challenge Mode",
		Pool = "Mid",
		Kind = "ChallengeCatch",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 4,
		RewardCoins = 22000,
		RewardXp = 75,
		MinLicenseLevel = 5,
	}),
	EarnCoins_8000 = table.freeze({
		Id = "EarnCoins_8000",
		Title = "Earn 40,000 Coins from Sales",
		Pool = "Mid",
		Kind = "SellCoins",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 40000,
		RewardCoins = 30000,
		RewardXp = 90,
		MinLicenseLevel = 6,
	}),
	DeepZoneCatch_Driftshore_6 = table.freeze({
		Id = "DeepZoneCatch_Driftshore_6",
		Title = "Catch 6 Outer-Sea Fish (Driftshore+)",
		Pool = "Mid",
		Kind = "CatchZones",
		ZoneId = nil,
		ZoneIds = table.freeze({ "Driftshore", "Bluewide", "DeepReef", "SunkenReach" }),
		Rarity = nil,
		Target = 6,
		RewardCoins = 35000,
		RewardXp = 95,
		MinLicenseLevel = 7,
	}),
	CatchRare_2 = table.freeze({
		Id = "CatchRare_2",
		Title = "Catch 2 Rare Fish",
		Pool = "Endgame",
		Kind = "CatchRarity",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = "Rare",
		Target = 2,
		RewardCoins = 135000,
		RewardXp = 140,
		MinLicenseLevel = 10,
	}),
	ChallengeCatch_8 = table.freeze({
		Id = "ChallengeCatch_8",
		Title = "Catch 8 Fish in Challenge Mode",
		Pool = "Endgame",
		Kind = "ChallengeCatch",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 8,
		RewardCoins = 110000,
		RewardXp = 125,
		MinLicenseLevel = 10,
	}),
	EarnCoins_35000 = table.freeze({
		Id = "EarnCoins_35000",
		Title = "Earn 175,000 Coins from Sales",
		Pool = "Endgame",
		Kind = "SellCoins",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 175000,
		RewardCoins = 175000,
		RewardXp = 160,
		MinLicenseLevel = 12,
	}),
	DeepZoneCatch_DeepReef_5 = table.freeze({
		Id = "DeepZoneCatch_DeepReef_5",
		Title = "Catch 5 Deep-Water Fish (Deep Reef+)",
		Pool = "Endgame",
		Kind = "CatchZones",
		ZoneId = nil,
		ZoneIds = table.freeze({ "DeepReef", "SunkenReach" }),
		Rarity = nil,
		Target = 5,
		RewardCoins = 220000,
		RewardXp = 190,
		MinLicenseLevel = 14,
	}),
}

local STARTER_IDS: { string } = table.freeze({
	"CatchAny_8",
	"HaulNets_3",
	"SellFish_5",
	"EarnCoins_120",
	"CatchSunny_6",
})

local STRETCH_IDS: { string } = table.freeze({
	"CatchHarbor_5",
	"CatchUncommon_2",
	"CatchMutated_1",
})

local MID_IDS: { string } = table.freeze({
	"CatchUnusual_3",
	"ChallengeCatch_4",
	"EarnCoins_8000",
	"DeepZoneCatch_Driftshore_6",
})

local ENDGAME_IDS: { string } = table.freeze({
	"CatchRare_2",
	"ChallengeCatch_8",
	"EarnCoins_35000",
	"DeepZoneCatch_DeepReef_5",
})

local DailyTasksConfig = {}

DailyTasksConfig.SECONDS_PER_DAY = 86400
DailyTasksConfig.DAILY_TASK_COUNT = 3
DailyTasksConfig.DAILY_BONUS_COINS = 6000
DailyTasksConfig.DAILY_BONUS_XP = 90
DailyTasksConfig.Tasks = table.freeze(Tasks)
DailyTasksConfig.StarterIds = STARTER_IDS
DailyTasksConfig.StretchIds = STRETCH_IDS
DailyTasksConfig.MidIds = MID_IDS
DailyTasksConfig.EndgameIds = ENDGAME_IDS

function DailyTasksConfig.GetUtcDayKey(unixTime: number?): number
	local t = if typeof(unixTime) == "number" then unixTime else os.time()
	return math.floor(math.max(0, t) / DailyTasksConfig.SECONDS_PER_DAY)
end

function DailyTasksConfig.GetResetAtUnix(dayKey: number): number
	return (math.floor(dayKey) + 1) * DailyTasksConfig.SECONDS_PER_DAY
end

function DailyTasksConfig.Get(taskId: string?): DailyTaskSpec?
	if typeof(taskId) ~= "string" then
		return nil
	end
	return DailyTasksConfig.Tasks[taskId]
end

local function filterEligible(ids: { string }, licenseLevel: number, excludeSet: { [string]: boolean }): { string }
	local out: { string } = {}
	for _, id in ipairs(ids) do
		local spec = Tasks[id]
		if spec and spec.MinLicenseLevel <= licenseLevel and not excludeSet[id] then
			table.insert(out, id)
		end
	end
	return out
end

local function mergePools(...: { string }): { string }
	local merged: { string } = {}
	for i = 1, select("#", ...) do
		local list = select(i, ...)
		for _, id in ipairs(list) do
			table.insert(merged, id)
		end
	end
	return merged
end

local function pickRandom(rng: Random, pool: { string }, excludeSet: { [string]: boolean }): string?
	if #pool == 0 then
		return nil
	end
	local chosen = pool[rng:NextInteger(1, #pool)]
	excludeSet[chosen] = true
	return chosen
end

function DailyTasksConfig.GetDailyTasksForDay(dayKey: number, licenseLevel: number?): { string }
	local seed = math.floor(dayKey)
	local rng = Random.new(seed)
	local lv = if typeof(licenseLevel) == "number" then math.max(1, math.floor(licenseLevel)) else 1

	local chosen: { string } = {}
	local excludeSet: { [string]: boolean } = {}

	local function addPick(...)
		for i = 1, select("#", ...) do
			local candidateList = select(i, ...)
			local eligible = filterEligible(candidateList, lv, excludeSet)
			local pick = pickRandom(rng, eligible, excludeSet)
			if pick then
				table.insert(chosen, pick)
				return
			end
		end
	end

	if lv < 5 then
		addPick(STARTER_IDS)
		addPick(STARTER_IDS)
		addPick(STRETCH_IDS, STARTER_IDS)
	elseif lv < 10 then
		addPick(STARTER_IDS)
		addPick(MID_IDS, STRETCH_IDS, STARTER_IDS)
		addPick(mergePools(MID_IDS, STRETCH_IDS), STARTER_IDS)
	else
		addPick(MID_IDS, STARTER_IDS)
		addPick(ENDGAME_IDS, MID_IDS, STRETCH_IDS, STARTER_IDS)
		addPick(mergePools(ENDGAME_IDS, MID_IDS, STRETCH_IDS), STARTER_IDS)
	end

	while #chosen < DailyTasksConfig.DAILY_TASK_COUNT do
		local remaining = filterEligible(mergePools(STARTER_IDS, STRETCH_IDS, MID_IDS, ENDGAME_IDS), lv, excludeSet)
		local pick = pickRandom(rng, remaining, excludeSet)
		if not pick then
			break
		end
		table.insert(chosen, pick)
	end

	return chosen
end

return table.freeze(DailyTasksConfig)
