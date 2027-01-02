--!strict
-- A bounded phase-gradient experiment in material coordinates. No breaking solver.
local Storage=game:GetService("ReplicatedStorage")
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Field={}
local UP=Vector3.yAxis
local TAU=2*math.pi
type Entry={kx: number,k0: number,kz0: number,dx0: number,compression: number,prefix: {number},total: number}
export type Spatial={phase: number,kx: number,kz: number,dx: number,dz: number,dpx: number,dpz: number,k: number}
export type Sample={position: Vector3,velocity: Vector3,acceleration: Vector3,du: Vector3,dv: Vector3,normal: Vector3}
local entries: {Entry}={}
local function rates(e: Entry,z: number): (number,number,number)
    local u=math.clamp((z+40)/100,0,1)
    local r=u*u*(3-2*u)
    local k=e.k0*(1+e.compression*r)
    local kp=e.k0*e.compression*6*u*(1-u)/100
    local kz=math.sqrt(math.max(0,k*k-e.kx*e.kx))
    return k,kz,kp
end
local function integrate(e: Entry,a: number,b: number): number
    -- Composite Simpson quadrature over at most one stud.
    local h=(b-a)/8
    local _,ka=rates(e,a)
    local _,kb=rates(e,b)
    local sum=ka+kb
    for j=1,7 do
        local _,kz=rates(e,a+j*h)
        sum+=(if j%2==0 then 2 else 4)*kz
    end
    return sum*h/3
end
for _,w in Base.Waves do
    local compression=if TAU/w.k<=12.001 then 0.5 else 0.6
    local e: Entry={kx=w.k*w.direction.X,k0=w.k,kz0=w.k*w.direction.Y,
        dx0=w.direction.X,compression=compression,prefix={0},total=0}
    for j=1,100 do e.prefix[j+1]=e.prefix[j]+integrate(e,-41+j,-40+j) end
    e.total=e.prefix[101]
    table.insert(entries,e)
end
function Field.spatial(i: number,q: Vector2): Spatial
    local e=entries[i]
    local w=Base.Waves[i]
    local z=q.Y
    if z<=-40 then
        return {phase=w.k*(w.direction.X*q.X+w.direction.Y*z)+w.phase,
            kx=e.kx,kz=e.kz0,dx=w.direction.X,dz=w.direction.Y,dpx=0,dpz=0,k=e.k0}
    end
    local integral: number
    if z>=60 then
        local _,kz=rates(e,60)
        integral=e.total+(z-60)*kz
    else
        local step=math.floor(z+40)
        local a=-40+step
        integral=e.prefix[step+1]+integrate(e,a,z)
    end
    local k,kz,kp=rates(e,z)
    local kzp=k*kp/kz
    return {phase=e.kx*q.X+e.kz0*(-40)+integral+w.phase,kx=e.kx,kz=kz,
        dx=e.kx/k,dz=kz/k,dpx=-e.kx*kp/(k*k),
        dpz=kzp/k-kz*kp/(k*k),k=k}
end
function Field.sample(q: Vector2,t: number,single: boolean): Sample
    if q.Y<=-40 then return Calm.sample(q,t,single) end
    local d,du,dv,vel,acc=Vector3.zero,Vector3.zero,Vector3.zero,Vector3.zero,Vector3.zero
    for i,w in Base.Waves do
        if single and i>1 then break end
        local s=Field.spatial(i,q)
        local phase=s.phase-w.omega*t
        local sn,cs=math.sin(phase),math.cos(phase)
        local dir=Vector3.new(s.dx,0,s.dz)
        local dp=Vector3.new(s.dpx,0,s.dpz)
        d+=dir*(w.b*cs)+UP*(w.a*sn)
        du+=dir*(-w.b*sn*s.kx)+UP*(w.a*cs*s.kx)
        dv+=dp*(w.b*cs)+dir*(-w.b*sn*s.kz)+UP*(w.a*cs*s.kz)
        vel+=dir*(w.b*w.omega*sn)-UP*(w.a*w.omega*cs)
        acc+=dir*(-w.b*w.omega*w.omega*cs)-UP*(w.a*w.omega*w.omega*sn)
    end
    local e,ez=Calm.envelope(q.Y)
    local pu=Vector3.xAxis+e*du
    local pv=Vector3.zAxis+e*dv+d*ez
    return {position=Vector3.new(q.X,0,q.Y)+e*d,velocity=e*vel,acceleration=e*acc,
        du=pu,dv=pv,normal=pv:Cross(pu).Unit}
end
return table.freeze(Field)
