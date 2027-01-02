--!strict
-- V7 broad geometry, with direction-aligned world-space shading detail.
local Field = {}
Field.Config = table.freeze({
	ShoreDistance=160, ShoreScale=0.16,
	EnvelopeBase=1.1, EnvelopeA=0.34, EnvelopeB=0.23,
})
local config=Field.Config
local waves = {
	{120, 1.5 * 0.48, Vector2.new(1, 0.28).Unit, 0.3, false},
	{72, 1.5 * 0.28, Vector2.new(0.7, 0.8).Unit, 1.7, false},
	{38, 1.5 * 0.16, Vector2.new(-0.3, 1).Unit, 2.6, false},
	{20, 1.5 * 0.08, Vector2.new(0.9, -0.4).Unit, 4.1, false},
	{32, 0.40, Vector2.new(1, 0.20).Unit, 0.8, true},
	{24, 0.30, Vector2.new(1, 0.46).Unit, 2.1, true},
	{13, 0.15, Vector2.new(1, 0.34).Unit, 1.4, true},
}
export type Term = {s: number, c: number, height: number, dx: number, dz: number}
export type Prepared = {
	terms: {Term}, shore: number, shoreDx: number, shoreDz: number,
	envelope: {{number}},
}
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
	-- Gentle world-anchored phase variation preserves the prevailing direction.
	return 0.7*math.noise(x*0.025,z*0.025,seed) + 0.25*math.noise(x*0.05,z*0.05,seed+8)
end
-- Distance to the lab island's rectangular footprint in local world XZ.
local function shoreFactor(x: number,z: number): number
	local dx=math.max(math.abs(x)-56,0)
	local dz=math.max(100-z,z-140,0)
	local distance=math.sqrt(dx*dx+dz*dz)
	local u=math.clamp(distance/config.ShoreDistance,0,1)
	return config.ShoreScale+(1-config.ShoreScale)*u*u*(3-2*u)
end
local envelopeWaves = {
	{240,Vector2.new(1,0.36).Unit,0.6},
	{155,Vector2.new(-0.32,1).Unit,2.4},
}
function Field.prepare(x: number, z: number): Prepared
	local r = math.max(math.abs(x), math.abs(z))
	local step = spacing(r)
	local edge = 1 - math.clamp((r - 864) / 160, 0, 1)
	edge = edge * edge * (3 - 2 * edge)
	local terms: {Term} = {}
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
		table.insert(terms, {s=math.sin(phase), c=math.cos(phase), height=if detail and length<16 then 0 else amp*weight, dx=amp*dx*weight, dz=amp*dz*weight})
	end
	local envelope: {{number}}={}
	for _,w in envelopeWaves do
		local k=2*math.pi/(w[1] :: number)
		local d=w[2] :: Vector2
		local phase=k*(d.X*x+d.Y*z)+(w[3] :: number)
		table.insert(envelope,{math.sin(phase),math.cos(phase),k*d.X,k*d.Y})
	end
	return {
		terms=terms, shore=shoreFactor(x,z),
		shoreDx=shoreFactor(x+0.5,z)-shoreFactor(x-0.5,z),
		shoreDz=shoreFactor(x,z+0.5)-shoreFactor(x,z-0.5),
		envelope=envelope,
	}
end
function Field.clockInto(result: Clock, t: number): Clock
	for i, w in waves do
		local k = 2 * math.pi / (w[1] :: number)
		local phase = -math.sqrt(32*k)*t
		local pair = result[i]
		if not pair then
			pair = {0, 0}
			result[i] = pair
		end
		pair[1], pair[2] = math.sin(phase), math.cos(phase)
	end
	for i,w in envelopeWaves do
		local k=2*math.pi/(w[1] :: number)
		local phase=-0.35*math.sqrt(32*k)*t
		local index = #waves+i
		local pair = result[index]
		if not pair then
			pair = {0, 0}
			result[index] = pair
		end
		pair[1], pair[2] = math.sin(phase), math.cos(phase)
	end
	return result
end
function Field.clock(t: number): Clock
	return Field.clockInto({}, t)
end
function Field.evaluate(prepared: Prepared, clock: Clock): (number, Vector3)
	local h, dx, dz = 0, 0, 0
	for i, term in prepared.terms do
		if term.height==0 and term.dx==0 and term.dz==0 then continue end
		local sn = term.s*clock[i][2] + term.c*clock[i][1]
		local cs = term.c*clock[i][2] - term.s*clock[i][1]
		h += term.height*sn
		dx += term.dx*cs
		dz += term.dz*cs
	end
	-- Slowly travelling envelopes modulate swell height continuously.
	local amplitude, adx, adz=config.EnvelopeBase,0,0
	for i,term in prepared.envelope do
		local c=clock[#waves+i]
		local sn=term[1]*c[2]+term[2]*c[1]
		local cs=term[2]*c[2]-term[1]*c[1]
		local strength=if i==1 then config.EnvelopeA else config.EnvelopeB
		amplitude+=strength*sn
		adx+=strength*cs*term[3]
		adz+=strength*cs*term[4]
	end
	local scale=prepared.shore*amplitude
	local sx=prepared.shore*adx+amplitude*prepared.shoreDx
	local sz=prepared.shore*adz+amplitude*prepared.shoreDz
	return h*scale, Vector3.new(-(dx*scale+h*sx),1,-(dz*scale+h*sz)).Unit
end
return table.freeze(Field)
