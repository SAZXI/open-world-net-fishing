--!strict
-- Server-side Challenge round transitions. The caller supplies server time.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CastingConstants = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CastingConstants"))

export type Round = {
	state: string,
	castMode: string,
	cycleId: number,
	challengeActive: boolean,
	challengeResolved: boolean,
	challengeGrade: string?,
	challengeWindowStartAt: number,
	challengeWindowDuration: number,
	challengeTargetCenter: number,
	challengeIsResisting: boolean,
	challengePerfectHalfWidth: number,
	challengeGoodHalfWidth: number,
}

local ChallengeRound = {}

function ChallengeRound.Reset(session: Round)
	session.castMode = CastingConstants.MODES.Easy
	session.challengeActive = false
	session.challengeResolved = false
	session.challengeGrade = nil
	session.challengeWindowStartAt = 0
	session.challengeWindowDuration = 0
	session.challengeTargetCenter = 0.5
	session.challengeIsResisting = false
	session.challengePerfectHalfWidth = CastingConstants.CHALLENGE_PERFECT_HALF_WIDTH
	session.challengeGoodHalfWidth = CastingConstants.CHALLENGE_GOOD_HALF_WIDTH
end

function ChallengeRound.InvalidateCycle(session: Round)
	session.cycleId += 1
end

function ChallengeRound.CanSubmit(session: Round, payload: any): boolean
	if typeof(payload) ~= "table" then
		return false
	end
	local cycleId = payload.cycleId
	if typeof(cycleId) ~= "number" or cycleId ~= cycleId or math.abs(cycleId) == math.huge
		or math.floor(cycleId) ~= cycleId
	then
		return false
	end
	if cycleId ~= session.cycleId then
		return false
	end
	if session.castMode ~= CastingConstants.MODES.Challenge or not session.challengeActive or session.challengeResolved then
		return false
	end
	return session.state == CastingConstants.STATES.Casting or session.state == CastingConstants.STATES.Soaking
end

-- Call only after CanSubmit, using the server's receipt time.
function ChallengeRound.ResolveSubmission(session: Round, now: number): string
	local elapsed = now - session.challengeWindowStartAt
	local grade = CastingConstants.CHALLENGE_GRADES.Miss
	if elapsed >= 0 and elapsed <= session.challengeWindowDuration + CastingConstants.CHALLENGE_LATENCY_GRACE then
		local progress = math.clamp(elapsed / math.max(session.challengeWindowDuration, 0.1), 0, 1)
		local delta = math.abs(progress - session.challengeTargetCenter)
		if delta <= session.challengePerfectHalfWidth then
			grade = CastingConstants.CHALLENGE_GRADES.Perfect
		elseif delta <= session.challengeGoodHalfWidth then
			grade = CastingConstants.CHALLENGE_GRADES.Good
		end
	end

	session.challengeActive = false
	session.challengeResolved = true
	session.challengeGrade = grade
	return grade
end

function ChallengeRound.ResolveMiss(session: Round)
	session.challengeActive = false
	session.challengeResolved = true
	session.challengeGrade = CastingConstants.CHALLENGE_GRADES.Miss
end

function ChallengeRound.Expire(session: Round, now: number): boolean
	if session.challengeActive
		and now > session.challengeWindowStartAt + session.challengeWindowDuration + CastingConstants.CHALLENGE_LATENCY_GRACE
	then
		ChallengeRound.ResolveMiss(session)
		return true
	end
	return false
end

return table.freeze(ChallengeRound)
