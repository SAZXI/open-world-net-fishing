--!strict
--[[
	Shared read-only configuration for Weekly Tasks:
	- 7-day UTC week keys (math.floor(os.time() / 604800))
	- 12 Starter, Mid, and Endgame weekly templates gated by LicenseLevel
	- Deterministic 3-task weekly rotation and All-3 completion bonus constants
]]

export type WeeklyTaskSpec = {
	Id: string,
	Title: string,
	Pool: "Starter" | "Mid" | "Endgame",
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

local Tasks: { [string]: WeeklyTaskSpec } = {
	Weekly_CatchAny_45 = table.freeze({
		Id = "Weekly_CatchAny_45",
		Title = "Catch 120 Fish",
		Pool = "Starter",
		Kind = "CatchAny",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 120,
		RewardCoins = 10000,
		RewardXp = 140,
		MinLicenseLevel = 1,
	}),
	Weekly_HaulNets_15 = table.freeze({
		Id = "Weekly_HaulNets_15",
		Title = "Complete 40 Net Hauls",
		Pool = "Starter",
		Kind = "HaulCount",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 40,
		RewardCoins = 9000,
		RewardXp = 125,
		MinLicenseLevel = 1,
	}),
	Weekly_CatchMutated_5 = table.freeze({
		Id = "Weekly_CatchMutated_5",
		Title = "Catch 12 Mutated Fish",
		Pool = "Starter",
		Kind = "CatchMutated",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 12,
		RewardCoins = 14000,
		RewardXp = 165,
		MinLicenseLevel = 1,
	}),
	Weekly_ChallengeCatch_12 = table.freeze({
		Id = "Weekly_ChallengeCatch_12",
		Title = "Catch 30 Fish in Challenge Mode",
		Pool = "Starter",
		Kind = "ChallengeCatch",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 30,
		RewardCoins = 12000,
		RewardXp = 155,
		MinLicenseLevel = 1,
	}),
	Weekly_CatchUnusual_10 = table.freeze({
		Id = "Weekly_CatchUnusual_10",
		Title = "Catch 10 Unusual Fish",
		Pool = "Mid",
		Kind = "CatchRarity",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = "Unusual",
		Target = 10,
		RewardCoins = 85000,
		RewardXp = 240,
		MinLicenseLevel = 5,
	}),
	Weekly_EarnCoins_45000 = table.freeze({
		Id = "Weekly_EarnCoins_45000",
		Title = "Earn 225,000 Coins from Sales",
		Pool = "Mid",
		Kind = "SellCoins",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 225000,
		RewardCoins = 95000,
		RewardXp = 260,
		MinLicenseLevel = 6,
	}),
	Weekly_ChallengeCatch_25 = table.freeze({
		Id = "Weekly_ChallengeCatch_25",
		Title = "Catch 25 Fish in Challenge Mode",
		Pool = "Mid",
		Kind = "ChallengeCatch",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 25,
		RewardCoins = 90000,
		RewardXp = 250,
		MinLicenseLevel = 6,
	}),
	Weekly_DeepZone_25 = table.freeze({
		Id = "Weekly_DeepZone_25",
		Title = "Catch 25 Outer-Sea Fish (Driftshore+)",
		Pool = "Mid",
		Kind = "CatchZones",
		ZoneId = nil,
		ZoneIds = table.freeze({ "Driftshore", "Bluewide", "DeepReef", "SunkenReach" }),
		Rarity = nil,
		Target = 25,
		RewardCoins = 110000,
		RewardXp = 275,
		MinLicenseLevel = 7,
	}),
	Weekly_CatchRare_8 = table.freeze({
		Id = "Weekly_CatchRare_8",
		Title = "Catch 8 Rare Fish",
		Pool = "Endgame",
		Kind = "CatchRarity",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = "Rare",
		Target = 8,
		RewardCoins = 450000,
		RewardXp = 380,
		MinLicenseLevel = 10,
	}),
	Weekly_CatchMutated_12 = table.freeze({
		Id = "Weekly_CatchMutated_12",
		Title = "Catch 12 Mutated Fish",
		Pool = "Endgame",
		Kind = "CatchMutated",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = nil,
		Target = 12,
		RewardCoins = 550000,
		RewardXp = 400,
		MinLicenseLevel = 10,
	}),
	Weekly_CatchDoubleRare_4 = table.freeze({
		Id = "Weekly_CatchDoubleRare_4",
		Title = "Catch 4 Double Rare Fish",
		Pool = "Endgame",
		Kind = "CatchRarity",
		ZoneId = nil,
		ZoneIds = nil,
		Rarity = "DoubleRare",
		Target = 4,
		RewardCoins = 800000,
		RewardXp = 480,
		MinLicenseLevel = 12,
	}),
	Weekly_DeepReef_20 = table.freeze({
		Id = "Weekly_DeepReef_20",
		Title = "Catch 20 Deep-Water Fish (Deep Reef+)",
		Pool = "Endgame",
		Kind = "CatchZones",
		ZoneId = nil,
		ZoneIds = table.freeze({ "DeepReef", "SunkenReach" }),
		Rarity = nil,
		Target = 20,
		RewardCoins = 950000,
		RewardXp = 520,
		MinLicenseLevel = 14,
	}),
}

local STARTER_IDS: { string } = table.freeze({
	"Weekly_CatchAny_45",
	"Weekly_HaulNets_15",
	"Weekly_CatchMutated_5",
	"Weekly_ChallengeCatch_12",
})

local MID_IDS: { string } = table.freeze({
	"Weekly_CatchUnusual_10",
	"Weekly_EarnCoins_45000",
	"Weekly_ChallengeCatch_25",
	"Weekly_DeepZone_25",
})

local ENDGAME_IDS: { string } = table.freeze({
	"Weekly_CatchRare_8",
	"Weekly_CatchMutated_12",
	"Weekly_CatchDoubleRare_4",
	"Weekly_DeepReef_20",
})

local WeeklyTasksConfig = {}

WeeklyTasksConfig.SECONDS_PER_WEEK = 604800
WeeklyTasksConfig.WEEKLY_TASK_COUNT = 3
WeeklyTasksConfig.WEEKLY_BONUS_COINS = 25000
WeeklyTasksConfig.WEEKLY_BONUS_XP = 320
WeeklyTasksConfig.Tasks = table.freeze(Tasks)
WeeklyTasksConfig.StarterIds = STARTER_IDS
WeeklyTasksConfig.MidIds = MID_IDS
WeeklyTasksConfig.EndgameIds = ENDGAME_IDS

function WeeklyTasksConfig.GetUtcWeekKey(unixTime: number?): number
	local t = if typeof(unixTime) == "number" then unixTime else os.time()
	return math.floor(math.max(0, t) / WeeklyTasksConfig.SECONDS_PER_WEEK)
end

function WeeklyTasksConfig.GetResetAtUnix(weekKey: number): number
	return (math.floor(weekKey) + 1) * WeeklyTasksConfig.SECONDS_PER_WEEK
end

function WeeklyTasksConfig.Get(taskId: string?): WeeklyTaskSpec?
	if typeof(taskId) ~= "string" then
		return nil
	end
	return WeeklyTasksConfig.Tasks[taskId]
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

function WeeklyTasksConfig.GetWeeklyTasksForWeek(weekKey: number, licenseLevel: number?): { string }
	local seed = math.floor(weekKey) * 31 + 7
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
		addPick(STARTER_IDS)
	elseif lv < 10 then
		addPick(STARTER_IDS)
		addPick(MID_IDS, STARTER_IDS)
		addPick(MID_IDS, STARTER_IDS)
	else
		addPick(MID_IDS, STARTER_IDS)
		addPick(ENDGAME_IDS, MID_IDS, STARTER_IDS)
		addPick(mergePools(ENDGAME_IDS, MID_IDS), STARTER_IDS)
	end

	while #chosen < WeeklyTasksConfig.WEEKLY_TASK_COUNT do
		local remaining = filterEligible(mergePools(STARTER_IDS, MID_IDS, ENDGAME_IDS), lv, excludeSet)
		local pick = pickRandom(rng, remaining, excludeSet)
		if not pick then
			break
		end
		table.insert(chosen, pick)
	end

	return chosen
end

return table.freeze(WeeklyTasksConfig)
