--!strict
local Storage=game:GetService("ReplicatedStorage")
local Swash=require(script.Parent:WaitForChild("SwashField"))
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Check={}
local function angle(a: Vector3,b: Vector3): number
    return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b)))
end
function Check.run(near: any,_far: any,_base: any,tNow: number,ramp: Part): any
    local minJac,minTriangle,minClearance=math.huge,math.huge,math.huge
    local maxInterface,maxInterfaceAngle,maxNearAngle=0,0,0
    local maxDu,maxDv,maxVelocity=0,0,0
    local minDelta,maxDelta=math.huge,-math.huge
    local minAdvance,maxRetreat=math.huge,-math.huge
    local maxEdgeResidual,maxNativeInterface,maxRampError=0,0,0
    local samples=0
    for ti=0,15 do
        local t=ti*0.9+0.013
        for x=-80,80,2 do
            local a,b=Swash.sample(Vector2.new(x,68),t,false),Calm.sample(Vector2.new(x,68),t,false)
            maxInterface=math.max(maxInterface,(a.position-b.position).Magnitude)
            maxInterfaceAngle=math.max(maxInterfaceAngle,angle(a.normal,b.normal))
            local close=Swash.sample(Vector2.new(x,68.001),t,false)
            maxNearAngle=math.max(maxNearAngle,angle(close.normal,b.normal))
            local row={}
            for z=68,80,2 do
                local q=Vector2.new(x,z)
                local s=Swash.sample(q,t,false)
                minJac=math.min(minJac,s.du.X*s.dv.Z-s.du.Z*s.dv.X)
                minClearance=math.min(minClearance,s.position.Y-(s.position.Z-80)/8)
                table.insert(row,s.position)
                samples+=1
                if z==80 then
                    maxEdgeResidual=math.max(maxEdgeResidual,math.abs(s.position.Y-(s.position.Z-80)/8))
                end
                if x%8==0 and z>68 and z<80 then
                    local h=0.01
                    local qa,qb=q-Vector2.new(h,0),q+Vector2.new(h,0)
                    local qc,qd=q-Vector2.new(0,h),q+Vector2.new(0,h)
                    local du=(Swash.sample(qb,t,false).position-Swash.sample(qa,t,false).position)/(qb.X-qa.X)
                    local dv=(Swash.sample(qd,t,false).position-Swash.sample(qc,t,false).position)/(qd.Y-qc.Y)
                    local vel=(Swash.sample(q,t+h,false).position-Swash.sample(q,t-h,false).position)/(2*h)
                    maxDu=math.max(maxDu,(du-s.du).Magnitude); maxDv=math.max(maxDv,(dv-s.dv).Magnitude)
                    maxVelocity=math.max(maxVelocity,(vel-s.velocity).Magnitude)
                end
            end
            -- A grid column and the next column form the same triangles as the native mesh.
            if x<80 then
                for j=1,6 do
                    local q0=Vector2.new(x+2,68+(j-1)*2)
                    local q1=Vector2.new(x+2,68+j*2)
                    local c,d=Swash.sample(q0,t,false).position,Swash.sample(q1,t,false).position
                    local a0,a1=row[j],row[j+1]
                    local function det(u: Vector3,v: Vector3): number return u.X*v.Z-u.Z*v.X end
                    minTriangle=math.min(minTriangle,det(c-a0,a1-a0),det(d-c,a1-c))
                end
            end
            if x%16==0 then task.wait() end
        end
    end
    for x=-80,80,2 do
        local offset=0.35*math.sin(2*math.pi*x/60+0.7)
        for cycle=0,3 do
            for _,f in {0,0.05,0.15,0.25,0.30,0.40,0.50,0.65,0.80,0.95} do
                local t=3.6*(cycle+f)-offset
                local d,_,dt=Swash.edge(x,t)
                minDelta=math.min(minDelta,d); maxDelta=math.max(maxDelta,d)
                if f>=0.05 and f<=0.30 then minAdvance=math.min(minAdvance,dt) end
                if f>=0.40 and f<=0.95 then maxRetreat=math.max(maxRetreat,dt) end
            end
        end
        local col=(x+80)/2+1
        local edge=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[80*81+col]))
        maxEdgeResidual=math.max(maxEdgeResidual,math.abs((edge.Y-8)-(edge.Z-80)/8))
        local interface=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[74*81+col]))
        local expected=Calm.sample(Vector2.new(x,68),tNow,false).position+Vector3.new(200,8,0)
        maxNativeInterface=math.max(maxNativeInterface,(interface-expected).Magnitude)
    end
    for _,z in {68,80,96} do
        local localPoint=Vector3.new(0,0.5,(z-82)*math.sqrt(1+1/64))
        local p=ramp.CFrame:PointToWorldSpace(localPoint)
        maxRampError=math.max(maxRampError,math.abs((p.Y-8)-(p.Z-80)/8))
    end
    return {samples=samples,minJacobian=minJac,minTriangleAreaXZ=minTriangle,minWaterClearance=minClearance,
        maxInterfacePosition=maxInterface,maxInterfaceAngle=maxInterfaceAngle,maxNearInterfaceAngle=maxNearAngle,
        maxNativeInterface=maxNativeInterface,maxWaterlineRampResidual=maxEdgeResidual,maxRampError=maxRampError,
        maxDu=maxDu,maxDv=maxDv,maxVelocity=maxVelocity,minDelta=minDelta,maxDelta=maxDelta,
        minAdvanceSpeed=minAdvance,maxRetreatSpeed=maxRetreat,
        passed=minJac>0 and minTriangle>0 and minClearance>=-0.0001 and maxInterface<0.0001
          and maxInterfaceAngle<0.1 and maxNativeInterface<0.0002 and maxEdgeResidual<0.0001
          and maxRampError<0.0001 and maxDu<0.003 and maxDv<0.003 and maxVelocity<0.04
          and minDelta>=-2.0001 and maxDelta<=5.0001 and minAdvance>0 and maxRetreat<0}
end
return table.freeze(Check)
