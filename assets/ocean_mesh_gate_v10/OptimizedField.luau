--!strict
-- Lab-only packed evaluator. Preserve term order and the V9C equations.
local Source = require(script.Parent:WaitForChild("OceanDirectionalFieldV10"))
local config = Source.Config
local Field = {}
export type Packed = { terms: {{index: number, s: number, c: number, height: number, dx: number, dz: number}}, shore: number, shoreDx: number, shoreDz: number, envelope: {{number}} }

function Field.pack(p: Source.Prepared, detailGain: number): Packed?
	local terms = {}
	for i, t in p.terms do
		if t.height ~= 0 or t.dx ~= 0 or t.dz ~= 0 then
			local gain = if i == 7 then detailGain else 1
			table.insert(terms, {index=i, s=t.s, c=t.c, height=t.height, dx=t.dx*gain, dz=t.dz*gain})
		end
	end
	-- At the fully faded boundary both the height and slope are constant zero.
	if #terms == 0 then return nil end
	return {terms=terms, shore=p.shore, shoreDx=p.shoreDx, shoreDz=p.shoreDz, envelope=p.envelope}
end

function Field.evaluate(p: Packed, clock: Source.Clock): (number, Vector3)
	local h, dx, dz = 0, 0, 0
	for _, t in p.terms do
		local c = clock[t.index]
		local sn = t.s*c[2] + t.c*c[1]
		local cs = t.c*c[2] - t.s*c[1]
		h += t.height*sn
		dx += t.dx*cs
		dz += t.dz*cs
	end
	local amplitude, adx, adz = config.EnvelopeBase, 0, 0
	for i, term in p.envelope do
		local c = clock[7+i]
		local sn = term[1]*c[2]+term[2]*c[1]
		local cs = term[2]*c[2]-term[1]*c[1]
		local strength = if i == 1 then config.EnvelopeA else config.EnvelopeB
		amplitude += strength*sn
		adx += strength*cs*term[3]
		adz += strength*cs*term[4]
	end
	local scale = p.shore*amplitude
	local sx = p.shore*adx+amplitude*p.shoreDx
	local sz = p.shore*adz+amplitude*p.shoreDz
	return h*scale, Vector3.new(-(dx*scale+h*sx),1,-(dz*scale+h*sz)).Unit
end
return table.freeze(Field)
