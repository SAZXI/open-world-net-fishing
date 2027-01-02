--!strict
local Storage=game:GetService("ReplicatedStorage")
local Field=require(script.Parent:WaitForChild("TurningField"))
local Phase=require(script.Parent:WaitForChild("IncidentPhase"))
local Render={}
type Wave={omega: number,bx: number,bz: number,a: number,hxx: number,hxz: number,hzz: number,
    vx: number,vz: number,s: {number},c: {number},kx: number,kz: number}
export type Cache={coords: {Vector2},waves: {Wave},gain: {number},gainZ: {number},
    amp: {number},ampZ: {number},ts: {number},tc: {number},px: {number},pz: {number},first: number,last: number}
function Render.prepare(coords: {Vector2},base: any): Cache
    local first,last=0,0
    for i,q in coords do
        if q.Y>=0 and q.Y<68 then if first==0 then first=i end; last=i end
    end
    local gain,gainZ,amp,ampZ=table.create(#coords),table.create(#coords),table.create(#coords),table.create(#coords)
    for i=first,last do gain[i],gainZ[i],amp[i],ampZ[i]=Field.profile(coords[i].Y) end
    local waves: {Wave}={}
    local px,pz=table.create(#coords),table.create(#coords)
    local ts,tc={},{}
    for j,w in base.Waves do
        local d,k=w.direction,w.k
        local sn,cs=table.create(#coords),table.create(#coords)
        for i=first,last do
            local q=coords[i]
            local phase=k*(d.X*q.X+d.Y*q.Y)+w.phase
            if j==1 then phase,px[i],pz[i]=Phase.spatial(q.X,q.Y) end
            sn[i],cs[i]=math.sin(phase),math.cos(phase)
        end
        table.insert(waves,{omega=w.omega,bx=w.b*d.X,bz=w.b*d.Y,a=w.a,
            hxx=-w.b*k*d.X*d.X,hxz=-w.b*k*d.X*d.Y,hzz=-w.b*k*d.Y*d.Y,
            vx=w.a*k*d.X,vz=w.a*k*d.Y,s=sn,c=cs,kx=k*d.X,kz=k*d.Y})
        ts[j],tc[j]=0,1
    end
    return {coords=coords,waves=waves,gain=gain,gainZ=gainZ,amp=amp,ampZ=ampZ,ts=ts,tc=tc,px=px,pz=pz,first=first,last=last}
end
-- Overwrite only the shoaling rows after the unchanged Lab 08 render pass.
function Render.write(cache: Cache,t: number,positions: {Vector3},normals: {Vector3})
    for j,w in cache.waves do
        local p=-w.omega*t
        cache.ts[j],cache.tc[j]=math.sin(p),math.cos(p)
    end
    for i=cache.first,cache.last do
        local q=cache.coords[i]
        local x,y,z=0,0,0
        local ux,uy,uz=0,0,0
        local vx,vy,vz=0,0,0
        local sn1,cs1=0,0
        for j,w in cache.waves do
            local sn=w.s[i]*cache.tc[j]+w.c[i]*cache.ts[j]
            local cs=w.c[i]*cache.tc[j]-w.s[i]*cache.ts[j]
            if j==1 then sn1,cs1=sn,cs end
            x+=w.bx*cs; y+=w.a*sn; z+=w.bz*cs
            local px=if j==1 then cache.px[i] else w.kx
            local pz=if j==1 then cache.pz[i] else w.kz
            ux+=-w.bx*sn*px; uy+=w.a*cs*px; uz+=-w.bz*sn*px
            vx+=-w.bx*sn*pz; vy+=w.a*cs*pz; vz+=-w.bz*sn*pz
        end
        local w=cache.waves[1]
        local sn2,cs2=2*sn1*cs1,cs1*cs1-sn1*sn1
        local a,az=cache.amp[i],cache.ampZ[i]
        y-=a*cs2
        uy+=2*a*sn2*cache.px[i]
        vy+=-az*cs2+2*a*sn2*cache.pz[i]
        local g,gz=cache.gain[i],cache.gainZ[i]
        ux=1+g*ux; uy*=g; uz*=g
        vx=g*vx+x*gz; vy=g*vy+y*gz; vz=1+g*vz+z*gz
        positions[i]=Vector3.new(q.X+g*x,g*y,q.Y+g*z)
        normals[i]=Vector3.new(vy*uz-vz*uy,vz*ux-vx*uz,vx*uy-vy*ux).Unit
    end
end
return table.freeze(Render)
