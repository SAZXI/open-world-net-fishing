--!strict
-- Lab 02 enlarges coverage only. The Lab 01 parcel field and controls are unchanged.
-- Local-only fluid kinematics experiment. No external assets or production dependencies.
local Assets = game:GetService("AssetService")
local Run = game:GetService("RunService")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
local Storage = game:GetService("ReplicatedStorage")
local Field = require(Storage:WaitForChild("FluidKinematicsLab01"):WaitForChild("ParcelField"))
-- The 80-stud setting is an instrumented A/B control only.
local coverage = if script:GetAttribute("CoverageStuds") == 80 then 80 else 160
local half = coverage/2
local world = Instance.new("Folder")
world.Name = "FluidKinematicsPreview02"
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
gui.Name="FluidKinematicsControls02"; gui.ResetOnSpawn=false
gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
local panel=Instance.new("Frame")
panel.Size=UDim2.fromOffset(296,148); panel.Position=UDim2.fromOffset(12,12)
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
Run:BindToRenderStep("FluidKinematicsCamera02",Enum.RenderPriority.Camera.Value+1,cameraView)
local function refresh()
	status.Text=string.format("%s | %s | %.1f s\n%s | %s",if single then "Single wave" else "Three waves",view,t,
		if paused then "Paused" else "Playing",if tracing then "Parcels on" else "Parcels off")
end
local function button(label: string,x: number,y: number,action: () -> ())
	local b=Instance.new("TextButton")
	b.Size=UDim2.fromOffset(92,28); b.Position=UDim2.fromOffset(x,y)
	b.BackgroundColor3=Color3.fromRGB(55,73,84); b.TextColor3=Color3.new(1,1,1)
	b.TextSize=13; b.Text=label; b.Parent=panel
	b.Activated:Connect(function() action(); cameraView(); refresh() end)
end
button("Single",4,48,function() single=true end)
button("Multi",102,48,function() single=false end)
button("Trace on/off",200,48,function() tracing=not tracing end)
button("Pause/play",4,80,function() paused=not paused end)
button("Grazing",102,80,function() view="Grazing" end)
button("Side",200,80,function() view="Side" end)
button("Overhead",4,112,function() view="Overhead" end)
button("Reset time",102,112,function() t=0 end)
local measuring = false
local updateTimes: {number} = {}
local frameTimes: {number} = {}
local function command(cmd: string)
	if cmd=="Single" then single=true elseif cmd=="Multi" then single=false
	elseif cmd=="Trace" then tracing=not tracing elseif cmd=="Pause" then paused=true
	elseif cmd=="Play" then paused=false elseif cmd=="Reset" then t=0
	elseif cmd=="Measure" then
		table.clear(updateTimes); table.clear(frameTimes); measuring=true
	elseif cmd=="Side" or cmd=="Grazing" or cmd=="Overhead" then view=cmd end
	cameraView(); refresh()
end
gui:GetAttributeChangedSignal("Command"):Connect(function() command(tostring(gui:GetAttribute("Command"))) end)
cameraView(); refresh()
local displayAge=0
local conn=Run.RenderStepped:Connect(function(dt)
	local started=os.clock()
	if not paused then t+=dt end
	displayAge+=dt
	if displayAge>=0.5 then displayAge=0; refresh() end
	for i,q in coords do
		local s=Field.sample(q,t,single)
		positions[i]=s.position; values[i]=s.normal
	end
	mesh:BatchSetValues(vertices,positions)
	mesh:BatchSetValues(normals,values)
	for i,q in labels do
		local p=tracers[i]
		p.Transparency=if tracing then 0 else 1
		if tracing then p.Position=Field.sample(q,t,single).position+height end
	end
	if measuring then
		table.insert(updateTimes,(os.clock()-started)*1000)
		table.insert(frameTimes,dt*1000)
		if #updateTimes>=120 then
			measuring=false
			table.sort(updateTimes); table.sort(frameTimes)
			print("[FluidCoverageBench] "..Http:JSONEncode({coverage=coverage,frames=#updateTimes,
				updateP50=updateTimes[60],updateP95=updateTimes[114],updatePeak=updateTimes[120],
				frameP50=frameTimes[60],frameP95=frameTimes[114],framePeak=frameTimes[120]}))
		end
	end
end)
local check=Field.check()
print("[FluidKinematics02] "..Http:JSONEncode(check))
-- Shared grid indices preserve the original labels in the overlap.
local maxOverlapError, minJacobian, overlapSamples = 0, math.huge, 0
for z=-40,40,2 do
	for x=-40,40,2 do
		local i=((z+half)/2)*N+(x+half)/2+1
		for _,time in {0,3.1,8.4} do
			local actual=Field.sample(coords[i],time,false)
			local original=Field.sample(Vector2.new(x,z),time,false)
			maxOverlapError=math.max(maxOverlapError,(actual.position-original.position).Magnitude,
				(actual.normal-original.normal).Magnitude,(actual.velocity-original.velocity).Magnitude,
				(actual.acceleration-original.acceleration).Magnitude)
			overlapSamples+=1
		end
	end
end
for z=-half,half,4 do
	for x=-half,half,4 do
		for _,time in {0,3.1,8.4} do
			local s=Field.sample(Vector2.new(x,z),time,false)
			minJacobian=math.min(minJacobian,s.du.X*s.dv.Z-s.du.Z*s.dv.X)
		end
	end
end
print("[FluidCoverageGeometry] "..Http:JSONEncode({coverage=coverage,vertices=N*N,triangles=2*(N-1)^2,
	overlapSamples=overlapSamples,maxOverlapError=maxOverlapError,minJacobian=minJacobian}))
gui:SetAttribute("ChecksPassed",check.passed)
gui:SetAttribute("SteepnessBound",Field.SteepnessBound)
script.Destroying:Connect(function()
	conn:Disconnect(); Run:UnbindFromRenderStep("FluidKinematicsCamera02")
	cam.CameraType=oldType; cam.CFrame=oldFrame
	for p,old in hidden do if p.Parent then p.LocalTransparencyModifier=old end end
	gui:Destroy(); world:Destroy(); mesh:Destroy()
end)

