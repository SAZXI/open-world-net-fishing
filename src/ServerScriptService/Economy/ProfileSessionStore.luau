--!strict
-- DataStore session lease transforms. The store is injected so lease behavior can be tested without Roblox DataStore calls.

local SESSION_LOCK_FIELD = "__sessionLock"

export type SessionLease = {
	jobId: string,
	token: string,
	expiresAt: number,
}

local ProfileSessionStore = {}
ProfileSessionStore.SESSION_LOCK_FIELD = SESSION_LOCK_FIELD

function ProfileSessionStore.Acquire(
	store: any,
	key: string,
	jobId: string,
	token: string,
	now: number,
	leaseSeconds: number
): { [string]: any }?
	local loadedProfile: { [string]: any }? = nil
	local result = store:UpdateAsync(key, function(currentValue: any)
		local current = if typeof(currentValue) == "table" then table.clone(currentValue) else {}
		local lock = current[SESSION_LOCK_FIELD]
		if
			typeof(lock) == "table"
			and typeof(lock.expiresAt) == "number"
			and lock.expiresAt > now
			and (lock.token ~= token or lock.jobId ~= jobId)
		then
			return nil
		end

		loadedProfile = table.clone(current)
		loadedProfile[SESSION_LOCK_FIELD] = nil
		current[SESSION_LOCK_FIELD] = {
			jobId = jobId,
			token = token,
			expiresAt = now + leaseSeconds,
		}
		return current
	end)
	if result == nil then return nil end
	return loadedProfile or {}
end

function ProfileSessionStore.Write(
	store: any,
	key: string,
	jobId: string,
	token: string,
	snapshot: { [string]: any },
	now: number,
	leaseSeconds: number
): boolean
	local wrote = false
	local result = store:UpdateAsync(key, function(currentValue: any)
		if typeof(currentValue) ~= "table" then return nil end
		local lock = currentValue[SESSION_LOCK_FIELD]
		if
			typeof(lock) ~= "table"
			or lock.token ~= token
			or lock.jobId ~= jobId
			or typeof(lock.expiresAt) ~= "number"
			or lock.expiresAt <= now
		then
			return nil
		end

		local nextValue = table.clone(snapshot)
		nextValue[SESSION_LOCK_FIELD] = {
			jobId = jobId,
			token = token,
			expiresAt = now + leaseSeconds,
		}
		wrote = true
		return nextValue
	end)
	return wrote and result ~= nil
end

function ProfileSessionStore.Renew(
	store: any,
	key: string,
	jobId: string,
	token: string,
	now: number,
	leaseSeconds: number
): boolean
	local renewed = false
	local result = store:UpdateAsync(key, function(currentValue: any)
		if typeof(currentValue) ~= "table" then return nil end
		local lock = currentValue[SESSION_LOCK_FIELD]
		if
			typeof(lock) ~= "table"
			or lock.token ~= token
			or lock.jobId ~= jobId
			or typeof(lock.expiresAt) ~= "number"
			or lock.expiresAt <= now
		then
			return nil
		end
		local nextValue = table.clone(currentValue)
		nextValue[SESSION_LOCK_FIELD] = {
			jobId = jobId,
			token = token,
			expiresAt = now + leaseSeconds,
		}
		renewed = true
		return nextValue
	end)
	return renewed and result ~= nil
end

function ProfileSessionStore.Release(store: any, key: string, jobId: string, token: string): boolean
	local released = false
	local result = store:UpdateAsync(key, function(currentValue: any)
		if typeof(currentValue) ~= "table" then return currentValue end
		local lock = currentValue[SESSION_LOCK_FIELD]
		if typeof(lock) == "table" and lock.token == token and lock.jobId == jobId then
			local nextValue = table.clone(currentValue)
			nextValue[SESSION_LOCK_FIELD] = nil
			released = true
			return nextValue
		end
		return currentValue
	end)
	return released and result ~= nil
end

return table.freeze(ProfileSessionStore)
