--!strict
local ServerScriptService = game:GetService("ServerScriptService")
local Round = require(ServerScriptService:WaitForChild("NetCasting"):WaitForChild("ChallengeRound"))

local function session(): any
	return {
		state = "Casting", castMode = "Challenge", cycleId = 7,
		challengeActive = true, challengeResolved = false, challengeGrade = nil,
		challengeWindowStartAt = 100, challengeWindowDuration = 5,
		challengeTargetCenter = 0.5, challengeIsResisting = false,
		challengePerfectHalfWidth = 0.08, challengeGoodHalfWidth = 0.15,
		fightActive = false, fightStartAt = 0, fightCount = 0,
		fightLastSequence = 0, fightLastAt = -math.huge,
	}
end

return function(t: any)
	local e = t.expect
	t.test("Challenge crosses center on all four legs", function()
		for _, elapsed in ipairs({0.625, 1.875, 3.125, 4.375}) do
			e.equal(Round.ResolveSubmission(session(), 100 + elapsed), "Perfect")
		end
	end)
	t.test("Challenge rejects endpoints and expires after grace", function()
		for _, elapsed in ipairs({0, 1.25, 2.5, 3.75, 5, 5.2}) do
			e.equal(Round.ResolveSubmission(session(), 100 + elapsed), "Miss")
		end
		local s = session()
		e.falsy(Round.Expire(s, 105))
		e.truthy(Round.Expire(s, 105.2))
		e.falsy(Round.CanSubmit(s, {cycleId = 7}))
	end)
	t.test("Easy casts cannot submit Challenge timing", function()
		local s = session()
		s.castMode = "Easy"
		s.challengeActive = false
		e.falsy(Round.CanSubmit(s, {cycleId = 7}))
		e.falsy(Round.SubmitFight(s, {cycleId = 7, sequence = 1}, 100.5))
	end)
	t.test("Challenge distinguishes Good from Perfect", function()
		e.equal(Round.ResolveSubmission(session(), 100 + 0.78125), "Good")
	end)
	t.test("Challenge rejects stale and duplicate submissions", function()
		local s = session()
		e.falsy(Round.CanSubmit(s, {cycleId = 6}))
		e.truthy(Round.CanSubmit(s, {cycleId = 7}))
		Round.ResolveSubmission(s, 100.625)
		e.falsy(Round.CanSubmit(s, {cycleId = 7}))
	end)
	t.test("Fight accepts six spaced taps and rejects replay and rapid input", function()
		local s = session()
		s.fightActive = true
		s.fightStartAt = 101
		e.falsy(Round.SubmitFight(s, {cycleId = 6, sequence = 1}, 101))
		e.truthy(Round.SubmitFight(s, {cycleId = 7, sequence = 1}, 101))
		e.falsy(Round.SubmitFight(s, {cycleId = 7, sequence = 1}, 101.5))
		e.falsy(Round.SubmitFight(s, {cycleId = 7, sequence = 2}, 101.01))
		for i = 3, 7 do
			e.truthy(Round.SubmitFight(s, {cycleId = 7, sequence = i}, 101 + (i - 2) * 0.5))
		end
		e.equal(s.fightCount, 6)
		e.falsy(s.fightActive)
		e.falsy(Round.SubmitFight(s, {cycleId = 7, sequence = 8}, 105))
	end)
	t.test("Fight rejects late input and invalid sequences", function()
		local s = session()
		s.fightActive = true
		s.fightStartAt = 101
		e.falsy(Round.SubmitFight(s, {cycleId = 7, sequence = 0/0}, 101))
		e.falsy(Round.SubmitFight(s, {cycleId = 7, sequence = 1}, 105.2))
		e.equal(s.fightCount, 0)
	end)
end
