--!strict
local Storage=game:GetService("ReplicatedStorage")
local Lab=script.Parent
local Ocean=require(Lab:WaitForChild("OceanField"))
local Render=require(Lab:WaitForChild("OceanRender"))
local Surf=require(Storage:WaitForChild("FluidShorelineLab13"):WaitForChild("SurfField"))
local SurfRender=require(Storage:WaitForChild("FluidShorelineLab13"):WaitForChild("SurfRender"))
local Check={}
local function det(a: Vector3,b: Vector3): number return a.X*b.Z-a.Z*b.X end
local function angle(a: Vector3,b: Vector3): number return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b))) end
function Check.run(near: any,far: any,base: any,_t: number,_ramp: Part,cn: any,cf: any,cs: any): any
    local minJac,minTri=math.huge,math.huge
    local maxPos,maxNormal,maxDu,maxDv,maxVel,maxAcc=0,0,0,0,0,0
    local maxInterface,maxAngle,maxSeam,maxEdge=0,0,0,0
    local maxGroupError,maxPhaseError,maxSpeedRatioError=0,0,0
    local steep=0
    local windMax=1+0.08*2*math.sin(0.18/2)
    for j,w in base.Waves do
        steep+=2*Ocean.Normalization*windMax*(1+Ocean.groupWeight(j))*w.b*w.k
        local cp,cg=w.omega/w.k,w.omega/(2*w.k)
        maxSpeedRatioError=math.max(maxSpeedRatioError,math.abs(cg/cp-0.5))
        local dt=1.7
        local p0=w.k*12+w.phase
        local p1=w.k*(12+cp*dt)-w.omega*dt+w.phase
        maxPhaseError=math.max(maxPhaseError,math.abs(p1-p0))
        local g0=Ocean.GroupK*12+Ocean.groupPhase(j)
        local g1=Ocean.GroupK*(12+cg*dt-cg*dt)+Ocean.groupPhase(j)
        maxGroupError=math.max(maxGroupError,math.abs(g1-g0))
    end
    local metrics={}
    local n,baseSq=0,0
    local sums={[1.5]=0,[2]=0}
    local peaks={[1.5]=0,[2]=0}
    local basePeak=0
    -- Height statistics on the offshore patch, sampled every 8 studs and 1 s.
    for t=0,60 do
        local winds=Ocean.wind(t)
        for x=-80,80,8 do for z=-240,-32,8 do
            local original,modified=0,0
            for j,w in base.Waves do
                local dot=w.direction.X*x+w.direction.Y*z
                local sn=math.sin(w.k*dot-w.omega*t+w.phase)
                local cg=w.omega/(2*w.k)
                local group=1+Ocean.groupWeight(j)*math.cos(Ocean.GroupK*(dot-cg*t)+Ocean.groupPhase(j))
                original+=w.a*sn
                modified+=w.a*sn*winds[j].v*group*Ocean.Normalization
            end
            baseSq+=original*original; basePeak=math.max(basePeak,math.abs(original)); n+=1
            for _,g in {1.5,2} do
                sums[g]+=(g*modified)^2
                peaks[g]=math.max(peaks[g],math.abs(g*modified))
            end
        end end
        task.wait()
    end
    for _,g in {1.5,2} do
        metrics[tostring(g)]={rms=math.sqrt(sums[g]/n),rmsRatio=math.sqrt(sums[g]/baseSq),
            peakAbs=peaks[g],peakRatio=peaks[g]/basePeak}
    end
    for _,g in {1.5,2} do
        for _,t in {0,0.37,1.1,2.7,5.3,11.9} do
            local pos,norm={},{}
            Render.write(cn,near.cache,t,g,pos,norm)
            SurfRender.write(cs,near.cache,t,pos,norm)
            for z=-80,80,2 do
                local row={}
                for x=-80,80,2 do
                    local q=Vector2.new(x,z)
                    local s=Ocean.sample(q,t,g)
                    minJac=math.min(minJac,det(s.du,s.dv))
                    table.insert(row,s.position)
                    local i=(z+80)/2*81+(x+80)/2+1
                    maxPos=math.max(maxPos,(pos[i]-s.position).Magnitude)
                    maxNormal=math.max(maxNormal,angle(norm[i],s.normal))
                    if z>=32 then
                        local b=Surf.sample(q,t,false)
                        maxInterface=math.max(maxInterface,(s.position-b.position).Magnitude)
                        maxAngle=math.max(maxAngle,angle(s.normal,b.normal))
                    end
                    if x%20==0 and z%8==0 and z<32 then
                        local h=0.01
                        local l,r=Ocean.sample(q-Vector2.new(h,0),t,g),Ocean.sample(q+Vector2.new(h,0),t,g)
                        local a,b=Ocean.sample(q-Vector2.new(0,h),t,g),Ocean.sample(q+Vector2.new(0,h),t,g)
                        maxDu=math.max(maxDu,((r.position-l.position)/(2*h)-s.du).Magnitude)
                        maxDv=math.max(maxDv,((b.position-a.position)/(2*h)-s.dv).Magnitude)
                        local before,after=Ocean.sample(q,t-h,g),Ocean.sample(q,t+h,g)
                        maxVel=math.max(maxVel,((after.position-before.position)/(2*h)-s.velocity).Magnitude)
                        local ht=0.001
                        local va,vb=Ocean.sample(q,t-ht,g).velocity,Ocean.sample(q,t+ht,g).velocity
                        maxAcc=math.max(maxAcc,((vb-va)/(2*ht)-s.acceleration).Magnitude)
                    end
                end
                if z<80 then for j=1,80 do
                    local x=-80+2*(j-1)
                    local a,b=row[j],row[j+1]
                    local c=Ocean.sample(Vector2.new(x,z+2),t,g).position
                    local d=Ocean.sample(Vector2.new(x+2,z+2),t,g).position
                    minTri=math.min(minTri,det(b-a,c-a),det(d-b,c-b))
                end end
                task.wait()
            end
            local fp,fn={},{}
            Render.write(cf,far.cache,t,g,fp,fn)
            for z=-240,-80,8 do for x=-80,80,8 do
                local i=(z+240)/2*81+(x+80)/2+1
                local s=Ocean.sample(Vector2.new(x,z),t,g)
                maxPos=math.max(maxPos,(fp[i]-s.position).Magnitude)
                maxNormal=math.max(maxNormal,angle(fn[i],s.normal))
            end end
        end
    end
    for col=1,81 do
        local a=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[col]))
        local b=far.surface.CFrame:PointToWorldSpace(far.mesh:GetPosition(far.vertices[80*81+col]))
        maxSeam=math.max(maxSeam,(a-b).Magnitude)
        local edge=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[80*81+col]))
        maxEdge=math.max(maxEdge,math.abs((edge.Y-8)-(edge.Z-80)/8))
    end
    return {passed=steep<1 and minJac>0 and minTri>0 and maxPos<0.0001 and maxNormal<0.1
        and maxDu<0.004 and maxDv<0.004 and maxVel<0.05 and maxAcc<0.08
        and maxInterface<0.0001 and maxAngle<0.1 and maxSeam<0.0001 and maxEdge<0.0001
        and math.abs(metrics["1.5"].rmsRatio-1.5)<0.05 and math.abs(metrics["2"].rmsRatio-2)<0.07
        and maxGroupError<0.000001 and maxPhaseError<0.000001 and maxSpeedRatioError<0.000001,
        samplesForRms=n,baselineRms=math.sqrt(baseSq/n),baselinePeakAbs=basePeak,heights=metrics,
        carrierSteepnessUpperBound=steep,minJacobian=minJac,minTriangleAreaXZ=minTri,maxRenderPosition=maxPos,
        maxRenderAngle=maxNormal,maxDu=maxDu,maxDv=maxDv,maxVelocity=maxVel,maxAcceleration=maxAcc,
        maxShorePosition=maxInterface,maxShoreAngle=maxAngle,nativeTileSeam=maxSeam,waterlineResidual=maxEdge,
        groupTransportError=maxGroupError,phaseTransportError=maxPhaseError,deepGroupPhaseRatioError=maxSpeedRatioError}
end
return table.freeze(Check)
