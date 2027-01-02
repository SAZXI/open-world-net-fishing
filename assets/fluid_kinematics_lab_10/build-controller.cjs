// Fork Lab 08. Previous sources are read only.
const fs=require('node:fs'),path=require('node:path');
let s=fs.readFileSync(path.join(__dirname,'../fluid_kinematics_lab_08/Controller.client.luau'),'utf8');
function replace(a,b){if(!s.includes(a))throw Error('Missing '+a);s=s.replace(a,b)}
function section(a,b,v){const i=s.indexOf(a),j=s.indexOf(b,i);if(i<0||j<0)throw Error('Missing section '+a);s=s.slice(0,i)+v+s.slice(j)}
s=s.replaceAll('08','10').replaceAll('0.10','0.08');
replace('local Shore=require(Lab:WaitForChild("ShoreField"))\nlocal Render=require(Lab:WaitForChild("ShoreRender"))',
`local Calm=require(Lab:WaitForChild("ShoreField"))
local Render08=require(Lab:WaitForChild("ShoreRender"))
local NewLab=Storage:WaitForChild("FluidShorelineLab10")
local Swash=require(NewLab:WaitForChild("SwashField"))
local Lab09=Storage:WaitForChild("FluidShorelineLab09")
local Refraction=require(Lab09:WaitForChild("RefractionField"))
local Render09=require(Lab09:WaitForChild("RefractionRender"))
local Render=Render08
local profile="10"`);
replace('part("StraightCoast",Vector3.new(160,8,12),CFrame.new(200,3.95,86),Color3.fromRGB(110,110,110))',
`local coast=part("StraightCoast",Vector3.new(160,8,12),CFrame.new(200,3.95,86),Color3.fromRGB(110,110,110))
coast.Transparency=1
local ramp=part("SandRamp",Vector3.new(160,1,28*math.sqrt(1+1/64)),
    CFrame.new(200,8.25,82)*CFrame.Angles(-math.atan(1/8),0,0)*CFrame.new(0,-0.5,0),Color3.fromRGB(194,178,128))
ramp.Material=Enum.Material.SmoothPlastic`);
replace('coords: {Vector2}, cache: any, positions:', 'coords: {Vector2}, cache: any, cache09: any, positions:');
section('local function writeTile','local function makeTile',`local function writeTile(tile: Tile,t: number)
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
`);
replace('return {coords=coords,cache=cache,positions=positions','return {coords=coords,cache=cache,cache09=nil,positions=positions');
replace('local mode,view,size="Shoreline","WideSide",320','local mode,view="Shoreline","Beach"');
replace('sl.Text=string.format("Shoreline 160 × %d | %.1f s\\n%s | %s",size,t','sl.Text=string.format("Lab %s | %.1f s\\n%s | %s",profile,t');
replace('local z=if size==320 then -80 else 0','local z=-80');
replace('local shift=if mode=="Shoreline" then Vector3.new(200,0,0) else Vector3.zero',
`if mode=="Shoreline" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then
        local pos=if view=="Beach" then Vector3.new(242,18,55)
            elseif view=="BeachSide" then Vector3.new(245,11,80) else Vector3.new(200,45,80.01)
        cam.CFrame=CFrame.lookAt(pos,Vector3.new(200,8,78)); return
    end
    local shift=if mode=="Shoreline" then Vector3.new(200,0,0) else Vector3.zero`);
replace('mode=nextMode; old:SetAttribute("LabActive",mode=="Five-Wave")',
`mode=nextMode
    if mode=="Five-Wave" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then view="Side" end
    old:SetAttribute("LabActive",mode=="Five-Wave")`);
replace('if mode=="Five-Wave" and v~="Wide" then gui04:SetAttribute("Command",if v=="WideSide" then "Side" else v) end',
`if mode=="Five-Wave" and (v=="Beach" or v=="BeachSide" or v=="BeachTop") then return end
    if mode=="Five-Wave" and v~="Wide" then gui04:SetAttribute("Command",if v=="WideSide" then "Side" else v) end`);
section('local function chooseSize','local function shoreCommand',`local function chooseProfile(p: string)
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
`);
replace('button(sf,"160 × 160",4,80,function() chooseSize(160) end)\nbutton(sf,"160 × 320",102,80,function() chooseSize(320) end)',
`button(sf,"Lab 08",4,80,function() chooseProfile("08") end)
button(sf,"Lab 09",102,80,function() chooseProfile("09") end)
button(sf,"Lab 10",200,80,function() chooseProfile("10") end)
button(cf,"Beach",102,112,function() chooseView("Beach") end)
button(cf,"Beach side",200,112,function() chooseView("BeachSide") end)
button(cf,"Beach top",4,112,function() chooseView("BeachTop") end)`);
// Replace the original Overhead button with a camera shortcut on the last row.
replace('button(cf,"Overhead",4,112,function() chooseView("Overhead") end)','button(cf,"Overhead",4,144,function() chooseView("Overhead") end)');
replace('f.Size=UDim2.fromOffset(296,148)','f.Size=UDim2.fromOffset(296,178)');
replace('if tracing then p.Position=Shore.sample(q,t,false).position+Vector3.new(200,8,0) end',
`if tracing then
            local v=if profile=="10" then Swash.sample(q,t,false)
                elseif profile=="09" then Refraction.sample(q,t,false) else Calm.sample(q,t,false)
            p.Position=v.position+Vector3.new(200,8,0)
        end`);
replace('if size==320 then writeTile(far,t) end','writeTile(far,t)');
section('local function benchmark()','coord:GetAttributeChangedSignal("Command")',`local function benchmark()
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
`);
replace('elseif c=="Size160" then chooseSize(160) elseif c=="Size320" then chooseSize(320)',
'elseif c=="Profile08" then chooseProfile("08") elseif c=="Profile09" then chooseProfile("09") elseif c=="Profile10" then chooseProfile("10")');
replace('c=="WideSide" or c=="Wide" or c=="Overhead"','c=="WideSide" or c=="Wide" or c=="Overhead" or c=="Beach" or c=="BeachSide" or c=="BeachTop"');
replace('pcall(Check.run,near,far,Shore,Render,Base)','pcall(Check.run,near,far,Base,t,ramp)');
fs.writeFileSync(path.join(__dirname,'Controller.client.luau'),s);
