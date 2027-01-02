--!strict
-- Lab 03 five-component candidate. Analytic Lagrangian wave field.
local Field = {}
local TAU = 2 * math.pi
local GRAVITY = 32 -- studs/s^2, visual effective gravity
local DEPTH = 80 -- studs
export type Wave = {direction: Vector2, k: number, omega: number, a: number, b: number, phase: number}
export type Sample = {
	position: Vector3, velocity: Vector3, acceleration: Vector3,
	du: Vector3, dv: Vector3, normal: Vector3,
}
local function wave(length: number, amplitude: number, horizontal: number, direction: Vector2, phase: number): Wave
	local k = TAU / length
	local e = math.exp(-2*k*DEPTH)
	local tanhKh = (1-e)/(1+e)
	return table.freeze({direction=direction.Unit,k=k,omega=math.sqrt(GRAVITY*k*tanhKh),a=amplitude,b=horizontal,phase=phase})
end
-- Equal phase-averaged vertical variance to the three-wave control.
local variance = 1.35^2 + 0.68^2 + 0.30^2
local scale = math.sqrt((variance - 0.82^2 - 0.14^2) / variance)
Field.Scale = scale
local waves: {Wave} = table.freeze({
	wave(42,1.35*scale,1.0*scale,Vector2.new(1,0.24),0.35),
	wave(26,0.68*scale,0.48*scale,Vector2.new(-0.35,1),1.7),
	wave(16,0.30*scale,0.20*scale,Vector2.new(0.8,0.65),2.6),
	wave(64,0.82,0.60,Vector2.new(1,0.10),2.2),
	wave(12,0.14,0.09,Vector2.new(0.55,1),4.3),
})
Field.Gravity = GRAVITY
Field.Depth = DEPTH
Field.Waves = waves
local steepness = 0
for _, w in waves do steepness += math.abs(w.b*w.k) end
Field.SteepnessBound = steepness
assert(steepness < 1, "Horizontal map may fold")

-- q is a fixed material label. It is never replaced by the displaced XZ.
function Field.sample(q: Vector2, t: number, single: boolean): Sample
	local x, y, z = q.X, 0, q.Y
	local vx, vy, vz = 0, 0, 0
	local ax, ay, az = 0, 0, 0
	local ux, uy, uz = 1, 0, 0
	local wx, wy, wz = 0, 0, 1
	for i, w in waves do
		if single and i > 1 then break end
		local d, k, omega = w.direction, w.k, w.omega
		local phase = k*(d.X*q.X+d.Y*q.Y)-omega*t+w.phase
		local sn, cs = math.sin(phase), math.cos(phase)
		x += w.b*d.X*cs; y += w.a*sn; z += w.b*d.Y*cs
		vx += w.b*omega*d.X*sn; vy -= w.a*omega*cs; vz += w.b*omega*d.Y*sn
		ax -= w.b*omega*omega*d.X*cs; ay -= w.a*omega*omega*sn; az -= w.b*omega*omega*d.Y*cs
		local horizontal = -w.b*k*sn
		local vertical = w.a*k*cs
		ux += horizontal*d.X*d.X; uy += vertical*d.X; uz += horizontal*d.Y*d.X
		wx += horizontal*d.X*d.Y; wy += vertical*d.Y; wz += horizontal*d.Y*d.Y
	end
	local du, dv = Vector3.new(ux,uy,uz), Vector3.new(wx,wy,wz)
	return {position=Vector3.new(x,y,z),velocity=Vector3.new(vx,vy,vz),acceleration=Vector3.new(ax,ay,az),
		du=du,dv=dv,normal=dv:Cross(du).Unit}
end

export type Check = {samples: number, maxVelocityError: number, maxAccelerationError: number,
	maxDuError: number, maxDvError: number, minJacobian: number, maxStepExcess: number, passed: boolean}
function Field.check(): Check
	local dt, dq = 0.02, 0.02
	local result: Check = {samples=0,maxVelocityError=0,maxAccelerationError=0,maxDuError=0,maxDvError=0,
		minJacobian=math.huge,maxStepExcess=0,passed=false}
	for _, single in {true,false} do
		for _, t in {0,0.7,3.1,8.4,21.9} do
			for x=-40,40,5 do
				for z=-40,40,5 do
					local q = Vector2.new(x,z)
					local s = Field.sample(q,t,single)
					local before, after = Field.sample(q,t-dt,single), Field.sample(q,t+dt,single)
					local du = (Field.sample(q+Vector2.new(dq,0),t,single).position-Field.sample(q-Vector2.new(dq,0),t,single).position)/(2*dq)
					local dv = (Field.sample(q+Vector2.new(0,dq),t,single).position-Field.sample(q-Vector2.new(0,dq),t,single).position)/(2*dq)
					result.maxVelocityError = math.max(result.maxVelocityError,((after.position-before.position)/(2*dt)-s.velocity).Magnitude)
					result.maxAccelerationError = math.max(result.maxAccelerationError,((after.velocity-before.velocity)/(2*dt)-s.acceleration).Magnitude)
					result.maxDuError = math.max(result.maxDuError,(du-s.du).Magnitude)
					result.maxDvError = math.max(result.maxDvError,(dv-s.dv).Magnitude)
					local det = s.du.X*s.dv.Z-s.du.Z*s.dv.X
					result.minJacobian = math.min(result.minJacobian,det)
					-- A bounded-acceleration Taylor step checks temporal smoothness.
					local stepError = (after.position-s.position-s.velocity*dt).Magnitude
					result.maxStepExcess = math.max(result.maxStepExcess,stepError-0.5*35*dt*dt)
					result.samples += 1
				end
			end
		end
	end
	result.passed = result.maxVelocityError < 0.025 and result.maxAccelerationError < 0.04
		and result.maxDuError < 0.002 and result.maxDvError < 0.002
		and result.minJacobian > 0 and result.maxStepExcess == 0
	return result
end
return table.freeze(Field)

