--!strict

export type Result = { saved: boolean, released: boolean }
export type State = { deadline: number?, result: Result? }

local ProfileFinalization = {}

function ProfileFinalization.IsClosing(state: State): boolean
	return state.deadline ~= nil
end

function ProfileFinalization.Run(
	state: State,
	deadline: number,
	isBusy: () -> boolean,
	isDirty: () -> boolean,
	save: () -> boolean,
	release: () -> boolean,
	clock: (() -> number)?
): Result
	local now = clock or os.clock
	local function beforeDeadline(): boolean
		return now() < (state.deadline or deadline)
	end

	local existingDeadline = state.deadline
	if existingDeadline then
		state.deadline = math.min(existingDeadline, deadline)
		while not state.result and beforeDeadline() do
			task.wait(0.05)
		end
		return state.result or { saved = false, released = false }
	end

	-- Close mutation entry points before waiting for a pending load or save.
	state.deadline = deadline
	local ok, saved = pcall(function()
		while beforeDeadline() do
			if isBusy() then
				task.wait(0.05)
			elseif not isDirty() then
				return true
			elseif not save() then
				return false
			end
		end
		return false
	end)

	local result = { saved = ok and saved == true and beforeDeadline(), released = false }
	if result.saved then
		local releaseOk, released = pcall(release)
		result.released = releaseOk and released == true
	end
	state.result = result
	return result
end

return table.freeze(ProfileFinalization)
