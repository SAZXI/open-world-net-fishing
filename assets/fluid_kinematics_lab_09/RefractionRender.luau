--!strict
local Storage=game:GetService("ReplicatedStorage")
local Lab=script.Parent
local Field=require(Lab:WaitForChild("RefractionField"))
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Render={}
type WaveCache={omega: number,a: number,s: {number},c: {number},bx: {number},bz: {number},
    px: {number},pz: {number},kx: {number},kz: {number}}
export type Cache={coords: {Vector2},waves: {WaveCache},e: {number},ez: {number},ts: {number},tc: {number}}
function Render.prepare(coords: {Vector2},base: any): Cache
    local waves: {WaveCache}={}
    local e,ez=table.create(#coords),table.create(#coords)
    for i,q in coords do e[i],ez[i]=Calm.envelope(q.Y) end
    for j,w in base.Waves do
        local wc: WaveCache={omega=w.omega,a=w.a,s=table.create(#coords),c=table.create(#coords),
            bx=table.create(#coords),bz=table.create(#coords),px=table.create(#coords),pz=table.create(#coords),
            kx=table.create(#coords),kz=table.create(#coords)}
        for i,q in coords do
            local s=Field.spatial(j,q)
            wc.s[i],wc.c[i]=math.sin(s.phase),math.cos(s.phase)
            wc.bx[i],wc.bz[i]=w.b*s.dx,w.b*s.dz
            wc.px[i],wc.pz[i]=w.b*s.dpx,w.b*s.dpz
            wc.kx[i],wc.kz[i]=s.kx,s.kz
            if i%2048==0 then task.wait() end
        end
        table.insert(waves,wc)
    end
    return {coords=coords,waves=waves,e=e,ez=ez,ts=table.create(#waves,0),tc=table.create(#waves,1)}
end
function Render.write(cache: Cache,t: number,single: boolean,positions: {Vector3},normals: {Vector3})
    local limit=if single then 1 else #cache.waves
    for j=1,limit do
        local phase=-cache.waves[j].omega*t
        cache.ts[j],cache.tc[j]=math.sin(phase),math.cos(phase)
    end
    for i,q in cache.coords do
        local x,y,z=0,0,0
        local ux,uy,uz=0,0,0
        local vx,vy,vz=0,0,0
        for j=1,limit do
            local w=cache.waves[j]
            local sn=w.s[i]*cache.tc[j]+w.c[i]*cache.ts[j]
            local cs=w.c[i]*cache.tc[j]-w.s[i]*cache.ts[j]
            local bx,bz,kx,kz=w.bx[i],w.bz[i],w.kx[i],w.kz[i]
            x+=bx*cs; y+=w.a*sn; z+=bz*cs
            ux-=bx*sn*kx; uy+=w.a*cs*kx; uz-=bz*sn*kx
            vx+=w.px[i]*cs-bx*sn*kz; vy+=w.a*cs*kz; vz+=w.pz[i]*cs-bz*sn*kz
        end
        local e,ez=cache.e[i],cache.ez[i]
        ux=1+e*ux; uy*=e; uz*=e
        vx=e*vx+x*ez; vy=e*vy+y*ez; vz=1+e*vz+z*ez
        positions[i]=Vector3.new(q.X+e*x,e*y,q.Y+e*z)
        normals[i]=Vector3.new(vy*uz-vz*uy,vz*ux-vx*uz,vx*uy-vy*ux).Unit
    end
end
return table.freeze(Render)
