--!strict
-- Lab 14 visual experiment. The five carrier waves remain the Lab 04 spectrum.
local Storage=game:GetService("ReplicatedStorage")
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Shore=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Surf=require(Storage:WaitForChild("FluidShorelineLab13"):WaitForChild("SurfField"))
local Field={}
local TAU=2*math.pi
local NORM=0.9969104526140246
local KG=TAU/200
export type Sample={position: Vector3,du: Vector3,dv: Vector3,normal: Vector3,velocity: Vector3,acceleration: Vector3}
export type Wind={v: number,dt: number,dtt: number}
function Field.groupWeight(j: number): number return if j==1 or j==4 then 0.12 else 0 end
function Field.groupPhase(j: number): number return 0.7+(j-1)*1.3 end
Field.GroupK=KG
Field.Normalization=NORM
function Field.wind(t: number): {Wind}
    local w=TAU/45
    local beta=0.35+0.18*math.sin(w*t)
    local bt=0.18*w*math.cos(w*t)
    local btt=-0.18*w*w*math.sin(w*t)
    local cx,sz=math.cos(beta),math.sin(beta)
    local out={}
    for j,v in Base.Waves do
        local d=v.direction
        local dot=d.X*cx+d.Y*sz
        local cross=-d.X*sz+d.Y*cx
        local initial=d.X*math.cos(0.35)+d.Y*math.sin(0.35)
        out[j]={v=1+0.08*(dot-initial),dt=0.08*cross*bt,
            dtt=0.08*(-dot*bt*bt+cross*btt)}
    end
    return out
end
function Field.blend(z: number): (number,number,number,number)
    local e,ez=Shore.envelope(z)
    local u=math.clamp((z+32)/64,0,1)
    local b=1-u*u*(3-2*u)
    local bz=-6*u*(1-u)/64
    return e,ez,b,bz
end
-- A fixed material label q. Group envelopes travel at cg independently of crests.
function Field.sample(q: Vector2,t: number,gain: number): Sample
    if q.Y>=32 then
        return Surf.sample(q,t,false)
    end
    local winds=Field.wind(t)
    local e,ez,b,bz=Field.blend(q.Y)
    local dP,du,dv,vel,acc=Vector3.zero,Vector3.xAxis,Vector3.zAxis,Vector3.zero,Vector3.zero
    for j,w in Base.Waves do
        local d,k,om=w.direction,w.k,w.omega
        local dot=d.X*q.X+d.Y*q.Y
        local phase=k*dot-om*t+w.phase
        local sn,cs=math.sin(phase),math.cos(phase)
        local cg=om/(2*k)
        local gp=KG*(dot-cg*t)+Field.groupPhase(j)
        local gs,gc=math.sin(gp),math.cos(gp)
        local m=Field.groupWeight(j)
        local group=1+m*gc
        local gdot=m*gs*KG*cg
        local gdd=-m*gc*(KG*cg)^2
        local gx,gz=-m*gs*KG*d.X,-m*gs*KG*d.Y
        local wind=winds[j]
        local scale=gain*NORM
        local M=scale*wind.v*group
        local Mx=scale*wind.v*gx
        local Mz=scale*wind.v*gz
        local Mt=scale*(wind.dt*group+wind.v*gdot)
        local Mtt=scale*(wind.dtt*group+2*wind.dt*gdot+wind.v*gdd)
        local a=e*(1+b*(M-1))
        local ax=e*b*Mx
        local az=ez*(1+b*(M-1))+e*(bz*(M-1)+b*Mz)
        local at,att=e*b*Mt,e*b*Mtt
        local h=Vector3.new(w.b*d.X,0,w.b*d.Y)
        local v=Vector3.yAxis*w.a
        local p=h*cs+v*sn
        local slope=-h*sn+v*cs
        local pt=-om*slope
        local ptt=-om*om*p
        dP+=a*p
        du+=ax*p+a*slope*k*d.X
        dv+=az*p+a*slope*k*d.Y
        vel+=at*p+a*pt
        acc+=att*p+2*at*pt+a*ptt
    end
    return {position=Vector3.new(q.X,0,q.Y)+dP,du=du,dv=dv,normal=dv:Cross(du).Unit,velocity=vel,acceleration=acc}
end
return table.freeze(Field)
