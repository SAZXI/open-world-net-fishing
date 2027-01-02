--!strict
local Storage=game:GetService("ReplicatedStorage")
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Field=require(script.Parent:WaitForChild("OceanField"))
local Render={}
type WaveCache={gs: {number},gc: {number},cg: number,m: number,kx: number,kz: number,dx: number,dz: number,
    bx: number,bz: number,a: number,omega: number}
export type Cache={waves: {WaveCache},e: {number},ez: {number},b: {number},bz: {number}}
function Render.prepare(coords: {Vector2}): Cache
    local e,ez,b,bz=table.create(#coords),table.create(#coords),table.create(#coords),table.create(#coords)
    for i,q in coords do e[i],ez[i],b[i],bz[i]=Field.blend(q.Y) end
    local waves={}
    for j,w in Base.Waves do
        local gs,gc=table.create(#coords,0),table.create(#coords,1)
        local d=w.direction
        if Field.groupWeight(j)>0 then
            for i,q in coords do
                local phase=Field.GroupK*(d.X*q.X+d.Y*q.Y)+Field.groupPhase(j)
                gs[i],gc[i]=math.sin(phase),math.cos(phase)
            end
        end
        table.insert(waves,{gs=gs,gc=gc,cg=w.omega/(2*w.k),m=Field.groupWeight(j),
            kx=w.k*d.X,kz=w.k*d.Y,dx=d.X,dz=d.Y,bx=w.b*d.X,bz=w.b*d.Y,a=w.a,omega=w.omega})
    end
    return {waves=waves,e=e,ez=ez,b=b,bz=bz}
end
function Render.write(cache: Cache,shore: any,t: number,gain: number,positions: {Vector3},normals: {Vector3})
    local winds=Field.wind(t)
    local gS,gC={},{}
    for j,w in cache.waves do
        local p=-w.omega*t
        shore.timeS[j],shore.timeC[j]=math.sin(p),math.cos(p)
        local g=-Field.GroupK*w.cg*t
        gS[j],gC[j]=math.sin(g),math.cos(g)
    end
    local scale=gain*Field.Normalization
    for i,q in shore.coords do
        local e,ez,b,bz=cache.e[i],cache.ez[i],cache.b[i],cache.bz[i]
        local x,y,z=0,0,0
        local ux,uy,uz=1,0,0
        local vx,vy,vz=0,0,1
        for j,w in cache.waves do
            local old=shore.waves[j]
            local sn=old.s0[i]*shore.timeC[j]+old.c0[i]*shore.timeS[j]
            local cs=old.c0[i]*shore.timeC[j]-old.s0[i]*shore.timeS[j]
            local a,ax,az=e,0,ez
            if b>0 then
                local gs=w.gs[i]*gC[j]+w.gc[i]*gS[j]
                local gc=w.gc[i]*gC[j]-w.gs[i]*gS[j]
                local wind=winds[j].v
                local m=1+w.m*gc
                local M=scale*wind*m
                local mg=-scale*wind*w.m*gs*Field.GroupK
                a=e*(1+b*(M-1))
                ax=e*b*mg*w.dx
                az=ez*(1+b*(M-1))+e*(bz*(M-1)+b*mg*w.dz)
            end
            local hx,hy,hz=w.bx*cs,w.a*sn,w.bz*cs
            local sx,sy,sz=-w.bx*sn,w.a*cs,-w.bz*sn
            x+=a*hx; y+=a*hy; z+=a*hz
            ux+=ax*hx+a*sx*w.kx; uy+=ax*hy+a*sy*w.kx; uz+=ax*hz+a*sz*w.kx
            vx+=az*hx+a*sx*w.kz; vy+=az*hy+a*sy*w.kz; vz+=az*hz+a*sz*w.kz
        end
        positions[i]=Vector3.new(q.X+x,y,q.Y+z)
        normals[i]=Vector3.new(vy*uz-vz*uy,vz*ux-vx*uz,vx*uy-vy*ux).Unit
    end
end
return table.freeze(Render)
