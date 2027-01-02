--!strict
-- A C1 phase warp for the dominant incident wave. The +X boundary anchors
-- the turn; this keeps the spatial phase derivative toward +Z everywhere.
local Storage=game:GetService("ReplicatedStorage")
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local w=Base.Waves[1]
local kx,kz=w.k*w.direction.X,w.k*w.direction.Y
local target=math.sqrt(w.k*w.k-(0.2*kx)^2)
local Phase={}
function Phase.spatial(x: number,z: number): (number,number,number)
    local u=math.clamp(z/52,0,1)
    local smooth=u*u*(3-2*u)
    local a=1-0.8*smooth
    local az=if z>0 and z<52 then -0.8*6*u*(1-u)/52 else 0
    -- Integral of smoothstep, continued with unit slope after the turn.
    local integral=52*(u^3-0.5*u^4)+math.max(0,z-52)
    local p=kx*(a*x+80*(1-a))+kz*z+(target-kz)*integral+w.phase
    return p,kx*a,kx*(x-80)*az+kz+(target-kz)*smooth
end
return table.freeze(Phase)
