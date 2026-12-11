--!strict
--[[
	DataStore persistence layer for PlayerProfile_v1:
	- pcall + 3-attempt retry backoff (0.5s, 1.5s, 3.0s)
	- UpdateAsync session leases and atomic writes
	- 60s lease renewal/autosave and game:BindToClose parallel flush
	- Graceful Memory-Only Studio Mode fallback when Studio API Services are disabled or unpublished
]]

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

export type PersistenceCallbacks = {
	getActivePlayers: () -> { Player },
	flushPlayer: (Player, boolean) -> boolean,
	onSessionLost: (Player) -> (),
}

local STORE_NAME = "PlayerProfile_v1"
local KEY_PREFIX = "Player_"
local RETRY_DELAYS = { 0.5, 1.5, 3.0 }
local AUTOSAVE_INTERVAL_SECONDS = 60
local BIND_TO_CLOSE_TIMEOUT_LIVE = 25
local BIND_TO_CLOSE_TIMEOUT_STUDIO = 3
local SESSION_LOCK_SECONDS = 180
local SESSION_LOCK_FIELD = "__sessionLock"

local DataStorePersistenceService = {}
DataStorePersistenceService.CURRENT_SCHEMA_VERSION = 1

local store: GlobalDataStore? = nil
local memoryOnlyMode = false
local storeUnavailable = false
local warnedMemoryOnly = false
local autosaveThread: thread? = nil
local bindToCloseBound = false
local sessionTokens: { [number]: string } = {}
local sessionIdentity = game.JobId ~= "" and game.JobId or ("studio-" .. HttpService:GenerateGUID(false))

local function enableMemoryOnlyMode()
	memoryOnlyMode = true
	store = nil
	if not warnedMemoryOnly then
		warnedMemoryOnly = true
		warn(
			"[DataStorePersistence] Running in Memory-Only Studio Mode "
				.. "(publish place & enable Game Settings -> Security -> Enable Studio Access to API Services for persistent saves)."
		)
	end
end

local function isStudioApiDisabledError(errText: string): boolean
	if not RunService:IsStudio() then
		return false
	end
	if game.GameId == 0 then
		return true
	end
	local lower = string.lower(errText)
	return string.find(lower, "502", 1, true) ~= nil
		or string.find(lower, "api services", 1, true) ~= nil
		or string.find(lower, "studio access", 1, true) ~= nil
		or string.find(lower, "must be published", 1, true) ~= nil
		or string.find(lower, "not allowed", 1, true) ~= nil
end

local function makeKey(userId: number): string
	return KEY_PREFIX .. tostring(userId)
end

function DataStorePersistenceService.IsMemoryOnly(): boolean
	return memoryOnlyMode
end

function DataStorePersistenceService.LoadPlayerData(userId: number): (boolean, { [string]: any }?)
	if memoryOnlyMode then
		return true, nil
	end
	if storeUnavailable or not store then return false, nil end

	local key = makeKey(userId)
	local lastErr = ""
	local token = HttpService:GenerateGUID(false)

	for attempt = 1, #RETRY_DELAYS do
		local ok, result = pcall(function()
			local loadedValue: any = nil
			(store :: GlobalDataStore):UpdateAsync(key, function(currentValue)
				local current = if typeof(currentValue) == "table" then table.clone(currentValue) else {}
				local lock = current[SESSION_LOCK_FIELD]
				local now = os.time()
				if typeof(lock) == "table" and typeof(lock.expiresAt) == "number" and lock.expiresAt > now and lock.token ~= token then
					return nil
				end
				loadedValue = table.clone(current)
				loadedValue[SESSION_LOCK_FIELD] = nil
				current[SESSION_LOCK_FIELD] = {
					jobId = sessionIdentity,
					token = token,
					expiresAt = now + SESSION_LOCK_SECONDS,
				}
				return current
			end)
			return loadedValue
		end)

		if ok then
			if result == nil then
				lastErr = "Profile is locked by another active server session"
				if attempt < #RETRY_DELAYS then task.wait(RETRY_DELAYS[attempt]) end
				continue
			end
			sessionTokens[userId] = token
			if typeof(result) == "table" then
				return true, result
			end
			return true, nil
		end

		lastErr = tostring(result)
		if isStudioApiDisabledError(lastErr) then
			enableMemoryOnlyMode()
			return true, nil
		end

		if attempt < #RETRY_DELAYS then
			task.wait(RETRY_DELAYS[attempt])
		end
	end

	warn(string.format("[DataStorePersistence] Load failed for %s after %d attempts: %s", key, #RETRY_DELAYS, lastErr))
	return false, nil
end

function DataStorePersistenceService.SavePlayerData(userId: number, snapshot: { [string]: any }): boolean
	if memoryOnlyMode then
		return true
	end
	if storeUnavailable or not store then return false end

	local key = makeKey(userId)
	local lastErr = ""
	local token = sessionTokens[userId]
	if not token then return false end

	for attempt = 1, #RETRY_DELAYS do
		local ok, err = pcall(function()
			local wrote = false
			(store :: GlobalDataStore):UpdateAsync(key, function(currentValue)
				local current = if typeof(currentValue) == "table" then currentValue else {}
				local lock = current[SESSION_LOCK_FIELD]
				if typeof(lock) ~= "table" or lock.token ~= token or lock.jobId ~= sessionIdentity then return nil end
				local nextValue = table.clone(snapshot)
				nextValue[SESSION_LOCK_FIELD] = {
					jobId = sessionIdentity,
					token = token,
					expiresAt = os.time() + SESSION_LOCK_SECONDS,
				}
				wrote = true
				return nextValue
			end)
			if not wrote then error("Profile session lock was lost before save") end
		end)

		if ok then
			return true
		end

		lastErr = tostring(err)
		if isStudioApiDisabledError(lastErr) then
			enableMemoryOnlyMode()
			return true
		end

		if attempt < #RETRY_DELAYS then
			task.wait(RETRY_DELAYS[attempt])
		end
	end

	warn(string.format("[DataStorePersistence] Save failed for %s after %d attempts: %s", key, #RETRY_DELAYS, lastErr))
	return false
end

function DataStorePersistenceService.ReleasePlayerSession(userId: number): boolean
	if memoryOnlyMode then return true end
	local token = sessionTokens[userId]
	if not token then return true end
	if storeUnavailable or not store then return false end
	local ok = pcall(function()
		(store :: GlobalDataStore):UpdateAsync(makeKey(userId), function(currentValue)
			if typeof(currentValue) ~= "table" then return currentValue end
			local lock = currentValue[SESSION_LOCK_FIELD]
			if typeof(lock) == "table" and lock.token == token and lock.jobId == sessionIdentity then
				local nextValue = table.clone(currentValue)
				nextValue[SESSION_LOCK_FIELD] = nil
				return nextValue
			end
			return currentValue
		end)
	end)
	if ok then sessionTokens[userId] = nil end
	return ok
end

function DataStorePersistenceService.RenewPlayerSession(userId: number): boolean
	if memoryOnlyMode then return true end
	local token = sessionTokens[userId]
	if not token then return false end
	if storeUnavailable or not store then return false end
	local renewed = false
	local ok = pcall(function()
		(store :: GlobalDataStore):UpdateAsync(makeKey(userId), function(currentValue)
			if typeof(currentValue) ~= "table" then return nil end
			local lock = currentValue[SESSION_LOCK_FIELD]
			if typeof(lock) ~= "table" or lock.token ~= token or lock.jobId ~= sessionIdentity then return nil end
			local nextValue = table.clone(currentValue)
			nextValue[SESSION_LOCK_FIELD] = {
				jobId = sessionIdentity,
				token = token,
				expiresAt = os.time() + SESSION_LOCK_SECONDS,
			}
			renewed = true
			return nextValue
		end)
	end)
	return ok and renewed
end

function DataStorePersistenceService.Init(callbacks: PersistenceCallbacks)
	if RunService:IsStudio() and game.GameId == 0 then
		enableMemoryOnlyMode()
	else
		local ok, result = pcall(function()
			return DataStoreService:GetDataStore(STORE_NAME)
		end)
		if ok and result then
			store = result
		else
			local errText = tostring(result)
			if isStudioApiDisabledError(errText) then
				enableMemoryOnlyMode()
			else
				warn("[DataStorePersistence] GetDataStore failed: " .. errText)
				storeUnavailable = true
			end
		end
	end

	if autosaveThread then
		pcall(task.cancel, autosaveThread)
	end
	autosaveThread = task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL_SECONDS)
			if not memoryOnlyMode then
				local active = callbacks.getActivePlayers()
				for _, player in ipairs(active) do
					if player.Parent then
						if not DataStorePersistenceService.RenewPlayerSession(player.UserId) then
							callbacks.onSessionLost(player)
						end
						task.spawn(function()
							callbacks.flushPlayer(player, false)
						end)
						task.wait(0.15)
					end
				end
			end
		end
	end)

	if not bindToCloseBound then
		bindToCloseBound = true
		game:BindToClose(function()
			if memoryOnlyMode then
				return
			end

			local active = callbacks.getActivePlayers()
			if #active == 0 then
				return
			end

			local remaining = 0
			for _, player in ipairs(active) do
				remaining += 1
				task.spawn(function()
					pcall(callbacks.flushPlayer, player, true)
					pcall(DataStorePersistenceService.ReleasePlayerSession, player.UserId)
					remaining -= 1
				end)
			end

			local timeout = if RunService:IsStudio()
				then BIND_TO_CLOSE_TIMEOUT_STUDIO
				else BIND_TO_CLOSE_TIMEOUT_LIVE
			local started = os.clock()
			while remaining > 0 and os.clock() - started < timeout do
				task.wait(0.1)
			end
		end)
	end
end

return DataStorePersistenceService
