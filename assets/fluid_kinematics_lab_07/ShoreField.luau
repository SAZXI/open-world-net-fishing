--!strict
-- Artistic shore attenuation of the unchanged Lab 03 five-wave field.
local Storage=game:GetService("ReplicatedStorage")
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Shore={}
export type Sample = {
	position: Vector3, velocity: Vector3, acceleration: Vector3,
	du: Vector3, dv: Vector3, normal: Vector3,
}
function Shore.envelope(z: number): (number,number)
	local u=math.clamp((80-z)/80,0,1)
	return u^3*(4-3*u),-12*u*u*(1-u)/80
end
function Shore.fromBase(q: Vector2,s: any): Sample
	local e,ez=Shore.envelope(q.Y)
	local origin=Vector3.new(q.X,0,q.Y)
	local d=s.position-origin
	local ux=Vector3.new(1,0,0)
	local vz=Vector3.new(0,0,1)
	local du=ux+e*(s.du-ux)
	local dv=vz+e*(s.dv-vz)+d*ez
	return {position=origin+e*d,velocity=e*s.velocity,acceleration=e*s.acceleration,
		du=du,dv=dv,normal=dv:Cross(du).Unit}
end
function Shore.sample(q: Vector2,t: number,single: boolean): Sample
	return Shore.fromBase(q,Base.sample(q,t,single))
end
return table.freeze(Shore)
