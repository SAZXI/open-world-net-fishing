--!strict
local Storage=game:GetService("ReplicatedStorage")
local Lab=script.Parent
local Surf=require(Lab:WaitForChild("SurfField"))
local Render=require(Lab:WaitForChild("SurfRender"))
local Shore=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local ShoreRender=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreRender"))
local Check={}
local function det(a: Vector3,b: Vector3): number return a.X*b.Z-a.Z*b.X end
local function angle(a: Vector3,b: Vector3): number return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b))) end
function Check.run(near: any,far: any,_base: any,_time: number,_ramp: Part,cache: any): any
    local minJac,minTri,minClear=math.huge,math.huge,math.huge
    local maxPos,maxNormal,maxDu,maxDv,maxVel,maxAcc=0,0,0,0,0,0
    local maxOff,maxInterface,maxInterfaceAngle,maxEdge,maxSeam=0,0,0,0,0
    local maxWrap,maxTracer=0,0
    local samples=0
    local positions,normals={},{}
    for _,t in {0,0.37,1.1,2.7,5.3,11.9} do
        ShoreRender.write(near.cache,t,false,positions,normals)
        Render.write(cache,near.cache,t,positions,normals)
        for z=0,80,2 do
            local row={}
            for x=-80,80,2 do
                local q=Vector2.new(x,z)
                local s=Surf.sample(q,t,false)
                minJac=math.min(minJac,det(s.du,s.dv))
                table.insert(row,s.position)
                local i=(z+80)/2*81+(x+80)/2+1
                if z<68 then
                    maxPos=math.max(maxPos,(positions[i]-s.position).Magnitude)
                    maxNormal=math.max(maxNormal,angle(normals[i],s.normal))
                end
                if z>=68 then minClear=math.min(minClear,s.position.Y-(s.position.Z-80)/8) end
                if x%16==0 and z>0 and z<80 then
                    local h=0.01
                    local a,b=Surf.sample(q,t-h,false),Surf.sample(q,t+h,false)
                    local l,r=Surf.sample(q-Vector2.new(h,0),t,false),Surf.sample(q+Vector2.new(h,0),t,false)
                    local d,u=Surf.sample(q-Vector2.new(0,h),t,false),Surf.sample(q+Vector2.new(0,h),t,false)
                    maxDu=math.max(maxDu,((r.position-l.position)/(2*h)-s.du).Magnitude)
                    maxDv=math.max(maxDv,((u.position-d.position)/(2*h)-s.dv).Magnitude)
                    maxVel=math.max(maxVel,((b.position-a.position)/(2*h)-s.velocity).Magnitude)
                    -- A shorter time step resolves the narrow traveling pulse.
                    local ha=0.001
                    local va,vb=Surf.sample(q,t-ha,false).velocity,Surf.sample(q,t+ha,false).velocity
                    maxAcc=math.max(maxAcc,((vb-va)/(2*ha)-s.acceleration).Magnitude)
                end
                samples+=1
            end
            if z<80 then
                for ix=1,80 do
                    local x=-80+2*(ix-1)
                    local a,b=row[ix],row[ix+1]
                    local c=Surf.sample(Vector2.new(x,z+2),t,false).position
                    local d=Surf.sample(Vector2.new(x+2,z+2),t,false).position
                    minTri=math.min(minTri,det(b-a,c-a),det(d-b,c-b))
                end
            end
            task.wait()
        end
        for x=-80,80,4 do
            local q=Vector2.new(x,0)
            maxOff=math.max(maxOff,(Surf.sample(q-Vector2.new(0,40),t,false).position-Shore.sample(q-Vector2.new(0,40),t,false).position).Magnitude)
            q=Vector2.new(x,32)
            local a,b=Surf.sample(q,t,false),Shore.sample(q,t,false)
            maxInterface=math.max(maxInterface,(a.position-b.position).Magnitude)
            maxInterfaceAngle=math.max(maxInterfaceAngle,angle(a.normal,b.normal))
            local col=(x+80)/2+1
            local edge=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[80*81+col]))
            maxEdge=math.max(maxEdge,math.abs((edge.Y-8)-(edge.Z-80)/8))
            local n=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[col]))
            local f=far.surface.CFrame:PointToWorldSpace(far.mesh:GetPosition(far.vertices[80*81+col]))
            maxSeam=math.max(maxSeam,(n-f).Magnitude)
        end
    end
    local minPeriod,maxPeriod=math.huge,0
    for x=-80,80,20 do
        local previous=0
        for cycle=1,12 do
            local lo,hi=0,80
            local phase=cycle-0.13*math.sin(2*math.pi*x/117)-0.06*math.sin(2*math.pi*x/89+0.5)
            for _=1,40 do
                local mid=(lo+hi)/2
                if Surf.clock(mid).phase<phase then lo=mid else hi=mid end
            end
            local t=(lo+hi)/2
            if cycle>1 then minPeriod=math.min(minPeriod,t-previous); maxPeriod=math.max(maxPeriod,t-previous) end
            previous=t
            for z=32,80,4 do
                local q=Vector2.new(x,z)
                local a,b=Surf.sample(q,t-0.001,false),Surf.sample(q,t+0.001,false)
                maxWrap=math.max(maxWrap,(b.position-a.position).Magnitude)
            end
        end
    end
    return {samples=samples,minJacobian=minJac,minTriangleAreaXZ=minTri,minBeachClearance=minClear,
        maxRenderPosition=maxPos,maxRenderAngle=maxNormal,maxDu=maxDu,maxDv=maxDv,maxVelocity=maxVel,maxAcceleration=maxAcc,
        maxOffshoreError=maxOff,maxInterfacePosition=maxInterface,maxInterfaceAngle=maxInterfaceAngle,
        maxNativeWaterlineResidual=maxEdge,nativeTileSeam=maxSeam,maxWrapStep=maxWrap,minCycleSeconds=minPeriod,maxCycleSeconds=maxPeriod,
        passed=minJac>0 and minTri>0 and minClear>=-0.0001 and maxPos<0.0001 and maxNormal<0.1
          and maxDu<0.003 and maxDv<0.003 and maxVel<0.04 and maxAcc<0.08 and maxOff<0.0001
          and maxInterface<0.0001 and maxInterfaceAngle<0.1 and maxEdge<0.0001 and maxSeam<0.0001 and maxWrap<0.08}
end
return table.freeze(Check)
