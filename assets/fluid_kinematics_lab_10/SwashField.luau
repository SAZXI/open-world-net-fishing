--!strict
-- Stylized run-up in the final 12 studs of Lab 08's material domain.
local Storage=game:GetService("ReplicatedStorage")
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Field={}
export type Sample={position: Vector3,velocity: Vector3,acceleration: Vector3,du: Vector3,dv: Vector3,normal: Vector3}
local TAU=2*math.pi
function Field.edge(x: number,t: number): (number,number,number,number)
    local k=TAU/60
    local along=k*x+0.7
    local f=((t+0.35*math.sin(along))/3.6)%1
    local v,dv
    if f<0.35 then v=f/0.35; dv=1/0.35
    else v=(1-f)/0.65; dv=-1/0.65 end
    local p=v*v*(3-2*v)
    local pf=6*v*(1-v)*dv
    local pff=6*(1-2*v)*dv*dv
    local ft=1/3.6
    local fx=0.35*k*math.cos(along)/3.6
    local rate=TAU/11.7
    local slow=rate*t+0.018*x+0.4
    local m=0.9+0.1*math.sin(slow)
    local mx=0.0018*math.cos(slow)
    local mt=0.1*rate*math.cos(slow)
    local mtt=-0.1*rate*rate*math.sin(slow)
    local d=1.5+3.5*m*(2*p-1)
    local dx=3.5*(mx*(2*p-1)+m*2*pf*fx)
    local dt=3.5*(mt*(2*p-1)+m*2*pf*ft)
    local dtt=3.5*(mtt*(2*p-1)+4*mt*pf*ft+2*m*pff*ft*ft)
    return d,dx,dt,dtt
end
function Field.sample(q: Vector2,t: number,single: boolean): Sample
    local b=Calm.sample(q,t,single)
    if q.Y<=68 then return b end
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
