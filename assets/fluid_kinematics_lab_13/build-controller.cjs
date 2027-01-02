const fs=require('node:fs'),path=require('node:path');
let s=fs.readFileSync(path.join(__dirname,'../fluid_kinematics_lab_12/Controller.client.luau'),'utf8');
function replace(a,b){if(!s.includes(a))throw Error('Missing '+a);s=s.replace(a,b)}
for(const n of ['FluidShorelineLab','FluidShorelinePreview','FluidShorelineControls','FluidLabCoordinator','FluidShoreCamera','ShoreNear','ShoreFar'])
    s=s.replaceAll(n+'12',n+'13');
replace('local ShoalRender=require(NewLab:WaitForChild("TurningRender"))',
`local SurfRender=require(NewLab:WaitForChild("SurfRender"))
local Lab12=Storage:WaitForChild("FluidShorelineLab12")
local Swash12=require(Lab12:WaitForChild("SwashField"))
local Render12=require(Lab12:WaitForChild("TurningRender"))`);
replace('local profile="12"','local profile="13"');
replace('local Swash=require(NewLab:WaitForChild("SwashField"))','local Swash=require(NewLab:WaitForChild("SurfField"))');
replace('local shoalCache: any=nil','local surfCache: any=nil\nlocal shoalCache: any=nil');
replace('if profile=="12" then ShoalRender.write(shoalCache,t,tile.positions,tile.normals)',
`if profile=="13" then SurfRender.write(surfCache,tile.cache,t,tile.positions,tile.normals)
        elseif profile=="12" then Render12.write(shoalCache,t,tile.positions,tile.normals)`);
replace('for i=74*81+1,#tile.coords do',
'if profile~="13" then for i=74*81+1,#tile.coords do');
replace('tile.positions[i]=v.position; tile.normals[i]=v.normal\n        end',
'tile.positions[i]=v.position; tile.normals[i]=v.normal\n        end end');
replace('local v=if profile=="12" then Swash.sample(tile.coords[i],t,false)',
'local v=if profile=="12" then Swash12.sample(tile.coords[i],t,false)');
replace('shoalCache=ShoalRender.prepare(near.coords,Base)',
'surfCache=SurfRender.prepare(near.coords)\nshoalCache=Render12.prepare(near.coords,Base)');
replace('local v=if profile=="12" then Swash.sample(q,t,false)',
'local v=if profile=="13" then Swash.sample(q,t,false) elseif profile=="12" then Swash12.sample(q,t,false)');
replace('button(sf,"Lab 12",200,80,function() chooseProfile("12") end)',
'button(sf,"Lab 12",200,80,function() chooseProfile("12") end)\nbutton(sf,"Lab 13",4,112,function() chooseProfile("13") end)');
replace('elseif c=="Profile12" then chooseProfile("12")',
'elseif c=="Profile12" then chooseProfile("12") elseif c=="Profile13" then chooseProfile("13")');
replace('for _,p in {"11","12"} do','for _,p in {"12","13"} do');
replace('    if mode=="Shoreline" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then',
`    if mode=="Shoreline" and view=="PlayerView" then
        cam.CFrame=CFrame.lookAt(Vector3.new(212,13,90),Vector3.new(200,8,56)); return
    end
    if mode=="Shoreline" and (view=="Beach" or view=="BeachSide" or view=="BeachTop") then`);
replace('button(cf,"Overhead",4,144,function() chooseView("Overhead") end)',
'button(cf,"Overhead",4,144,function() chooseView("Overhead") end)\nbutton(cf,"Player view",102,144,function() chooseView("PlayerView") end)');
replace('or v=="BeachTop")','or v=="BeachTop" or v=="PlayerView")');
replace('or view=="BeachTop") then view="Side"','or view=="BeachTop" or view=="PlayerView") then view="Side"');
replace('or c=="BeachTop" then chooseView(c)','or c=="BeachTop" or c=="PlayerView" then chooseView(c)');
replace('[FluidShoreline11Bench]','[FluidShoreline13Bench]');
replace('pcall(Check.run,near,far,Base,t,ramp,shoalCache)','pcall(Check.run,near,far,Base,t,ramp,surfCache)');
s=s.replaceAll('[FluidShoreline12]','[FluidShoreline13]');
fs.writeFileSync(path.join(__dirname,'Controller.client.luau'),s);
