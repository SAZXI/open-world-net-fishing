--!strict
-- Covers selected and all fish sale behavior, plus coin balance normalization.

local ServerScriptService = game:GetService("ServerScriptService")
local ProfileFinalization = require(ServerScriptService.Economy.ProfileFinalization)

return function(t)
	local economy = ServerScriptService.Economy
	local rules = require(economy.InventoryTransactionRules)
	local sessions = require(economy.ProfileSessionStore)
	local expect = t.expect

	t.test("crate transfers preserve the same fish and repeated input is a no-op", function()
		local fish = { uid="unique", fishId="Perch", rarity="Common", weight=1.25, mutations={"Gold"} }
		local bag,crate={fish},{}
		expect.truthy(rules.TransferFish(bag,crate,"unique",20))
		expect.equal(#bag,0)
		expect.equal(crate[1],fish)
		expect.falsy(rules.TransferFish(bag,crate,"unique",20))
		expect.truthy(rules.TransferFish(crate,bag,"unique",10))
		expect.equal(bag[1],fish)
		expect.falsy(rules.TransferFish(crate,bag,"unique",10))
		expect.equal(#bag,1)
	end)

	t.test("full destinations and invalid selections leave both containers unchanged", function()
		local fish={uid="a"}
		local bag,crate={fish},{{uid="b"}}
		expect.falsy(rules.TransferFish(bag,crate,"a",1))
		expect.falsy(rules.TransferFish(crate,bag,"b",1))
		expect.falsy(rules.TransferFish(bag,crate,"missing",20))
		expect.falsy(rules.TransferFish(bag,crate,"",20))
		expect.equal(bag[1],fish)
		expect.equal(#crate,1)
	end)

	t.test("allocator queues and promotes without sharing plots", function()
		local allocator=require(economy.PlotAllocator).new(2)
		expect.equal(allocator.Assign(101),1)
		expect.equal(allocator.Assign(102),2)
		expect.equal(allocator.Assign(103),nil)
		expect.truthy(allocator.IsQueued(103))
		local freed,promoted=allocator.Release(101)
		expect.equal(freed,1)
		expect.equal(promoted,103)
		expect.equal(allocator.GetOwner(1),103)
		expect.equal(allocator.GetPlot(102),2)
	end)

	-- A duplicate UID in the request and an unknown UID must not sell extra fish.
	t.test("selected sale removes each requested fish at most once", function()
		local fish = {
			{ uid = "a", value = 12 },
			{ uid = "b", value = 25 },
			{ uid = "c", value = 30 },
		}
		local result = rules.SelectFishForSale(fish, "Selected", { "b", "b", "missing" })
		expect.equal(result.soldCount, 1)
		expect.equal(result.coinsEarned, 25)
		expect.falsy(result.soldIndices[1])
		expect.truthy(result.soldIndices[2])
		expect.falsy(result.soldIndices[3])
		expect.equal(#fish, 3)
	end)

	-- Selling all fish selects every bag entry and totals its value once.
	t.test("all sale selects the full bag", function()
		local result = rules.SelectFishForSale({
			{ uid = "a", value = 10 },
			{ uid = "b", value = 15 },
		}, "All", nil)
		expect.equal(result.soldCount, 2)
		expect.equal(result.coinsEarned, 25)
		expect.truthy(result.soldIndices[1])
		expect.truthy(result.soldIndices[2])
	end)

	-- An unknown sale mode is a no-op.
	t.test("unknown sale mode selects nothing", function()
		local result = rules.SelectFishForSale({ { uid = "a", value = 10 } }, "Unknown", { "a" })
		expect.equal(result.soldCount, 0)
		expect.equal(result.coinsEarned, 0)
		expect.falsy(result.soldIndices[1])
	end)

	-- Coin balances stay finite, rounded, and nonnegative.
	t.test("coin balances clamp negative values to zero", function()
		expect.equal(rules.NormalizeCoins(-1), 0)
		expect.equal(rules.NormalizeCoins(0), 0)
	end)

	-- Invalid numeric balances cannot poison a profile with NaN or infinity.
	t.test("coin balances reject non-finite values", function()
		expect.equal(rules.NormalizeCoins(0 / 0), 0)
		expect.equal(rules.NormalizeCoins(math.huge), 0)
		expect.equal(rules.NormalizeCoins(-math.huge), 0)
	end)

	-- Existing coin math rounds half up to the nearest whole Coin.
	t.test("coin balances round to whole Coins", function()
		expect.equal(rules.NormalizeCoins(4.49), 4)
		expect.equal(rules.NormalizeCoins(4.5), 5)
	end)

	local function makeStore(initial: { [string]: any }?)
		local values = initial or {}
		return {
			values = values,
			UpdateAsync = function(self, key: string, transform: (any) -> any)
				local nextValue = transform(self.values[key])
				if nextValue == nil then return nil end
				self.values[key] = nextValue
				return nextValue
			end,
		}
	end

	-- A second server cannot acquire a profile while its lease is active.
	t.test("active foreign profile lease blocks acquisition", function()
		local store = makeStore({ Player_1 = { coins = 50 } })
		local first = sessions.Acquire(store, "Player_1", "server-a", "token-a", 100, 180)
		local second = sessions.Acquire(store, "Player_1", "server-b", "token-b", 101, 180)
		expect.truthy(first)
		expect.equal(first.coins, 50)
		expect.equal(second, nil)
		expect.equal(store.values.Player_1.__sessionLock.token, "token-a")
	end)

	-- An expired lease can be recovered after a server crash.
	t.test("expired lease allows recovery by a new server", function()
		local store = makeStore({
			Player_1 = {
				coins = 50,
				__sessionLock = { jobId = "server-a", token = "token-a", expiresAt = 100 },
			},
		})
		local recovered = sessions.Acquire(store, "Player_1", "server-b", "token-b", 101, 180)
		expect.truthy(recovered)
		expect.equal(recovered.coins, 50)
		expect.equal(recovered.__sessionLock, nil)
		expect.equal(store.values.Player_1.__sessionLock.token, "token-b")
	end)

	-- Only the current owner can save, and a save renews its lease.
	t.test("save requires the current unexpired lease", function()
		local store = makeStore({ Player_1 = { coins = 50 } })
		sessions.Acquire(store, "Player_1", "server-a", "token-a", 100, 180)
		local staleSaved = sessions.Write(store, "Player_1", "server-b", "token-b", { coins = 60 }, 101, 180)
		local validSaved = sessions.Write(store, "Player_1", "server-a", "token-a", { coins = 60 }, 101, 180)
		local expiredSaved = sessions.Write(store, "Player_1", "server-a", "token-a", { coins = 70 }, 281, 180)
		expect.falsy(staleSaved)
		expect.truthy(validSaved)
		expect.falsy(expiredSaved)
		expect.equal(store.values.Player_1.coins, 60)
		expect.equal(store.values.Player_1.__sessionLock.expiresAt, 281)
	end)

	-- Renewal extends only the current session and cannot revive an expired lease.
	t.test("renewal requires a current unexpired lease", function()
		local store = makeStore({ Player_1 = { coins = 50 } })
		sessions.Acquire(store, "Player_1", "server-a", "token-a", 100, 180)
		expect.truthy(sessions.Renew(store, "Player_1", "server-a", "token-a", 200, 180))
		expect.falsy(sessions.Renew(store, "Player_1", "server-a", "token-a", 381, 180))
		expect.equal(store.values.Player_1.__sessionLock.expiresAt, 380)
	end)

	-- Releasing the owner removes only the lease metadata and preserves profile data.
	t.test("release preserves profile fields and clears the owned lease", function()
		local store = makeStore({ Player_1 = { coins = 50, schemaVersion = 1 } })
		sessions.Acquire(store, "Player_1", "server-a", "token-a", 100, 180)
		expect.truthy(sessions.Release(store, "Player_1", "server-a", "token-a"))
		expect.equal(store.values.Player_1.coins, 50)
		expect.equal(store.values.Player_1.schemaVersion, 1)
		expect.equal(store.values.Player_1.__sessionLock, nil)
	end)

	-- BindToClose-first flushes and releases in strict order when PlayerRemoving has not run.
	t.test("shutdown flush initiates save before releasing lease", function()
		local persistence = require(economy.DataStorePersistenceService)
		local events: { string } = {}
		local fakePlayer = { UserId = -99001 } :: any
		local state: ProfileFinalization.State = {}
		local dirty = true
		local summary = persistence.RunShutdownFlush({
			getActivePlayers = function()
				return { fakePlayer }
			end,
			finalizePlayer = function(plr: any, deadline: number)
				expect.equal(plr.UserId, -99001)
				return ProfileFinalization.Run(state, deadline, function()
					return false
				end, function()
					return dirty
				end, function()
					table.insert(events, "flush_start")
					task.wait(0.05)
					dirty = false
					table.insert(events, "flush_end")
					return true
				end, function()
					table.insert(events, "release")
					return true
				end)
			end,
		}, 2)
		expect.equal(summary.active, 1)
		expect.equal(summary.flushCallsSucceeded, 1)
		expect.equal(summary.releaseCallsSucceeded, 1)
		expect.equal(summary.remaining, 0)
		expect.equal(events[1], "flush_start")
		expect.equal(events[2], "flush_end")
		expect.equal(events[3], "release")
	end)

	-- Concurrent shutdown flush waits for an in-flight save before releasing the lease.
	t.test("concurrent shutdown waits for in-flight save before releasing lease", function()
		local persistence = require(economy.DataStorePersistenceService)
		local fakePlayer = { UserId = -99002 } :: any
		local isSaving = true
		local state: ProfileFinalization.State = {}
		local saveFinishedAt = 0
		local releaseCalledAt = 0

		task.spawn(function()
			task.wait(0.15)
			isSaving = false
			saveFinishedAt = os.clock()
		end)

		local summary = persistence.RunShutdownFlush({
			getActivePlayers = function()
				return { fakePlayer }
			end,
			finalizePlayer = function(_plr: any, deadline: number)
				return ProfileFinalization.Run(state, deadline, function()
					return isSaving
				end, function()
					return false
				end, function()
					error("Clean profile should not be saved")
				end, function()
					releaseCalledAt = os.clock()
					return true
				end)
			end,
		}, 2)
		expect.equal(summary.active, 1)
		expect.equal(summary.flushCallsSucceeded, 1)
		expect.equal(summary.releaseCallsSucceeded, 1)
		expect.equal(summary.remaining, 0)
		expect.truthy(saveFinishedAt > 0)
		expect.truthy(releaseCalledAt >= saveFinishedAt)
	end)

	-- A failed shutdown save keeps the lease so another session cannot hydrate stale data immediately.
	t.test("shutdown retains lease when profile flush fails", function()
		local persistence = require(economy.DataStorePersistenceService)
		local fakePlayer = { UserId = -99003 } :: any
		local releaseCalled = false
		local state: ProfileFinalization.State = {}
		local summary = persistence.RunShutdownFlush({
			getActivePlayers = function()
				return { fakePlayer }
			end,
			finalizePlayer = function(_plr: any, deadline: number)
				return ProfileFinalization.Run(state, deadline, function()
					return false
				end, function()
					return true
				end, function()
					return false
				end, function()
					releaseCalled = true
					return true
				end)
			end,
		}, 2)
		expect.equal(summary.flushCallsSucceeded, 0)
		expect.equal(summary.releaseCallsSucceeded, 0)
		expect.equal(summary.remaining, 0)
		expect.equal(releaseCalled, false)
	end)
end
