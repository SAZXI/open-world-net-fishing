--!strict
--[[
	Server-authoritative Day/Night clock anchor, Tide cycle, Weather rotation,
	fishing modifier getters, WorldStateChanged broadcasts, and Studio debug commands.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local WorldEnvironmentConfig = require(Shared:WaitForChild("WorldEnvironmentConfig"))

export type WorldRemotes = {
	RequestWorldState: RemoteEvent,
	WorldStateChanged: RemoteEvent,
}

local WorldEnvironmentService = {}

local rng = Random.new()
local remotes: WorldRemotes? = nil

local clockAnchorTime = 0
local clockAnchorHour = WorldEnvironmentConfig.DEFAULT_START_CLOCK_TIME
local tideAnchorTime = 0
local tideAnchorPhase = WorldEnvironmentConfig.DEFAULT_START_TIDE_PHASE
local currentWeather: WorldEnvironmentConfig.WeatherId = "Clear"
local currentHasMist = false
local weatherEndsAt = 0

local lastBroadcastTimePhase: WorldEnvironmentConfig.TimePhaseId = "Day"
local lastBroadcastTide: WorldEnvironmentConfig.TideId = "High"
local lastRequestAt: { [Player]: number } = {}
local playerConnections: { [Player]: { RBXScriptConnection } } = {}
local globalConnections: { RBXScriptConnection } = {}
local loopThread: thread? = nil

local TIME_ALIASES: { [string]: WorldEnvironmentConfig.TimePhaseId } = {
	dawn = "Dawn",
	day = "Day",
	dusk = "Dusk",
	night = "Night",
}

local WEATHER_ALIASES: { [string]: WorldEnvironmentConfig.WeatherId } = {
	clear = "Clear",
	breezy = "Breezy",
	wind = "Breezy",
	windy = "Breezy",
	sunshower = "LightRain",
	lightrain = "LightRain",
	rain = "Rain",
	misty = "Misty",
	fog = "Misty",
	mist = "Misty",
	squall = "Squall",
	storm = "Squall",
}

local MIST_ALIASES: { [string]: boolean } = {
	on = true,
	["true"] = true,
	yes = true,
	["1"] = true,
	off = false,
	["false"] = false,
	no = false,
	["0"] = false,
}

local TIDE_ALIASES: { [string]: WorldEnvironmentConfig.TideId } = {
	low = "Low",
	mid = "Mid",
	high = "High",
}

local function getCurrentClockTime(now: number): number
	local elapsed = math.max(0, now - clockAnchorTime)
	return (clockAnchorHour + elapsed * (24 / WorldEnvironmentConfig.DAY_LENGTH_SECONDS)) % 24
end

local function getCurrentTidePhase(now: number): number
	local elapsed = math.max(0, now - tideAnchorTime)
	return (tideAnchorPhase + elapsed / WorldEnvironmentConfig.TIDE_CYCLE_SECONDS) % 1
end

local function pickWeightedWeather(): WorldEnvironmentConfig.WeatherId
	local totalWeight = 0
	for _, spec in ipairs(WorldEnvironmentConfig.WEATHER_LIST) do
		totalWeight += spec.Weight
	end

	if totalWeight <= 0 then
		return "Clear"
	end

	local roll = rng:NextNumber(0, totalWeight)
	local running = 0
	for _, spec in ipairs(WorldEnvironmentConfig.WEATHER_LIST) do
		running += spec.Weight
		if roll <= running then
			return spec.Id
		end
	end

	return WorldEnvironmentConfig.WEATHER_LIST[#WorldEnvironmentConfig.WEATHER_LIST].Id
end

local function pickWeatherDurationSeconds(weatherId: WorldEnvironmentConfig.WeatherId): number
	if weatherId == "Squall" then
		return rng:NextInteger(
			WorldEnvironmentConfig.SQUALL_MIN_SECONDS,
			WorldEnvironmentConfig.SQUALL_MAX_SECONDS
		)
	end
	return rng:NextInteger(
		WorldEnvironmentConfig.WEATHER_MIN_SECONDS,
		WorldEnvironmentConfig.WEATHER_MAX_SECONDS
	)
end

local function rollMistForPhase(timePhase: WorldEnvironmentConfig.TimePhaseId): boolean
	local chance = WorldEnvironmentConfig.MIST_MODIFIER.RollChanceByPhase[timePhase] or 0.20
	return rng:NextNumber() < chance
end

local function rollNextWeather(now: number)
	currentWeather = pickWeightedWeather()
	local timePhase = WorldEnvironmentConfig.GetTimePhase(getCurrentClockTime(now))
	currentHasMist = rollMistForPhase(timePhase)
	weatherEndsAt = now + pickWeatherDurationSeconds(currentWeather)
end

local function buildSnapshotAt(now: number): WorldEnvironmentConfig.WorldStatePayload
	local clockTime = getCurrentClockTime(now)
	local tidePhase = getCurrentTidePhase(now)
	local timePhase = WorldEnvironmentConfig.GetTimePhase(clockTime)
	local tide = WorldEnvironmentConfig.GetTideFromPhase(tidePhase)

	return {
		serverTime = now,
		clockTime = clockTime,
		dayLengthSeconds = WorldEnvironmentConfig.DAY_LENGTH_SECONDS,
		timePhase = timePhase,
		tide = tide,
		tidePhase = tidePhase,
		weather = currentWeather,
		hasMist = currentHasMist,
		weatherEndsAt = weatherEndsAt,
	}
end

local function broadcastWorldState(now: number?)
	local activeRemotes = remotes
	if not activeRemotes then
		return
	end
	local snapshot = buildSnapshotAt(now or workspace:GetServerTimeNow())
	lastBroadcastTimePhase = snapshot.timePhase
	lastBroadcastTide = snapshot.tide
	activeRemotes.WorldStateChanged:FireAllClients(snapshot)
end

function WorldEnvironmentService.GetSnapshot(): WorldEnvironmentConfig.WorldStatePayload
	return buildSnapshotAt(workspace:GetServerTimeNow())
end

function WorldEnvironmentService.GetFishingModifiers(): (number, { [string]: number })
	local now = workspace:GetServerTimeNow()
	local tide = WorldEnvironmentConfig.GetTideFromPhase(getCurrentTidePhase(now))
	local mods = WorldEnvironmentConfig.CombineFishingModifiers(tide, currentWeather, currentHasMist)
	return mods.bonusLuck, mods.mutationWeightMults
end

function WorldEnvironmentService.GetFishingContext(): (
	number,
	{ [string]: number },
	WorldEnvironmentConfig.TimePhaseId,
	WorldEnvironmentConfig.TideId,
	WorldEnvironmentConfig.WeatherId,
	boolean
)
	local now = workspace:GetServerTimeNow()
	local clockTime = getCurrentClockTime(now)
	local timePhase = WorldEnvironmentConfig.GetTimePhase(clockTime)
	local tide = WorldEnvironmentConfig.GetTideFromPhase(getCurrentTidePhase(now))
	local mods = WorldEnvironmentConfig.CombineFishingModifiers(tide, currentWeather, currentHasMist)
	return mods.bonusLuck, mods.mutationWeightMults, timePhase, tide, currentWeather, currentHasMist
end

function WorldEnvironmentService.SetTimePhase(phaseInput: string): boolean
	if typeof(phaseInput) ~= "string" then
		return false
	end
	local key = string.lower(string.gsub(phaseInput, "%s+", ""))
	local phase = TIME_ALIASES[key]
	if not phase then
		return false
	end

	local spec = WorldEnvironmentConfig.TIME_PHASES[phase]
	local now = workspace:GetServerTimeNow()
	clockAnchorTime = now
	clockAnchorHour = spec.DebugClockTime
	broadcastWorldState(now)
	return true
end

function WorldEnvironmentService.SetWeather(weatherInput: string): boolean
	if typeof(weatherInput) ~= "string" then
		return false
	end
	local key = string.lower(string.gsub(weatherInput, "%s+", ""))
	local weatherId = WEATHER_ALIASES[key]
	if not weatherId then
		return false
	end

	local now = workspace:GetServerTimeNow()
	if weatherId == "Misty" then
		currentWeather = "Clear"
		currentHasMist = true
	else
		currentWeather = weatherId
	end
	weatherEndsAt = now + pickWeatherDurationSeconds(currentWeather)
	broadcastWorldState(now)
	return true
end

function WorldEnvironmentService.SetMist(mistInput: string | boolean): boolean
	local enabled: boolean? = nil
	if typeof(mistInput) == "boolean" then
		enabled = mistInput
	elseif typeof(mistInput) == "string" then
		local key = string.lower(string.gsub(mistInput, "%s+", ""))
		enabled = MIST_ALIASES[key]
	end
	if enabled == nil then
		return false
	end

	currentHasMist = enabled
	broadcastWorldState(workspace:GetServerTimeNow())
	return true
end

function WorldEnvironmentService.SetTide(tideInput: string): boolean
	if typeof(tideInput) ~= "string" then
		return false
	end
	local key = string.lower(string.gsub(tideInput, "%s+", ""))
	local tideId = TIDE_ALIASES[key]
	if not tideId then
		return false
	end

	local spec = WorldEnvironmentConfig.TIDES[tideId]
	local now = workspace:GetServerTimeNow()
	tideAnchorTime = now
	tideAnchorPhase = spec.DebugPhase
	broadcastWorldState(now)
	return true
end

local function handleStudioChatCommand(message: string)
	local trimmed = string.match(message, "^%s*(.-)%s*$") or ""
	if trimmed == "" then
		return
	end

	local cmd, arg = string.match(trimmed, "^/(%S+)%s+(%S+)")
	if not cmd or not arg then
		return
	end

	local lowerCmd = string.lower(cmd)
	if lowerCmd == "time" then
		WorldEnvironmentService.SetTimePhase(arg)
	elseif lowerCmd == "weather" then
		WorldEnvironmentService.SetWeather(arg)
	elseif lowerCmd == "mist" or lowerCmd == "fog" then
		WorldEnvironmentService.SetMist(arg)
	elseif lowerCmd == "tide" then
		WorldEnvironmentService.SetTide(arg)
	end
end

local function setupPlayer(player: Player)
	local existingConns = playerConnections[player]
	if existingConns then
		for _, conn in ipairs(existingConns) do
			conn:Disconnect()
		end
	end
	local conns: { RBXScriptConnection } = {}
	playerConnections[player] = conns

	if RunService:IsStudio() then
		table.insert(
			conns,
			player.Chatted:Connect(function(msg: string)
				handleStudioChatCommand(msg)
			end)
		)
	end

	local activeRemotes = remotes
	if activeRemotes then
		activeRemotes.WorldStateChanged:FireClient(player, WorldEnvironmentService.GetSnapshot())
	end
end

local function cleanupPlayer(player: Player)
	lastRequestAt[player] = nil
	local conns = playerConnections[player]
	if conns then
		for _, conn in ipairs(conns) do
			conn:Disconnect()
		end
		playerConnections[player] = nil
	end
end

local function setupStudioDebugHook()
	if not RunService:IsStudio() then
		return
	end

	local existing = ServerStorage:FindFirstChild("WorldEnvironmentDebug")
	local debugFn: BindableFunction
	if existing and existing:IsA("BindableFunction") then
		debugFn = existing
	else
		if existing then
			existing:Destroy()
		end
		debugFn = Instance.new("BindableFunction")
		debugFn.Name = "WorldEnvironmentDebug"
		debugFn.Parent = ServerStorage
	end

	debugFn.OnInvoke = function(action: string, arg: any): any
		if action == "GetSnapshot" then
			return WorldEnvironmentService.GetSnapshot()
		elseif action == "SetTimePhase" then
			return WorldEnvironmentService.SetTimePhase(tostring(arg))
		elseif action == "SetWeather" then
			return WorldEnvironmentService.SetWeather(tostring(arg))
		elseif action == "SetMist" then
			if typeof(arg) == "boolean" then
				return WorldEnvironmentService.SetMist(arg)
			end
			return WorldEnvironmentService.SetMist(tostring(arg))
		elseif action == "SetTide" then
			return WorldEnvironmentService.SetTide(tostring(arg))
		elseif action == "GetFishingModifiers" then
			local bonusLuck, mults = WorldEnvironmentService.GetFishingModifiers()
			return {
				bonusLuck = bonusLuck,
				mutationWeightMults = mults,
			}
		end
		return nil
	end
end

local function runEnvironmentLoop()
	while true do
		task.wait(1.0)
		local now = workspace:GetServerTimeNow()
		local clockTime = getCurrentClockTime(now)
		local tidePhase = getCurrentTidePhase(now)
		local timePhase = WorldEnvironmentConfig.GetTimePhase(clockTime)
		local tide = WorldEnvironmentConfig.GetTideFromPhase(tidePhase)

		local changed = false
		if timePhase ~= lastBroadcastTimePhase or tide ~= lastBroadcastTide then
			changed = true
		end
		if now >= weatherEndsAt then
			rollNextWeather(now)
			changed = true
		end

		if changed then
			broadcastWorldState(now)
		end
	end
end

function WorldEnvironmentService.Init(worldRemotes: WorldRemotes)
	remotes = worldRemotes

	for _, conn in ipairs(globalConnections) do
		conn:Disconnect()
	end
	table.clear(globalConnections)

	local now = workspace:GetServerTimeNow()
	clockAnchorTime = now
	clockAnchorHour = WorldEnvironmentConfig.DEFAULT_START_CLOCK_TIME
	tideAnchorTime = now
	tideAnchorPhase = WorldEnvironmentConfig.DEFAULT_START_TIDE_PHASE
	currentWeather = "Clear"
	currentHasMist = false
	weatherEndsAt = now + rng:NextInteger(
		WorldEnvironmentConfig.WEATHER_MIN_SECONDS,
		WorldEnvironmentConfig.WEATHER_MAX_SECONDS
	)
	lastBroadcastTimePhase = WorldEnvironmentConfig.GetTimePhase(clockAnchorHour)
	lastBroadcastTide = WorldEnvironmentConfig.GetTideFromPhase(tideAnchorPhase)

	setupStudioDebugHook()

	table.insert(
		globalConnections,
		worldRemotes.RequestWorldState.OnServerEvent:Connect(function(player: Player)
			local clockNow = os.clock()
			local last = lastRequestAt[player]
			if last and clockNow - last < WorldEnvironmentConfig.REQUEST_DEBOUNCE_SECONDS then
				return
			end
			lastRequestAt[player] = clockNow
			worldRemotes.WorldStateChanged:FireClient(player, WorldEnvironmentService.GetSnapshot())
		end)
	)

	table.insert(globalConnections, Players.PlayerAdded:Connect(setupPlayer))
	table.insert(globalConnections, Players.PlayerRemoving:Connect(cleanupPlayer))

	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end

	if loopThread then
		pcall(task.cancel, loopThread)
	end
	loopThread = task.spawn(runEnvironmentLoop)
end

return WorldEnvironmentService
