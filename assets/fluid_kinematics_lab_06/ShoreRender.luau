--!strict
-- Render-only shoreline attenuation of the unchanged optimized five-wave field.
local ShoreRender = {}
local Shore=require(script.Parent:WaitForChild("ShoreField"))
type Coeff = {
	omega: number, bx: number, bz: number, a: number,
	hxx: number, hxz: number, hzz: number, vX: number, vZ: number,
	s0: {number}, c0: {number},
}
export type Cache = {
	coords: {Vector2}, waves: {Coeff}, timeS: {number}, timeC: {number},
	envelope: {number}, gradient: {number},
}
function ShoreRender.prepare(coords: {Vector2}, field: any): Cache
	local waves: {Coeff} = {}
	local timeS, timeC = {}, {}
	local envelope, gradient = table.create(#coords), table.create(#coords)
	for i,q in coords do envelope[i],gradient[i]=Shore.envelope(q.Y) end
	for j,w in field.Waves do
		local d, k = w.direction, w.k
		local s0, c0 = table.create(#coords), table.create(#coords)
		for i,q in coords do
			local phase = k*(d.X*q.X+d.Y*q.Y)+w.phase
			s0[i],c0[i] = math.sin(phase),math.cos(phase)
		end
		table.insert(waves,{
			omega=w.omega,bx=w.b*d.X,bz=w.b*d.Y,a=w.a,
			hxx=-w.b*k*d.X*d.X,hxz=-w.b*k*d.X*d.Y,hzz=-w.b*k*d.Y*d.Y,
			vX=w.a*k*d.X,vZ=w.a*k*d.Y,s0=s0,c0=c0,
		})
		timeS[j],timeC[j]=0,1
	end
	return {coords=coords,waves=waves,timeS=timeS,timeC=timeC,envelope=envelope,gradient=gradient}
end
function ShoreRender.write(cache: Cache,t: number,single: boolean,positions: {Vector3},normals: {Vector3})
	local limit=if single then 1 else #cache.waves
	for j=1,limit do
		local phase=-cache.waves[j].omega*t
		cache.timeS[j],cache.timeC[j]=math.sin(phase),math.cos(phase)
	end
	for i,q in cache.coords do
		local x,y,z=0,0,0
		local ux,uy,uz=1,0,0
		local wx,wy,wz=0,0,1
		for j=1,limit do
			local w=cache.waves[j]
			local sn=w.s0[i]*cache.timeC[j]+w.c0[i]*cache.timeS[j]
			local cs=w.c0[i]*cache.timeC[j]-w.s0[i]*cache.timeS[j]
			x+=w.bx*cs; y+=w.a*sn; z+=w.bz*cs
			ux+=w.hxx*sn; uy+=w.vX*cs; uz+=w.hxz*sn
			wx+=w.hxz*sn; wy+=w.vZ*cs; wz+=w.hzz*sn
		end
		local e,ez=cache.envelope[i],cache.gradient[i]
		-- dP/dq = I + E*dD/dq + D outer grad(E).
		ux=1+e*(ux-1); uy*=e; uz*=e
		wx=e*wx+x*ez; wy=e*wy+y*ez; wz=1+e*(wz-1)+z*ez
		positions[i]=Vector3.new(q.X+e*x,e*y,q.Y+e*z)
		-- Cross(dP/dv, dP/du).
		normals[i]=Vector3.new(wy*uz-wz*uy,wz*ux-wx*uz,wx*uy-wy*ux).Unit
	end
end
return table.freeze(ShoreRender)

