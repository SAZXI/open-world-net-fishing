--!strict
-- Shared material-coordinate sampling, identical space/time windows for both fields.
local Validation = {}
local function spectrumStats(field: any): any
	local phases: {{number}} = {}
	for z=-80,80,8 do
		for x=-80,80,8 do
			local p: {number} = {}
			for _,w in field.Waves do
				table.insert(p,w.k*(w.direction.X*x+w.direction.Y*z)+w.phase)
			end
			table.insert(phases,p)
		end
	end
	local sum2, low, high, count = 0, math.huge, -math.huge, 0
	local localRms: {{number}} = {}
	for i=1,#phases do localRms[i]={} end
	-- 240 samples at 0.25 s, grouped into twelve 5 s windows.
	for block=0,11 do
		for i,p in phases do
			local energy = 0
			for step=0,19 do
				local t = (block*20+step)*0.25
				local y = 0
				for j,w in field.Waves do y+=w.a*math.sin(p[j]-w.omega*t) end
				energy+=y*y; sum2+=y*y; count+=1
				low=math.min(low,y); high=math.max(high,y)
			end
			table.insert(localRms[i],math.sqrt(energy/20))
		end
		task.wait()
	end
	-- Average coefficient of variation of local 5 s RMS across the 12 windows.
	local cv = 0
	for _,windows in localRms do
		local mean = 0
		for _,r in windows do mean+=r/#windows end
		local variance = 0
		for _,r in windows do variance+=(r-mean)^2/#windows end
		if mean>0 then cv+=math.sqrt(variance)/mean end
	end
	return {samples=count,rms=math.sqrt(sum2/count),trough=low,crest=high,range=high-low,meanLocalRmsCV=cv/#phases}
end
local function geometryStats(field: any): any
	local minJac, maxV, maxA, excess = math.huge, 0, 0, 0
	local samples = 0
	local dt = 0.02
	for t=0,60,2 do
		for z=-80,80,8 do
			for x=-80,80,8 do
				local q=Vector2.new(x,z)
				local s=field.sample(q,t,false)
				local a=field.sample(q,t-dt,false)
				local b=field.sample(q,t+dt,false)
				minJac=math.min(minJac,s.du.X*s.dv.Z-s.du.Z*s.dv.X)
				maxV=math.max(maxV,((b.position-a.position)/(2*dt)-s.velocity).Magnitude)
				maxA=math.max(maxA,((b.velocity-a.velocity)/(2*dt)-s.acceleration).Magnitude)
				excess=math.max(excess,(b.position-s.position-s.velocity*dt).Magnitude-0.5*35*dt*dt)
				samples+=1
			end
		end
		task.wait()
	end
	return {samples=samples,minJacobian=minJac,maxVelocityError=maxV,maxAccelerationError=maxA,
		maxStepExcess=excess,steepnessBound=field.SteepnessBound,derivatives=field.check()}
end
function Validation.run(baseline: any,candidate: any): any
	local three=spectrumStats(baseline)
	local five=spectrumStats(candidate)
	local g3=geometryStats(baseline)
	local g5=geometryStats(candidate)
	local percent=100*math.abs(five.rms-three.rms)/three.rms
	local passed=percent<=10 and g3.minJacobian>0 and g5.minJacobian>0
		and g3.steepnessBound<1 and g5.steepnessBound<1
		and g3.maxVelocityError<0.025 and g5.maxVelocityError<0.025
		and g3.maxAccelerationError<0.04 and g5.maxAccelerationError<0.04
		and g3.maxStepExcess==0 and g5.maxStepExcess==0
		and g3.derivatives.passed and g5.derivatives.passed
	return {three=three,five=five,geometryThree=g3,geometryFive=g5,rmsDifferencePercent=percent,passed=passed}
end
return table.freeze(Validation)
