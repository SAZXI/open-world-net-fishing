--!strict
-- Studio prototype renderer. Only exact hero templates are eligible for display.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CastingConstants = require(Shared:WaitForChild("CastingConstants"))
local VisibleFish = require(Shared:WaitForChild("VisibleFishPrototype"))
local Rig = require(script.Parent:WaitForChild("FishVisualRigUtil"))
local FishCatchAnimation = require(script.Parent:WaitForChild("FishCatchAnimation"))
local SurfaceSampling = require(script.Parent:WaitForChild("FishSurfaceSampling"))
local BedClearance = require(script.Parent:WaitForChild("FishBedClearance"))

type Record = {
	id: string,
	fishId: string,
	startPos: Vector3,
	endPos: Vector3,
	moveStartTime: number,
	moveDuration: number,
	yaw: number,
	phaseSeed: number,
	surfaceHeight: number,
	nextWaveSampleAt: number,
	bedCache: BedClearance.Cache,
	handle: Rig.RiggedFishHandle?,
}

local Controller = {}
local records: { [string]: Record } = {}
local pools: { [string]: { Rig.RiggedFishHandle } } = {}
local created = 0
local folder: Folder
local parked: Folder

local function release(record: Record)
	local handle = record.handle
	if not handle then return end
	record.handle = nil
	CollectionService:RemoveTag(handle.model, CastingConstants.FISH_SHADOW_TAG)
	handle.model:SetAttribute("ShadowId", nil)
	handle.model:SetAttribute("FishId", nil)
	handle.model:SetAttribute("Stock", nil)
	handle.model.Parent = parked
	local pool = pools[record.fishId]
	if not pool then
		pool = {}
		pools[record.fishId] = pool
	end
	table.insert(pool, handle)
end

local function remove(id: string)
	local record = records[id]
	if record then
		release(record)
		records[id] = nil
	end
end

local function upsert(data: any)
	if typeof(data) ~= "table" or typeof(data.shadowId) ~= "string"
		or typeof(data.fishId) ~= "string" or not table.find(VisibleFish.SpeciesIds, data.fishId)
		or typeof(data.startPos) ~= "Vector3"
		or typeof(data.endPos) ~= "Vector3" then return end
	local existing = records[data.shadowId]
	if existing then
		existing.startPos, existing.endPos = data.startPos, data.endPos
		existing.moveStartTime = data.moveStartTime
		existing.moveDuration = data.moveDuration
		return
	end
	-- Server caps records; bound local state as well.
	local count = 0
	for _ in pairs(records) do count += 1 end
	if count >= VisibleFish.MaxRecords then return end
	records[data.shadowId] = {
		id = data.shadowId, fishId = data.fishId,
		startPos = data.startPos, endPos = data.endPos,
		moveStartTime = if typeof(data.moveStartTime) == "number" then data.moveStartTime else 0,
		moveDuration = if typeof(data.moveDuration) == "number" then data.moveDuration else 0,
		yaw = 0, phaseSeed = math.random() * 100, surfaceHeight = 0, nextWaveSampleAt = 0, handle = nil,
		bedCache = BedClearance.NewCache(),
	}
end

local function position(record: Record, now: number): Vector3
	if record.moveDuration <= 0 then return record.startPos end
	local t = math.clamp((now - record.moveStartTime) / record.moveDuration, 0, 1)
	return record.startPos:Lerp(record.endPos, 0.5 - 0.5 * math.cos(t * math.pi))
end

local function acquire(record: Record)
	local pool = pools[record.fishId]
	local handle = if pool then table.remove(pool) else nil
	-- A parked model of another species can be replaced within the global cap.
	if not handle and created >= VisibleFish.MaxClientVisuals then
		for _, otherPool in pairs(pools) do
			local spare = table.remove(otherPool)
			if spare then
				Rig.DestroyHandle(spare)
				created -= 1
				break
			end
		end
	end
	if not handle and created < VisibleFish.MaxClientVisuals then
		handle = Rig.CloneHeroFish(record.fishId, 1, folder, record.id, false)
		if handle then created += 1 end
	end
	if not handle then return end
	record.handle = handle
	handle.model.Name = record.id
	handle.model:SetAttribute("ShadowId", record.id)
	handle.model:SetAttribute("FishId", record.fishId)
	handle.model:SetAttribute("Stock", 1)
	handle.model:SetAttribute("IsTrophy", false)
	handle.model.Parent = folder
	if handle.swimTrack and not handle.swimTrack.IsPlaying then
		handle.swimTrack:Play(0.1)
	end
	CollectionService:AddTag(handle.model, CastingConstants.FISH_SHADOW_TAG)
end

function Controller.Init(remotes: {
	RequestShadowSnapshot: RemoteEvent, ShadowSnapshot: RemoteEvent,
	ShadowSpawned: RemoteEvent, ShadowUpdated: RemoteEvent, ShadowDespawned: RemoteEvent,
	HotspotSpawned: RemoteEvent, HotspotDespawned: RemoteEvent,
})
	folder = Instance.new("Folder")
	folder.Name = "VisibleFishPrototypeVisuals"
	folder.Parent = workspace
	parked = Instance.new("Folder")
	parked.Name = "VisibleFishPrototypePool"
	parked.Parent = ReplicatedStorage

	remotes.ShadowSnapshot.OnClientEvent:Connect(function(payload: any)
		if typeof(payload) ~= "table" or typeof(payload.shadows) ~= "table" then return end
		local seen: { [string]: boolean } = {}
		for _, data in ipairs(payload.shadows) do
			if typeof(data) == "table" and typeof(data.shadowId) == "string" then
				seen[data.shadowId] = true
			end
		end
		for id in pairs(records) do if not seen[id] then remove(id) end end
		for _, data in ipairs(payload.shadows) do upsert(data) end
	end)
	remotes.ShadowSpawned.OnClientEvent:Connect(upsert)
	remotes.ShadowDespawned.OnClientEvent:Connect(function(data: any)
		if typeof(data) == "table" and typeof(data.shadowId) == "string" then
			if data.reason == "Depleted" then FishCatchAnimation.PlayPayload(data) end
			remove(data.shadowId)
		end
	end)
	remotes.ShadowUpdated.OnClientEvent:Connect(function(data: any)
		if typeof(data) ~= "table" or typeof(data.shadowId) ~= "string" then return end
		local record = records[data.shadowId]
		if not record then return end
		if typeof(data.startPos) == "Vector3" then record.startPos = data.startPos end
		if typeof(data.endPos) == "Vector3" then record.endPos = data.endPos end
		if typeof(data.moveStartTime) == "number" then record.moveStartTime = data.moveStartTime end
		if typeof(data.moveDuration) == "number" then record.moveDuration = data.moveDuration end
	end)

	local nextRefresh = 0
	local nextTierCheck = 0
	local nextVisualUpdateAt = 0
	local lowWaveSampling = false
	RunService.RenderStepped:Connect(function()
		local now = workspace:GetServerTimeNow()
		local clockNow = os.clock()
		if clockNow >= nextTierCheck then
			nextTierCheck = clockNow + 0.5
			lowWaveSampling = SurfaceSampling.IsLow()
		end
		local interval = if lowWaveSampling then 1 / 15 else 1 / 30
		if clockNow < nextVisualUpdateAt then return end
		nextVisualUpdateAt = math.max(nextVisualUpdateAt + interval, clockNow)
		if now >= nextRefresh then
			nextRefresh = now + 0.3
			local character = Players.LocalPlayer.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local origin = if root and root:IsA("BasePart") then root.Position else nil
			for _, record in pairs(records) do
				if not origin or (position(record, now) - origin).Magnitude > VisibleFish.VisualRange then
					release(record)
				elseif not record.handle then
					acquire(record)
				end
			end
		end
		for _, record in pairs(records) do
			local handle = record.handle
			if handle then
				local pos = position(record, now)
				local surfaceHeight = SurfaceSampling.Sample(record, pos, now, clockNow, lowWaveSampling)
				local dir = record.endPos - record.startPos
				if Vector3.new(dir.X, 0, dir.Z).Magnitude > 0.001 then
					record.yaw = math.atan2(-dir.X, -dir.Z)
				end
				local surfaceY = 0.015 + surfaceHeight
				local y = BedClearance.CenterY(record.bedCache, pos, record.yaw, handle.rootPart.Size,
					surfaceY, surfaceY - handle.rootPart.Size.Y * 0.5, clockNow)
				Rig.SetTransparency(handle, if y then 0 else 1)
				if y then
					handle.rootPart.CFrame = Rig.ToMeshCFrame(CFrame.new(pos.X, y, pos.Z)
						* CFrame.Angles(0, record.yaw, 0))
				end
			end
		end
	end)
	remotes.RequestShadowSnapshot:FireServer()
end

return Controller
