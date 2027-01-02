--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WaveMath = require(Shared:WaitForChild("OceanWaveMath"))
local World = script.Parent.Parent:WaitForChild("World")
local Waves = require(World:WaitForChild("OceanWaveVisualController"))

local NetWaterSurface = {}

-- Cast targets may be fish positions below the water. Resolve the slab once,
-- then use the same wave height as the ocean surface accents.
function NetWaterSurface.BaseHeight(position: Vector3): number
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclude: { Instance } = {}
	for _, name in { "NetCastingVisuals", "FishShadows", "ActiveBoats" } do
		local folder = workspace:FindFirstChild(name)
		if folder then table.insert(exclude, folder) end
	end
	for _, player in Players:GetPlayers() do
		if player.Character then table.insert(exclude, player.Character) end
	end
	params.FilterDescendantsInstances = exclude
	local hit = workspace:Raycast(Vector3.new(position.X, math.max(30, position.Y + 10), position.Z),
		Vector3.new(0, -100, 0), params)
	if hit and (hit.Material == Enum.Material.Water or string.lower(hit.Instance.Name) == "water"
		or CollectionService:HasTag(hit.Instance, "Water")) then
		return hit.Position.Y
	end
	return if position.Y > 2 then position.Y else 0
end

function NetWaterSurface.Height(x: number, z: number, baseHeight: number, time: number, amplitude: number): number
	-- The ocean's authored wave field is centered at Y=0.
	if math.abs(baseHeight) > 2 then return baseHeight end
	if amplitude <= 1e-6 then return baseHeight end
	local spatialScale = WaveMath.GetSpatialScale(x, z)
	local effAmp = WaveMath.GetEffectiveAmplitude(amplitude, spatialScale, time)
	return baseHeight + WaveMath.SampleHeight(x, z, time, effAmp, spatialScale)
		+ WaveMath.GetCoveDepression(x, z)
end

function NetWaterSurface.Point(position: Vector3, baseHeight: number): Vector3
	if math.abs(baseHeight) > 2 then
		return Vector3.new(position.X, baseHeight, position.Z)
	end
	local time = workspace:GetServerTimeNow()
	local y = baseHeight + Waves.SampleSurfaceHeight(position.X, position.Z, time)
	return Vector3.new(position.X, y, position.Z)
end

return table.freeze(NetWaterSurface)
