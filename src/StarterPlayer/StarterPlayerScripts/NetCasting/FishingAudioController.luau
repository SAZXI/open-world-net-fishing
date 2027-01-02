--!strict
-- Private presentation only. Missing assets never gate fishing.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FishingAudioConfig"))
type CueName = Config.CueName
local Controller = {}
local folder: Folder? = nil
local output: AudioDeviceOutput? = nil
local players: { [CueName]: AudioPlayer } = {}
local lastPlayed: { [CueName]: number } = {}

function Controller.Play(cue: CueName)
	if not Config.Enabled then return end
	local spec = Config.Cues[cue]
	if not spec or not string.match(spec.assetId, "^rbxassetid://[1-9]%d*$") then return end
	local now = os.clock()
	if now - (lastPlayed[cue] or -math.huge) < spec.minInterval then return end
	pcall(function()
		if not folder then
			local root = Instance.new("Folder")
			root.Name = "FishnettFishingAudio"
			root.Parent = SoundService
			local device = Instance.new("AudioDeviceOutput")
			device.Player = Players.LocalPlayer
			device.Parent = root
			folder, output = root, device
		end
		local root = folder
		if not root or not output then return end
		local player = players[cue]
		if not player then
			player = Instance.new("AudioPlayer")
			player.Name = cue
			player.Asset = spec.assetId
			player.AutoLoad = true
			player.Looping = false
			player.Volume = spec.volume
			player.Parent = root
			local wire = Instance.new("Wire")
			wire.SourceInstance = player
			wire.TargetInstance = output
			wire.Parent = root
			players[cue] = player
		end
		lastPlayed[cue] = now
		if player.IsReady then
			player:Stop()
			player:Play()
		end
	end)
end

function Controller.Destroy()
	if folder then folder:Destroy(); folder = nil end
	output = nil
	table.clear(players)
	table.clear(lastPlayed)
end
return Controller
