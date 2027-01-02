--!strict
-- Stylized bounded shoaling on the unchanged five-wave material field.
local Storage=game:GetService("ReplicatedStorage")
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Phase=require(script.Parent:WaitForChild("IncidentPhase"))
local Field={}
export type Sample={position: Vector3,velocity: Vector3,acceleration: Vector3,du: Vector3,dv: Vector3,normal: Vector3}
local sumA=0
for _,w in Base.Waves do sumA+=math.abs(w.a) end
local dominant=Base.Waves[1]
local function hermite(x: number,a: number,b: number,ya: number,yb: number,ma: number,mb: number): (number,number)
    local h=b-a
    local u=math.clamp((x-a)/h,0,1)
    local u2,u3=u*u,u*u*u
    local y=(2*u3-3*u2+1)*ya+(u3-2*u2+u)*h*ma+(-2*u3+3*u2)*yb+(u3-u2)*h*mb
    local dy=((6*u2-6*u)*ya+(3*u2-4*u+1)*h*ma+(-6*u2+6*u)*yb+(3*u2-2*u)*h*mb)/h
    return y,dy
end
function Field.depth(d: number): (number,number)
    if d<=12 then return math.max(0,d)/8,(if d>0 then 0.125 else 0) end
    if d<=24 then return hermite(d,12,24,1.5,3,0.125,0.28) end
    if d<=48 then return hermite(d,24,48,3,10,0.28,0.02) end
    if d<80 then return hermite(d,48,80,10,12,0.02,0) end
    return 12,0
end
local function bump(d: number): (number,number)
    if d<=28 or d>=55 then return 0,0 end
    local a=math.pi*(d-28)/27
    local sn,cs=math.sin(a),math.cos(a)
    return sn^6,6*sn^5*cs*math.pi/27
end
-- Returns gain, dGain/dz, harmonic amplitude, dAmplitude/dz, depth, height/depth bound.
function Field.profile(z: number): (number,number,number,number,number,number)
    local d=80-z
    local waveB,bd=bump(d)
    local amp=0.18*dominant.a*waveB
    local ampD=0.18*dominant.a*bd
    local h,hd=Field.depth(d)
    local g,gd
    if d<=12 then
        local u=math.clamp(d/80,0,1)
        g=u^3*(4-3*u); gd=12*u*u*(1-u)/80
    elseif d<=24 then g,gd=hermite(d,12,24,0.01198125,0.20,0.00286875,0.018)
    elseif d<=48 then g,gd=hermite(d,24,48,0.20,1.10,0.018,0)
    elseif d<80 then g,gd=hermite(d,48,80,1.10,1,0,0)
    else g,gd=1,0 end
    if d>12 and d<80 then
        local a=sumA+amp
        local cap=0.65*h/(2*a)
        local capD=0.325*(hd/a-h*ampD/(a*a))
        -- C1 smooth minimum. It stays at or below both bounds.
        local k=0.004
        local w=math.clamp(0.5+0.5*(cap-g)/k,0,1)
        local limited=(1-w)*cap+w*g-k*w*(1-w)
        gd=(1-w)*capD+w*gd
        g=limited
    end
    local ratio=if h>0 then 2*(sumA+amp)*g/h else 0
    return g,-gd,amp,-ampD,h,ratio
end
function Field.sample(q: Vector2,t: number,single: boolean): Sample
    if q.Y<=0 then return Calm.sample(q,t,single) end
    local g,gz,amp,ampZ=Field.profile(q.Y)
    local d,du,dv,vel,acc=Vector3.zero,Vector3.zero,Vector3.zero,Vector3.zero,Vector3.zero
    for i,w in Base.Waves do
        if single and i>1 then break end
        local p,px,pz=w.k*(w.direction.X*q.X+w.direction.Y*q.Y)+w.phase,w.k*w.direction.X,w.k*w.direction.Y
        if i==1 then p,px,pz=Phase.spatial(q.X,q.Y) end
        p-=w.omega*t
        local sn,cs=math.sin(p),math.cos(p)
        local horizontal=Vector3.new(w.b*w.direction.X,0,w.b*w.direction.Y)
        local vertical=Vector3.yAxis*w.a
        d+=horizontal*cs+vertical*sn
        local slope=-horizontal*sn+vertical*cs
        du+=slope*px; dv+=slope*pz
        vel+=(horizontal*sn-vertical*cs)*w.omega
        acc+=(-horizontal*cs-vertical*sn)*w.omega^2
        if i==1 then
            local sn2,cs2=math.sin(2*p),math.cos(2*p)
            d-=Vector3.yAxis*(amp*cs2)
            du+=Vector3.yAxis*(2*amp*sn2*px)
            dv+=Vector3.yAxis*(-ampZ*cs2+2*amp*sn2*pz)
            vel-=Vector3.yAxis*(2*amp*w.omega*sn2)
            acc+=Vector3.yAxis*(4*amp*w.omega^2*cs2)
        end
    end
    local origin=Vector3.new(q.X,0,q.Y)
    local pu=Vector3.xAxis+g*du
    local pv=Vector3.zAxis+g*dv+gz*d
    return {position=origin+g*d,velocity=g*vel,acceleration=g*acc,du=pu,dv=pv,normal=pv:Cross(pu).Unit}
end
return table.freeze(Field)
