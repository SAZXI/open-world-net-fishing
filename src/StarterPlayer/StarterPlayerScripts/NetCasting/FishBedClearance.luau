--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))

export type Cache = {
	nextSampleAt: number,
	position: Vector3?,
	yaw: number,
	floorY: number,
}

local cachedParams: RaycastParams? = nil
local paramsExpireAt = 0

local function getBedRaycastParams(now: number): RaycastParams
	if cachedParams and now < paramsExpireAt then
		return cachedParams
	end
	local excluded: { Instance } = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			table.insert(excluded, player.Character)
		end
	end
	for _, folderName in ipairs({
		"ActiveBoats",
		"FishShadows",
		"VisibleFishPrototypeVisuals",
		"NetCastingVisuals",
		"ClientOceanVisuals",
		"ShowcaseFishVisuals",
		"HeldFishVisuals",
	}) do
		local folder = workspace:FindFirstChild(folderName)
		if folder then
			table.insert(excluded, folder)
		end
	end
	local params = OceanWaterQuery.CreateParams(excluded)
	cachedParams = params
	paramsExpireAt = now + 1.0
	return params
end

local Clearance = {}

function Clearance.NewCache(): Cache
	return { nextSampleAt = 0, position = nil, yaw = 0, floorY = -160 }
end

-- Check the footprint as well as the center on sloping seabeds.
function Clearance.CenterY(cache: Cache, pos: Vector3, yaw: number, size: Vector3,
	surfaceY: number, desiredY: number, now: number): number?
	local previous = cache.position
	local turn = math.abs((yaw - cache.yaw + math.pi) % (2 * math.pi) - math.pi)
	if not previous or now >= cache.nextSampleAt
		or Vector2.new(pos.X - previous.X, pos.Z - previous.Z).Magnitude > 0.75 or turn > 0.2 then
		local params = getBedRaycastParams(now)
		local basis = CFrame.new(pos.X, 0, pos.Z) * CFrame.Angles(0, yaw, 0)
		local floorY = -160
		for _, offset in { Vector3.zero,
			Vector3.new(-size.X * 0.5, 0, -size.Z * 0.5),
			Vector3.new(size.X * 0.5, 0, -size.Z * 0.5),
			Vector3.new(-size.X * 0.5, 0, size.Z * 0.5),
			Vector3.new(size.X * 0.5, 0, size.Z * 0.5) } do
			local point = basis:PointToWorldSpace(offset)
			local hit = workspace:Raycast(Vector3.new(point.X, 80, point.Z), Vector3.new(0, -240, 0), params)
			if hit then floorY = math.max(floorY, hit.Position.Y) end
		end
		cache.position, cache.yaw, cache.floorY = pos, yaw, floorY
		cache.nextSampleAt = now + 0.18
	end
	-- Reserve room for pitch, banking and movement between samples.
	local halfHeight = size.Y * 0.5 + size.Z * 0.035
	local lowest = cache.floorY + halfHeight + 0.25
	local highest = surfaceY - halfHeight - 0.03
	if lowest > highest then return nil end
	return math.clamp(desiredY, lowest, highest)
end

return Clearance
