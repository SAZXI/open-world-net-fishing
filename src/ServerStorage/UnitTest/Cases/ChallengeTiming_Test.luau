--!strict
-- Exercise the same server transitions used by NetCastingService with explicit times.

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ChallengeRound = require(ServerScriptService.NetCasting.ChallengeRound)
local Constants = require(ReplicatedStorage.Shared.CastingConstants)

local function newRound(): ChallengeRound.Round
	return {
		state = Constants.STATES.Soaking,
		castMode = Constants.MODES.Challenge,
		cycleId = 7,
		challengeActive = true,
		challengeResolved = false,
		challengeGrade = nil,
		challengeWindowStartAt = 0,
		challengeWindowDuration = Constants.CHALLENGE_TIMING_DURATION,
		challengeTargetCenter = 0.625,
		challengeIsResisting = false,
		challengePerfectHalfWidth = Constants.CHALLENGE_PERFECT_HALF_WIDTH,
		challengeGoodHalfWidth = Constants.CHALLENGE_GOOD_HALF_WIDTH,
	}
end

local function submit(round: ChallengeRound.Round, cycleId: number, now: number): (boolean, string?)
	if not ChallengeRound.CanSubmit(round, { cycleId = cycleId }) then
		return false, nil
	end
	return true, ChallengeRound.ResolveSubmission(round, now)
end

return function(t)
	local expect = t.expect

	t.test("center resolves Perfect", function()
		local round = newRound()
		local accepted, grade = submit(round, 7, round.challengeTargetCenter * round.challengeWindowDuration)
		expect.equal(accepted, true)
		expect.equal(grade, Constants.CHALLENGE_GRADES.Perfect)
		expect.equal(round.challengeResolved, true)
		expect.equal(round.challengeActive, false)
	end)

	t.test("inclusive boundaries and adjacent inputs", function()
		-- Binary-exact fixture values make equality at both edges representable.
		-- Production widths and duration are covered separately below.
		local samples = {
			{ time = 0.375 - 1e-6, grade = Constants.CHALLENGE_GRADES.Miss },
			{ time = 0.375, grade = Constants.CHALLENGE_GRADES.Good },
			{ time = 0.5 - 1e-6, grade = Constants.CHALLENGE_GRADES.Good },
			{ time = 0.5, grade = Constants.CHALLENGE_GRADES.Perfect },
			{ time = 0.75, grade = Constants.CHALLENGE_GRADES.Perfect },
			{ time = 0.75 + 1e-6, grade = Constants.CHALLENGE_GRADES.Good },
			{ time = 0.875, grade = Constants.CHALLENGE_GRADES.Good },
			{ time = 0.875 + 1e-6, grade = Constants.CHALLENGE_GRADES.Miss },
		}
		for _, sample in samples do
			local round = newRound()
			round.challengeWindowDuration = 1
			round.challengePerfectHalfWidth = 0.125
			round.challengeGoodHalfWidth = 0.25
			local accepted, grade = submit(round, 7, sample.time)
			expect.equal(accepted, true)
			expect.equal(grade, sample.grade)
		end
	end)

	t.test("production widths and resisting scale", function()
		local round = newRound()
		round.challengeIsResisting = true
		round.challengePerfectHalfWidth *= Constants.CHALLENGE_RESISTING_WINDOW_SCALE
		round.challengeGoodHalfWidth *= Constants.CHALLENGE_RESISTING_WINDOW_SCALE
		local at = (round.challengeTargetCenter + round.challengePerfectHalfWidth + 1e-6)
			* round.challengeWindowDuration
		local accepted, grade = submit(round, 7, at)
		expect.equal(accepted, true)
		expect.equal(grade, Constants.CHALLENGE_GRADES.Good)

		local base = newRound()
		local baseAccepted, baseGrade = submit(base, 7, at)
		expect.equal(baseAccepted, true)
		expect.equal(baseGrade, Constants.CHALLENGE_GRADES.Perfect)
	end)

	t.test("production widths on both sides of each boundary", function()
		local p = Constants.CHALLENGE_PERFECT_HALF_WIDTH
		local g = Constants.CHALLENGE_GOOD_HALF_WIDTH
		local samples = {
			{ offset = -g - 1e-6, grade = Constants.CHALLENGE_GRADES.Miss },
			{ offset = -g + 1e-6, grade = Constants.CHALLENGE_GRADES.Good },
			{ offset = -p - 1e-6, grade = Constants.CHALLENGE_GRADES.Good },
			{ offset = -p + 1e-6, grade = Constants.CHALLENGE_GRADES.Perfect },
			{ offset = p - 1e-6, grade = Constants.CHALLENGE_GRADES.Perfect },
			{ offset = p + 1e-6, grade = Constants.CHALLENGE_GRADES.Good },
			{ offset = g - 1e-6, grade = Constants.CHALLENGE_GRADES.Good },
			{ offset = g + 1e-6, grade = Constants.CHALLENGE_GRADES.Miss },
		}
		for _, sample in samples do
			local round = newRound()
			local now = (round.challengeTargetCenter + sample.offset) * round.challengeWindowDuration
			local accepted, grade = submit(round, 7, now)
			expect.equal(accepted, true)
			expect.equal(grade, sample.grade)
		end
	end)

	t.test("no input expires only after grace", function()
		local round = newRound()
		local cutoff = round.challengeWindowStartAt + round.challengeWindowDuration + Constants.CHALLENGE_LATENCY_GRACE
		expect.equal(ChallengeRound.Expire(round, cutoff), false)
		expect.equal(round.challengeResolved, false)
		expect.equal(ChallengeRound.Expire(round, cutoff + 1e-6), true)
		expect.equal(round.challengeGrade, Constants.CHALLENGE_GRADES.Miss)
		local accepted = submit(round, 7, cutoff + 1e-6)
		expect.equal(accepted, false)
	end)

	t.test("grace receipt is distinct from grade", function()
		for _, offset in { 0, 1e-6 } do
			local round = newRound()
			local cutoff = round.challengeWindowStartAt + round.challengeWindowDuration + Constants.CHALLENGE_LATENCY_GRACE
			-- If the timeout loop has not run, both receipts resolve the active round as Miss.
			local accepted, grade = submit(round, 7, cutoff + offset)
			expect.equal(accepted, true)
			expect.equal(grade, Constants.CHALLENGE_GRADES.Miss)
		end
	end)

	t.test("first Miss cannot be replaced by Perfect", function()
		local round = newRound()
		local accepted, grade = submit(round, 7, 0)
		expect.equal(accepted, true)
		expect.equal(grade, Constants.CHALLENGE_GRADES.Miss)
		local second = submit(round, 7, round.challengeTargetCenter * round.challengeWindowDuration)
		expect.equal(second, false)
		expect.equal(round.challengeGrade, Constants.CHALLENGE_GRADES.Miss)
	end)

	t.test("invalidated and stale cycles cannot resolve a new round", function()
		local round = newRound()
		ChallengeRound.InvalidateCycle(round)
		ChallengeRound.Reset(round)
		expect.equal(ChallengeRound.CanSubmit(round, { cycleId = 7 }), false)
		-- Start the next round with its new cycle ID.
		round.cycleId += 1
		round.castMode = Constants.MODES.Challenge
		round.challengeActive = true
		round.challengeWindowDuration = Constants.CHALLENGE_TIMING_DURATION
		local accepted = submit(round, 7, round.challengeTargetCenter * round.challengeWindowDuration)
		expect.equal(accepted, false)
		expect.equal(round.challengeResolved, false)
		local current, grade = submit(round, round.cycleId, round.challengeTargetCenter * round.challengeWindowDuration)
		expect.equal(current, true)
		expect.equal(grade, Constants.CHALLENGE_GRADES.Perfect)
	end)

	t.test("malformed submissions leave the round open", function()
		local round = newRound()
		for _, payload in { false, {}, { cycleId = "7" }, { cycleId = 7.5 }, { cycleId = math.huge }, { cycleId = 0 / 0 } } do
			expect.equal(ChallengeRound.CanSubmit(round, payload), false)
		end
		expect.equal(round.challengeActive, true)
		expect.equal(round.challengeResolved, false)
	end)
end
