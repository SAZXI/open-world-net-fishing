--!strict
-- Original, height-only four-wave field. Coordinates and time are in studs/seconds.
local Field = {}
local waves = {
	{120, 0.48, Vector2.new(1, 0.28).Unit, 0.3},
	{72, 0.28, Vector2.new(0.7, 0.8).Unit, 1.7},
	{38, 0.16, Vector2.new(-0.3, 1).Unit, 2.6},
	{20, 0.08, Vector2.new(0.9, -0.4).Unit, 4.1},
}
export type Sample = {height: number, normal: Vector3}
function Field.sample(x: number, z: number, t: number): Sample
	local h, dx, dz = 0, 0, 0
	for _, w in waves do
		local length, weight, direction, offset = w[1] :: number, w[2] :: number, w[3] :: Vector2, w[4] :: number
		local k = 2 * math.pi / length
		local phase = k * (direction.X * x + direction.Y * z) - math.sqrt(32 * k) * t + offset
		local amplitude = 1.5 * weight
		h += amplitude * math.sin(phase)
		local slope = amplitude * k * math.cos(phase)
		dx += slope * direction.X
		dz += slope * direction.Y
	end
	-- Smoothly meet the native surface at the bounded patch edge.
	local radius = math.max(math.abs(x), math.abs(z))
	local u = math.clamp((48 - radius) / 8, 0, 1)
	local fade = u * u * (3 - 2 * u)
	local df = -6 * u * (1 - u) / 8
	local fx, fz = 0, 0
	if math.abs(x) >= math.abs(z) then
		fx = df * math.sign(x)
	else
		fz = df * math.sign(z)
	end
	return {height = h * fade, normal = Vector3.new(-(dx * fade + h * fx), 1, -(dz * fade + h * fz)).Unit}
end
return table.freeze(Field)
