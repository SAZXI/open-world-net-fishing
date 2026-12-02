--!strict
--[[
	DataStore persistence layer for PlayerProfile_v1:
	- pcall + 3-attempt retry backoff (0.5s, 1.5s, 3.0s)
	- Atomic UpdateAsync writes
	- 120s periodic autosave and game:BindToClose parallel flush
	- Graceful Memory-Only Studio Mode fallback when Studio API Services are disabled or unpublished
]]

local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

export type PersistenceCallbacks = {
	getActivePlayers: () -> { Player },
	flushPlayer: (Player, boolean) -> boolean,
}

local STORE_NAME = "PlayerProfile_v1"
local KEY_PREFIX = "Player_"
local RETRY_DELAYS = { 0.5, 1.5, 3.0 }
local AUTOSAVE_INTERVAL_SECONDS = 120
local BIND_TO_CLOSE_TIMEOUT_LIVE = 25
local BIND_TO_CLOSE_TIMEOUT_STUDIO = 3

local DataStorePersistenceService = {}
DataStorePersistenceService.CURRENT_SCHEMA_VERSION = 1

local store: GlobalDataStore? = nil
local memoryOnlyMode = false
local warnedMemoryOnly = false
local autosaveThread: thread? = nil
local bindToCloseBound = false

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
	if memoryOnlyMode or not store then
		return true, nil
	end

	local key = makeKey(userId)
	local lastErr = ""

	for attempt = 1, #RETRY_DELAYS do
		local ok, result = pcall(function()
			return (store :: GlobalDataStore):GetAsync(key)
		end)

		if ok then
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
	if memoryOnlyMode or not store then
		return true
	end

	local key = makeKey(userId)
	local lastErr = ""

	for attempt = 1, #RETRY_DELAYS do
		local ok, err = pcall(function()
			(store :: GlobalDataStore):UpdateAsync(key, function()
				return snapshot
			end)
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
				memoryOnlyMode = true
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
