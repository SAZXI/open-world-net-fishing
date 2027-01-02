--!strict
--[[
	Shared read-only constants for the Net Casting system.
]]

local CastingConstants = {
	REMOTES_ROOT = "Remotes",
	REMOTES_FOLDER = "NetCasting",

	REMOTE_NAMES = table.freeze({
		RequestCast = "RequestCast",
		RequestCancelCast = "RequestCancelCast",
		SetAutoCast = "SetAutoCast",
		SubmitChallengeTiming = "SubmitChallengeTiming",
		CastStateChanged = "CastStateChanged",
		HaulCompleted = "HaulCompleted",
		NetVisualSync = "NetVisualSync",
		SetHeldFish = "SetHeldFish",
	}),

	STATES = table.freeze({
		Idle = "Idle",
		Casting = "Casting",
		Soaking = "Soaking",
		Hauling = "Hauling",
		Cooldown = "Cooldown",
	}),

	MODES = table.freeze({
		Easy = "Easy",
		Challenge = "Challenge",
	}),

	ERROR_CODES = table.freeze({
		NO_WATER_IN_RANGE = "NO_WATER_IN_RANGE",
		BOAT_MOVING_TOO_FAST = "BOAT_MOVING_TOO_FAST",
		SWIMMING = "SWIMMING",
		BUSY = "BUSY",
		INVALID_NET = "INVALID_NET",
		INVENTORY_FULL = "INVENTORY_FULL",
		TETHER_BROKEN = "TETHER_BROKEN",
	}),

	VISUAL_ACTIONS = table.freeze({
		Cast = "Cast",
		Splash = "Splash",
		Bite = "Bite",
		Haul = "Haul",
		Cancel = "Cancel",
	}),

	RARITY_RANKS = table.freeze({
		Common = 1,
		Uncommon = 2,
		Unusual = 3,
		Fine = 4,
		Rare = 5,
		DoubleRare = 6,
		SuperRare = 7,
	}),

	CAST_DURATION = 0.5,
	COOLDOWN_DURATION = 0.6,
	DEBOUNCE_SECONDS = 0.3,
	TETHER_MULTIPLIER = 1.5,
	MAX_BOAT_SPEED = 6,
	OPEN_WATER_REACH_RATIO = 0.65,
	OPEN_WATER_INTERVAL_MULTIPLIER = 1.25,
	REACH_LATENCY_TOLERANCE = 3,
	AIM_SHADOW_SNAP_RADIUS = 6,
	MIN_CAST_DISTANCE = 3,
	MONITOR_STEP_SECONDS = 0.1,
	SHADOW_BITE_CHANCE = 0.85,
	OPEN_WATER_BITE_CHANCE = 0.65,

	PITY_MAX_STORED_STREAK = 999,
	PITY_RARITY_SOFT_START = 12,
	PITY_RARITY_LUCK_PER_DRY = 0.06,
	PITY_RARITY_LUCK_CAP = 1.20,
	PITY_RARITY_WEIGHT_PER_DRY = 0.08,
	PITY_RARITY_HARD_FLOOR = 35,
	PITY_MUTATION_SOFT_START = 8,
	PITY_MUTATION_CHANCE_PER_DRY = 0.035,
	PITY_MUTATION_HARD_FLOOR = 20,

	WATER_TAG = "Water",
	FISH_SHADOW_TAG = "FishShadow",
	DEFAULT_ZONE_ID = "SunnyIsland",

	-- D3: Co-op Crew Aura & Shared Net Synergy (Same-Boat Only)
	COOP_SHARED_NET_RADIUS = 14,
	COOP_SAME_BOAT_LUCK = 0.12,
	COOP_SAME_BOAT_INTERVAL_REDUCTION = 0.06,
	COOP_CREW_LUCK_CAP = 0.36,
	COOP_CREW_INTERVAL_REDUCTION_CAP = 0.18,
	COOP_SHARED_LUCK_PER_ALLY = 0.12,
	COOP_SHARED_LUCK_CAP = 0.24,
	COOP_SHARED_MUT_CHANCE_PER_ALLY = 0.15,
	COOP_SHARED_MUT_CHANCE_CAP = 0.30,

	CHALLENGE_GRADES = table.freeze({
		Perfect = "Perfect",
		Good = "Good",
		Miss = "Miss",
	}),
	CHALLENGE_TIMING_DURATION = 5,
 CHALLENGE_LEG_DURATION = 1.25,
 CHALLENGE_FIGHT_DURATION = 4,
 CHALLENGE_FIGHT_TAPS = 6,
 CHALLENGE_FIGHT_MIN_INTERVAL = 0.125,
	CHALLENGE_CENTER_MIN = 0.48,
	CHALLENGE_CENTER_MAX = 0.78,
	CHALLENGE_PERFECT_HALF_WIDTH = 0.08,
	CHALLENGE_GOOD_HALF_WIDTH = 0.15,
	CHALLENGE_LATENCY_GRACE = 0.12,
	CHALLENGE_RESISTING_WINDOW_SCALE = 0.80,
	CHALLENGE_RESISTING_BONUS_ROLLS = 1,
	CHALLENGE_RESISTING_BONUS_LUCK = 0.25,
	CHALLENGE_REWARDS = table.freeze({
		Perfect = table.freeze({
			IntervalMultiplier = 0.75,
			HaulDurationMultiplier = 0.90,
			BonusLuck = 0.30,
			BonusCatchRolls = 2,
		}),
		Good = table.freeze({
			IntervalMultiplier = 0.86,
			HaulDurationMultiplier = 0.94,
			BonusLuck = 0.15,
			BonusCatchRolls = 1,
		}),
		Miss = table.freeze({
			IntervalMultiplier = 1.0,
			HaulDurationMultiplier = 1.0,
			BonusLuck = 0,
			BonusCatchRolls = 0,
		}),
	}),
}

return table.freeze(CastingConstants)
