--!strict
local Storage=game:GetService("ReplicatedStorage")
local Lab=script.Parent
local Field=require(Lab:WaitForChild("RefractionField"))
local Render=require(Lab:WaitForChild("RefractionRender"))
local Calm=require(Storage:WaitForChild("FluidShorelineLab07"):WaitForChild("ShoreField"))
local Check={}
local function angle(a: Vector3,b: Vector3): number
    return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b)))
end
function Check.run(near: any,far: any,base: any): any
    local np,nn,fp,fn={},{},{},{}
    local minJac,minLambda=math.huge,math.huge
    local maxSeam,maxSeamAngle,maxRender,maxNormal=0,0,0,0
    local maxOff,maxOffV,maxOffA,maxOffAngle=0,0,0,0
    local maxDu,maxDv,maxV,maxA,maxPhaseDerivative=0,0,0,0,0
    local count=0
    for _,t in {0,0.7,3.1,8.4,21.9,127.3} do
        Render.write(near.cache,t,false,np,nn)
        Render.write(far.cache,t,false,fp,fn)
        for x=1,81 do
            local j=80*81+x
            maxSeam=math.max(maxSeam,(np[x]-fp[j]).Magnitude)
            maxSeamAngle=math.max(maxSeamAngle,angle(nn[x],fn[j]))
        end
        for _,tile in {near,far} do
            local p,n=if tile==near then np else fp,if tile==near then nn else fn
            for i,q in tile.coords do
                local s=Field.sample(q,t,false)
                minJac=math.min(minJac,s.du.X*s.dv.Z-s.du.Z*s.dv.X)
                maxRender=math.max(maxRender,(p[i]-s.position).Magnitude)
                maxNormal=math.max(maxNormal,angle(n[i],s.normal))
                if q.Y<=-40 then
                    local b=Calm.sample(q,t,false)
                    maxOff=math.max(maxOff,(s.position-b.position).Magnitude)
                    maxOffV=math.max(maxOffV,(s.velocity-b.velocity).Magnitude)
                    maxOffA=math.max(maxOffA,(s.acceleration-b.acceleration).Magnitude)
                    maxOffAngle=math.max(maxOffAngle,angle(s.normal,b.normal))
                end
                if i%131==0 then
                    local h=0.02
                    local before,after=Field.sample(q,t-h,false),Field.sample(q,t+h,false)
                    local u=(Field.sample(q+Vector2.new(h,0),t,false).position-Field.sample(q-Vector2.new(h,0),t,false).position)/(2*h)
                    local v=(Field.sample(q+Vector2.new(0,h),t,false).position-Field.sample(q-Vector2.new(0,h),t,false).position)/(2*h)
                    maxDu=math.max(maxDu,(u-s.du).Magnitude); maxDv=math.max(maxDv,(v-s.dv).Magnitude)
                    maxV=math.max(maxV,((after.position-before.position)/(2*h)-s.velocity).Magnitude)
                    maxA=math.max(maxA,((after.velocity-before.velocity)/(2*h)-s.acceleration).Magnitude)
                    for j=1,#base.Waves do
                        local qa,qb=q-Vector2.new(0,h),q+Vector2.new(0,h)
                        local a=Field.spatial(j,qa)
                        local b=Field.spatial(j,qb)
                        local m=Field.spatial(j,q)
                        maxPhaseDerivative=math.max(maxPhaseDerivative,math.abs((b.phase-a.phase)/(qb.Y-qa.Y)-m.kz))
                    end
                end
                count+=1
                if i%256==0 then task.wait() end
            end
        end
    end
    local nativeSeam=0
    for x=1,81 do
        local a=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[x]))
        local b=far.surface.CFrame:PointToWorldSpace(far.mesh:GetPosition(far.vertices[80*81+x]))
        nativeSeam=math.max(nativeSeam,(a-b).Magnitude)
    end
    local profiles={}
    for _,d in {160,120,100,80,60,40,20,0} do
        local row={}
        for j,w in base.Waves do
            local s=Field.spatial(j,Vector2.new(0,80-d))
            local lambda=2*math.pi/s.k
            minLambda=math.min(minLambda,lambda)
            row[tostring(j)]={wavelength=lambda,phaseSpeed=w.omega/s.k,dirX=s.dx,dirZ=s.dz,kx=s.kx,kz=s.kz}
        end
        profiles[tostring(d)]=row
    end
    local e20=Calm.envelope(60)
    return {samples=count,minJacobian=minJac,minWavelength=minLambda,gridIntervalsPerShortest=minLambda/2,
        maxSeamPosition=maxSeam,maxSeamAngle=maxSeamAngle,nativeWorldSeam=nativeSeam,
        maxRenderPosition=maxRender,maxRenderAngle=maxNormal,maxOffshorePosition=maxOff,
        maxOffshoreVelocity=maxOffV,maxOffshoreAcceleration=maxOffA,maxOffshoreAngle=maxOffAngle,
        maxDu=maxDu,maxDv=maxDv,maxVelocity=maxV,maxAcceleration=maxA,maxPhaseDerivative=maxPhaseDerivative,
        envelope20=e20,profiles=profiles,
        passed=minJac>0 and minLambda>=8-1e-6 and maxSeam<0.0001 and maxSeamAngle<0.1 and nativeSeam<0.0001
          and maxRender<0.0001 and maxNormal<0.1 and maxOff<0.0001 and maxOffV<0.0001 and maxOffA<0.0001
          and maxOffAngle<0.1 and maxDu<0.002 and maxDv<0.002 and maxV<0.025 and maxA<0.04
          and maxPhaseDerivative<0.0001 and e20<0.1}
end
return table.freeze(Check)
