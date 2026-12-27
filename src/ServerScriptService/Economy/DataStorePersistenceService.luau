--!strict
--[[
	DataStore persistence layer for PlayerProfile_v1:
	- pcall + 3-attempt retry backoff (0.5s, 1.5s, 3.0s)
	- UpdateAsync session leases and atomic writes
	- 60s lease renewal/autosave and game:BindToClose parallel flush
	- Graceful Memory-Only Studio Mode fallback when Studio API Services are disabled or unpublished
	- Production failures remain unavailable; memory-only mode is restricted to Studio development
	- Expiring cross-server session leases prevent stale profile writes
]]

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local ProfileSessionStore = require(script.Parent:WaitForChild("ProfileSessionStore"))
local ProfileFinalization = require(script.Parent:WaitForChild("ProfileFinalization"))

type ShutdownCallbacks = {
	getActivePlayers: () -> { Player },
	finalizePlayer: (Player, number) -> ProfileFinalization.Result,
}

export type PersistenceCallbacks = ShutdownCallbacks & {
	flushPlayer: (Player, boolean) -> boolean,
	isClosing: (Player) -> boolean,
	onSessionLost: (Player) -> (),
}

local STORE_NAME = "PlayerProfile_v1"
local KEY_PREFIX = "Player_"
local RETRY_DELAYS = { 0.5, 1.5, 3.0 }
local AUTOSAVE_INTERVAL_SECONDS = 60
local BIND_TO_CLOSE_TIMEOUT_LIVE = 25
local BIND_TO_CLOSE_TIMEOUT_STUDIO = 10
local SESSION_LOCK_SECONDS = 180

local DataStorePersistenceService = {}
DataStorePersistenceService.CURRENT_SCHEMA_VERSION = 1

local store: GlobalDataStore? = nil
local memoryOnlyMode = false
local storeUnavailable = false
local warnedMemoryOnly = false
local autosaveThread: thread? = nil
local bindToCloseBound = false
local sessionTokens: { [number]: string } = {}
local releasingUsers: { [number]: boolean } = {}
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
			return ProfileSessionStore.Acquire(
				store :: GlobalDataStore,
				key,
				sessionIdentity,
				token,
				os.time(),
				SESSION_LOCK_SECONDS
			)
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
			local wrote = ProfileSessionStore.Write(
				store :: GlobalDataStore,
				key,
				sessionIdentity,
				token,
				snapshot,
				os.time(),
				SESSION_LOCK_SECONDS
			)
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
	if releasingUsers[userId] then
		local started = os.clock()
		while releasingUsers[userId] and os.clock() - started < 10 do
			task.wait(0.05)
		end
		return sessionTokens[userId] == nil
	end
	local token = sessionTokens[userId]
	if not token then return true end
	if storeUnavailable or not store then return false end
	releasingUsers[userId] = true
	local ok, released = pcall(function()
		return ProfileSessionStore.Release(store :: GlobalDataStore, makeKey(userId), sessionIdentity, token)
	end)
	if ok and released == true then sessionTokens[userId] = nil end
	releasingUsers[userId] = false
	return ok and released == true
end

function DataStorePersistenceService.RenewPlayerSession(userId: number): boolean
	if memoryOnlyMode then return true end
	local token = sessionTokens[userId]
	if not token or storeUnavailable or not store then return false end
	local ok, renewed = pcall(function()
		return ProfileSessionStore.Renew(
			store :: GlobalDataStore,
			makeKey(userId),
			sessionIdentity,
			token,
			os.time(),
			SESSION_LOCK_SECONDS
		)
	end)
	return ok and renewed == true
end

function DataStorePersistenceService.GetFinalizationDeadline(timeoutOverride: number?): number
	local timeout = timeoutOverride or (if RunService:IsStudio() then BIND_TO_CLOSE_TIMEOUT_STUDIO else BIND_TO_CLOSE_TIMEOUT_LIVE)
	return os.clock() + timeout
end

function DataStorePersistenceService.RunShutdownFlush(
	callbacks: ShutdownCallbacks,
	timeoutOverride: number?
): { active: number, flushCallsSucceeded: number, releaseCallsSucceeded: number, remaining: number }
	local started = os.clock()
	local deadline = DataStorePersistenceService.GetFinalizationDeadline(timeoutOverride)

	local active = callbacks.getActivePlayers()
	if #active == 0 then
		if RunService:IsStudio() then
			print("[DataStorePersistence][Studio] BindToClose active=0 (already cleaned up)")
		end
		return { active = 0, flushCallsSucceeded = 0, releaseCallsSucceeded = 0, remaining = 0 }
	end

	local remaining = 0
	local flushCallsSucceeded = 0
	local releaseCallsSucceeded = 0
	for _, player in ipairs(active) do
		remaining += 1
		task.spawn(function()
			local ok, result = pcall(callbacks.finalizePlayer, player, deadline)
			if ok and result.saved then
				flushCallsSucceeded += 1
				if result.released then
					releaseCallsSucceeded += 1
				end
			else
				warn(string.format(
					"[DataStorePersistence] Shutdown flush failed for %d; retaining the session lease until it expires",
					player.UserId
				))
			end
			remaining -= 1
		end)
	end

	while remaining > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
	if RunService:IsStudio() then
		print(string.format(
			"[DataStorePersistence][Studio] BindToClose finished (active=%d, flushCallsSucceeded=%d, releaseCallsSucceeded=%d, remaining=%d, %.2fs)",
			#active,
			flushCallsSucceeded,
			releaseCallsSucceeded,
			remaining,
			os.clock() - started
		))
	end
	return {
		active = #active,
		flushCallsSucceeded = flushCallsSucceeded,
		releaseCallsSucceeded = releaseCallsSucceeded,
		remaining = remaining,
	}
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
					if player.Parent and not callbacks.isClosing(player) then
						if not DataStorePersistenceService.RenewPlayerSession(player.UserId) and not callbacks.isClosing(player) then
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
			DataStorePersistenceService.RunShutdownFlush(callbacks)
		end)
	end
end

return DataStorePersistenceService
