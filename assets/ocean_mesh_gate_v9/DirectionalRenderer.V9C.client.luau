--!strict
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
while not Workspace:GetAttribute("OceanGateReady") do
	Workspace:GetAttributeChangedSignal("OceanGateReady"):Wait()
end
Workspace:WaitForChild("OceanMeshGate"):WaitForChild("ContinuousCandidate")
local Legacy = require(ReplicatedStorage:WaitForChild("OceanWaveField"))
local Field = require(ReplicatedStorage:WaitForChild("OceanCandidateField"))
local Directional = require(ReplicatedStorage:WaitForChild("OceanDirectionalFieldV9C"))
local camera = Workspace.CurrentCamera
while not camera do
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = Workspace.CurrentCamera
end
local cam = camera :: Camera
local gui = Instance.new("ScreenGui")
gui.Name = "OceanCandidateControls"
gui.ResetOnSpawn = false
gui:SetAttribute("Build", "DirectionalV9C")
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(302, 202)
panel.Position = UDim2.fromOffset(12, 12)
panel.BackgroundColor3 = Color3.fromRGB(20, 35, 47)
panel.Parent = gui
local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 54)
status.Position = UDim2.fromOffset(6, 2)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.new(1, 1, 1)
status.TextWrapped = true
status.TextSize = 14
status.Parent = panel
local views = {
	{Vector3.new(23, 13, 87), Vector3.new(0, 0, 0)},
	{Vector3.new(24, 85, 25), Vector3.new(0, 0, 0)},
	{Vector3.new(12, 5, 28), Vector3.new(0, 0, -65)},
}
local view = 1
local mode = "Native"
local frozen = false
local heldTime = 12
local epoch = Workspace:GetServerTimeNow()
local function waveTime(): number
	return if frozen then heldTime else Workspace:GetServerTimeNow() - epoch + 12
end
local function setView()
	local offset = if mode == "V9" or mode == "V7" then Vector3.new(2048, 0, 0) elseif mode == "Native" then Vector3.new(160, 0, 0) else Vector3.zero
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 65
	cam.CFrame = CFrame.lookAt(views[view][1] + offset, views[view][2] + offset)
end
RunService:BindToRenderStep("OceanCandidateCamera", Enum.RenderPriority.Camera.Value + 1, setView)
type Surface = {
	mesh: EditableMesh, part: MeshPart, images: {EditableImage},
	vertices: {number}, normals: {number}, uvs: {number}, baseUvs: {Vector2}, coords: {Vector2}, prepared: {any},
}
local surface: Surface? = nil
local message = ""
local updateMs = 0
local meanMs = 0
local peakMs = 0
local samples = 0
local function release()
	local s = surface
	surface = nil
	if not s then return end
	s.part:Destroy()
	s.mesh:Destroy()
	for _, image in s.images do image:Destroy() end
end
local function texture(part: MeshPart, images: {EditableImage}, _continuous: boolean, _fine: boolean)
	-- Same flat color and roughness for V7 and V9. Directional normals come from the field.
	local function image(size: number): EditableImage
		local im=AssetService:CreateEditableImage({Size=Vector2.new(size,size)})
		assert(im,"Image allocation failed")
		table.insert(images,im)
		return im
	end
	local color,rough=image(128),image(16)
	color:DrawRectangle(Vector2.zero,Vector2.new(128,128),Color3.fromRGB(38,121,141),0,Enum.ImageCombineType.Overwrite)
	rough:DrawRectangle(Vector2.zero,Vector2.new(16,16),Color3.fromRGB(38,38,38),0,Enum.ImageCombineType.Overwrite)
	local appearance=AssetService:CreateSurfaceAppearanceAsync({ColorMap=Content.fromObject(color),RoughnessMap=Content.fromObject(rough)})
	appearance.Parent=part
	part.Color=Color3.new(1,1,1)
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
	local out = {}
	for i=#positive,1,-1 do table.insert(out,-positive[i]) end
	table.insert(out,0)
	for _,x in positive do table.insert(out,x) end
	return out
end
local function build(continuous: boolean, fine: boolean): Surface
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "EditableMesh allocation failed")
	local images: {EditableImage} = {}
	local part: MeshPart? = nil
	local ok, result = pcall(function()
		local axis = if continuous then grid() else {}
		if not continuous then for x=-48,48,2 do table.insert(axis,x) end end
		local vertices: {number} = {}
		local normals: {number} = {}
		local coords: {Vector2} = {}
		local prepared: {any} = {}
		local uvs: {number} = {}
		local baseUvs: {Vector2} = {}
		local clock = if fine then Directional.clock(waveTime()) else Field.clock(waveTime())
		for zi,z in axis do
			for _,x in axis do
				local h, n = 0, Vector3.yAxis
				if continuous then
					local terms = if fine then Directional.prepare(x,z) else Field.prepare(x,z)
					table.insert(prepared,terms)
					if fine then
						h,n=Directional.evaluate(terms,clock)
					else
						h,n=Field.evaluate(terms,clock)
					end
				else
					local sample = Legacy.sample(x,z,waveTime())
					h,n = sample.height,sample.normal
				end
				table.insert(coords,Vector2.new(x,z))
				table.insert(vertices,mesh:AddVertex(Vector3.new(x,h,z)))
				table.insert(normals,mesh:AddNormal(n))
				local uv = if continuous then Vector2.new(x/64,z/64) else Vector2.new((x+48)/96,(z+48)/96)
				table.insert(baseUvs,uv)
				table.insert(uvs,mesh:AddUV(uv))
			end
			if zi%12==0 then task.wait() end
		end
		local function face(a: number,b: number,c: number)
			local f=mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
			mesh:SetFaceNormals(f,{normals[a],normals[b],normals[c]})
			mesh:SetFaceUVs(f,{uvs[a],uvs[b],uvs[c]})
		end
		local n=#axis
		for z=0,n-2 do
			for x=0,n-2 do
				local a=z*n+x+1
				face(a,a+n,a+1)
				face(a+1,a+n,a+n+1)
			end
			if z%12==0 then task.wait() end
		end
		part=AssetService:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
		local p=part :: MeshPart
		p.Name="OceanCandidateRuntimeSurface"
		p.Anchored=true
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.Material=Enum.Material.SmoothPlastic
		p.Color=Color3.fromRGB(38,121,141)
		local texOK, texErr=pcall(texture,p,images,continuous,fine)
		if not texOK then
			for _,im in images do im:Destroy() end
			table.clear(images)
			warn("[OceanCandidate] PBR unavailable: "..tostring(texErr))
		end
		p.CFrame=CFrame.new(if continuous then 2048 else 0,0,0)
		return {mesh=mesh,part=p,images=images,vertices=vertices,normals=normals,uvs=uvs,baseUvs=baseUvs,coords=coords,prepared=prepared}
	end)
	if not ok then
		if part then part:Destroy() end
		mesh:Destroy()
		for _,im in images do im:Destroy() end
		error(tostring(result))
	end
	return result :: Surface
end
local busy = false
local function refresh()
	gui:SetAttribute("Mode",mode)
	gui:SetAttribute("View",view)
	gui:SetAttribute("Frozen",frozen)
	gui:SetAttribute("UpdateMs",updateMs)
	gui:SetAttribute("MeanUpdateMs",meanMs)
	gui:SetAttribute("PeakUpdateMs",peakMs)
	gui:SetAttribute("UpdateSamples",samples)
	status.Text=string.format("%s | View %d | %.1f ms\n%s%s",mode,view,updateMs,message,if frozen then " | paused" else "")
end
local function switch(target: string, fail: boolean)
	if busy then return end
	busy=true
	updateMs=0; meanMs=0; peakMs=0; samples=0
	release()
	mode="Native"
	setView()
	if target~="Native" then
		local ok, result=pcall(function()
			if fail then error("Injected allocation failure") end
			return build(target=="V9" or target=="V7",target=="V9")
		end)
		if ok then
			surface=result :: Surface
			mode=target
			local ready=surface :: Surface
			ready.part.Parent=Workspace
			message="Source-generated mesh"
		else
			message="Fallback: "..tostring(result):sub(1,48)
			warn("[OceanCandidate] "..message)
		end
	else
		message="Terrain fallback"
	end
	setView()
	busy=false
	refresh()
end
local function command(cmd: string)
	if cmd=="V9" or cmd=="V7" or cmd=="Original" or cmd=="Native" then switch(cmd,false)
	elseif cmd=="Fail" then switch("V9",true)
	elseif cmd=="NextView" then view=view%#views+1; setView()
	elseif cmd=="View1" then view=1; setView()
	elseif cmd=="View2" then view=2; setView()
	elseif cmd=="View3" then view=3; setView()
	elseif cmd=="Freeze" then heldTime=waveTime(); frozen=true
	elseif cmd=="Play" then epoch=Workspace:GetServerTimeNow()-heldTime+12; frozen=false
	end
	refresh()
end
local function button(label: string,x: number,y: number,cmd: string)
	local b=Instance.new("TextButton")
	b.Size=UDim2.fromOffset(94,30)
	b.Position=UDim2.fromOffset(x,y)
	b.TextSize=13
	b.Text=label
	b.BackgroundColor3=Color3.fromRGB(43,74,89)
	b.TextColor3=Color3.new(1,1,1)
	b.Parent=panel
	b.Activated:Connect(function() command(cmd) end)
end
button("V9 aligned",6,58,"V9")
button("V7 baseline",104,58,"V7")
button("Native",202,58,"Native")
button("Pier",6,94,"View1")
button("Overhead",104,94,"View2")
button("Grazing",202,94,"View3")
button("Freeze",6,130,"Freeze")
button("Play",104,130,"Play")
button("Fallback",202,130,"Fail")
gui:GetAttributeChangedSignal("Command"):Connect(function() command(tostring(gui:GetAttribute("Command"))) end)
local function update()
	local s=surface
	if not s then return end
	local positions: {Vector3} = table.create(#s.coords)
	local normals: {Vector3} = table.create(#s.coords)
	local t=waveTime()
	local clock=if mode=="V9" then Directional.clock(t) else Field.clock(t)
	for i,coord in s.coords do
		local h,n=0,Vector3.yAxis
		if mode=="V9" or mode=="V7" then
			if mode=="V9" then
				h,n=Directional.evaluate(s.prepared[i],clock)
			else
				h,n=Field.evaluate(s.prepared[i],clock)
			end
		else
			local sample=Legacy.sample(coord.X,coord.Y,t)
			h,n=sample.height,sample.normal
		end
		positions[i]=Vector3.new(coord.X,h,coord.Y)
		normals[i]=n
	end
	s.mesh:BatchSetValues(s.vertices,positions)
	s.mesh:BatchSetValues(s.normals,normals)
end
local accumulator=0
local connection=RunService.Heartbeat:Connect(function(dt)
	accumulator+=dt
	if accumulator<0.1 then return end
	accumulator=0
	if surface and not frozen and not busy then
		local start=os.clock()
		local ok,err=pcall(update)
		updateMs=(os.clock()-start)*1000
		samples+=1
		meanMs+=(updateMs-meanMs)/samples
		peakMs=math.max(peakMs,updateMs)
		if not ok then
			warn("[OceanCandidate] Update failed: "..tostring(err))
			switch("Native",false)
			message="Update failed"
		end
		refresh()
	end
end)
script.Destroying:Connect(function()
	connection:Disconnect()
	RunService:UnbindFromRenderStep("OceanCandidateCamera")
	release()
end)
switch("V9",false)
