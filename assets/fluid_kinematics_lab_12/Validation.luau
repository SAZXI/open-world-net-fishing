--!strict
local Storage=game:GetService("ReplicatedStorage")
local Lab=script.Parent
local Shoal=require(Lab:WaitForChild("TurningField"))
local Swash=require(Lab:WaitForChild("SwashField"))
local Render=require(Lab:WaitForChild("TurningRender"))
local Phase=require(Lab:WaitForChild("IncidentPhase"))
local OldSwash=require(Storage:WaitForChild("FluidShorelineLab11"):WaitForChild("SwashField"))
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Check={}
local function angle(a: Vector3,b: Vector3): number
    return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b)))
end
local function det(a: Vector3,b: Vector3): number return a.X*b.Z-a.Z*b.X end
function Check.run(near: any,far: any,base: any,tNow: number,_ramp: Part,cache: any): any
    local minJac,minTriangle,maxRatio=math.huge,math.huge,0
    local maxPos,maxNormal,maxDu,maxDv,maxVel,maxAcc=0,0,0,0,0,0
    local maxInterface,maxInterfaceNormal,maxNearAngle,maxOff=0,0,0,0
    local maxEdge,maxSeam=0,0
    local minAdvance,maxRetreat=math.huge,-math.huge
    local positions,normals={},{}
    local samples=0
    local knots={}
    for _,d in {12,24,48,80} do
        local g,gz,a,az,h,r=Shoal.profile(80-d)
        knots[tostring(d)]={gain=g,gainDz=gz,harmonic=a,harmonicDz=az,depth=h,heightDepthBound=r}
    end
    for j=0,6800 do
        local d=12+j/100
        local _,_,_,_,_,r=Shoal.profile(80-d)
        maxRatio=math.max(maxRatio,r)
    end
    for _,t in {0,0.37,1.1,2.7,5.3,11.9} do
        -- Only the shoaling rows are written by this renderer.
        Render.write(cache,t,positions,normals)
        for z=0,80,2 do
            local row={}
            for x=-80,80,2 do
                local q=Vector2.new(x,z)
                local s=Swash.sample(q,t,false)
                minJac=math.min(minJac,det(s.du,s.dv))
                table.insert(row,s.position)
                if z<68 then
                    local idx=(z+80)/2*81+(x+80)/2+1
                    maxPos=math.max(maxPos,(positions[idx]-s.position).Magnitude)
                    maxNormal=math.max(maxNormal,angle(normals[idx],s.normal))
                end
                if x%16==0 and z>0 and z<80 then
                    local h=0.01
                    local qa,qb=q-Vector2.new(h,0),q+Vector2.new(h,0)
                    local qc,qd=q-Vector2.new(0,h),q+Vector2.new(0,h)
                    local u=(Swash.sample(qb,t,false).position-Swash.sample(qa,t,false).position)/(qb.X-qa.X)
                    local v=(Swash.sample(qd,t,false).position-Swash.sample(qc,t,false).position)/(qd.Y-qc.Y)
                    local a,b=Swash.sample(q,t-h,false),Swash.sample(q,t+h,false)
                    maxDu=math.max(maxDu,(u-s.du).Magnitude); maxDv=math.max(maxDv,(v-s.dv).Magnitude)
                    maxVel=math.max(maxVel,((b.position-a.position)/(2*h)-s.velocity).Magnitude)
                    local w=base.Waves[1]
                    local phase=((w.omega*t-w.k*(w.direction.X*q.X+w.direction.Y*56)-w.phase+math.pi/2)/(2*math.pi))%1
                    -- Smoothstep swash has continuous velocity at its turns, but a jump in acceleration.
                    if z<68 or (phase>0.02 and phase<0.33) or (phase>0.37 and phase<0.98) then
                        maxAcc=math.max(maxAcc,((b.velocity-a.velocity)/(2*h)-s.acceleration).Magnitude)
                    end
                end
                samples+=1
            end
            if z<80 then
                for ix=1,80 do
                    local x=-80+2*(ix-1)
                    local a,b=row[ix],row[ix+1]
                    local c=Swash.sample(Vector2.new(x,z+2),t,false).position
                    local d=Swash.sample(Vector2.new(x+2,z+2),t,false).position
                    minTriangle=math.min(minTriangle,det(b-a,c-a),det(d-b,c-b))
                end
            end
            task.wait()
        end
        for x=-80,80,4 do
            for _,z in {0,68} do
                local q=Vector2.new(x,z)
                local a=Swash.sample(q,t,false)
                local b=if z==0 then Calm.sample(q,t,false) else Shoal.sample(q,t,false)
                maxInterface=math.max(maxInterface,(a.position-b.position).Magnitude)
                maxInterfaceNormal=math.max(maxInterfaceNormal,angle(a.normal,b.normal))
                local close=Swash.sample(Vector2.new(x,if z==0 then 0.001 else 67.999),t,false)
                maxNearAngle=math.max(maxNearAngle,angle(close.normal,b.normal))
            end
            local q=Vector2.new(x,-40)
            maxOff=math.max(maxOff,(Swash.sample(q,t,false).position-Calm.sample(q,t,false).position).Magnitude)
        end
    end
    local w=base.Waves[1]
    for x=-80,80,2 do
        local spatial=Swash.arrivalPhase(x)
        for _,f in {0.05,0.15,0.25,0.4,0.6,0.8,0.95} do
            local t=(spatial-math.pi/2+2*math.pi*f)/w.omega
            local _,_,dt=Swash.edge(x,t)
            if f<0.35 then minAdvance=math.min(minAdvance,dt) else maxRetreat=math.max(maxRetreat,dt) end
        end
        local col=(x+80)/2+1
        local p=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[80*81+col]))
        maxEdge=math.max(maxEdge,math.abs((p.Y-8)-(p.Z-80)/8))
        local a=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[col]))
        local b=far.surface.CFrame:PointToWorldSpace(far.mesh:GetPosition(far.vertices[80*81+col]))
        maxSeam=math.max(maxSeam,(a-b).Magnitude)
    end
    local oldCurvature,newCurvature,count=0,0,0
    local minPhaseZ,maxGradientRatio=math.huge,0
    for z=0,80,2 do for x=-80,80,2 do
        local _,px,pz=Phase.spatial(x,z)
        minPhaseZ=math.min(minPhaseZ,pz)
        if z>=52 then maxGradientRatio=math.max(maxGradientRatio,math.abs(px/(w.k*w.direction.X))) end
    end end
    for _,t in {0,0.37,1.1,2.7,5.3,11.9} do
        for x=-78,78,2 do
            local function curvature(field: any): number
                local a=field.edge(x-2,t)
                local b=field.edge(x,t)
                local c=field.edge(x+2,t)
                return c-2*b+a
            end
            oldCurvature+=curvature(OldSwash)^2
            newCurvature+=curvature(Swash)^2
            count+=1
        end
    end
    oldCurvature=math.sqrt(oldCurvature/count); newCurvature=math.sqrt(newCurvature/count)
    return {samples=samples,knots=knots,maxHeightDepthBound=maxRatio,minJacobian=minJac,minTriangleAreaXZ=minTriangle,
        oldEdgeCurvatureRms=oldCurvature,newEdgeCurvatureRms=newCurvature,
        curvatureRatio=newCurvature/oldCurvature,minShorewardPhaseGradient=minPhaseZ,nearshoreGradientRatio=maxGradientRatio,
        maxRenderPosition=maxPos,maxRenderAngle=maxNormal,maxDu=maxDu,maxDv=maxDv,maxVelocity=maxVel,maxAcceleration=maxAcc,
        maxInterfacePosition=maxInterface,maxInterfaceAngle=maxInterfaceNormal,maxNearInterfaceAngle=maxNearAngle,
        maxOffshorePosition=maxOff,maxNativeWaterlineResidual=maxEdge,nativeTileSeam=maxSeam,
        minAdvanceSpeed=minAdvance,maxRetreatSpeed=maxRetreat,dominantPeriod=2*math.pi/w.omega,
        passed=maxRatio<=0.650001 and minJac>0 and minTriangle>0 and maxPos<0.0001 and maxNormal<0.1
          and maxDu<0.003 and maxDv<0.003 and maxVel<0.04 and maxAcc<0.08
          and maxInterface<0.0001 and maxInterfaceNormal<0.1 and maxNearAngle<0.1 and maxOff<0.0001
          and maxEdge<0.0001 and maxSeam<0.0001 and minAdvance>0 and maxRetreat<0
          and minPhaseZ>0 and maxGradientRatio<=0.20001 and newCurvature<oldCurvature}
end
return table.freeze(Check)
