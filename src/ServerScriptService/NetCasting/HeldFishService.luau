--!strict
--[[
	Server-authoritative held-fish replication service.
	Validates player requests to hold or stow a fish in hand and replicates the
	active held fish to all clients (including late-joiners) via Player Attributes.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local FishConfig = require(Shared:WaitForChild("FishConfig"))

export type HeldFishRemotes = {
	SetHeldFish: RemoteEvent,
}

local DEBOUNCE_SECONDS = 0.20
local MAX_UID_LENGTH = 64

local validMutations: { [string]: boolean } = {}
for _, spec in ipairs(FishConfig.Mutations) do
	validMutations[spec.Id] = true
end

local HeldFishService = {}

local lastRequestAt: { [Player]: number } = {}
local charConns: { [Player]: { RBXScriptConnection } } = {}
local initialized = false

local function isFiniteNumber(v: any): boolean
	return typeof(v) == "number" and v == v and math.abs(v) < math.huge
end

function HeldFishService.ClearHeldFish(player: Player)
	player:SetAttribute("HeldFishUid", nil)
	player:SetAttribute("HeldFishId", nil)
	player:SetAttribute("HeldFishSizeTier", nil)
	player:SetAttribute("HeldFishWeight", nil)
	player:SetAttribute("HeldFishMutations", nil)
end

local function cleanupPlayer(player: Player)
	lastRequestAt[player] = nil
	local conns = charConns[player]
	if conns then
		for _, conn in ipairs(conns) do
			conn:Disconnect()
		end
		charConns[player] = nil
	end
end

local function bindCharacter(player: Player, character: Model)
	local conns = charConns[player]
	if not conns then
		conns = {}
		charConns[player] = conns
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		table.insert(
			conns,
			humanoid.Seated:Connect(function(active: boolean)
				if active then
					HeldFishService.ClearHeldFish(player)
				end
			end)
		)
		table.insert(
			conns,
			humanoid.Died:Connect(function()
				HeldFishService.ClearHeldFish(player)
			end)
		)
	end
end

local function setupPlayer(player: Player)
	cleanupPlayer(player)
	charConns[player] = {}
	table.insert(
		charConns[player],
		player.CharacterAdded:Connect(function(character: Model)
			HeldFishService.ClearHeldFish(player)
			bindCharacter(player, character)
		end)
	)
	table.insert(
		charConns[player],
		player.CharacterRemoving:Connect(function()
			HeldFishService.ClearHeldFish(player)
		end)
	)
	if player.Character then
		bindCharacter(player, player.Character)
	end
end

local function onSetHeldFish(player: Player, payload: any)
	local now = os.clock()
	local prev = lastRequestAt[player]
	if prev and (now - prev) < DEBOUNCE_SECONDS then
		return
	end
	lastRequestAt[player] = now

	if payload == nil then
		HeldFishService.ClearHeldFish(player)
		return
	end
	if typeof(payload) ~= "table" then
		return
	end

	local character = player.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart ~= nil then
		HeldFishService.ClearHeldFish(player)
		return
	end

	local rawFishId = payload.fishId
	if typeof(rawFishId) ~= "string" then
		return
	end
	local spec = FishConfig.Get(rawFishId)
	if not spec then
		return
	end

	local rawSizeTier = payload.sizeTier
	local sizeSpec = FishConfig.ResolveSizeTier(if typeof(rawSizeTier) == "string" then rawSizeTier else nil)

	local minWeight = spec.MinWeight * sizeSpec.WeightMultMin * 0.9
	local maxWeight = spec.MaxWeight * sizeSpec.WeightMultMax * 1.1
	local weight = if isFiniteNumber(payload.weight)
		then math.clamp(payload.weight, minWeight, maxWeight)
		else (spec.MinWeight + spec.MaxWeight) * 0.5 * ((sizeSpec.WeightMultMin + sizeSpec.WeightMultMax) * 0.5)
	weight = math.floor(weight * 100 + 0.5) / 100

	local mutList: { string } = {}
	if typeof(payload.mutations) == "table" then
		local seen: { [string]: boolean } = {}
		for _, rawMut in ipairs(payload.mutations) do
			if typeof(rawMut) == "string" and validMutations[rawMut] and not seen[rawMut] then
				seen[rawMut] = true
				table.insert(mutList, rawMut)
				if #mutList >= 2 then
					break
				end
			end
		end
	end

	local uid = if typeof(payload.uid) == "string" and #payload.uid > 0 and #payload.uid <= MAX_UID_LENGTH
		then payload.uid
		else spec.Id

	player:SetAttribute("HeldFishUid", uid)
	player:SetAttribute("HeldFishId", spec.Id)
	player:SetAttribute("HeldFishSizeTier", sizeSpec.Id)
	player:SetAttribute("HeldFishWeight", weight)
	player:SetAttribute("HeldFishMutations", table.concat(mutList, ","))
end

function HeldFishService.Init(remotes: HeldFishRemotes)
	if initialized then
		return
	end
	initialized = true

	remotes.SetHeldFish.OnServerEvent:Connect(onSetHeldFish)

	Players.PlayerAdded:Connect(setupPlayer)
	Players.PlayerRemoving:Connect(cleanupPlayer)
	for _, player in ipairs(Players:GetPlayers()) do
		setupPlayer(player)
	end
end

return HeldFishService
