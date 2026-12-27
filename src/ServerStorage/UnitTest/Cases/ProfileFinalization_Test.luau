--!strict

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileFinalization = require(ServerScriptService.Economy.ProfileFinalization)
local DataStorePersistenceService = require(ServerScriptService.Economy.DataStorePersistenceService)

return function(t)
	local expect = t.expect

	-- Changes accepted during an earlier save reach the final snapshot before release.
	t.test("final save includes accepted coin and bag changes", function()
		local state: ProfileFinalization.State = {}
		local busy = true
		local dirty = false
		local coins, fish = 50, 1
		local savedCoins, savedFish = coins, fish
		local saves, releases = 0, 0

		-- The earlier snapshot is in flight when the sale is accepted.
		coins += 25
		fish -= 1
		dirty = true
		task.defer(function()
			busy = false
		end)

		local result = ProfileFinalization.Run(state, 10, function()
			return busy
		end, function()
			return dirty
		end, function()
			saves += 1
			savedCoins, savedFish = coins, fish
			dirty = false
			return true
		end, function()
			releases += 1
			expect.equal(savedCoins, 75)
			expect.equal(savedFish, 0)
			return true
		end, function()
			return 0
		end)

		expect.equal(result.saved, true)
		expect.equal(result.released, true)
		expect.equal(saves, 1)
		expect.equal(releases, 1)
	end)

	-- The mutation guard closes before the first final save and stays closed.
	t.test("closing refuses a new mutation without acknowledging it", function()
		local state: ProfileFinalization.State = {}
		local coins = 50
		local dirty = true
		local function tryCredit(): boolean
			if ProfileFinalization.IsClosing(state) then
				return false
			end
			coins += 25
			return true
		end

		expect.equal(ProfileFinalization.IsClosing(state), false)
		local result = ProfileFinalization.Run(state, 10, function()
			return false
		end, function()
			return dirty
		end, function()
			expect.equal(tryCredit(), false)
			dirty = false
			return true
		end, function()
			return true
		end, function()
			return 0
		end)

		expect.equal(result.released, true)
		expect.equal(tryCredit(), false)
		expect.equal(coins, 50)
	end)

	-- A storage failure keeps the lease.
	t.test("failed final save retains the lease", function()
		local state: ProfileFinalization.State = {}
		local releases = 0
		local result = ProfileFinalization.Run(state, 10, function()
			return false
		end, function()
			return true
		end, function()
			return false
		end, function()
			releases += 1
			return true
		end, function()
			return 0
		end)

		expect.equal(result.saved, false)
		expect.equal(result.released, false)
		expect.equal(releases, 0)
	end)

	-- A late save response cannot trigger release after the deadline.
	t.test("final save that finishes after its deadline retains the lease", function()
		local state: ProfileFinalization.State = {}
		local time = 0
		local dirty = true
		local releases = 0
		local result = ProfileFinalization.Run(state, 10, function()
			return false
		end, function()
			return dirty
		end, function()
			time = 11
			dirty = false
			return true
		end, function()
			releases += 1
			return true
		end, function()
			return time
		end)

		expect.equal(result.saved, false)
		expect.equal(result.released, false)
		expect.equal(releases, 0)
	end)

	-- Shutdown joins a final save already started by departure.
	t.test("departure and shutdown share one save and one lease release", function()
		local state: ProfileFinalization.State = {}
		local dirty = true
		local saves, releases = 0, 0
		local shutdownJoined = false
		local departureResult: ProfileFinalization.Result? = nil
		local fakePlayer = { UserId = -99004 } :: any

		local function finalize(deadline: number): ProfileFinalization.Result
			return ProfileFinalization.Run(state, deadline, function()
				return false
			end, function()
				return dirty
			end, function()
				saves += 1
				while not shutdownJoined and os.clock() < deadline do
					task.wait()
				end
				dirty = false
				return shutdownJoined
			end, function()
				releases += 1
				return true
			end)
		end

		task.spawn(function()
			departureResult = finalize(os.clock() + 2)
		end)
		expect.equal(saves, 1)
		local summary = DataStorePersistenceService.RunShutdownFlush({
			getActivePlayers = function()
				return { fakePlayer }
			end,
			finalizePlayer = function(_player: Player, deadline: number)
				shutdownJoined = true
				return finalize(deadline)
			end,
		}, 2)

		expect.equal(summary.remaining, 0)
		expect.equal(summary.flushCallsSucceeded, 1)
		expect.equal(summary.releaseCallsSucceeded, 1)
		expect.truthy(departureResult and departureResult.released)
		expect.equal(saves, 1)
		expect.equal(releases, 1)
	end)
end
