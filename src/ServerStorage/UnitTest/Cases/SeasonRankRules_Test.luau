--!strict
--[[
	Isolated unit tests for Monthly Seasonal Ranked Fishing (v2 specification):
	- Adaptive rpScale (1.00x at 7 rarities, +0.25x per extra rarity, nearest-100 rounding)
	- 8-rank ladder bounds & live Netmaster #100 vs #101 fallback
	- Base Fish RP (12..520 + Rank 8+ diminishing formula), Size/Mutation mults,
	  Best+20% haul rule, and additive active bonuses
	- Gold 4 Auto cap ((12,000*rpScale)-1), Challenge promotion to Platinum 1 + 3-charge shield
	- Platinum+ Auto Mode freeze & Veteran first-haul lower-division auto-claim
	- Bronze-Gold protection, Option A penalties, +25% 3+ miss escalation (cap 2.00x)
	- Tier-1 3-charge shields (Platinum 1 / Diamond 1 / Master 1) vs Legend 1 no-shield demotion
	- Multi-month Soft Reset, Final Top 100 Netmaster settlement & pendingResetRecap
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local SeasonRankConfig = require(Shared:WaitForChild("SeasonRankConfig"))
local SeasonRankService = require(ServerScriptService:WaitForChild("Economy"):WaitForChild("SeasonRankService"))

local function expectEqual(actual: any, expected: any, label: string)
	assert(
		actual == expected,
		string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual))
	)
end

local cases = {}

cases["AdaptiveRpScale_And_ScaledThresholds"] = function()
	expectEqual(SeasonRankConfig.ResolveSeasonRpScale("2026-12", 7), 1.00, "7 rarities -> 1.00x")
	expectEqual(SeasonRankConfig.ResolveSeasonRpScale("2026-12", 8), 1.25, "8 rarities -> 1.25x")
	expectEqual(SeasonRankConfig.ResolveSeasonRpScale("2026-12", 9), 1.50, "9 rarities -> 1.50x")

	-- Nearest-100 scaled thresholds at 1.25x
	expectEqual(SeasonRankConfig.GetScaledMinRp("Bronze1", 1.25), 0, "Bronze1 @ 1.25x")
	expectEqual(SeasonRankConfig.GetScaledMinRp("Silver1", 1.25), 2500, "Silver1 @ 1.25x")
	expectEqual(SeasonRankConfig.GetScaledMinRp("Gold1", 1.25), 7500, "Gold1 @ 1.25x")
	expectEqual(SeasonRankConfig.GetPlatinumFloorRp(1.25), 15000, "Platinum1 @ 1.25x")
	expectEqual(SeasonRankConfig.GetGoldAutoCapRp(1.25), 14999, "Gold4 Auto cap @ 1.25x")
	expectEqual(SeasonRankConfig.GetNetmasterMinRp(1.25), 100000, "Netmaster @ 1.25x")
end

cases["LadderBounds_And_NetmasterLiveCutoff"] = function()
	expectEqual(SeasonRankConfig.ResolveRankFromRp(0, nil, 1.00).Id, "Bronze1", "0 RP -> Bronze1")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(1999, nil, 1.00).Id, "Bronze4", "1,999 RP -> Bronze4")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(2000, nil, 1.00).Id, "Silver1", "2,000 RP -> Silver1")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(11999, nil, 1.00).Id, "Gold4", "11,999 RP -> Gold4")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(12000, nil, 1.00).Id, "Platinum1", "12,000 RP -> Platinum1")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(85000, 100, 1.00).Id, "Netmaster", "85k #100 -> Netmaster")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(85000, 101, 1.00).Id, "Legend4", "85k #101 -> Legend4")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(95000, 10, 1.25).Id, "Legend4", "95k #10 @ 1.25x -> Legend4 (<100k)")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(100000, 10, 1.25).Id, "Netmaster", "100k #10 @ 1.25x -> Netmaster")
end

cases["HaulRp_BestPlus20Pct_AdditiveBonuses_And_Rank8"] = function()
	-- Rank 8 diminishing returns: round(520 * 1.20^1) = 624
	expectEqual(SeasonRankConfig.GetRarityBaseRp("Mythic", 8), 624, "Rank 8 base RP")
	-- Rank 9 diminishing returns: round(520 * 1.20^2) = 749
	expectEqual(SeasonRankConfig.GetRarityBaseRp("Cosmic", 9), 749, "Rank 9 base RP")

	-- Best fish (Rare=165 * Huge=1.65 * 1 mut=1.35 = 367.5375) + 20% of Common (12 * 1.0 * 1.0 = 12 -> +2.4)
	-- haulBase = 369.9375; Additive bonuses: Perfect(+0.55) + Resisting(+0.35) + Hotspot(+0.30) + Surge(+0.25) = +1.45 -> 2.45x
	-- round(369.9375 * 2.45) = round(906.346875) = 906
	local rp = SeasonRankConfig.ComputeHaulRp({
		{ rarity = "Rare", sizeTier = "Huge", mutations = { "Gold" } },
		{ rarity = "Common", sizeTier = "Normal", mutations = {} },
	}, {
		castMode = "Challenge",
		challengeGrade = "Perfect",
		isResisting = true,
		isHotspot = true,
		isTrophy = false,
		isGlowtideSurge = true,
	})
	expectEqual(rp, 906, "Best+20% haul with additive bonuses")

	-- Dual mutation = 1.85x (Common 12 * Normal 1.0 * 1.85 = 22.2 -> round = 22)
	local dualRp = SeasonRankConfig.ComputeHaulRp({
		{ rarity = "Common", sizeTier = "Normal", mutations = { "Gold", "Rainbow" } },
	}, { castMode = "Easy" })
	expectEqual(dualRp, 22, "Dual mutation 1.85x")
end

cases["Gold4AutoCap_ChallengePromote_And_ScaledTasks"] = function()
	local state = SeasonRankConfig.CreateDefaultState("2026-12")
	state.rp = 11900

	-- Auto Mode clamps at 11,999 RP (1.00x)
	local sAuto, outAuto = SeasonRankService.ApplyHaulToState(state, {
		{ rarity = "SuperRare", sizeTier = "Normal", mutations = {} },
	}, { castMode = "Easy" }, nil, 1.00)
	expectEqual(sAuto.rp, 11999, "Auto clamped at Gold 4 cap")
	expectEqual(outAuto.feedbackKind, "GoldCap", "GoldCap toast emitted")

	-- Scaled Task RP at 1.25x: Daily = 250, Daily 3/3 = 625, Weekly = 1000, Weekly 3/3 = 2500
	expectEqual(SeasonRankConfig.ComputeTaskBonusRp("Daily", false, 1.25), 250, "Daily task @ 1.25x")
	expectEqual(SeasonRankConfig.ComputeTaskBonusRp("Daily", true, 1.25), 625, "Daily 3/3 @ 1.25x")
	expectEqual(SeasonRankConfig.ComputeTaskBonusRp("Weekly", false, 1.25), 1000, "Weekly task @ 1.25x")
	expectEqual(SeasonRankConfig.ComputeTaskBonusRp("Weekly", true, 1.25), 2500, "Weekly 3/3 @ 1.25x")

	-- Challenge Mode catch crosses into Platinum 1 and grants 3 Demotion Shield charges
	local sChal, outChal = SeasonRankService.ApplyHaulToState(sAuto, {
		{ rarity = "Common", sizeTier = "Normal", mutations = {} },
	}, { castMode = "Challenge", challengeGrade = "Good" }, nil, 1.00)
	expectEqual(outChal.promoted, true, "Promoted to Platinum 1")
	expectEqual(outChal.newDivisionId, "Platinum1", "Now Platinum 1")
	expectEqual(sChal.shieldCharges, 3, "Platinum 1 grants 3 shield charges")
	expectEqual(sChal.claimedDivisions["Platinum1"], true, "Platinum1 division reward claimed")
end

cases["PlatinumPlusAutoFreeze_And_VeteranFirstHaulBackfill"] = function()
	-- Veteran who soft-reset into Platinum 3 (16,000 RP) with empty claimedDivisions
	local state = SeasonRankConfig.CreateDefaultState("2027-01")
	state.rp = 16000
	state.peakDivisionId = "Platinum3"
	state.claimedDivisions = {}

	-- First haul in Auto Mode keeps RP frozen (0 delta), but auto-claims Silver1..Platinum3
	local sAfter, out = SeasonRankService.ApplyHaulToState(state, {
		{ rarity = "SuperRare", sizeTier = "Colossal", mutations = { "Rainbow" } },
	}, { castMode = "Easy" }, nil, 1.00)
	expectEqual(sAfter.rp, 16000, "Auto Mode froze RP at Platinum 3")
	expectEqual(out.deltaRp, 0, "Zero deltaRp in Auto Mode")
	expectEqual(sAfter.claimedDivisions["Silver1"], true, "Veteran backfill unlocked Silver1")
	expectEqual(sAfter.claimedDivisions["Gold4"], true, "Veteran backfill unlocked Gold4")
	expectEqual(sAfter.claimedDivisions["Platinum3"], true, "Veteran backfill unlocked Platinum3")
	assert(#out.unlockedDivisions >= 11, "Unlocked all Silver1..Platinum3 divisions on first haul")

	-- Second Auto haul does not re-claim anything
	local _, out2 = SeasonRankService.ApplyHaulToState(sAfter, {
		{ rarity = "Common", sizeTier = "Normal", mutations = {} },
	}, { castMode = "Easy" }, nil, 1.00)
	expectEqual(#out2.unlockedDivisions, 0, "No duplicate claims on second haul")
end

cases["BronzeGoldProtected_ZeroLoss"] = function()
	local state = SeasonRankConfig.CreateDefaultState("2026-12")
	state.rp = 8500 -- Gold 2
	local sAfter, out = SeasonRankService.ApplyChallengeMissToState(state, true, nil, 1.00)
	expectEqual(sAfter.rp, 8500, "Gold 2 loses 0 RP on miss")
	expectEqual(out.changed, false, "No state change on Gold miss")
end

cases["MissEscalation_Plus25Pct_Cap2x_And_CleanReset"] = function()
	local state = SeasonRankConfig.CreateDefaultState("2026-12")
	state.rp = 26000 -- Diamond 3 (standard miss = -55 at 1.00x)

	local s1, o1 = SeasonRankService.ApplyChallengeMissToState(state, false, nil, 1.00)
	expectEqual(o1.deltaRp, -55, "1st miss = -55 (1.00x)")

	local s2, o2 = SeasonRankService.ApplyChallengeMissToState(s1, false, nil, 1.00)
	expectEqual(o2.deltaRp, -55, "2nd miss = -55 (1.00x)")

	local s3, o3 = SeasonRankService.ApplyChallengeMissToState(s2, false, nil, 1.00)
	expectEqual(o3.deltaRp, -69, "3rd miss = -69 (1.25x)")

	local s4, o4 = SeasonRankService.ApplyChallengeMissToState(s3, false, nil, 1.00)
	expectEqual(o4.deltaRp, -83, "4th miss = -83 (1.50x)")

	local s5, o5 = SeasonRankService.ApplyChallengeMissToState(s4, false, nil, 1.00)
	expectEqual(o5.deltaRp, -96, "5th miss = -96 (1.75x)")

	local s6, o6 = SeasonRankService.ApplyChallengeMissToState(s5, false, nil, 1.00)
	expectEqual(o6.deltaRp, -110, "6th miss = -110 (2.00x cap)")

	local s7, o7 = SeasonRankService.ApplyChallengeMissToState(s6, false, nil, 1.00)
	expectEqual(o7.deltaRp, -110, "7th miss stays capped at 2.00x")

	-- Clean Challenge catch resets missStreak to 0
	local sClean = SeasonRankService.ApplyHaulToState(s7, {
		{ rarity = "Common", sizeTier = "Normal", mutations = {} },
	}, { castMode = "Challenge", challengeGrade = "Good" }, nil, 1.00)
	expectEqual(sClean.missStreak, 0, "Clean Challenge catch resets missStreak")
end

cases["Tier1Shield_3Charges_Vs_LegendNoShield"] = function()
	-- Diamond 1 (20,000 RP) with 3 shield charges
	local dia = SeasonRankConfig.CreateDefaultState("2026-12")
	dia.rp = 20000
	dia.shieldCharges = 3

	local d1, o1 = SeasonRankService.ApplyChallengeMissToState(dia, false, nil, 1.00)
	expectEqual(o1.shieldUsed, true, "Shield charge 1 absorbed")
	expectEqual(d1.rp, 20000, "Clamped at Diamond 1 floor")
	expectEqual(d1.shieldCharges, 2, "2 charges remaining")

	local d2, o2 = SeasonRankService.ApplyChallengeMissToState(d1, false, nil, 1.00)
	expectEqual(o2.shieldUsed, true, "Shield charge 2 absorbed")
	expectEqual(d2.shieldCharges, 1, "1 charge remaining")

	local d3, o3 = SeasonRankService.ApplyChallengeMissToState(d2, false, nil, 1.00)
	expectEqual(o3.shieldUsed, true, "Shield charge 3 absorbed")
	expectEqual(d3.shieldCharges, 0, "0 charges remaining")

	local d4, o4 = SeasonRankService.ApplyChallengeMissToState(d3, false, nil, 1.00)
	expectEqual(o4.shieldUsed, false, "No charges left")
	expectEqual(o4.demoted, true, "Demoted to Platinum 4")
	expectEqual(o4.newDivisionId, "Platinum4", "Now Platinum 4")

	-- Legend 1 (52,000 RP) has NO shield
	local leg = SeasonRankConfig.CreateDefaultState("2026-12")
	leg.rp = 52000
	leg.shieldCharges = 0
	local l1, lo1 = SeasonRankService.ApplyChallengeMissToState(leg, false, nil, 1.00)
	expectEqual(lo1.shieldUsed, false, "Legend has no shield")
	expectEqual(lo1.demoted, true, "Legend 1 demotes immediately")
	expectEqual(lo1.newDivisionId, "Master4", "Demoted to Master 4")
	expectEqual(l1.rp, 51890, "Legend 1 standard miss -110 RP")
end

cases["MonthlySoftReset_MultiMonth_And_NetmasterSettlement"] = function()
	-- Netmaster #7 (88,000 RP @ 1.00x) rolling into next month @ 1.25x -> Legend 1 (52,000 * 1.25 = 65,000 RP)
	local nm = SeasonRankConfig.CreateDefaultState("2026-12")
	nm.rp = 88000
	nm.peakDivisionId = "Netmaster"
	nm.careerBestDivisionId = "Netmaster"
	local nmNext, nmOut = SeasonRankService.ApplyMonthlySoftResetToState(nm, "2027-01", 7, 1.00, 1.25)
	expectEqual(nmOut.awardedPrevTop100, true, "Prev-month Top 100 Crown awarded")
	expectEqual(nmNext.netmasterSeasons, 1, "netmasterSeasons incremented")
	expectEqual(nmNext.seasonKey, "2027-01", "Season key updated")
	expectEqual(nmNext.peakDivisionId, "Legend1", "Netmaster drops to Legend 1")
	expectEqual(nmNext.rp, 65000, "Legend 1 floor at 1.25x = 65,000 RP")
	assert(nmNext.pendingResetRecap ~= nil, "pendingResetRecap populated")
	expectEqual((nmNext.pendingResetRecap :: any).awardedNetmasterCrown, true, "Recap flags crown")
	expectEqual((nmNext.pendingResetRecap :: any).crownCoinsAwarded, 10000000, "Recap records 10M Coins")

	-- Multi-month absence: Diamond 3 absent 2 months -> Gold 3 (9,000 RP @ 1.00x)
	local d3 = SeasonRankConfig.CreateDefaultState("2026-12")
	d3.rp = 27000
	d3.peakDivisionId = "Diamond3"
	local d3Next = SeasonRankService.ApplyMonthlySoftResetToState(d3, "2027-02", nil, 1.00, 1.00)
	expectEqual(d3Next.peakDivisionId, "Gold3", "Diamond 3 after 2 months -> Gold 3")
	expectEqual(d3Next.rp, 9000, "Gold 3 floor @ 1.00x = 9,000 RP")

	-- Bronze 4 -> Bronze 1 / 0 RP
	local b4 = SeasonRankConfig.CreateDefaultState("2026-12")
	b4.rp = 1800
	local b4Next = SeasonRankService.ApplyMonthlySoftResetToState(b4, "2027-01", nil, 1.00, 1.00)
	expectEqual(b4Next.peakDivisionId, "Bronze1", "Bronze 4 -> Bronze 1")
	expectEqual(b4Next.rp, 0, "Bronze 1 -> 0 RP")
end

cases["Top100MergedLeaderboard_IncludesNonNetmasterLeaders"] = function()
	local ordered = {
		{ rank = 1, userId = 101, displayName = "StaleLead", rp = 4200 },
		{ rank = 2, userId = 102, displayName = "Rival", rp = 250 },
	}
	local live = {
		-- Live score overrides stale OrderedDataStore value for userId 101
		{ rank = 0, userId = 101, displayName = "StaleLead", rp = 5100 },
		-- Brand-new Bronze 1 player with 19 RP appears immediately on Top 100
		{ rank = 0, userId = 103, displayName = "NewAngler", rp = 19 },
		-- 0 RP player does not clutter Top 100
		{ rank = 0, userId = 104, displayName = "ZeroRp", rp = 0 },
	}

	local entries, rankMap = SeasonRankService.BuildMergedLeaderboard(ordered, live, 100)
	expectEqual(#entries, 3, "3 ranked players with RP > 0 appear in Top 100")
	expectEqual(entries[1].userId, 101, "#1 is highest RP")
	expectEqual(entries[1].rp, 5100, "Live RP overrides stale OrderedDataStore RP")
	expectEqual(entries[2].userId, 102, "#2 is Rival")
	expectEqual(entries[3].userId, 103, "#3 is 19 RP Bronze 1 player")
	expectEqual(rankMap[101], 1, "rankMap tracks #1 even below Netmaster")
	expectEqual(rankMap[103], 3, "rankMap tracks #3 even at 19 RP")
	expectEqual(rankMap[104], nil, "0 RP excluded from Top 100")

	-- Having globalRank #1 below 80,000 RP must still resolve to Silver 4 (NOT Netmaster)
	expectEqual(SeasonRankConfig.ResolveRankFromRp(entries[1].rp, rankMap[101], 1.00).Id, "Silver4", "5,100 RP #1 stays Silver4")
	expectEqual(SeasonRankConfig.ResolveRankFromRp(entries[3].rp, rankMap[103], 1.00).Id, "Bronze1", "19 RP #3 stays Bronze1")
end

return cases
