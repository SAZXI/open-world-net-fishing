--!strict
-- Shared mapping for every cord endpoint and hub. Coincident rest points stay joined.
export type Shape = {
	scale: number,
	lag: number,
	sag: number,
	ripple: number,
	drag: number,
	phase: number,
}

local NetDeformation = {}

function NetDeformation.Map(point: Vector3, radius: number, shape: Shape): Vector3
	local safeRadius = math.max(radius, 0.01)
	local x, z = point.X / safeRadius, point.Z / safeRadius
	local r = math.sqrt(x * x + z * z)
	local radial = math.clamp(r, 0, 1)
	local rimWeight = radial * radial
	local angle = if r > 0.0001 then math.atan2(z, x) else 0
	-- Opening travels outwards. The same field is used for all connected pieces.
	-- A reciprocal falloff keeps radial spacing monotonic as the rim lags.
	local spread = shape.scale / (1 + shape.lag * rimWeight)
	local y = point.Y * shape.scale
		- safeRadius * shape.sag * shape.scale * (1 - rimWeight)
		+ safeRadius * shape.ripple * shape.scale * rimWeight * math.sin(3 * angle + shape.phase)
		+ shape.drag * point.Z * shape.scale * radial
	return Vector3.new(point.X * spread, y, point.Z * spread)
end

return table.freeze(NetDeformation)
