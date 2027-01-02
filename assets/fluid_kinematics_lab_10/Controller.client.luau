--!strict
-- Isolated Lab 10. Two native meshes share the z=-80 material boundary.
local Assets=game:GetService("AssetService")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Lab=Storage:WaitForChild("FluidShorelineLab07")
local Calm=require(Lab:WaitForChild("ShoreField"))
local Render08=require(Lab:WaitForChild("ShoreRender"))
local NewLab=Storage:WaitForChild("FluidShorelineLab10")
local Swash=require(NewLab:WaitForChild("SwashField"))
local Lab09=Storage:WaitForChild("FluidShorelineLab09")
local Refraction=require(Lab09:WaitForChild("RefractionField"))
local Render09=require(Lab09:WaitForChild("RefractionRender"))
local Render=Render08
local profile="10"
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Check=require(Storage:WaitForChild("FluidShorelineLab10"):WaitForChild("Validation"))
local player=Players.LocalPlayer
local gui04=player:WaitForChild("PlayerGui"):WaitForChild("FluidKinematicsControls04") :: ScreenGui
local old=player:WaitForChild("PlayerScripts"):WaitForChild("FluidKinematicsMotion04") :: LocalScript
local cam=workspace.CurrentCamera :: Camera
local oldType,oldFrame=cam.CameraType,cam.CFrame
local world=Instance.new("Folder"); world.Name="FluidShorelinePreview10"; world.Parent=workspace
local function part(name: string,size: Vector3,cf: CFrame,color: Color3): Part
    local p=Instance.new("Part")
    p.Name=name; p.Size=size; p.CFrame=cf; p.Color=color; p.Material=Enum.Material.SmoothPlastic
    p.Anchored=true; p.CanCollide=false; p.CanTouch=false; p.CanQuery=false; p.Parent=world
    return p
end
local coast=part("StraightCoast",Vector3.new(160,8,12),CFrame.new(200,3.95,86),Color3.fromRGB(110,110,110))
coast.Transparency=1
local ramp=part("SandRamp",Vector3.new(160,1,28*math.sqrt(1+1/64)),
    CFrame.new(200,8.25,82)*CFrame.Angles(-math.atan(1/8),0,0)*CFrame.new(0,-0.5,0),Color3.fromRGB(194,178,128))
ramp.Material=Enum.Material.SmoothPlastic
for z=-240,80,8 do part("GridX",Vector3.new(160,0.04,0.08),CFrame.new(200,4,z),Color3.fromRGB(125,130,135)) end
for x=-80,80,8 do part("GridZ",Vector3.new(0.08,0.04,320),CFrame.new(200+x,4,-80),Color3.fromRGB(125,130,135)) end
type Tile = {
    coords: {Vector2}, cache: any, cache09: any, positions: {Vector3}, normals: {Vector3},
    mesh: EditableMesh, vertices: {number}, normalIds: {number}, surface: MeshPart, centerZ: number,
}
local function writeTile(tile: Tile,t: number)
    if profile=="09" then Render09.write(tile.cache09,t,false,tile.positions,tile.normals)
    else Render08.write(tile.cache,t,false,tile.positions,tile.normals) end
    if profile=="10" and tile.centerZ==0 then
        for i=74*81+1,#tile.coords do
            local v=Swash.sample(tile.coords[i],t,false)
            tile.positions[i]=v.position; tile.normals[i]=v.normal
        end
    end
    if tile.centerZ~=0 then
        for i,p in tile.positions do tile.positions[i]=p-Vector3.new(0,0,tile.centerZ) end
    end
    tile.mesh:BatchSetValues(tile.vertices,tile.positions)
    tile.mesh:BatchSetValues(tile.normalIds,tile.normals)
end
local function makeTile(z0: number,centerZ: number,name: string): Tile
    local coords: {Vector2}={}
    for z=z0,z0+160,2 do for x=-80,80,2 do table.insert(coords,Vector2.new(x,z)) end end
    local cache=Render.prepare(coords,Base)
    local positions: {Vector3}=table.create(#coords,Vector3.zero)
    local normals: {Vector3}=table.create(#coords,Vector3.yAxis)
    Render.write(cache,0,false,positions,normals)
    if centerZ~=0 then for i,p in positions do positions[i]=p-Vector3.new(0,0,centerZ) end end
    local mesh=Assets:CreateEditableMesh()
    assert(mesh,"Lab 10 EditableMesh allocation failed")
    local vertices,normalIds={},{}
    local ok,result=pcall(function()
        for i=1,#coords do
            vertices[i]=mesh:AddVertex(positions[i]); normalIds[i]=mesh:AddNormal(normals[i])
            if i%1024==0 then task.wait() end
        end
        local function face(a: number,b: number,c: number)
            local f=mesh:AddTriangle(vertices[a],vertices[b],vertices[c])
            mesh:SetFaceNormals(f,{normalIds[a],normalIds[b],normalIds[c]})
        end
        for z=0,79 do
            for x=0,79 do
                local a=z*81+x+1
                face(a,a+81,a+1); face(a+1,a+81,a+82)
            end
            if z%8==7 then task.wait() end
        end
        return Assets:CreateMeshPartAsync(Content.fromObject(mesh),{CollisionFidelity=Enum.CollisionFidelity.Box})
    end)
    if not ok then mesh:Destroy(); error(result) end
    local surface=result :: MeshPart
    surface.Name=name; surface.Anchored=true; surface.CanCollide=false; surface.CanTouch=false; surface.CanQuery=false
    surface.Material=Enum.Material.SmoothPlastic; surface.Color=Color3.fromRGB(79,133,158)
    surface.Reflectance=0; surface.Transparency=0.08
    surface.CFrame=CFrame.new(200,8,centerZ); surface.Parent=world
    return {coords=coords,cache=cache,cache09=nil,positions=positions,normals=normals,mesh=mesh,
        vertices=vertices,normalIds=normalIds,surface=surface,centerZ=centerZ}
end
local near=makeTile(-80,0,"ShoreNear10")
local far=makeTile(-240,-160,"ShoreFar10")
local labels: {Vector2}={}
local tracers: {Part}={}
for _,z in {76,68,56,44,32} do for x=-24,24,12 do
    local q=Vector2.new(x,z); table.insert(labels,q)
    local p=part("MaterialParcel",Vector3.new(0.7,0.7,0.7),CFrame.new(),Color3.fromRGB(255,207,117))
    p.Shape=Enum.PartType.Ball; p:SetAttribute("LabelX",x); p:SetAttribute("LabelZ",z)
    table.insert(tracers,p)
end end
local function screen(name: string): ScreenGui
    local g=Instance.new("ScreenGui"); g.Name=name; g.ResetOnSpawn=false; g.Parent=player.PlayerGui
    return g
end
local shoreGui=screen("FluidShorelineControls10")
local coord=screen("FluidLabCoordinator10")
local function panel(g: ScreenGui,x: number): Frame
    local f=Instance.new("Frame"); f.Size=UDim2.fromOffset(296,178); f.Position=UDim2.fromOffset(x,12)
    f.BackgroundColor3=Color3.fromRGB(28,36,42); f.Parent=g
    return f
end
local sf=panel(shoreGui,12); local cf=panel(coord,320)
local function label(f: Frame): TextLabel
    local l=Instance.new("TextLabel"); l.Size=UDim2.new(1,-8,0,44); l.Position=UDim2.fromOffset(4,2)
    l.BackgroundTransparency=1; l.TextColor3=Color3.new(1,1,1); l.TextSize=14; l.TextWrapped=true; l.Parent=f
    return l
end
local sl,cl=label(sf),label(cf)
local function button(f: Frame,txt: string,x: number,y: number,fn: () -> ())
    local b=Instance.new("TextButton"); b.Size=UDim2.fromOffset(92,28); b.Position=UDim2.fromOffset(x,y)
    b.BackgroundColor3=Color3.fromRGB(55,73,84); b.TextColor3=Color3.new(1,1,1); b.TextSize=13
    b.Text=txt; b.Parent=f; b.Activated:Connect(fn)
end
local mode,view="Shoreline","Beach"
local t=0
local paused,tracing,dirty,busy=false,false,true,false
local function refresh()
    sl.Text=string.format("Lab %s | %.1f s\n%s | %s",profile,t,if paused then "Paused" else "Playing",if tracing then "Parcels on" else "Parcels off")
    cl.Text=mode.." | "..view.."\n"..(if busy then "Checking" else "Other patch held")
end
local function cameraView()
    cam.CameraType=Enum.CameraType.Scriptable
    if view=="Wide" then
        cam.CFrame=CFrame.lookAt(Vector3.new(100,180,-245),Vector3.new(100,5,0)); return
    end
    if mode=="Shoreline" and view=="WideSide" then
        local z=-80
        cam.CFrame=CFrame.lookAt(Vector3.new(530,65,z),Vector3.new(200,8,z)); return
    end
    if mode=="Shoreline" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then
        local pos=if view=="Beach" then Vector3.new(242,18,55)
            elseif view=="BeachSide" then Vector3.new(245,11,80) else Vector3.new(200,45,80.01)
        cam.CFrame=CFrame.lookAt(pos,Vector3.new(200,8,78)); return
    end
    local shift=if mode=="Shoreline" then Vector3.new(200,0,0) else Vector3.zero
    local pos=if view=="Side" or view=="WideSide" then Vector3.new(190,35,0)
        elseif view=="Overhead" then Vector3.new(0,105,-0.1) else Vector3.new(30,16,-68)
    if mode=="Five-Wave" then
        pos=if view=="Side" or view=="WideSide" then Vector3.new(75,14,0)
            elseif view=="Overhead" then Vector3.new(0,106,0.1) else Vector3.new(30,16,68)
    end
    cam.CFrame=CFrame.lookAt(pos+shift,Vector3.new(0,8,0)+shift)
end
local function choose(nextMode: string)
    if busy then return end
    mode=nextMode
    if mode=="Five-Wave" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then view="Side" end
    old:SetAttribute("LabActive",mode=="Five-Wave")
    gui04.Enabled=mode=="Five-Wave"; shoreGui.Enabled=mode=="Shoreline"
    if mode=="Five-Wave" then gui04:SetAttribute("Command",if view=="WideSide" then "Side" else view) end
    dirty=true; cameraView(); refresh()
end
local function chooseView(v: string)
    if busy then return end
    view=v
    if mode=="Five-Wave" and (v=="Beach" or v=="BeachSide" or v=="BeachTop") then return end
    if mode=="Five-Wave" and v~="Wide" then gui04:SetAttribute("Command",if v=="WideSide" then "Side" else v) end
    cameraView(); refresh()
end
local function chooseProfile(p: string)
    if busy then return end
    if p=="09" and not near.cache09 then
        busy=true; old:SetAttribute("LabActive",false)
        task.spawn(function()
            local ok,err=pcall(function()
                near.cache09=Render09.prepare(near.coords,Base)
                far.cache09=Render09.prepare(far.coords,Base)
            end)
            if ok then
                profile=p; coast.Transparency=0; ramp.Transparency=1
            else warn("[Lab10] Lab09 cache failed: "..tostring(err)) end
            busy=false; dirty=true; old:SetAttribute("LabActive",mode=="Five-Wave"); refresh()
        end)
        return
    end
    profile=p; coast.Transparency=if p=="10" then 1 else 0
    ramp.Transparency=if p=="10" then 0 else 1
    dirty=true; refresh()
end
local function shoreCommand(c: string)
    if busy then return end
    if c=="Trace" then tracing=not tracing elseif c=="Pause" then paused=true
    elseif c=="Play" then paused=false elseif c=="Reset" then t=0 end
    dirty=true; refresh()
end
button(cf,"Five-Wave",4,48,function() choose("Five-Wave") end)
button(cf,"Shoreline",102,48,function() choose("Shoreline") end)
button(cf,"Both",200,48,function() chooseView("Wide") end)
button(cf,"Side",4,80,function() chooseView("Side") end)
button(cf,"Grazing",102,80,function() chooseView("Grazing") end)
button(cf,"Wide side",200,80,function() chooseView("WideSide") end)
button(cf,"Overhead",4,144,function() chooseView("Overhead") end)
button(sf,"Trace on/off",4,48,function() shoreCommand("Trace") end)
button(sf,"Pause/play",102,48,function() shoreCommand(if paused then "Play" else "Pause") end)
button(sf,"Reset time",200,48,function() shoreCommand("Reset") end)
button(sf,"Lab 08",4,80,function() chooseProfile("08") end)
button(sf,"Lab 09",102,80,function() chooseProfile("09") end)
button(sf,"Lab 10",200,80,function() chooseProfile("10") end)
button(cf,"Beach",102,112,function() chooseView("Beach") end)
button(cf,"Beach side",200,112,function() chooseView("BeachSide") end)
button(cf,"Beach top",4,112,function() chooseView("BeachTop") end)
local function write()
    writeTile(near,t)
    writeTile(far,t)
    for i,q in labels do
        local p=tracers[i]; p.Transparency=if tracing and mode=="Shoreline" then 0 else 1
        if tracing then
            local v=if profile=="10" then Swash.sample(q,t,false)
                elseif profile=="09" then Refraction.sample(q,t,false) else Calm.sample(q,t,false)
            p.Position=v.position+Vector3.new(200,8,0)
        end
    end
    dirty=false
end
old:SetAttribute("ExternalCamera",true); old:SetAttribute("LabActive",false)
gui04.Enabled=false; shoreGui.Enabled=true
write(); refresh()
Run:BindToRenderStep("FluidShoreCamera10",Enum.RenderPriority.Camera.Value+2,cameraView)
local age=0
local conn=Run.RenderStepped:Connect(function(dt)
    if busy then return end
    if mode=="Shoreline" then
        if not paused then t+=dt; dirty=true end
        if dirty then write() end
    end
    age+=dt
    if age>0.5 then age=0; coord:SetAttribute("ShoreTime",t); refresh() end
end)
local function benchmark()
    busy=true; old:SetAttribute("LabActive",false)
    task.spawn(function()
        local saved=profile
        local results={}
        for _,p in {"08","10"} do
            profile=p
            local samples={}
            for i=1,110 do
                Run.RenderStepped:Wait()
                local start=os.clock()
                writeTile(near,i/60); writeTile(far,i/60)
                local ms=(os.clock()-start)*1000
                if i>10 then table.insert(samples,ms) end
            end
            table.sort(samples)
            results[p]={medianMs=samples[50],p95Ms=samples[95],peakMs=samples[100],samples=100}
        end
        profile=saved; write(); busy=false; old:SetAttribute("LabActive",mode=="Five-Wave"); refresh()
        print("[FluidShoreline10Bench] "..Http:JSONEncode(results))
    end)
end
coord:GetAttributeChangedSignal("Command"):Connect(function()
    local c=coord:GetAttribute("Command")
    if busy then return end
    if c=="Five-Wave" or c=="Shoreline" then choose(c)
    elseif c=="Side" or c=="Grazing" or c=="WideSide" or c=="Wide" or c=="Overhead" or c=="Beach" or c=="BeachSide" or c=="BeachTop" then chooseView(c)
    elseif c=="Profile08" then chooseProfile("08") elseif c=="Profile09" then chooseProfile("09") elseif c=="Profile10" then chooseProfile("10")
    elseif c=="Trace" or c=="Pause" or c=="Play" or c=="Reset" then shoreCommand(c)
    elseif c=="Benchmark" then benchmark()
    elseif c=="Validate" then
        busy=true; old:SetAttribute("LabActive",false)
        task.spawn(function()
            local ok,result=pcall(Check.run,near,far,Base,t,ramp)
            if ok then print("[FluidShoreline10] "..Http:JSONEncode(result)); coord:SetAttribute("ChecksPassed",result.passed)
            else warn("[FluidShoreline10] "..tostring(result)); coord:SetAttribute("ChecksPassed",false) end
            dirty=true; busy=false; old:SetAttribute("LabActive",mode=="Five-Wave"); refresh()
        end)
    end
end)
script.Destroying:Connect(function()
    conn:Disconnect(); Run:UnbindFromRenderStep("FluidShoreCamera10")
    old:SetAttribute("ExternalCamera",nil); old:SetAttribute("LabActive",nil); gui04.Enabled=true
    cam.CameraType=oldType; cam.CFrame=oldFrame
    shoreGui:Destroy(); coord:Destroy(); world:Destroy(); near.mesh:Destroy(); far.mesh:Destroy()
end)
