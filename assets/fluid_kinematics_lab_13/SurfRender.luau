--!strict
local Field=require(script.Parent:WaitForChild("SurfField"))
local Render={}
export type Cache={coords: {Vector2},columns: {Field.Column},first: number}
function Render.prepare(coords: {Vector2}): Cache
    local columns={}
    local first=#coords+1
    for i,q in coords do if q.Y>32 then first=i; break end end
    local clock=Field.clock(0)
    for x=-80,80,2 do table.insert(columns,Field.column(x,clock)) end
    return {coords=coords,columns=columns,first=first}
end
-- The unchanged optimized shore renderer has already populated positions.
-- Only transition rows need its tangents; the rest is a single pulse/sheet.
function Render.write(cache: Cache,offshore: any,t: number,positions: {Vector3},normals: {Vector3})
    local clock=Field.clock(t)
    for col=1,81 do cache.columns[col]=Field.column(-80+2*(col-1),clock) end
    local scratch: any={position=Vector3.zero,du=Vector3.xAxis,dv=Vector3.zAxis,
        velocity=Vector3.zero,acceleration=Vector3.zero}
    for i=cache.first,#cache.coords do
        local q=cache.coords[i]
        local base=nil
        if q.Y<44 then
            local ux,uy,uz=1,0,0
            local vx,vy,vz=0,0,1
            local dx,dy,dz=0,0,0
            for j,w in offshore.waves do
                local sn=w.s0[i]*offshore.timeC[j]+w.c0[i]*offshore.timeS[j]
                local cs=w.c0[i]*offshore.timeC[j]-w.s0[i]*offshore.timeS[j]
                dx+=w.bx*cs; dy+=w.a*sn; dz+=w.bz*cs
                ux+=w.hxx*sn; uy+=w.vX*cs; uz+=w.hxz*sn
                vx+=w.hxz*sn; vy+=w.vZ*cs; vz+=w.hzz*sn
            end
            local e,ez=offshore.envelope[i],offshore.gradient[i]
            scratch.position=positions[i]
            scratch.du=Vector3.new(1+e*(ux-1),e*uy,e*uz)
            scratch.dv=Vector3.new(e*vx+dx*ez,e*vy+dy*ez,1+e*(vz-1)+dz*ez)
            base=scratch
        end
        local col=math.floor((q.X+80)/2)+1
        local p,du,dv=Field.geometry(q.X,q.Y,cache.columns[col],base,false)
        positions[i]=p
        normals[i]=dv:Cross(du).Unit
    end
end
return table.freeze(Render)
