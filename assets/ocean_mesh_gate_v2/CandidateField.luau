--!strict
-- Fixed world-space spectrum. Fine waves affect shading only.
local Field = {}
local waves = {
	{120, 1.5 * 0.48, Vector2.new(1, 0.28).Unit, 0.3, false},
	{72, 1.5 * 0.28, Vector2.new(0.7, 0.8).Unit, 1.7, false},
	{38, 1.5 * 0.16, Vector2.new(-0.3, 1).Unit, 2.6, false},
	{20, 1.5 * 0.08, Vector2.new(0.9, -0.4).Unit, 4.1, false},
	{12, 0.22, Vector2.new(0.8, 0.6).Unit, 0.8, true},
	{8, 0.13, Vector2.new(-0.5, 1).Unit, 2.1, true},
	{6, 0.075, Vector2.new(1, -0.35).Unit, 4.7, true},
}
export type Term = {s: number, c: number, height: number, dx: number, dz: number}
export type Prepared = {Term}
export type Clock = {{number}}
local function spacing(r: number): number
	local anchors = {{32,2},{64,4},{112,8},{192,16},{352,32},{608,64},{1024,128}}
	if r <= 32 then return 2 end
	for i=2,#anchors do
		local a,b=anchors[i-1],anchors[i]
		if r<=b[1] then
			local t=(r-a[1])/(b[1]-a[1])
			return a[2]+(b[2]-a[2])*t
		end
	end
	return 128
end
local function warp(x: number,z: number,seed: number): number
	return 3.5*math.noise(x*0.045,z*0.045,seed) + 1.3*math.noise(x*0.09,z*0.09,seed+8)
end
function Field.prepare(x: number, z: number): Prepared
	local r = math.max(math.abs(x), math.abs(z))
	local step = spacing(r)
	local edge = 1 - math.clamp((r - 864) / 160, 0, 1)
	edge = edge * edge * (3 - 2 * edge)
	local terms: Prepared = {}
	for _, w in waves do
		local length, amp, dir, offset, detail = w[1] :: number, w[2] :: number, w[3] :: Vector2, w[4] :: number, w[5] :: boolean
		local k = 2 * math.pi / length
		local weight = (1 - math.clamp((step * 3 / length - 0.35) / 0.4, 0, 1)) * edge
		if weight == 0 then
			table.insert(terms,{s=0,c=1,height=0,dx=0,dz=0})
			continue
		end
		local phase = k * (dir.X*x + dir.Y*z) + offset
		local dx,dz=k*dir.X,k*dir.Y
		if detail then
			local seed=offset*3
			phase+=warp(x,z,seed)
			dx+=(warp(x+0.25,z,seed)-warp(x-0.25,z,seed))*2
			dz+=(warp(x,z+0.25,seed)-warp(x,z-0.25,seed))*2
		end
		table.insert(terms, {s=math.sin(phase), c=math.cos(phase), height=if detail then 0 else amp*weight, dx=amp*dx*weight, dz=amp*dz*weight})
	end
	return terms
end
function Field.clock(t: number): Clock
	local result: Clock = {}
	for _, w in waves do
		local k = 2 * math.pi / (w[1] :: number)
		local phase = -math.sqrt(32*k)*t
		table.insert(result, {math.sin(phase), math.cos(phase)})
	end
	return result
end
function Field.evaluate(terms: Prepared, clock: Clock): (number, Vector3)
	local h, dx, dz = 0, 0, 0
	for i, term in terms do
		local sn = term.s*clock[i][2] + term.c*clock[i][1]
		local cs = term.c*clock[i][2] - term.s*clock[i][1]
		h += term.height*sn
		dx += term.dx*cs
		dz += term.dz*cs
	end
	return h, Vector3.new(-dx, 1, -dz).Unit
end
return table.freeze(Field)
