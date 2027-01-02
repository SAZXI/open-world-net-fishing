--!strict
local Check={}
local function angle(a: Vector3,b: Vector3): number
	return math.deg(math.atan2(a:Cross(b).Magnitude,a:Dot(b)))
end
function Check.run(coords: {Vector2},base: any,shore: any,render: any,baseRender: any): any
	local sc=render.prepare(coords,base)
	local bc=baseRender.prepare(coords,base)
	local sp,sn,bp,bn={},{},{},{}
	local maxOffPos,maxOffAngle,maxOffVelocity,maxOffAcceleration=0,0,0,0
	local maxRenderPos,maxRenderAngle,maxDu,maxDv,maxV,maxA=0,0,0,0,0,0
	local minJac=math.huge
	local maxBaseX,minShoreX=-math.huge,math.huge
	local maxBoundaryAngle=0
	local ratios={0,20,40,60,80,96}
	local measured,expected={},{}
	local count=0
	local minShoreward=math.huge
	for _,w in base.Waves do minShoreward=math.min(minShoreward,w.direction.Y) end
	for _,d in ratios do
		local q=Vector2.new(3,80-d)
		local b=base.sample(q,3.1,false)
		local s=shore.sample(q,3.1,false)
		local origin=Vector3.new(q.X,0,q.Y)
		local delta=b.position-origin
		measured[tostring(d)]=(s.position-origin):Dot(delta)/delta:Dot(delta)
		local u=math.clamp(d/80,0,1)
		expected[tostring(d)]=u^3*(4-3*u)
	end
	for _,t in {0,0.7,3.1,8.4,21.9,127.3} do
		render.write(sc,t,false,sp,sn)
		baseRender.write(bc,t,false,bp,bn)
		for i,q in coords do
			local s=shore.sample(q,t,false)
			maxBaseX=math.max(maxBaseX,bp[i].X)
			minShoreX=math.min(minShoreX,200+sp[i].X)
			maxRenderPos=math.max(maxRenderPos,(sp[i]-s.position).Magnitude)
			maxRenderAngle=math.max(maxRenderAngle,angle(sn[i],s.normal))
			minJac=math.min(minJac,s.du.X*s.dv.Z-s.du.Z*s.dv.X)
			if q.Y<=0 then
				local b=base.sample(q,t,false)
				maxOffPos=math.max(maxOffPos,(sp[i]-bp[i]).Magnitude,(s.position-b.position).Magnitude)
				maxOffAngle=math.max(maxOffAngle,angle(sn[i],bn[i]),angle(s.normal,b.normal))
				maxOffVelocity=math.max(maxOffVelocity,(s.velocity-b.velocity).Magnitude)
				maxOffAcceleration=math.max(maxOffAcceleration,(s.acceleration-b.acceleration).Magnitude)
			end
			-- Full analytic spatial and time derivatives at a bounded subset.
			if i%37==0 or i==#coords then
				local h=0.02
				local a,c=shore.sample(q,t-h,false),shore.sample(q,t+h,false)
				local u=(shore.sample(q+Vector2.new(h,0),t,false).position-shore.sample(q-Vector2.new(h,0),t,false).position)/(2*h)
				local v=(shore.sample(q+Vector2.new(0,h),t,false).position-shore.sample(q-Vector2.new(0,h),t,false).position)/(2*h)
				maxDu=math.max(maxDu,(u-s.du).Magnitude)
				maxDv=math.max(maxDv,(v-s.dv).Magnitude)
				maxV=math.max(maxV,((c.position-a.position)/(2*h)-s.velocity).Magnitude)
				maxA=math.max(maxA,((c.velocity-a.velocity)/(2*h)-s.acceleration).Magnitude)
			end
			count+=1
			if i%512==0 then task.wait() end
		end
		for x=-80,80,4 do
			for _,z in {80,0} do
				local a=shore.sample(Vector2.new(x,z-0.01),t,false)
				local b=shore.sample(Vector2.new(x,z+0.01),t,false)
				maxBoundaryAngle=math.max(maxBoundaryAngle,angle(a.normal,b.normal))
			end
		end
	end
	local ratioError=0
	for _,d in ratios do ratioError=math.max(ratioError,math.abs(measured[tostring(d)]-expected[tostring(d)])) end
	local old=require(game:GetService("ReplicatedStorage"):WaitForChild("FluidShorelineLab06"):WaitForChild("ShoreField"))
    local profile={}
    for _,d in {0,10,20,30,40,48,60,80,96} do
        local z=80-d
        local e06=old.envelope(z)
        local e07=shore.envelope(z)
        local sum=0; local n=0
        for x=-40,40,20 do for ti=0,119 do
            local h=base.sample(Vector2.new(x,z),ti/6,false).position.Y
            sum+=h*h; n+=1
        end end
        local rms=math.sqrt(sum/n)
        profile[tostring(d)]={envelope06=e06,envelope07=e07,baseRms=rms,rms06=e06*rms,rms07=e07*rms}
    end
    return {heightProfile=profile,minShorewardDirection=minShoreward,samples=count,minJacobian=minJac,maxRenderPosition=maxRenderPos,maxRenderAngle=maxRenderAngle,
		minSampledGap=minShoreX-maxBaseX,maxBoundaryNormalAngleDegrees=maxBoundaryAngle,
		maxOffshorePosition=maxOffPos,maxOffshoreAngle=maxOffAngle,maxOffshoreVelocity=maxOffVelocity,
		maxOffshoreAcceleration=maxOffAcceleration,maxDu=maxDu,maxDv=maxDv,maxVelocity=maxV,maxAcceleration=maxA,
		ratios=measured,expectedRatios=expected,maxRatioError=ratioError,
		passed=shore.envelope(60)<0.1 and minShoreward>0 and minJac>0 and minShoreX-maxBaseX>0 and maxRenderPos<=0.0001 and maxRenderAngle<=0.1 and maxOffPos<=0.0001
		and maxOffAngle<=0.1 and maxOffVelocity<=0.0001 and maxOffAcceleration<=0.0001
		and maxDu<0.002 and maxDv<0.002 and maxV<0.025 and maxA<0.04 and ratioError<0.0001}
end
return table.freeze(Check)
