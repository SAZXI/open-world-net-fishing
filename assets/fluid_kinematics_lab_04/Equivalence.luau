--!strict
local Check = {}
function Check.run(Render: any,coords: {Vector2},baseline: any,candidate: any): any
	local maxPosition, maxAngle, maxTrace, maxReset, count = 0,0,0,0,0
	local positions: {Vector3} = table.create(#coords,Vector3.zero)
	local normals: {Vector3} = table.create(#coords,Vector3.yAxis)
	local cases = {
		{name="Three",field=baseline,single=false},
		{name="Five",field=candidate,single=false},
		{name="SingleThree",field=baseline,single=true},
		{name="SingleFive",field=candidate,single=true},
	}
	for _,case in cases do
		local cache=Render.prepare(coords,case.field)
		Render.write(cache,0,case.single,positions,normals)
		local initial=table.clone(positions)
		for _,t in {0,0.02,0.7,3.1,8.4,21.9,127.3,1000} do
			Render.write(cache,t,case.single,positions,normals)
			for i,q in coords do
				local reference=case.field.sample(q,t,case.single)
				maxPosition=math.max(maxPosition,(positions[i]-reference.position).Magnitude)
				local n=normals[i]
				local angle=math.deg(math.atan2(n:Cross(reference.normal).Magnitude,n:Dot(reference.normal)))
				maxAngle=math.max(maxAngle,angle)
				count+=1
				if i%1024==0 then task.wait() end
			end
			for z=-24,24,12 do
				for x=-24,24,12 do
					local i=((z+80)/2)*81+(x+80)/2+1
					local reference=case.field.sample(Vector2.new(x,z),t,case.single).position
					maxTrace=math.max(maxTrace,(positions[i]-reference).Magnitude)
				end
			end
		end
		Render.write(cache,0,case.single,positions,normals)
		for i,p in initial do maxReset=math.max(maxReset,(p-positions[i]).Magnitude) end
		task.wait()
	end
	return {samples=count,maxPosition=maxPosition,maxNormalAngleDegrees=maxAngle,maxTracePosition=maxTrace,
		maxResetPosition=maxReset,passed=maxPosition<=0.0001 and maxAngle<=0.1 and maxTrace<=0.0001 and maxReset==0}
end
return table.freeze(Check)
