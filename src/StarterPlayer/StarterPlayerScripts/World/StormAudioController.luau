--!strict
-- Local Storm Surge ambience. Catch confirmations take priority over both beds.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Controller = {}
local random = Random.new()
local active = false
local initialized = false
local duckUntil = 0
local nextThunder = math.huge
local mix = 0
local duck = 1
local rain: AudioPlayer? = nil
local thunder: AudioPlayer? = nil
local root: Folder? = nil
local update: RBXScriptConnection? = nil

function Controller.DuckForCatch()
	duckUntil = os.clock() + 1.25
	-- Clear room before the catch transient starts, including on the same frame.
	duck = 0.18
	if rain then rain.Volume = 0.16 * mix * duck end
	if thunder then thunder.Volume = 0.19 * mix * duck end
end

function Controller.SetActive(value: boolean)
	if active == value then return end
	active = value
	nextThunder = if value then os.clock() + random:NextNumber(3, 6) else math.huge
	if not value and thunder then thunder:Stop() end
end

function Controller.Init()
	if initialized then return end
	initialized = true
	local folder = Instance.new("Folder")
	folder.Name = "FishnettStormAudio"
	folder.Parent = SoundService
	root = folder
	local output = Instance.new("AudioDeviceOutput")
	output.Player = Players.LocalPlayer
	output.Parent = folder
	local function makePlayer(name: string, asset: string, looping: boolean): AudioPlayer
		local player = Instance.new("AudioPlayer")
		player.Name = name
		player.AutoLoad = true
		player.Asset = asset
		player.Looping = looping
		player.Volume = 0
		player.Parent = folder
		local wire = Instance.new("Wire")
		wire.SourceInstance = player
		wire.TargetInstance = output
		wire.Parent = folder
		return player
	end
	-- Public Creator Store effects. Availability is checked by the player at runtime.
	rain = makePlayer("SurgeRain", "rbxassetid://1516791621", true)
	thunder = makePlayer("DistantThunder", "rbxassetid://4961240438", false)
	thunder.PlaybackSpeed = 0.88
	update = RunService.Heartbeat:Connect(function(dt)
		local rainPlayer, thunderPlayer = rain, thunder
		if not rainPlayer or not thunderPlayer then return end
		local now = os.clock()
		mix = math.clamp(mix + (if active then dt / 1.5 else -dt / 0.65), 0, 1)
		local targetDuck = if now < duckUntil then 0.18 else 1
		local speed = if targetDuck < duck then dt / 0.06 else dt / 0.65
		duck += (targetDuck - duck) * math.min(1, speed)
		rainPlayer.Volume = 0.16 * mix * duck
		thunderPlayer.Volume = 0.19 * mix * duck
		if mix > 0 and not rainPlayer.IsPlaying then rainPlayer:Play() end
		if mix == 0 and rainPlayer.IsPlaying then rainPlayer:Stop() end
		if active and now >= nextThunder then
			-- Skip a rumble during a catch. Never queue or overlap thunder.
			if now >= duckUntil and not thunderPlayer.IsPlaying then thunderPlayer:Play() end
			nextThunder = now + random:NextNumber(12, 22)
		end
	end)
end

function Controller.Destroy()
	if update then update:Disconnect(); update = nil end
	if root then root:Destroy(); root = nil end
	rain, thunder = nil, nil
	active, initialized, mix, duck = false, false, 0, 1
	nextThunder, duckUntil = math.huge, 0
end

return Controller
