--!strict
-- Deep Rift's broad, low landmass has shallow coves along its irregular coast.
export type Point = { X: number, Z: number }
export type Coast = { Id: string, Polygon: { Point } }

type Control = { Id: string, Points: {{number}} }
local controls: { Control } = {
	{ Id = "DLand", Points = {
		{-902,-4050},{-927,-4165},{-992,-4220},{-1057,-4285},{-1072,-4370},
		{-1013,-4443},{-929,-4475},{-839,-4520},{-734,-4527},{-649,-4494},
		{-592,-4470},{-554,-4478},{-510,-4411},{-425,-4389},{-345,-4337},{-284,-4259},
		{-279,-4200},{-305,-4165},{-372,-4152},{-420,-4142},{-462,-4120},
		{-478,-4080},{-449,-4040},{-385,-4020},{-337,-4015},{-373,-3980},
		{-386,-3938},{-444,-3913},{-464,-3874},
		{-428,-3832},{-503,-3781},{-595,-3716},{-679,-3672},{-755,-3660},
		{-807,-3687},{-839,-3742},{-884,-3759},{-910,-3740},{-983,-3822},
		{-1018,-3892},{-986,-3962},{-936,-4004},{-910,-4024},
	} },
}

local coasts: { Coast } = {}
for _, entry in controls do
	local poly: { Point } = {}
	local points = entry.Points
	for i = 1, #points do
		local a, b = points[(i - 2) % #points + 1], points[i]
		local c, d = points[i % #points + 1], points[(i + 1) % #points + 1]
		for k = 0, 3 do
			local t = k / 4
			local function curve(j: number): number
				return .5 * (2*b[j] + (-a[j]+c[j])*t + (2*a[j]-5*b[j]+4*c[j]-d[j])*t*t
					+ (-a[j]+3*b[j]-3*c[j]+d[j])*t*t*t)
			end
			table.insert(poly, table.freeze({ X = curve(1), Z = curve(2) }))
		end
	end
	table.insert(coasts, table.freeze({ Id = entry.Id, Polygon = table.freeze(poly) }))
end
return table.freeze(coasts)
