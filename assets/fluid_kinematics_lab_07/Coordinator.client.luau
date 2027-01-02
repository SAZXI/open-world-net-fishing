--!strict
-- Separate shoreline patch and reversible Lab 04 camera/update coordinator.
local Assets=game:GetService("AssetService")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Lab=Storage:WaitForChild("FluidShorelineLab07")
local Shore=require(Lab:WaitForChild("ShoreField"))
local Render=require(Lab:WaitForChild("ShoreRender"))
local Check=require(Lab:WaitForChild("Validation"))
local Lab06=Storage:WaitForChild("FluidShorelineLab06")
local Shore06=require(Lab06:WaitForChild("ShoreField"))
local Render06=require(Lab06:WaitForChild("ShoreRender"))
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local BaseRender=require(Storage:WaitForChild("FluidKinematicsLab04"):WaitForChild("RenderField"))
local player=Players.LocalPlayer
local gui04=player:WaitForChild("PlayerGui"):WaitForChild("FluidKinematicsControls04") :: ScreenGui
local old=player:WaitForChild("PlayerScripts"):WaitForChild("FluidKinematicsMotion04") :: LocalScript
local cam=workspace.CurrentCamera :: Camera
local oldType,oldFrame=cam.CameraType,cam.CFrame
local world=Instance.new("Folder")
world.Name="FluidShorelinePreview07"; world.Parent=workspace
local offset=Vector3.new(200,8,0)
local function part(name: string,size: Vector3,cf: CFrame,color: Color3): Part
	local p=Instance.new("Part")
	p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color
	p.Material=Enum.Material.SmoothPlastic
	p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false
	p.Parent=world
	return p
end
-- A plain, fixed land edge at local z=+80.
part("StraightCoast",Vector3.new(160,8,12),CFrame.new(200,3.95,86),Color3.fromRGB(110,110,110))
for n=-80,80,8 do
	part("GridX",Vector3.new(160,0.04,0.08),CFrame.new(200,4,n),Color3.fromRGB(125,130,135))
	part("GridZ",Vector3.new(0.08,0.04,160),CFrame.new(200+n,4,0),Color3.fromRGB(125,130,135))
end
local coords: {Vector2} = {}
for z=-80,80,2 do for x=-80,80,2 do table.insert(coords,Vector2.new(x,z)) end end
local cache=Render.prepare(coords,Base)
local cache06=Render06.prepare(coords,Base)
local positions: {Vector3} = table.create(#coords,Vector3.zero)
local values: {Vector3} = table.create(#coords,Vector3.yAxis)
Render.write(cache,0,false,positions,values)
local mesh=Assets:CreateEditableMesh()
assert(mesh,"Shore mesh allocation failed")
local vertices,normals={},{}
for i=1,#coords do
	vertices[i]=mesh:AddVertex(positions[i]); normals[i]=mesh:AddNormal(values[i])
end
local function face(a: number,b: number,c: number)
	local f=mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
	mesh:SetFaceNormals(f,{normals[a],normals[b],normals[c]})
end
for z=0,79 do
	for x=0,79 do
		local a=z*81+x+1
		face(a,a+81,a+1); face(a+1,a+81,a+82)
	end
end
local surface=Assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
surface.Name="ShorelineSurface07"
surface.Anchored=true; surface.CanCollide=false; surface.CanTouch=false; surface.CanQuery=false
surface.Material=Enum.Material.SmoothPlastic; surface.Color=Color3.fromRGB(79,133,158)
surface.Reflectance=0; surface.Transparency=0.08; surface.CFrame=CFrame.new(offset); surface.Parent=world
local labels: {Vector2} = {}
local tracers: {Part} = {}
for _,z in {76,68,56,44,32} do for x=-24,24,12 do
	local q=Vector2.new(x,z)
	table.insert(labels,q)
	local p=part("MaterialParcel",Vector3.new(0.7,0.7,0.7),CFrame.new(0,0,0),Color3.fromRGB(255,207,117))
	p.Shape=Enum.PartType.Ball; p:SetAttribute("LabelX",x); p:SetAttribute("LabelZ",z)
	table.insert(tracers,p)
end end
local function screen(name: string): ScreenGui
	local g=Instance.new("ScreenGui"); g.Name=name; g.ResetOnSpawn=false; g.Parent=player.PlayerGui
	return g
end
local shoreGui=screen("FluidShorelineControls07")
local coordinator=screen("FluidLabCoordinator07")
local function panel(g: ScreenGui,y: number,h: number): Frame
	local f=Instance.new("Frame"); f.Size=UDim2.fromOffset(296,h); f.Position=UDim2.fromOffset(12,y)
	f.BackgroundColor3=Color3.fromRGB(28,36,42); f.Parent=g; return f
end
local directionMark=Instance.new("TextLabel")
directionMark.Name="ShoreDirection"; directionMark.Size=UDim2.fromOffset(420,32)
directionMark.AnchorPoint=Vector2.new(0.5,1); directionMark.Position=UDim2.new(0.5,0,1,-12)
directionMark.BackgroundColor3=Color3.fromRGB(28,36,42); directionMark.TextColor3=Color3.new(1,1,1)
directionMark.TextSize=16; directionMark.Text="SHORE (+Z)  ←   incoming crests   |   OFFSHORE (−Z)"
directionMark.Visible=false; directionMark.Parent=coordinator
local sf=panel(shoreGui,12,148)
local cf=panel(coordinator,12,148)
cf.Position=UDim2.fromOffset(320,12)
local function label(parent: Frame): TextLabel
	local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,-8,0,44); l.Position=UDim2.fromOffset(4,2)
	l.BackgroundTransparency=1; l.TextColor3=Color3.new(1,1,1); l.TextSize=14; l.TextWrapped=true; l.Parent=parent
	return l
end
local shoreStatus,coordStatus=label(sf),label(cf)
local function button(parent: Frame,text: string,x: number,y: number,action: () -> ())
	local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(92,28); b.Position=UDim2.fromOffset(x,y)
	b.BackgroundColor3=Color3.fromRGB(55,73,84); b.TextColor3=Color3.new(1,1,1); b.TextSize=13
	b.Text=text; b.Parent=parent; b.Activated:Connect(action)
end
local mode="Five-Wave"
local view="Grazing"
local views={["Five-Wave"]="Grazing",Shoreline="Grazing"}
local t=0
local profile="07"
local paused, tracing, dirty, validating=false,true,true,false
local function refresh()
	directionMark.Visible=mode=="Shoreline" and view=="Side"
	local oldPaused=gui04:GetAttribute("LabPaused")==true
	local held=if mode=="Five-Wave" then oldPaused else paused
	coordStatus.Text=mode.." selected | "..view.."\n"..(if held then "Paused" else "Playing").." · other patch held"
	shoreStatus.Text=string.format("Shoreline %s | %.1f s\n%s | %s",profile,t,if paused then "Paused" else "Playing",if tracing then "Parcels on" else "Parcels off")
end
local function cameraView()
	cam.CameraType=Enum.CameraType.Scriptable
	if view=="Wide" then
		cam.CFrame=CFrame.lookAt(Vector3.new(100,180,-245),Vector3.new(100,5,0))
		return
	end
	local shift=if mode=="Shoreline" then Vector3.new(200,0,0) else Vector3.zero
	local pos=if view=="Side" then Vector3.new(75,14,0) elseif view=="Overhead" then Vector3.new(0,107,0.1) else Vector3.new(30,16,68)
	if mode=="Shoreline" then
		pos=if view=="Side" then Vector3.new(190,35,0) elseif view=="Overhead" then Vector3.new(0,105,-0.1) else Vector3.new(30,16,-68)
	end
	cam.CFrame=CFrame.lookAt(pos+shift,Vector3.new(0,8,0)+shift)
end
local function choose(nextMode: string)
	if validating then return end
	mode=nextMode; view=views[mode]
	old:SetAttribute("LabActive",mode=="Five-Wave")
	gui04.Enabled=mode=="Five-Wave"; shoreGui.Enabled=mode=="Shoreline"
	if mode=="Five-Wave" then gui04:SetAttribute("Command",view) end
	cameraView(); refresh()
end
local function chooseView(v: string)
	if validating then return end
	view=v
	if v~="Wide" then views[mode]=v end
	if mode=="Five-Wave" and v~="Wide" then gui04:SetAttribute("Command",v) end
	cameraView(); refresh()
end
local function shoreCommand(cmd: string)
	if validating then return end
	if cmd=="Trace" then tracing=not tracing
	elseif cmd=="Pause" then paused=true
	elseif cmd=="Play" then paused=false
	elseif cmd=="Reset" then t=0
	end
	dirty=true; refresh()
end
button(cf,"Five-Wave",4,48,function() choose("Five-Wave") end)
button(cf,"Shoreline",102,48,function() choose("Shoreline") end)
button(cf,"Wide",200,48,function() chooseView("Wide") end)
button(cf,"Grazing",4,80,function() chooseView("Grazing") end)
button(cf,"Side",102,80,function() chooseView("Side") end)
button(cf,"Overhead",200,80,function() chooseView("Overhead") end)
button(sf,"Trace on/off",4,48,function() shoreCommand("Trace") end)
button(sf,"Pause/play",102,48,function() shoreCommand(if paused then "Play" else "Pause") end)
button(sf,"Reset time",200,48,function() shoreCommand("Reset") end)
local function selectProfile(p: string)
    if validating then return end
    profile=p; dirty=true; refresh()
end
button(sf,"Lab 06",4,80,function() selectProfile("06") end)
button(sf,"Lab 07",102,80,function() selectProfile("07") end)
old:SetAttribute("ExternalCamera",true)
old:SetAttribute("LabActive",true)
gui04:SetAttribute("Command","Optimized")
gui04:GetAttributeChangedSignal("RequestedView"):Connect(function()
	local v=gui04:GetAttribute("RequestedView")
	if mode=="Five-Wave" and view~="Wide" and (v=="Grazing" or v=="Side" or v=="Overhead") then
		view=v; views[mode]=v
	end
end)
gui04:GetAttributeChangedSignal("ViewRequestSerial"):Connect(function()
	local v=gui04:GetAttribute("RequestedView")
	if mode=="Five-Wave" and (v=="Grazing" or v=="Side" or v=="Overhead") then
		view=v; views[mode]=v
	end
end)
shoreGui.Enabled=false
refresh()
Run:BindToRenderStep("FluidShoreCamera07",Enum.RenderPriority.Camera.Value+2,cameraView)
local age=0
local function write()
	if profile=="06" then Render06.write(cache06,t,false,positions,values) else Render.write(cache,t,false,positions,values) end
	mesh:BatchSetValues(vertices,positions); mesh:BatchSetValues(normals,values)
	for i,q in labels do
		local p=tracers[i]; p.Transparency=if tracing then 0 else 1
		if tracing then p.Position=(if profile=="06" then Shore06.sample(q,t,false) else Shore.sample(q,t,false)).position+offset end
	end
	dirty=false
end
write()
local conn=Run.RenderStepped:Connect(function(dt)
	if validating then return end
	if mode=="Shoreline" then
		if not paused then t+=dt; dirty=true end
		if dirty then write() end
	end
	age+=dt
	if age>0.5 then age=0; coordinator:SetAttribute("ShoreTime",t); refresh() end
end)
coordinator:GetAttributeChangedSignal("Command"):Connect(function()
	local cmd=coordinator:GetAttribute("Command")
	if cmd=="Five-Wave" or cmd=="Shoreline" then choose(cmd)
	elseif cmd=="Wide" or cmd=="Grazing" or cmd=="Side" or cmd=="Overhead" then chooseView(cmd)
	elseif cmd=="Profile06" then selectProfile("06")
	elseif cmd=="Profile07" then selectProfile("07")
	elseif cmd=="ShoreTrace" then shoreCommand("Trace")
	elseif cmd=="ShorePause" then shoreCommand("Pause")
	elseif cmd=="ShorePlay" then shoreCommand("Play")
	elseif cmd=="ShoreReset" then shoreCommand("Reset")
	elseif cmd=="Benchmark" and not validating then
        validating=true; old:SetAttribute("LabActive",false)
        task.spawn(function()
            local result={}
            for _,p in {"06","07"} do
                local samples={}
                for i=1,110 do
                    Run.RenderStepped:Wait()
                    local start=os.clock()
                    if p=="06" then Render06.write(cache06,i/60,false,positions,values)
                    else Render.write(cache,i/60,false,positions,values) end
                    mesh:BatchSetValues(vertices,positions); mesh:BatchSetValues(normals,values)
                    local ms=(os.clock()-start)*1000
                    if i>10 then table.insert(samples,ms) end
                end
                table.sort(samples)
                result[p]={medianMs=samples[50],p95Ms=samples[95],peakMs=samples[100],samples=100}
            end
            print("[FluidShoreline07Bench] "..Http:JSONEncode(result))
            dirty=true; old:SetAttribute("LabActive",mode=="Five-Wave"); validating=false
        end)
    elseif cmd=="Validate" and not validating then
		validating=true; old:SetAttribute("LabActive",false)
		task.spawn(function()
			local ok,result=pcall(Check.run,coords,Base,Shore,Render,BaseRender)
			if ok then
				print("[FluidShoreline07] "..Http:JSONEncode(result)); coordinator:SetAttribute("ChecksPassed",result.passed)
			else warn("[FluidShoreline07] "..tostring(result)); coordinator:SetAttribute("ChecksPassed",false) end
			old:SetAttribute("LabActive",mode=="Five-Wave"); validating=false
		end)
	end
end)
script.Destroying:Connect(function()
	conn:Disconnect(); Run:UnbindFromRenderStep("FluidShoreCamera07")
	old:SetAttribute("ExternalCamera",nil); old:SetAttribute("LabActive",nil); gui04.Enabled=true
	cam.CameraType=oldType; cam.CFrame=oldFrame
	shoreGui:Destroy(); coordinator:Destroy(); world:Destroy(); mesh:Destroy()
end)
