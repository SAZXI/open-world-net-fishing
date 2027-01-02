--!strict
-- Lab 04 compares the original and render-only optimized evaluators.
-- Local-only fluid kinematics experiment. No external assets or production dependencies.
local Assets = game:GetService("AssetService")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Storage = game:GetService("ReplicatedStorage")
local Baseline = require(Storage:WaitForChild("FluidKinematicsLab01"):WaitForChild("ParcelField"))
local Candidate = require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Lab = Storage:WaitForChild("FluidKinematicsLab04")
local RenderField = require(Lab:WaitForChild("RenderField"))
local Equivalence = require(Lab:WaitForChild("Equivalence"))
local Field = Candidate
local spectrum = "Five"
local optimized, profiling, benchmarking, validating = false, false, false, false
local benchmark: () -> ()
local baselineCache: any = nil
local candidateCache: any = nil
-- The 80-stud setting is an instrumented A/B control only.
local coverage = 160
local half = coverage/2
local world = Instance.new("Folder")
world.Name = "FluidKinematicsPreview04"
world.Parent = workspace
local function part(name: string, size: Vector3, cf: CFrame, color: Color3): Part
	local p = Instance.new("Part")
	p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color
	p.Material=Enum.Material.SmoothPlastic
	p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
	p.Parent=world
	return p
end
-- Fixed reference grid, below the moving surface.
for n=-half,half,8 do
	part("GridX",Vector3.new(coverage,0.04,0.08),CFrame.new(0,4,n),Color3.fromRGB(125,130,135))
	part("GridZ",Vector3.new(0.08,0.04,coverage),CFrame.new(n,4,0),Color3.fromRGB(125,130,135))
end
local single, tracing, paused = false, true, false
local t = 0
local height = Vector3.new(0,8,0)
local mesh = Assets:CreateEditableMesh()
assert(mesh, "EditableMesh allocation failed")
local vertices, normals, coords, positions, values = {}, {}, {}, {}, {}
local N = coverage/2+1
for z=0,N-1 do
	for x=0,N-1 do
		local q = Vector2.new(-half+x*2,-half+z*2)
		local sample = Field.sample(q,t,single)
		local i = #coords+1
		coords[i]=q; positions[i]=sample.position; values[i]=sample.normal
		vertices[i]=mesh:AddVertex(sample.position)
		normals[i]=mesh:AddNormal(sample.normal)
	end
end
local function face(a: number,b: number,c: number)
	local f=mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
	mesh:SetFaceNormals(f,{normals[a],normals[b],normals[c]})
end
for z=0,N-2 do
	for x=0,N-2 do
		local a=z*N+x+1
		face(a,a+N,a+1); face(a+1,a+N,a+N+1)
	end
end
local function prepareCaches()
	if not baselineCache then baselineCache=RenderField.prepare(coords, Baseline) end
	if not candidateCache then candidateCache=RenderField.prepare(coords, Candidate) end
end
local function setOptimized(value: boolean)
	if value then prepareCaches() end
	optimized=value
end
local surface=Assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
surface.Name="MovingMaterialSurface"
surface.Anchored=true; surface.CanCollide=false; surface.CanTouch=false; surface.CanQuery=false
surface.Material=Enum.Material.SmoothPlastic
surface.Color=Color3.fromRGB(79,133,158)
surface.Reflectance=0
surface.Transparency=0.08
surface.CFrame=CFrame.new(height)
surface.Parent=world
local labels: {Vector2} = {}
local tracers: {Part} = {}
for z=-24,24,12 do
	for x=-24,24,12 do
		table.insert(labels,Vector2.new(x,z))
		local p=part("MaterialParcel",Vector3.new(0.7,0.7,0.7),CFrame.new(0,0,0),Color3.fromRGB(255,207,117))
		p.Shape=Enum.PartType.Ball
		table.insert(tracers,p)
	end
end
local gui=Instance.new("ScreenGui")
gui.Name="FluidKinematicsControls04"; gui.ResetOnSpawn=false
gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local panel=Instance.new("Frame")
panel.Size=UDim2.fromOffset(296,184); panel.Position=UDim2.fromOffset(12,12)
panel.BackgroundColor3=Color3.fromRGB(28,36,42); panel.Parent=gui
local status=Instance.new("TextLabel")
status.Size=UDim2.new(1,-8,0,44); status.Position=UDim2.fromOffset(4,2)
status.BackgroundTransparency=1; status.TextColor3=Color3.new(1,1,1)
status.TextSize=14; status.Parent=panel
local cam=workspace.CurrentCamera :: Camera
local oldType, oldFrame=cam.CameraType,cam.CFrame
-- Keep the spawned avatar out of the motion study's camera view.
local hidden: {[BasePart]: number} = {}
local character=Players.LocalPlayer.Character
if character then
	for _,v in character:GetDescendants() do
		if v:IsA("BasePart") then
			hidden[v]=v.LocalTransparencyModifier
			v.LocalTransparencyModifier=1
		end
	end
end
local view="Grazing"
local function cameraView()
	cam.CameraType=Enum.CameraType.Scriptable
	local pos=if view=="Side" then Vector3.new(75,14,0) elseif view=="Overhead" then Vector3.new(0,105,0.1) else Vector3.new(30,16,68)
	cam.CFrame=CFrame.lookAt(pos,Vector3.new(0,8,0))
end
-- Keep the same fixed review camera if Studio's command bridge restores it.
Run:BindToRenderStep("FluidKinematicsCamera04",Enum.RenderPriority.Camera.Value+1,cameraView)
local function refresh()
	status.Text=string.format("%s | %s | %.1f s\n%s | %s | %s",if single then "Single wave" else spectrum.." waves",view,t,
		if paused then "Paused" else "Playing",if tracing then "Parcels on" else "Parcels off",if optimized then "Optimized" else "Original")
	gui:SetAttribute("Renderer",if optimized then "Optimized" else "Original")
end
local function button(label: string,x: number,y: number,action: () -> ())
	local b=Instance.new("TextButton")
	b.Size=UDim2.fromOffset(92,28); b.Position=UDim2.fromOffset(x,y)
	b.BackgroundColor3=Color3.fromRGB(55,73,84); b.TextColor3=Color3.new(1,1,1)
	b.TextSize=13; b.Text=label; b.Parent=panel
	b.Activated:Connect(function()
		if profiling or benchmarking or validating then return end
		action(); cameraView(); refresh()
	end)
end
button("Single",4,48,function() single=true end)
button("Three",102,48,function() single=false; spectrum="Three"; Field=Baseline end)
button("Trace on/off",200,48,function() tracing=not tracing end)
button("Pause/play",4,80,function() paused=not paused end)
button("Grazing",102,80,function() view="Grazing" end)
button("Side",200,80,function() view="Side" end)
button("Overhead",4,112,function() view="Overhead" end)
button("Reset time",102,112,function() t=0 end)
button("Five",200,112,function() single=false; spectrum="Five"; Field=Candidate end)
button("Original",4,144,function() setOptimized(false) end)
button("Optimized",102,144,function() setOptimized(true) end)
button("Bench",200,144,function() task.spawn(benchmark) end)
local collecting = false
local sampleCount = 0
local stageTimes: {[string]: {number}} = {}
local heapStart, heapPeak = 0, 0
local function statistics(values: {number}): any
	table.sort(values)
	local n=#values
	if n==0 then return {n=0} end
	return {n=n,p50=values[math.ceil(n*0.50)],p95=values[math.ceil(n*0.95)],peak=values[n]}
end
local function profile(seconds: number,round: number)
	if profiling then return end
	profiling=true
	task.wait(3)
	stageTimes={field=table.create(5000),positions=table.create(5000),normals=table.create(5000),
		trace=table.create(5000),total=table.create(5000),frame=table.create(5000)}
	sampleCount=0
	heapStart=gcinfo(); heapPeak=heapStart
	collecting=true
	task.wait(seconds)
	collecting=false
	local result={spectrum=spectrum,renderer=if optimized then "Optimized" else "Original",round=round,seconds=seconds,frames=sampleCount,
		heapStartKiB=heapStart,heapPeakKiB=heapPeak,heapEndKiB=gcinfo(),stages={}}
	for name,values in stageTimes do result.stages[name]=statistics(values) end
	print("[FluidRenderProfile] "..Http:JSONEncode(result))
	profiling=false
end
benchmark=function()
	if benchmarking or profiling or validating then return end
	benchmarking=true
	prepareCaches()
	Field=Candidate; spectrum="Five"; single=false; paused=false; tracing=true; view="Grazing"
	cameraView()
	for round=1,2 do
		local order=if round==1 then {false,true} else {true,false}
		for _,useOptimized in order do
			optimized=useOptimized
			t=0; refresh()
			profile(30,round)
		end
	end
	optimized=true; t=0; benchmarking=false; refresh()
end
local function validate()
	if validating or profiling or benchmarking then return end
	validating=true
	task.spawn(function()
		local ok,result=pcall(Equivalence.run,RenderField,coords,Baseline,Candidate)
		if ok then
			print("[FluidRenderEquivalence] "..Http:JSONEncode(result))
			gui:SetAttribute("ChecksPassed",result.passed)
		else
			warn("[FluidRenderEquivalence] "..tostring(result))
			gui:SetAttribute("ChecksPassed",false)
		end
		validating=false
	end)
end
local function command(cmd: string)
	if profiling or benchmarking or validating then return end
	if cmd=="Single" then single=true elseif cmd=="Multi" or cmd=="Three" then single=false; spectrum="Three"; Field=Baseline
	elseif cmd=="Five" then single=false; spectrum="Five"; Field=Candidate
	elseif cmd=="Trace" then tracing=not tracing elseif cmd=="Pause" then paused=true
	elseif cmd=="Play" then paused=false elseif cmd=="Reset" then t=0
	elseif cmd=="Original" then setOptimized(false)
	elseif cmd=="Optimized" then setOptimized(true)
	elseif cmd=="Profile" then task.spawn(profile,8,0)
	elseif cmd=="Bench" then task.spawn(benchmark)
	elseif cmd=="Validate" then validate()
	elseif cmd=="Side" or cmd=="Grazing" or cmd=="Overhead" then view=cmd end
	cameraView(); refresh()
end
gui:GetAttributeChangedSignal("Command"):Connect(function() command(tostring(gui:GetAttribute("Command"))) end)
cameraView(); refresh()
local displayAge=0
local conn=Run.RenderStepped:Connect(function(dt)
	if validating then return end
	local start=os.clock()
	if not paused then t+=dt end
	displayAge+=dt
	if displayAge>=0.5 then displayAge=0; refresh() end
	local fieldStart=os.clock()
	if optimized then
		RenderField.write(if Field==Candidate then candidateCache else baselineCache,t,single,positions,values)
	else
		for i,q in coords do
			local s=Field.sample(q,t,single)
			positions[i]=s.position; values[i]=s.normal
		end
	end
	local fieldEnd=os.clock()
	mesh:BatchSetValues(vertices,positions)
	local positionEnd=os.clock()
	mesh:BatchSetValues(normals,values)
	local normalEnd=os.clock()
	for i,q in labels do
		local p=tracers[i]
		p.Transparency=if tracing then 0 else 1
		if tracing then p.Position=Field.sample(q,t,single).position+height end
	end
	local finish=os.clock()
	if collecting and sampleCount<5000 then
		sampleCount+=1
		local i=sampleCount
		stageTimes.field[i]=(fieldEnd-fieldStart)*1000
		stageTimes.positions[i]=(positionEnd-fieldEnd)*1000
		stageTimes.normals[i]=(normalEnd-positionEnd)*1000
		stageTimes.trace[i]=(finish-normalEnd)*1000
		stageTimes.total[i]=(finish-start)*1000
		stageTimes.frame[i]=dt*1000
		heapPeak=math.max(heapPeak,gcinfo())
	end
end)
script.Destroying:Connect(function()
	conn:Disconnect(); Run:UnbindFromRenderStep("FluidKinematicsCamera04")
	cam.CameraType=oldType; cam.CFrame=oldFrame
	for p,old in hidden do if p.Parent then p.LocalTransparencyModifier=old end end
	gui:Destroy(); world:Destroy(); mesh:Destroy()
end)



