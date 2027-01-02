--!strict
local Storage=game:GetService("ReplicatedStorage")
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Shoal=require(script.Parent:WaitForChild("TurningField"))
local Phase=require(script.Parent:WaitForChild("IncidentPhase"))
local Field={}
local TAU=2*math.pi
local w=Base.Waves[1]
export type Sample={position: Vector3,velocity: Vector3,acceleration: Vector3,du: Vector3,dv: Vector3,normal: Vector3}
function Field.arrivalPhase(x: number): (number,number)
    local incident,kx=Phase.spatial(x,56)
    -- Broad, small deterministic arrival variation, expressed in phase.
    local k1,k2=TAU/117,TAU/89
    local jitter=0.12*math.sin(k1*x+0.4)+0.05*math.sin(k2*x-0.7)
    local jitterX=0.12*k1*math.cos(k1*x+0.4)+0.05*k2*math.cos(k2*x-0.7)
    return incident+jitter,kx+jitterX
end
function Field.edge(x: number,t: number): (number,number,number,number)
    -- A dominant crest at reference z=56 starts each run-up.
    local spatial,kx=Field.arrivalPhase(x)
    local f=((w.omega*t-spatial+math.pi/2)/TAU)%1
    local v,dv
    if f<0.35 then v=f/0.35; dv=1/0.35 else v=(1-f)/0.65; dv=-1/0.65 end
    local p=v*v*(3-2*v)
    local pf=6*v*(1-v)*dv
    local pff=6*(1-2*v)*dv*dv
    local ft=w.omega/TAU
    local fx=-kx/TAU
    local rate=TAU/11.7
    local slow=rate*t+0.018*x+0.4
    local a,b=TAU/113,TAU/147
    local m=0.85+0.08*math.sin(a*x+0.2)+0.04*math.sin(b*x+slow)
    local mx=0.08*a*math.cos(a*x+0.2)+0.04*(b+0.018)*math.cos(b*x+slow)
    local mt=0.04*rate*math.cos(b*x+slow)
    local mtt=-0.04*rate*rate*math.sin(b*x+slow)
    return 1.5+3.5*m*(2*p-1),
        3.5*(mx*(2*p-1)+m*2*pf*fx),
        3.5*(mt*(2*p-1)+m*2*pf*ft),
        3.5*(mtt*(2*p-1)+4*mt*pf*ft+2*m*pff*ft*ft)
end
function Field.sample(q: Vector2,t: number,single: boolean): Sample
    if q.Y<=68 then return Shoal.sample(q,t,single) end
    local b=Shoal.sample(q,t,single)
    local s=math.clamp((q.Y-68)/12,0,1)
    local blend=s*s*(3-2*s)
    local bz=6*s*(1-s)/12
    local d,dx,dt,dtt=Field.edge(q.X,t)
    local target=Vector3.new(q.X,s*d/8,68+s*(12+d))
    local rx=Vector3.new(1,s*dx/8,s*dx)
    local rz=Vector3.new(0,d/96,(12+d)/12)
    local rt=Vector3.new(0,s*dt/8,s*dt)
    local rtt=Vector3.new(0,s*dtt/8,s*dtt)
    local du=(1-blend)*b.du+blend*rx
    local dv=(1-blend)*b.dv+blend*rz+bz*(target-b.position)
    return {position=(1-blend)*b.position+blend*target,
        velocity=(1-blend)*b.velocity+blend*rt,
        acceleration=(1-blend)*b.acceleration+blend*rtt,
        du=du,dv=dv,normal=dv:Cross(du).Unit}
end
return table.freeze(Field)
