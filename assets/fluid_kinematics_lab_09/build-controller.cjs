// Fork the isolated Lab 08 controller without changing its source.
const fs=require('node:fs');
const path=require('node:path');
let s=fs.readFileSync(path.join(__dirname,'../fluid_kinematics_lab_08/Controller.client.luau'),'utf8');
function replace(a,b) {
    if(!s.includes(a)) throw Error('Missing anchor '+a);
    s=s.replace(a,b);
}
function section(a,b,body) {
    const i=s.indexOf(a),j=s.indexOf(b,i);
    if(i<0||j<0) throw Error('Missing section '+a);
    s=s.slice(0,i)+body+s.slice(j);
}
s=s.replaceAll('08','09');
s=s.replaceAll('0.09','0.08'); // Preserve the Lab 08 material and grid values.
replace('local Shore=require(Lab:WaitForChild("ShoreField"))',
`local NewLab=Storage:WaitForChild("FluidShorelineLab09")
local Shore=require(NewLab:WaitForChild("RefractionField"))
local Calm=require(Lab:WaitForChild("ShoreField"))`);
replace('local Render=require(Lab:WaitForChild("ShoreRender"))',
`local Render=require(NewLab:WaitForChild("RefractionRender"))
local Render08=require(Lab:WaitForChild("ShoreRender"))`);
replace('coords: {Vector2}, cache: any, positions:', 'coords: {Vector2}, cache: any, cache08: any, positions:');
replace('local function writeTile(tile: Tile,t: number)\n    Render.write(tile.cache,t,false,tile.positions,tile.normals)',
`local profile="09"
local function writeTile(tile: Tile,t: number,p: string)
    if p=="08" then Render08.write(tile.cache08,t,false,tile.positions,tile.normals)
    else Render.write(tile.cache,t,false,tile.positions,tile.normals) end`);
replace('local cache=Render.prepare(coords,Base)','local cache=Render.prepare(coords,Base)\n    local cache08=Render08.prepare(coords,Base)');
replace('Render.write(cache,0,false,positions,normals)','Render.write(cache,0,false,positions,normals)');
replace('return {coords=coords,cache=cache,positions=positions','return {coords=coords,cache=cache,cache08=cache08,positions=positions');
replace('for _,z in {76,68,56,44,32} do','for _,z in {76,68,56,44,32,0,-40,-80,-160,-220} do');
replace('local mode,view,size="Shoreline","WideSide",320','local mode,view="Shoreline","WideSide"');
replace('sl.Text=string.format("Shoreline 160 × %d | %.1f s\\n%s | %s",size,t','sl.Text=string.format("Lab %s | 160 × 320 | %.1f s\\n%s | %s",profile,t');
replace('local z=if size==320 then -80 else 0','local z=-80');
section('local function chooseSize','local function shoreCommand',`local function chooseProfile(p: string)
    if busy then return end
    profile=p; dirty=true; refresh()
end
`);
replace('button(sf,"160 × 160",4,80,function() chooseSize(160) end)\nbutton(sf,"160 × 320",102,80,function() chooseSize(320) end)',
`button(sf,"Lab 08",4,80,function() chooseProfile("08") end)
button(sf,"Lab 09",102,80,function() chooseProfile("09") end)`);
section('local function write()','old:SetAttribute("ExternalCamera"',`local function write()
    writeTile(near,t,profile); writeTile(far,t,profile)
    for i,q in labels do
        local p=tracers[i]; p.Transparency=if tracing and mode=="Shoreline" then 0 else 1
        if tracing then
            local s=if profile=="08" then Calm.sample(q,t,false) else Shore.sample(q,t,false)
            p.Position=s.position+Vector3.new(200,8,0)
        end
    end
    dirty=false
end
`);
section('local function benchmark()','coord:GetAttributeChangedSignal("Command")',`local function benchmark()
    busy=true; old:SetAttribute("LabActive",false)
    task.spawn(function()
        local results={}
        for _,p in {"08","09"} do
            local samples={}
            for i=1,110 do
                Run.RenderStepped:Wait()
                local start=os.clock()
                writeTile(near,i/60,p); writeTile(far,i/60,p)
                local ms=(os.clock()-start)*1000
                if i>10 then table.insert(samples,ms) end
            end
            table.sort(samples)
            results[p]={medianMs=samples[50],p95Ms=samples[95],peakMs=samples[100],samples=100}
        end
        write(); busy=false; old:SetAttribute("LabActive",mode=="Five-Wave"); refresh()
        print("[FluidShoreline09Bench] "..Http:JSONEncode(results))
    end)
end
`);
replace('elseif c=="Size160" then chooseSize(160) elseif c=="Size320" then chooseSize(320)',
'elseif c=="Profile08" then chooseProfile("08") elseif c=="Profile09" then chooseProfile("09")');
replace('pcall(Check.run,near,far,Shore,Render,Base)','pcall(Check.run,near,far,Base)');
fs.writeFileSync(path.join(__dirname,'Controller.client.luau'),s);
