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
local camera = Workspace.CurrentCamera
while not camera do
	Workspace:GetPropertyChangedSignal("CurrentCamera"):Wait()
	camera = Workspace.CurrentCamera
end
local cam = camera :: Camera
local gui = Instance.new("ScreenGui")
gui.Name = "OceanCandidateControls"
gui.ResetOnSpawn = false
gui:SetAttribute("Build", "ContinuousV8B")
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
	local offset = if mode == "V8" or mode == "V7" then Vector3.new(2048, 0, 0) elseif mode == "Native" then Vector3.new(160, 0, 0) else Vector3.zero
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
local function texture(part: MeshPart, images: {EditableImage}, continuous: boolean, fine: boolean)
	local function image(size: number): EditableImage
		local im = AssetService:CreateEditableImage({Size = Vector2.new(size, size)})
		assert(im, "Image allocation failed")
		table.insert(images, im)
		return im
	end
	local color, normal, rough = image(128), image(128), image(16)
	local cb, nb = buffer.create(128*128*4), buffer.create(128*128*4)
	if continuous and not fine then
		-- Match the V7 continuous material for the comparison.
		color:DrawRectangle(Vector2.zero,Vector2.new(128,128),Color3.fromRGB(38,121,141),0,Enum.ImageCombineType.Overwrite)
		rough:DrawRectangle(Vector2.zero,Vector2.new(16,16),Color3.fromRGB(38,38,38),0,Enum.ImageCombineType.Overwrite)
		local appearance=AssetService:CreateSurfaceAppearanceAsync({ColorMap=Content.fromObject(color),RoughnessMap=Content.fromObject(rough)})
		appearance.Parent=part
		part.Color=Color3.new(1,1,1)
		return
	end
	if continuous then
		-- Periodic, anisotropic noise makes an original seamless normal tile.
		local function tile(u: number,v: number,f: number,seed: number): number
			u=u%1; v=v%1
			local x,y=u*f,v*f*1.7
			local a,b=u*u*(3-2*u),v*v*(3-2*v)
			local p=math.noise(x,y,seed)*(1-a)+math.noise(x-f,y,seed)*a
			local q=math.noise(x,y-f*1.7,seed)*(1-a)+math.noise(x-f,y-f*1.7,seed)*a
			return p*(1-b)+q*b
		end
		local height: {number}=table.create(128*128)
		for y=0,127 do
			for x=0,127 do
				local u,v=x/128,y/128
				height[y*128+x+1]=tile(u,v,7,2)*0.25+tile(u,v,17,7)*0.45+tile(u,v,31,13)*0.30
			end
			if y%32==31 then task.wait() end
		end
		local function h(x: number,y: number): number
			return height[(y%128)*128+(x%128)+1]
		end
		for y=0,127 do
			for x=0,127 do
				local n=Vector3.new((h(x-1,y)-h(x+1,y))*2.5,(h(x,y-1)-h(x,y+1))*2.5,1).Unit
				local i=(y*128+x)*4
				buffer.writeu8(cb,i,38); buffer.writeu8(cb,i+1,121); buffer.writeu8(cb,i+2,141); buffer.writeu8(cb,i+3,255)
				buffer.writeu8(nb,i,math.floor(127.5*(n.X+1)))
				buffer.writeu8(nb,i+1,math.floor(127.5*(n.Y+1)))
				buffer.writeu8(nb,i+2,math.floor(127.5*(n.Z+1)))
				buffer.writeu8(nb,i+3,255)
			end
		end
		color:WritePixelsBuffer(Vector2.zero,Vector2.new(128,128),cb)
		normal:WritePixelsBuffer(Vector2.zero,Vector2.new(128,128),nb)
		rough:DrawRectangle(Vector2.zero,Vector2.new(16,16),Color3.fromRGB(64,64,64),0,Enum.ImageCombineType.Overwrite)
		local appearance=AssetService:CreateSurfaceAppearanceAsync({
			ColorMap=Content.fromObject(color),NormalMap=Content.fromObject(normal),RoughnessMap=Content.fromObject(rough),
		})
		appearance.Parent=part
		part.Color=Color3.new(1,1,1)
		return
	end
	for y = 0, 127 do
		for x = 0, 127 do
			local u, v = x/128*2*math.pi, y/128*2*math.pi
			local ripple = (math.sin(9*u+3*v)+math.sin(5*u-11*v)+math.cos(15*u+7*v))/3
			local value = if continuous then 0 else math.floor(7*ripple)
			local i = (y*128+x)*4
			buffer.writeu8(cb,i,38+value)
			buffer.writeu8(cb,i+1,121+value)
			buffer.writeu8(cb,i+2,141+value)
			buffer.writeu8(cb,i+3,255)
			local strength = if continuous then 0.16 else 1
			local nx = strength*(0.55*math.cos(23*u+11*v)+0.20*math.cos(13*u-19*v))
			local ny = strength*(0.42*math.cos(23*u+11*v)-0.25*math.cos(13*u-19*v))
			local n = Vector3.new(nx,ny,1).Unit
			buffer.writeu8(nb,i,math.floor(127.5*(n.X+1)))
			buffer.writeu8(nb,i+1,math.floor(127.5*(n.Y+1)))
			buffer.writeu8(nb,i+2,math.floor(127.5*(n.Z+1)))
			buffer.writeu8(nb,i+3,255)
		end
	end
	color:WritePixelsBuffer(Vector2.zero, Vector2.new(128,128), cb)
	normal:WritePixelsBuffer(Vector2.zero, Vector2.new(128,128), nb)
	part.TextureContent=Content.fromObject(color)
	local rv = if continuous then 38 else 52
	rough:DrawRectangle(Vector2.zero, Vector2.new(16,16), Color3.fromRGB(rv,rv,rv), 0, Enum.ImageCombineType.Overwrite)
	local maps = {ColorMap=Content.fromObject(color), RoughnessMap=Content.fromObject(rough)}
	if not continuous then
		(maps :: any).NormalMap=Content.fromObject(normal)
	end
	local appearance = AssetService:CreateSurfaceAppearanceAsync(maps)
	appearance.Parent = part
	part.Color = Color3.new(1,1,1)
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
		local clock = Field.clock(waveTime())
		for zi,z in axis do
			for _,x in axis do
				local h, n = 0, Vector3.yAxis
				if continuous then
					local terms = Field.prepare(x,z)
					table.insert(prepared,terms)
					h,n = Field.evaluate(terms,clock)
				else
					local sample = Legacy.sample(x,z,waveTime())
					h,n = sample.height,sample.normal
				end
				table.insert(coords,Vector2.new(x,z))
				table.insert(vertices,mesh:AddVertex(Vector3.new(x,h,z)))
				table.insert(normals,mesh:AddNormal(n))
				local uv = if continuous then Vector2.new(x/64,z/64) else Vector2.new((x+48)/96,(z+48)/96)
				if continuous and fine then
					-- Slowly varying distortion breaks up visible 64-stud tile repetition.
					uv+=Vector2.new(math.noise(x*0.025,z*0.025,4),math.noise(x*0.025,z*0.025,9))*0.11
				end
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
			return build(target=="V8" or target=="V7",target=="V8")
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
	if cmd=="V8" or cmd=="V7" or cmd=="Original" or cmd=="Native" then switch(cmd,false)
	elseif cmd=="Fail" then switch("V8",true)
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
button("V8 highlights",6,58,"V8")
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
	local clock=Field.clock(t)
	for i,coord in s.coords do
		local h,n=0,Vector3.yAxis
		if mode=="V8" or mode=="V7" then
			h,n=Field.evaluate(s.prepared[i],clock)
		else
			local sample=Legacy.sample(coord.X,coord.Y,t)
			h,n=sample.height,sample.normal
		end
		positions[i]=Vector3.new(coord.X,h,coord.Y)
		normals[i]=n
	end
	s.mesh:BatchSetValues(s.vertices,positions)
	s.mesh:BatchSetValues(s.normals,normals)
	if mode=="V8" then
		local offset=Vector2.new((t*0.013)%1,(t*0.007)%1)
		local uvValues: {Vector2}=table.create(#s.coords)
		for i,uv in s.baseUvs do uvValues[i]=uv+offset end
		s.mesh:BatchSetValues(s.uvs,uvValues)
	end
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
switch("V8",false)
