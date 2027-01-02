--!strict
-- A single connected, stylized surf strip. No phase warp or breaking solver.
local Storage=game:GetService("ReplicatedStorage")
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Field={}
local TAU=2*math.pi
export type Sample={position: Vector3,du: Vector3,dv: Vector3,normal: Vector3,velocity: Vector3,acceleration: Vector3}
export type Clock={phase: number,rate: number,accel: number}
export type Column={f: number,fx: number,ft: number,ftt: number,center: number,
    amp: number,ampX: number,edge: number,edgeX: number,edgeT: number,edgeTT: number}

function Field.clock(t: number): Clock
    local a,b=TAU/19,TAU/13
    return {phase=t/4.5+0.07*math.sin(a*t)+0.035*math.sin(b*t+0.8),
        rate=1/4.5+0.07*a*math.cos(a*t)+0.035*b*math.cos(b*t+0.8),
        accel=-0.07*a*a*math.sin(a*t)-0.035*b*b*math.sin(b*t+0.8)}
end
function Field.column(x: number,c: Clock): Column
    local k1,k2=TAU/117,TAU/89
    local f=(c.phase+0.13*math.sin(k1*x)+0.06*math.sin(k2*x+0.5))%1
    local fx=0.13*k1*math.cos(k1*x)+0.06*k2*math.cos(k2*x+0.5)
    local amp=0.8+0.12*math.sin(TAU*x/113+0.3)+0.06*math.sin(TAU*x/147)
    local ampX=0.12*TAU/113*math.cos(TAU*x/113+0.3)+0.06*TAU/147*math.cos(TAU*x/147)
    -- Arrival at center z=64 starts the connected run-up.
    local sw=(f-0.75)%1
    local v,dv
    if sw<0.35 then v=sw/0.35; dv=1/0.35 else v=(1-sw)/0.65; dv=-1/0.65 end
    local p=v^3*(10+v*(-15+6*v))
    local pf=30*v*v*(1-v)^2*dv
    local pff=60*v*(1-v)*(1-2*v)*dv*dv
    local m=0.94+0.06*math.sin(k1*x+0.4)
    local mx=0.06*k1*math.cos(k1*x+0.4)
    return {f=f,fx=fx,ft=c.rate,ftt=c.accel,center=28+48*f,amp=amp,ampX=ampX,
        edge=1.5+3.5*m*(2*p-1),
        edgeX=3.5*(mx*(2*p-1)+2*m*pf*fx),
        edgeT=7*m*pf*c.rate,
        edgeTT=7*m*(pff*c.rate*c.rate+pf*c.accel)}
end
-- Geometry is C1 in space and time, including pulse wrap and sheet contact.
-- base is the unchanged offshore field, required only for the 32..44 blend.
function Field.geometry(x: number,z: number,c: Column,base: Sample?,kinematics: boolean): (Vector3,Vector3,Vector3,Vector3,Vector3)
    if z<=32 and base then return base.position,base.du,base.dv,base.velocity,base.acceleration end
    local r=z-c.center
    local h,hx,hz,ht,htt=0,0,0,0,0
    local radius=if r<0 then 5 else 4
    if math.abs(r)<radius then
        local a=math.pi*c.f
        local sn,cs=math.sin(a),math.cos(a)
        local f=sn^4
        local ff=4*math.pi*sn^3*cs
        local fff=4*math.pi^2*(3*sn*sn*cs*cs-sn^4)
        -- Quintic falloff has zero first and second derivatives at both ends.
        local v=math.abs(r)/radius
        local shape=1-v^3*(10+v*(-15+6*v))
        local br=-30*v*v*(1-v)^2*(if r<0 then -1 else 1)/radius
        local brr=-60*v*(1-v)*(1-2*v)/(radius*radius)
        h=c.amp*f*shape
        local hf=c.amp*(ff*shape-48*f*br)
        hx=c.ampX*f*shape+hf*c.fx
        hz=c.amp*f*br
        if kinematics then
            ht=hf*c.ft
            htt=c.amp*(fff*shape-96*ff*br+2304*f*brr)*c.ft*c.ft+hf*c.ftt
        end
    end
    local p=Vector3.new(x,h,z)
    local du,dv=Vector3.new(1,hx,0),Vector3.new(0,hz,1)
    local vel,acc=Vector3.yAxis*ht,Vector3.yAxis*htt
    if z<44 and base then
        local u=math.clamp((z-32)/12,0,1)
        local b=u*u*(3-2*u)
        local bz=6*u*(1-u)/12
        dv=(1-b)*base.dv+b*dv+bz*(p-base.position)
        du=(1-b)*base.du+b*du
        p=(1-b)*base.position+b*p
        if kinematics then vel=(1-b)*base.velocity+b*vel; acc=(1-b)*base.acceleration+b*acc end
    end
    if z>68 then
        local s=math.clamp((z-68)/12,0,1)
        local b=s*s*(3-2*s)
        local bz=6*s*(1-s)/12
        local target=Vector3.new(x,s*c.edge/8,68+s*(12+c.edge))
        local tx=Vector3.new(1,s*c.edgeX/8,s*c.edgeX)
        local tz=Vector3.new(0,c.edge/96,(12+c.edge)/12)
        dv=(1-b)*dv+b*tz+bz*(target-p)
        du=(1-b)*du+b*tx
        p=(1-b)*p+b*target
        if kinematics then
            vel=(1-b)*vel+b*Vector3.new(0,s*c.edgeT/8,s*c.edgeT)
            acc=(1-b)*acc+b*Vector3.new(0,s*c.edgeTT/8,s*c.edgeTT)
        end
    end
    return p,du,dv,vel,acc
end
function Field.sample(q: Vector2,t: number,_single: boolean): Sample
    if q.Y<=32 then return Calm.sample(q,t,false) end
    local c=Field.column(q.X,Field.clock(t))
    local base=if q.Y<44 then Calm.sample(q,t,false) else nil
    local p,du,dv,vel,acc=Field.geometry(q.X,q.Y,c,base,true)
    return {position=p,du=du,dv=dv,normal=dv:Cross(du).Unit,velocity=vel,acceleration=acc}
end
return table.freeze(Field)
