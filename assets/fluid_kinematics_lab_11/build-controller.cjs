// Fork Lab 10 without changing its source or captures.
const fs=require('node:fs'),path=require('node:path');
let s=fs.readFileSync(path.join(__dirname,'../fluid_kinematics_lab_10/Controller.client.luau'),'utf8');
function replace(a,b){if(!s.includes(a))throw Error('Missing '+a);s=s.replace(a,b)}
function section(a,b,v){const i=s.indexOf(a),j=s.indexOf(b,i);if(i<0||j<0)throw Error('Missing section '+a);s=s.slice(0,i)+v+s.slice(j)}
for(const name of ['FluidShorelineLab','FluidShorelinePreview','FluidShorelineControls','FluidLabCoordinator','FluidShoreCamera'])
    s=s.replaceAll(name+'10',name+'11');
replace(`local pos=if view=="Beach" then Vector3.new(242,18,55)
            elseif view=="BeachSide" then Vector3.new(245,11,80) else Vector3.new(200,45,80.01)
        cam.CFrame=CFrame.lookAt(pos,Vector3.new(200,8,78)); return`,
`local pos=if view=="Beach" then Vector3.new(260,24,25)
            elseif view=="BeachSide" then Vector3.new(285,20,48) else Vector3.new(200,78,45.01)
        local target=if view=="Beach" then Vector3.new(200,8,58)
            elseif view=="BeachSide" then Vector3.new(200,8,48) else Vector3.new(200,8,45)
        cam.CFrame=CFrame.lookAt(pos,target); return`);
s=s.replaceAll('ShoreNear10','ShoreNear11').replaceAll('ShoreFar10','ShoreFar11');
section('local Calm=','local Base=require',`local Render=require(Lab:WaitForChild("ShoreRender"))
local NewLab=Storage:WaitForChild("FluidShorelineLab11")
local Swash=require(NewLab:WaitForChild("SwashField"))
local ShoalRender=require(NewLab:WaitForChild("ShoalingRender"))
local Swash10=require(Storage:WaitForChild("FluidShorelineLab10"):WaitForChild("SwashField"))
local profile="11"
`);
replace('coords: {Vector2}, cache: any, cache09: any, positions:', 'coords: {Vector2}, cache: any, positions:');
section('local function writeTile','local function makeTile',`local shoalCache: any=nil
local function writeTile(tile: Tile,t: number)
    Render.write(tile.cache,t,false,tile.positions,tile.normals)
    if tile.centerZ==0 then
        if profile=="11" then ShoalRender.write(shoalCache,t,tile.positions,tile.normals) end
        for i=74*81+1,#tile.coords do
            local v=if profile=="11" then Swash.sample(tile.coords[i],t,false) else Swash10.sample(tile.coords[i],t,false)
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
replace('cache=cache,cache09=nil,positions=positions','cache=cache,positions=positions');
replace('local far=makeTile(-240,-160,"ShoreFar11")','local far=makeTile(-240,-160,"ShoreFar11")\nshoalCache=ShoalRender.prepare(near.coords,Base)');
section('local function chooseProfile','local function shoreCommand',`local function chooseProfile(p: string)
    if busy then return end
    profile=p; dirty=true; refresh()
end
`);
replace('button(sf,"Lab 08",4,80,function() chooseProfile("08") end)\nbutton(sf,"Lab 09",102,80,function() chooseProfile("09") end)\nbutton(sf,"Lab 10",200,80,function() chooseProfile("10") end)',
`button(sf,"Lab 10",4,80,function() chooseProfile("10") end)
button(sf,"Lab 11",102,80,function() chooseProfile("11") end)`);
section('        if tracing then','    dirty=false',`        if tracing then
            local v=if profile=="11" then Swash.sample(q,t,false) else Swash10.sample(q,t,false)
            p.Position=v.position+Vector3.new(200,8,0)
        end
    end
`);
replace('for _,p in {"08","10"} do','for _,p in {"10","11"} do');
replace('[FluidShoreline10Bench]','[FluidShoreline11Bench]');
replace('elseif c=="Profile08" then chooseProfile("08") elseif c=="Profile09" then chooseProfile("09") elseif c=="Profile10" then chooseProfile("10")',
'elseif c=="Profile10" then chooseProfile("10") elseif c=="Profile11" then chooseProfile("11")');
replace('[FluidShoreline10]','[FluidShoreline11]');
replace('pcall(Check.run,near,far,Base,t,ramp)','pcall(Check.run,near,far,Base,t,ramp,shoalCache)');
s=s.replaceAll('[FluidShoreline10]','[FluidShoreline11]');
fs.writeFileSync(path.join(__dirname,'Controller.client.luau'),s);
