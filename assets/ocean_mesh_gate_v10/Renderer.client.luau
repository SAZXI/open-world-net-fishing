--!strict
-- Isolated V10 lab. No production dependencies. All mesh contents regenerate on Play.
local Assets = game:GetService("AssetService")
local Storage = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local World = game:GetService("Workspace")
local Players = game:GetService("Players")
local Http = game:GetService("HttpService")
while not World:GetAttribute("OceanGateReady") do
	World:GetAttributeChangedSignal("OceanGateReady"):Wait()
end
local V7 = require(Storage:WaitForChild("OceanCandidateField"))
local V9 = require(Storage:WaitForChild("OceanDirectionalFieldV10"))
local Opt = require(Storage:WaitForChild("OceanOptimizedFieldV10"))
local camera = World.CurrentCamera
while not camera do
	World:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = World.CurrentCamera
end
local cam = camera :: Camera
local gui = Instance.new("ScreenGui")
gui.Name = "OceanV10Controls"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(330, 212)
panel.Position = UDim2.fromOffset(12, 12)
panel.BackgroundColor3 = Color3.fromRGB(20, 35, 47)
panel.Parent = gui
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 62)
status.Position = UDim2.fromOffset(6, 2)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.new(1,1,1)
status.TextWrapped = true
status.TextSize = 14
status.Parent = panel
local views = {
	{Vector3.new(23,13,87),Vector3.new(0,0,0)},
	{Vector3.new(24,85,25),Vector3.new(0,0,0)},
	{Vector3.new(12,5,28),Vector3.new(0,0,-65)},
	{Vector3.new(80,7,-210),Vector3.new(0,0,-350)},
}
local mode, view = "Native", 1
local frozen, busy, benchmarking, alive = false, false, false, true
local held, epoch = 12, World:GetServerTimeNow()
local benchTime: number? = nil
local function waveTime(): number
	return benchTime or (if frozen then held else World:GetServerTimeNow()-epoch+12)
end
local function setView()
	local offset = if mode == "Native" then Vector3.new(160,0,0) else Vector3.new(2048,0,0)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 65
	cam.CFrame = CFrame.lookAt(views[view][1]+offset,views[view][2]+offset)
end
Run:BindToRenderStep("OceanV10Camera",Enum.RenderPriority.Camera.Value+1,setView)
type Surface = {
	mesh: EditableMesh, part: MeshPart, images: {EditableImage},
	vertices: {number}, normals: {number}, coords: {Vector2},
	prepared: {any}, positions: {Vector3}, normalValues: {Vector3},
	active: {number}, activeNormals: {number}, indices: {number},
	activePositions: {Vector3}, activeValues: {Vector3},
}
local surface: Surface? = nil
local function release()
	local s = surface
	surface = nil
	if not s then return end
	s.part:Destroy()
	s.mesh:Destroy()
	for _, im in s.images do im:Destroy() end
end
local function grid(): {number}
	local positive = {}
	for x=2,32,2 do table.insert(positive,x) end
	for x=36,64,4 do table.insert(positive,x) end
	for x=72,112,8 do table.insert(positive,x) end
	for x=128,192,16 do table.insert(positive,x) end
	for x=224,352,32 do table.insert(positive,x) end
	for x=416,608,64 do table.insert(positive,x) end
	for _,x in {736,864,1024} do table.insert(positive,x) end
	local axis = {}
	for i=#positive,1,-1 do table.insert(axis,-positive[i]) end
	table.insert(axis,0)
	for _,x in positive do table.insert(axis,x) end
	return axis
end
local function texture(part: MeshPart, images: {EditableImage})
	local function image(size: number): EditableImage
		local im = Assets:CreateEditableImage({Size=Vector2.new(size,size)})
		assert(im,"Image allocation failed")
		table.insert(images,im)
		return im
	end
	local color, rough = image(128), image(16)
	color:DrawRectangle(Vector2.zero,Vector2.new(128,128),Color3.fromRGB(38,121,141),0,Enum.ImageCombineType.Overwrite)
	rough:DrawRectangle(Vector2.zero,Vector2.new(16,16),Color3.fromRGB(38,38,38),0,Enum.ImageCombineType.Overwrite)
	local appearance = Assets:CreateSurfaceAppearanceAsync({ColorMap=Content.fromObject(color),RoughnessMap=Content.fromObject(rough)})
	appearance.Parent = part
	part.Color = Color3.new(1,1,1)
end
local function build(target: string): Surface
	local mesh = Assets:CreateEditableMesh()
	assert(mesh,"EditableMesh allocation failed")
	local images: {EditableImage} = {}
	local part: MeshPart? = nil
	local ok, result = pcall(function()
		local axis = grid()
		local vertices, normals, uvs, coords, prepared = {}, {}, {}, {}, {}
		local positions, normalValues, active, activeNormals, indices = {}, {}, {}, {}, {}
		local activePositions, activeValues = {}, {}
		local clock = if target == "V7" then V7.clock(waveTime()) else V9.clock(waveTime())
		local optimized = target == "V10" or target == "Art"
		for zi,z in axis do
			for _,x in axis do
				local p: any
				local h, n = 0, Vector3.yAxis
				if target == "V7" then
					p = V7.prepare(x,z)
					h,n = V7.evaluate(p,clock)
				else
					p = V9.prepare(x,z)
					if optimized then
						p = Opt.pack(p, if target == "Art" then 1.2 else 1)
						if p then h,n = Opt.evaluate(p,clock) end
					else
						h,n = V9.evaluate(p,clock)
					end
				end
				local i = #vertices+1
				prepared[i] = p or false
				coords[i] = Vector2.new(x,z)
				positions[i] = Vector3.new(x,h,z)
				normalValues[i] = n
				vertices[i] = mesh:AddVertex(positions[i])
				normals[i] = mesh:AddNormal(n)
				uvs[i] = mesh:AddUV(Vector2.new(x/64,z/64))
				if optimized and p then
					table.insert(active,vertices[i])
					table.insert(activeNormals,normals[i])
					table.insert(indices,i)
					table.insert(activePositions,positions[i])
					table.insert(activeValues,n)
				end
			end
			if zi%12 == 0 then task.wait() end
		end
		local function face(a: number,b: number,c: number)
			local f = mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
			mesh:SetFaceNormals(f,{normals[a],normals[b],normals[c]})
			mesh:SetFaceUVs(f,{uvs[a],uvs[b],uvs[c]})
		end
		local size = #axis
		for z=0,size-2 do
			for x=0,size-2 do
				local a=z*size+x+1
				face(a,a+size,a+1)
				face(a+1,a+size,a+size+1)
			end
			if z%12 == 0 then task.wait() end
		end
		part = Assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
		local p = part :: MeshPart
		p.Name = "OceanV10RuntimeSurface"
		p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
		p.Material=Enum.Material.SmoothPlastic
		p.Color=Color3.fromRGB(38,121,141)
		local texOK, err = pcall(texture,p,images)
		if not texOK then
			error("PBR unavailable: "..tostring(err))
		end
		p.CFrame=CFrame.new(2048,0,0)
		return {mesh=mesh,part=p,images=images,vertices=vertices,normals=normals,coords=coords,
			prepared=prepared,positions=positions,normalValues=normalValues,active=active,activeNormals=activeNormals,indices=indices,
			activePositions=activePositions,activeValues=activeValues}
	end)
	if not ok then
		if part then part:Destroy() end
		mesh:Destroy()
		for _,im in images do im:Destroy() end
		error(tostring(result))
	end
	return result :: Surface
end
local message = ""
local last = 0
local function refresh()
	gui:SetAttribute("Mode",mode)
	gui:SetAttribute("View",view)
	gui:SetAttribute("Frozen",frozen)
	gui:SetAttribute("UpdateMs",last)
	status.Text=string.format("%s | view %d | %.1f ms\n%s",mode,view,last,message)
end
local function switch(target: string, fail: boolean)
	if busy then return end
	busy=true
	release()
	mode="Native"
	setView()
	if target ~= "Native" then
		local ok, result = pcall(function()
			if fail then error("Injected allocation failure") end
			return build(target)
		end)
		if ok then
			surface=result :: Surface
			mode=target
			local ready = surface :: Surface
			ready.part.Parent=World
			message="Runtime surface"
		else
			message="Native fallback: "..tostring(result):sub(1,36)
			warn("[OceanV10] "..message)
		end
	else
		message="Native fallback"
	end
	busy=false
	setView()
	refresh()
end
local clock9 = V9.clock(12)
local function update(): (number, number, number, number, number)
	local s = surface :: Surface
	local mem = gcinfo()
	local start = os.clock()
	local t = waveTime()
	local positions: {Vector3}
	local normals: {Vector3}
	local optimized = mode == "V10" or mode == "Art"
	if optimized then
		V9.clockInto(clock9,t)
		positions=s.activePositions
		normals=s.activeValues
		for j,i in s.indices do
			local h,n = Opt.evaluate(s.prepared[i],clock9)
			local coord = s.coords[i]
			positions[j]=Vector3.new(coord.X,h,coord.Y)
			normals[j]=n
		end
	else
		positions=table.create(#s.coords)
		normals=table.create(#s.coords)
		local clock = if mode == "V7" then V7.clock(t) else V9.clock(t)
		for i,coord in s.coords do
			local h,n
			if mode == "V7" then h,n=V7.evaluate(s.prepared[i],clock)
			else h,n=V9.evaluate(s.prepared[i],clock) end
			positions[i]=Vector3.new(coord.X,h,coord.Y)
			normals[i]=n
		end
	end
	local fieldEnd = os.clock()
	if optimized then
		s.mesh:BatchSetValues(s.active,positions)
	else
		s.mesh:BatchSetValues(s.vertices,positions)
	end
	local positionEnd = os.clock()
	if optimized then s.mesh:BatchSetValues(s.activeNormals,normals)
	else s.mesh:BatchSetValues(s.normals,normals) end
	local finish = os.clock()
	return (fieldEnd-start)*1000,(positionEnd-fieldEnd)*1000,(finish-positionEnd)*1000,
		(finish-start)*1000,gcinfo()-mem
end

-- Samples are collected only during bounded benchmark windows. Frame intervals
-- include rendering and scheduling; they are not GPU timings.
local collecting = false
local count, frames = 0, 0
local fields, writes, normals, totals, memory = table.create(500),table.create(500),table.create(500),table.create(500),table.create(500)
local frameTimes = table.create(20000)
local frameConn = Run.RenderStepped:Connect(function(dt)
	if collecting and frames < 20000 then
		frames += 1
		frameTimes[frames] = dt*1000
	end
end)
local accumulator = 0
local refreshAge = 0
local tickConn = Run.Heartbeat:Connect(function(dt)
	accumulator += dt
	if accumulator < 0.1 then return end
	accumulator = 0
	if not surface or busy or frozen then return end
	local ok, a,b,c,d,e = pcall(update)
	if not ok then
		collecting=false
		warn("[OceanV10] Update failed: "..tostring(a))
		switch("Native",false)
		return
	end
	if benchTime then benchTime += 0.1 end
	last = d
	if collecting and count < 500 then
		count += 1
		fields[count]=a; writes[count]=b; normals[count]=c; totals[count]=d; memory[count]=e
	end
	refreshAge += 0.1
	if refreshAge >= 1 and not collecting and not benchmarking then
		refreshAge=0
		refresh()
	end
end)
local function stats(values: {number}, n: number): {[string]: number}
	if n == 0 then return {n=0} end
	local copy = table.create(n)
	for i=1,n do copy[i]=values[i] end
	table.sort(copy)
	return {n=n,p50=copy[math.ceil(n*0.5)],p95=copy[math.ceil(n*0.95)],peak=copy[n]}
end
local function benchmark()
	if benchmarking or busy then return end
	benchmarking=true
	local oldMode, oldView, oldFrozen, oldHeld = mode,view,frozen,held
	local oldTime = waveTime()
	local results = {}
	local ok,err = pcall(function()
		view=1; frozen=false
		for round=1,2 do
			for _,target in {"V7","V9C","V10","Art"} do
				if not alive then return end
				benchTime=12
				switch(target,false)
				if mode ~= target then error("Could not build "..target) end
				task.wait(3)
				benchTime=12
				accumulator=0
				count=0; frames=0; collecting=true
				task.wait(30)
				collecting=false
				if not alive then return end
				if mode ~= target then error("Surface failed during benchmark") end
				local row = {mode=target,round=round,fieldMs=stats(fields,count),
					positionWriteMs=stats(writes,count),normalWriteMs=stats(normals,count),
					updateMs=stats(totals,count),heapDeltaKiB=stats(memory,count),
					frameIntervalMs=stats(frameTimes,frames)}
				table.insert(results,row)
				print("[OceanV10Bench] "..Http:JSONEncode(row))
			end
		end
	end)
	collecting=false; benchTime=nil
	if alive then
		view=oldView; frozen=oldFrozen; held=oldHeld
		switch(oldMode,false)
		epoch=World:GetServerTimeNow()-oldTime+12
		message=if ok then "Benchmark complete; see Output" else "Benchmark interrupted"
		if not ok then warn("[OceanV10Bench] "..tostring(err)) end
		refresh()
	end
	benchmarking=false
end
local function button(label: string, x: number, y: number, action: () -> ())
	local b=Instance.new("TextButton")
	b.Size=UDim2.fromOffset(76,30)
	b.Position=UDim2.fromOffset(x,y)
	b.TextSize=13; b.Text=label
	b.BackgroundColor3=Color3.fromRGB(43,74,89)
	b.TextColor3=Color3.new(1,1,1)
	b.Parent=panel
	b.Activated:Connect(function()
		if not benchmarking and not busy then action() end
	end)
end
for i,target in {"V7","V9C","V10","Art"} do
	button(target,6+(i-1)*81,66,function() switch(target,false) end)
end
for i,label in {"Pier","Overhead","Grazing","Offshore"} do
	button(label,6+(i-1)*81,102,function() view=i; setView(); refresh() end)
end
button("Freeze 12",6,138,function() frozen=true; held=12; refresh() end)
button("Play",87,138,function() frozen=false; epoch=World:GetServerTimeNow()-held+12; refresh() end)
button("Native",168,138,function() switch("Native",false) end)
button("Fail",249,138,function() switch("V10",true) end)
button("Retry V10",6,174,function() switch("V10",false) end)
button("Bench",87,174,function() task.spawn(benchmark) end)
-- Lab-only command channel for matched, read-only capture automation.
gui:GetAttributeChangedSignal("Command"):Connect(function()
	local cmd = gui:GetAttribute("Command")
	if busy or benchmarking then return end
	if cmd == "V7" or cmd == "V9C" or cmd == "V10" or cmd == "Art" or cmd == "Native" then
		switch(cmd,false)
	elseif cmd == "Fail" then switch("V10",true)
	elseif cmd == "Retry" then switch("V10",false)
	elseif cmd == "Freeze" then frozen=true; held=12; refresh()
	elseif cmd == "Play" then frozen=false; epoch=World:GetServerTimeNow()-held+12; refresh()
	elseif cmd == "Bench" then task.spawn(benchmark)
	elseif cmd == "Pier" then view=1; setView(); refresh()
	elseif cmd == "Overhead" then view=2; setView(); refresh()
	elseif cmd == "Grazing" then view=3; setView(); refresh()
	elseif cmd == "Offshore" then view=4; setView(); refresh()
	end
end)
script.Destroying:Connect(function()
	alive=false; collecting=false
	tickConn:Disconnect(); frameConn:Disconnect()
	Run:UnbindFromRenderStep("OceanV10Camera")
	release()
end)
switch("V10",false)
