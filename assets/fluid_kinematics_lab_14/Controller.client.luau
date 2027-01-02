--!strict
-- Isolated Lab 10. Two native meshes share the z=-80 material boundary.
local Assets=game:GetService("AssetService")
local Run=game:GetService("RunService")
local Players=game:GetService("Players")
local Storage=game:GetService("ReplicatedStorage")
local Http=game:GetService("HttpService")
local Lab=Storage:WaitForChild("FluidShorelineLab07")
local Render=require(Lab:WaitForChild("ShoreRender"))
local NewLab=Storage:WaitForChild("FluidShorelineLab13")
local Swash=require(NewLab:WaitForChild("SurfField"))
local OldLab=Storage:WaitForChild("FluidShorelineLab11")
local Swash11=require(OldLab:WaitForChild("SwashField"))
local Render11=require(OldLab:WaitForChild("ShoalingRender"))
local SurfRender=require(NewLab:WaitForChild("SurfRender"))
local Lab12=Storage:WaitForChild("FluidShorelineLab12")
local Swash12=require(Lab12:WaitForChild("SwashField"))
local Render12=require(Lab12:WaitForChild("TurningRender"))
local Swash10=require(Storage:WaitForChild("FluidShorelineLab10"):WaitForChild("SwashField"))
local OceanRender=require(Storage:WaitForChild("FluidShorelineLab14"):WaitForChild("OceanRender"))
local Ocean=require(Storage:WaitForChild("FluidShorelineLab14"):WaitForChild("OceanField"))
local profile="15"
local Base=require(Storage:WaitForChild("FluidKinematicsLab03"):WaitForChild("ParcelFieldFive"))
local Check=require(Storage:WaitForChild("FluidShorelineLab14"):WaitForChild("Validation"))
local player=Players.LocalPlayer
local gui04=player:WaitForChild("PlayerGui"):WaitForChild("FluidKinematicsControls04") :: ScreenGui
local old=player:WaitForChild("PlayerScripts"):WaitForChild("FluidKinematicsMotion04") :: LocalScript
local cam=workspace.CurrentCamera :: Camera
local oldType,oldFrame=cam.CameraType,cam.CFrame
local world=Instance.new("Folder"); world.Name="FluidShorelinePreview14"; world.Parent=workspace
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
local gridParts: {Part}={}
for z=-240,80,8 do table.insert(gridParts,part("GridX",Vector3.new(160,0.04,0.08),CFrame.new(200,0,z),Color3.fromRGB(125,130,135))) end
for x=-80,80,8 do table.insert(gridParts,part("GridZ",Vector3.new(0.08,0.04,320),CFrame.new(200+x,0,-80),Color3.fromRGB(125,130,135))) end
local function setGrid(y: number)
    for _,p in gridParts do p.Position=Vector3.new(p.Position.X,y,p.Position.Z) end
end
type Tile = {
    coords: {Vector2}, cache: any, positions: {Vector3}, normals: {Vector3},
    mesh: EditableMesh, vertices: {number}, normalIds: {number}, surface: MeshPart, centerZ: number,
}
local oceanNear: any=nil
local oceanFar: any=nil
local surfCache: any=nil
local shoalCache: any=nil
local oldShoalCache: any=nil
local function writeTile(tile: Tile,t: number)
    if profile=="15" or profile=="20" then
        OceanRender.write(if tile.centerZ==0 then oceanNear else oceanFar,tile.cache,t,
            if profile=="15" then 1.5 else 2,tile.positions,tile.normals)
    else
        Render.write(tile.cache,t,false,tile.positions,tile.normals)
    end
    if tile.centerZ==0 then
        if profile=="13" or profile=="15" or profile=="20" then SurfRender.write(surfCache,tile.cache,t,tile.positions,tile.normals)
        elseif profile=="12" then Render12.write(shoalCache,t,tile.positions,tile.normals)
        elseif profile=="11" then Render11.write(oldShoalCache,t,tile.positions,tile.normals) end
        if profile~="13" and profile~="15" and profile~="20" then for i=74*81+1,#tile.coords do
            local v=if profile=="12" then Swash12.sample(tile.coords[i],t,false)
                elseif profile=="11" then Swash11.sample(tile.coords[i],t,false) else Swash10.sample(tile.coords[i],t,false)
            tile.positions[i]=v.position; tile.normals[i]=v.normal
        end end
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
    return {coords=coords,cache=cache,positions=positions,normals=normals,mesh=mesh,
        vertices=vertices,normalIds=normalIds,surface=surface,centerZ=centerZ}
end
local near=makeTile(-80,0,"ShoreNear14")
local far=makeTile(-240,-160,"ShoreFar14")
surfCache=SurfRender.prepare(near.coords)
oceanNear=OceanRender.prepare(near.coords)
oceanFar=OceanRender.prepare(far.coords)
shoalCache=Render12.prepare(near.coords,Base)
oldShoalCache=Render11.prepare(near.coords,Base)
local labels: {Vector2}={}
local tracers: {Part}={}
for _,z in {76,68,56,44,32,-32,-64,-96,-128} do for x=-24,24,12 do
    local q=Vector2.new(x,z); table.insert(labels,q)
    local p=part("MaterialParcel",Vector3.new(0.7,0.7,0.7),CFrame.new(),Color3.fromRGB(255,207,117))
    p.Shape=Enum.PartType.Ball; p:SetAttribute("LabelX",x); p:SetAttribute("LabelZ",z)
    table.insert(tracers,p)
end end
local function screen(name: string): ScreenGui
    local g=Instance.new("ScreenGui"); g.Name=name; g.ResetOnSpawn=false; g.Parent=player.PlayerGui
    return g
end
local shoreGui=screen("FluidShorelineControls14")
local coord=screen("FluidLabCoordinator14")
local function panel(g: ScreenGui,x: number): Frame
    local f=Instance.new("Frame"); f.Size=UDim2.fromOffset(296,212); f.Position=UDim2.fromOffset(x,12)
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
    sl.Text=string.format("%s | %.1f s\n%s | %s",if profile=="15" then "Lab 14 1.5x" elseif profile=="20" then "Lab 14 2x" else "Lab "..profile,t,if paused then "Paused" else "Playing",if tracing then "Parcels on" else "Parcels off")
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
    if mode=="Shoreline" and (view=="OceanLow" or view=="OceanSide" or view=="OceanTop") then
        local pos=if view=="OceanLow" then Vector3.new(244,13,-85) elseif view=="OceanSide" then Vector3.new(340,23,-120) else Vector3.new(200,165,-119.9)
        cam.CFrame=CFrame.lookAt(pos,Vector3.new(200,8,-130)); return
    end
    if mode=="Shoreline" and view=="PlayerView" then
        cam.CFrame=CFrame.lookAt(Vector3.new(212,13,90),Vector3.new(200,8,56)); return
    end
    if mode=="Shoreline" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then
        local pos=if view=="Beach" then Vector3.new(260,24,25)
            elseif view=="BeachSide" then Vector3.new(285,20,48) else Vector3.new(200,78,45.01)
        local target=if view=="Beach" then Vector3.new(200,8,58)
            elseif view=="BeachSide" then Vector3.new(200,8,48) else Vector3.new(200,8,45)
        cam.CFrame=CFrame.lookAt(pos,target); return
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
    if mode=="Five-Wave" and (view=="Beach" or view=="BeachSide" or view=="BeachTop" or view=="PlayerView" or view=="OceanLow" or view=="OceanSide" or view=="OceanTop") then view="Side" end
    old:SetAttribute("LabActive",mode=="Five-Wave")
    gui04.Enabled=mode=="Five-Wave"; shoreGui.Enabled=mode=="Shoreline"
    if mode=="Five-Wave" then gui04:SetAttribute("Command",if view=="WideSide" then "Side" else view) end
    dirty=true; cameraView(); refresh()
end
local function chooseView(v: string)
    if busy then return end
    view=v
    if mode=="Five-Wave" and (v=="Beach" or v=="BeachSide" or v=="BeachTop" or v=="PlayerView" or v=="OceanLow" or v=="OceanSide" or v=="OceanTop") then return end
    if mode=="Five-Wave" and v~="Wide" then gui04:SetAttribute("Command",if v=="WideSide" then "Side" else v) end
    cameraView(); refresh()
end
local function chooseProfile(p: string)
    if busy then return end
    profile=p; setGrid(if p=="15" or p=="20" then 0 else 4); dirty=true; refresh()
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
button(cf,"Player view",102,144,function() chooseView("PlayerView") end)
button(cf,"Ocean low",4,176,function() chooseView("OceanLow") end)
button(cf,"Ocean side",102,176,function() chooseView("OceanSide") end)
button(cf,"Ocean top",200,176,function() chooseView("OceanTop") end)
button(sf,"Trace on/off",4,48,function() shoreCommand("Trace") end)
button(sf,"Pause/play",102,48,function() shoreCommand(if paused then "Play" else "Pause") end)
button(sf,"Reset time",200,48,function() shoreCommand("Reset") end)
button(sf,"Lab 10",4,80,function() chooseProfile("10") end)
button(sf,"Lab 11",102,80,function() chooseProfile("11") end)
button(sf,"Lab 12",200,80,function() chooseProfile("12") end)
button(sf,"Lab 13",4,112,function() chooseProfile("13") end)
button(sf,"1.5x",102,112,function() chooseProfile("15") end)
button(sf,"2x",200,112,function() chooseProfile("20") end)
button(cf,"Beach",102,112,function() chooseView("Beach") end)
button(cf,"Beach side",200,112,function() chooseView("BeachSide") end)
button(cf,"Beach top",4,112,function() chooseView("BeachTop") end)
local function write()
    writeTile(near,t)
    writeTile(far,t)
    for i,q in labels do
        local p=tracers[i]; p.Transparency=if tracing and mode=="Shoreline" and (q.Y>=32 or profile=="15" or profile=="20") then 0 else 1
        if tracing then
            local v=if profile=="15" or profile=="20" then Ocean.sample(q,t,if profile=="15" then 1.5 else 2)
                elseif profile=="13" then Swash.sample(q,t,false) elseif profile=="12" then Swash12.sample(q,t,false)
                elseif profile=="11" then Swash11.sample(q,t,false) else Swash10.sample(q,t,false)
            p.Position=v.position+Vector3.new(200,8,0)
        end
    end
    dirty=false
end
old:SetAttribute("ExternalCamera",true); old:SetAttribute("LabActive",false)
gui04.Enabled=false; shoreGui.Enabled=true
write(); refresh()
Run:BindToRenderStep("FluidShoreCamera14",Enum.RenderPriority.Camera.Value+2,cameraView)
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
        for _,p in {"13","15","20"} do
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
        print("[FluidShoreline14Bench] "..Http:JSONEncode(results))
    end)
end
coord:GetAttributeChangedSignal("Command"):Connect(function()
    local c=coord:GetAttribute("Command")
    if busy then return end
    if c=="Five-Wave" or c=="Shoreline" then choose(c)
    elseif c=="Side" or c=="Grazing" or c=="WideSide" or c=="Wide" or c=="Overhead" or c=="Beach" or c=="BeachSide" or c=="BeachTop" or c=="PlayerView" or c=="OceanLow" or c=="OceanSide" or c=="OceanTop" then chooseView(c)
    elseif c=="Profile10" then chooseProfile("10") elseif c=="Profile11" then chooseProfile("11") elseif c=="Profile12" then chooseProfile("12") elseif c=="Profile13" then chooseProfile("13") elseif c=="Profile15" then chooseProfile("15") elseif c=="Profile20" then chooseProfile("20")
    elseif c=="Trace" or c=="Pause" or c=="Play" or c=="Reset" then shoreCommand(c)
    elseif c=="Benchmark" then benchmark()
    elseif c=="Validate" then
        busy=true; old:SetAttribute("LabActive",false)
        task.spawn(function()
            local ok,result=pcall(Check.run,near,far,Base,t,ramp,oceanNear,oceanFar,surfCache)
            if ok then print("[FluidShoreline14] "..Http:JSONEncode(result)); coord:SetAttribute("ChecksPassed",result.passed)
            else warn("[FluidShoreline14] "..tostring(result)); coord:SetAttribute("ChecksPassed",false) end
            dirty=true; busy=false; old:SetAttribute("LabActive",mode=="Five-Wave"); refresh()
        end)
    end
end)
script.Destroying:Connect(function()
    conn:Disconnect(); Run:UnbindFromRenderStep("FluidShoreCamera14")
    old:SetAttribute("ExternalCamera",nil); old:SetAttribute("LabActive",nil); gui04.Enabled=true
    cam.CameraType=oldType; cam.CFrame=oldFrame
    shoreGui:Destroy(); coord:Destroy(); world:Destroy(); near.mesh:Destroy(); far.mesh:Destroy()
end)
