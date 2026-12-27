--!strict

local KEY = "Player_1"
local OWNER = { jobId = "server-a", token = "token-a", expiresAt = 280 }
local OTHER_OWNER = { jobId = "server-b", token = "token-b", expiresAt = 380 }

local function makeStore(initial: { [string]: any }, retryValue: { [string]: any }?)
	local store = { value = initial, attempts = 0, commits = 0 }

	function store:UpdateAsync(key: string, transform: (any) -> any)
		assert(key == KEY)
		self.attempts += 1
		local proposed = transform(self.value)
		if retryValue ~= nil and proposed ~= nil then
			-- A concurrent write replaces the value before the first proposal can commit.
			self.value = retryValue
			self.attempts += 1
			proposed = transform(self.value)
		end
		if proposed ~= nil then
			self.value = proposed
			self.commits += 1
		end
		return proposed
	end

	return store
end

return function(t)
	local economy = game:GetService("ServerScriptService").Economy
	local sessions = require(economy.ProfileSessionStore)
	local expect = t.expect

	-- A committed release removes only the matching lease.
	t.test("release preserves every other profile field", function()
		local initial = { coins = 50, schemaVersion = 1, inventory = { "Minnow" }, __sessionLock = OWNER }
		local store = makeStore(initial)

		expect.equal(sessions.Release(store, KEY, OWNER.jobId, OWNER.token), true)
		expect.equal(store.commits, 1)
		expect.equal(store.value.__sessionLock, nil)
		expect.equal(initial.__sessionLock, OWNER)
		for field, value in pairs(initial) do
			if field ~= "__sessionLock" then
				expect.equal(store.value[field], value)
			end
		end
	end)

	-- A retry that still owns the lease releases the latest profile.
	t.test("release on retry preserves the latest profile", function()
		local store = makeStore({ coins = 50, __sessionLock = OWNER }, { coins = 65, __sessionLock = OWNER })

		expect.equal(sessions.Release(store, KEY, OWNER.jobId, OWNER.token), true)
		expect.equal(store.attempts, 2)
		expect.equal(store.commits, 1)
		expect.equal(store.value.coins, 65)
		expect.equal(store.value.__sessionLock, nil)
	end)

	-- A retry under a different owner cancels the release.
	t.test("release reports failure if ownership changes before commit", function()
		local latest = { coins = 65, __sessionLock = OTHER_OWNER }
		local store = makeStore({ coins = 50, __sessionLock = OWNER }, latest)

		expect.equal(sessions.Release(store, KEY, OWNER.jobId, OWNER.token), false)
		expect.equal(store.attempts, 2)
		expect.equal(store.commits, 0)
		expect.equal(store.value, latest)
		expect.equal(store.value.__sessionLock, OTHER_OWNER)
	end)
end
