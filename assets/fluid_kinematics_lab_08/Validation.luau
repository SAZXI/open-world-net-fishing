--!strict
local Storage=game:GetService("ReplicatedStorage")
local Lab=Storage:WaitForChild("FluidShorelineLab07")
local Shore=require(Lab:WaitForChild("ShoreField"))
local Render=require(Lab:WaitForChild("ShoreRender"))
local Check={}
local function angle(a: Vector3,b: Vector3): number
    return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b)))
end
function Check.run(near: any,far: any,_shore: any,_render: any,base: any): any
    local np,nn,fp,fn={},{},{},{}
    local minJac=math.huge
    local maxRenderPos,maxRenderAngle,maxOffPos,maxOffAngle=0,0,0,0
    local maxSeamPos,maxSeamAngle,maxDu,maxDv=0,0,0,0
    local minShoreward=math.huge
    local samples=0
    for _,w in base.Waves do minShoreward=math.min(minShoreward,w.direction.Y) end
    for _,t in {0,0.7,3.1,8.4,21.9,127.3} do
        Render.write(near.cache,t,false,np,nn)
        Render.write(far.cache,t,false,fp,fn)
        -- Both caches evaluate the same material labels at the shared boundary.
        for x=1,81 do
            local ni=x
            local fi=80*81+x
            maxSeamPos=math.max(maxSeamPos,(np[ni]-fp[fi]).Magnitude)
            maxSeamAngle=math.max(maxSeamAngle,angle(nn[ni],fn[fi]))
        end
        for _,tile in {near,far} do
            local p,n=if tile==near then np else fp,if tile==near then nn else fn
            for i,q in tile.coords do
                local s=Shore.sample(q,t,false)
                maxRenderPos=math.max(maxRenderPos,(p[i]-s.position).Magnitude)
                maxRenderAngle=math.max(maxRenderAngle,angle(n[i],s.normal))
                minJac=math.min(minJac,s.du.X*s.dv.Z-s.du.Z*s.dv.X)
                if q.Y<=0 then
                    local b=base.sample(q,t,false)
                    maxOffPos=math.max(maxOffPos,(s.position-b.position).Magnitude)
                    maxOffAngle=math.max(maxOffAngle,angle(s.normal,b.normal))
                end
                if i%71==0 then
                    local h=0.02
                    local u=(Shore.sample(q+Vector2.new(h,0),t,false).position-Shore.sample(q-Vector2.new(h,0),t,false).position)/(2*h)
                    local v=(Shore.sample(q+Vector2.new(0,h),t,false).position-Shore.sample(q-Vector2.new(0,h),t,false).position)/(2*h)
                    maxDu=math.max(maxDu,(u-s.du).Magnitude); maxDv=math.max(maxDv,(v-s.dv).Magnitude)
                end
                samples+=1
                if i%512==0 then task.wait() end
            end
        end
    end
    -- Inspect actual native mesh positions in world space at the shared border.
    local nativeSeam=0
    for x=1,81 do
        local a=near.surface.CFrame:PointToWorldSpace(near.mesh:GetPosition(near.vertices[x]))
        local b=far.surface.CFrame:PointToWorldSpace(far.mesh:GetPosition(far.vertices[80*81+x]))
        nativeSeam=math.max(nativeSeam,(a-b).Magnitude)
    end
    local e20=Shore.envelope(60)
    local e80=Shore.envelope(0)
    local eFar=Shore.envelope(-240)
    return {samples=samples,uniqueVertices=13041,allocatedVertices=#near.vertices+#far.vertices,
        nativeTriangles=#near.mesh:GetFaces()+#far.mesh:GetFaces(),
        minJacobian=minJac,minShorewardDirection=minShoreward,maxRenderPosition=maxRenderPos,
        maxRenderAngle=maxRenderAngle,maxSeamPosition=maxSeamPos,maxSeamAngle=maxSeamAngle,
        nativeWorldSeam=nativeSeam,maxOffshorePosition=maxOffPos,maxOffshoreAngle=maxOffAngle,
        maxDu=maxDu,maxDv=maxDv,envelope20=e20,envelope80=e80,envelope320=eFar,
        passed=minJac>0 and minShoreward>0 and maxRenderPos<0.0001 and maxRenderAngle<0.1
          and maxSeamPos<0.0001 and maxSeamAngle<0.1 and nativeSeam<0.0001
          and maxOffPos<0.0001 and maxOffAngle<0.1 and maxDu<0.002 and maxDv<0.002
          and e20<0.1 and e80==1 and eFar==1}
end
return table.freeze(Check)
