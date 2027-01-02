--!strict
-- Install together with the proposed zone map and matching world geometry.
local CollectionService = game:GetService("CollectionService")
local ZoneMapConfig = require(script.Parent:WaitForChild("ZoneMapConfig"))

local OceanWaterQuery = {}

function OceanWaterQuery.CreateParams(excluded: { Instance }): RaycastParams
	local filter = table.clone(excluded)
	for _, water in CollectionService:GetTagged("Water") do
		table.insert(filter, water)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = filter
	params.IgnoreWater = true
	params.RespectCanCollide = true
	return params
end

function OceanWaterQuery.IsOceanArea(x: number, z: number, margin: number?): boolean
	return ZoneMapConfig.IsWithinWorldBounds(x, z, margin)
		and not ZoneMapConfig.IsInsideLandCutout(x, z, margin)
end

function OceanWaterQuery.GetSurface(point: Vector3, params: RaycastParams): Vector3?
	if not OceanWaterQuery.IsOceanArea(point.X, point.Z) then return nil end
	local y = ZoneMapConfig.WATER_SURFACE_Y
	-- Collidable docks, coastal cliffs, and solid structures can occupy or overhang the ocean.
	local obstruction = workspace:Raycast(Vector3.new(point.X, y + 120, point.Z), Vector3.new(0, -120.25, 0), params)
	if obstruction then return nil end
	return Vector3.new(point.X, y, point.Z)
end

function OceanWaterQuery.IsClearWaterSegment(a: Vector3, b: Vector3, params: RaycastParams, clearance: number): boolean
	local delta = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
	local side = if delta.Magnitude > 0 then Vector3.new(-delta.Z, 0, delta.X).Unit * clearance else Vector3.zero
	local steps = math.max(1, math.ceil(delta.Magnitude / 10))
	for i = 0, steps do
		local p = a + delta * (i / steps)
		for _, offset in { Vector3.zero, side, -side } do
			if not OceanWaterQuery.GetSurface(p + offset, params) then return false end
		end
	end
	return true
end

return table.freeze(OceanWaterQuery)
