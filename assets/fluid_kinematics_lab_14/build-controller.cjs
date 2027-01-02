const fs=require('node:fs'),path=require('node:path');
let s=fs.readFileSync(path.join(__dirname,'../fluid_kinematics_lab_13/Controller.client.luau'),'utf8');
function replace(a,b){if(!s.includes(a))throw Error('Missing '+a);s=s.replace(a,b)}
for(const n of ['FluidShorelinePreview','FluidShorelineControls','FluidLabCoordinator','FluidShoreCamera','ShoreNear','ShoreFar'])
    s=s.replaceAll(n+'13',n+'14');
replace('local profile="13"',
'local OceanRender=require(Storage:WaitForChild("FluidShorelineLab14"):WaitForChild("OceanRender"))\nlocal Ocean=require(Storage:WaitForChild("FluidShorelineLab14"):WaitForChild("OceanField"))\nlocal profile="15"');
replace('local Check=require(Storage:WaitForChild("FluidShorelineLab13")',
'local Check=require(Storage:WaitForChild("FluidShorelineLab14")');
replace('local surfCache: any=nil','local oceanNear: any=nil\nlocal oceanFar: any=nil\nlocal surfCache: any=nil');
replace('    Render.write(tile.cache,t,false,tile.positions,tile.normals)',
'    if profile=="15" or profile=="20" then\n        OceanRender.write(if tile.centerZ==0 then oceanNear else oceanFar,tile.cache,t,\n            if profile=="15" then 1.5 else 2,tile.positions,tile.normals)\n    else\n        Render.write(tile.cache,t,false,tile.positions,tile.normals)\n    end');
replace('if profile=="13" then SurfRender.write','if profile=="13" or profile=="15" or profile=="20" then SurfRender.write');
replace('if profile~="13" then for','if profile~="13" and profile~="15" and profile~="20" then for');
replace('surfCache=SurfRender.prepare(near.coords)',
'surfCache=SurfRender.prepare(near.coords)\noceanNear=OceanRender.prepare(near.coords)\noceanFar=OceanRender.prepare(far.coords)');
replace('local v=if profile=="13" then Swash.sample(q,t,false)',
'local v=if profile=="15" or profile=="20" then Ocean.sample(q,t,if profile=="15" then 1.5 else 2)\n                elseif profile=="13" then Swash.sample(q,t,false)');
replace('button(sf,"Lab 13",4,112,function() chooseProfile("13") end)',
'button(sf,"Lab 13",4,112,function() chooseProfile("13") end)\nbutton(sf,"1.5x",102,112,function() chooseProfile("15") end)\nbutton(sf,"2x",200,112,function() chooseProfile("20") end)');
replace('elseif c=="Profile13" then chooseProfile("13")',
'elseif c=="Profile13" then chooseProfile("13") elseif c=="Profile15" then chooseProfile("15") elseif c=="Profile20" then chooseProfile("20")');
replace('for _,p in {"12","13"} do','for _,p in {"13","15","20"} do');
replace('pcall(Check.run,near,far,Base,t,ramp,surfCache)','pcall(Check.run,near,far,Base,t,ramp,oceanNear,oceanFar,surfCache)');
replace('[FluidShoreline13Bench]','[FluidShoreline14Bench]');
s=s.replaceAll('[FluidShoreline13]','[FluidShoreline14]');
replace('sl.Text=string.format("Lab %s | %.1f s\\n%s | %s",profile,t,',
'sl.Text=string.format("%s | %.1f s\\n%s | %s",if profile=="15" then "Lab 14 1.5x" elseif profile=="20" then "Lab 14 2x" else "Lab "..profile,t,');
replace('f.Size=UDim2.fromOffset(296,178)','f.Size=UDim2.fromOffset(296,212)');
replace('    if mode=="Shoreline" and view=="PlayerView" then',
'    if mode=="Shoreline" and (view=="OceanLow" or view=="OceanSide" or view=="OceanTop") then\n'+
'        local pos=if view=="OceanLow" then Vector3.new(244,13,-85) elseif view=="OceanSide" then Vector3.new(340,23,-120) else Vector3.new(200,165,-119.9)\n'+
'        cam.CFrame=CFrame.lookAt(pos,Vector3.new(200,8,-130)); return\n    end\n    if mode=="Shoreline" and view=="PlayerView" then');
replace('button(cf,"Player view",102,144,function() chooseView("PlayerView") end)',
'button(cf,"Player view",102,144,function() chooseView("PlayerView") end)\n'+
'button(cf,"Ocean low",4,176,function() chooseView("OceanLow") end)\n'+
'button(cf,"Ocean side",102,176,function() chooseView("OceanSide") end)\n'+
'button(cf,"Ocean top",200,176,function() chooseView("OceanTop") end)');
replace('or c=="PlayerView" then chooseView(c)',
'or c=="PlayerView" or c=="OceanLow" or c=="OceanSide" or c=="OceanTop" then chooseView(c)');
replace('or v=="PlayerView")','or v=="PlayerView" or v=="OceanLow" or v=="OceanSide" or v=="OceanTop")');
replace('or view=="PlayerView") then view="Side"',
'or view=="PlayerView" or view=="OceanLow" or view=="OceanSide" or view=="OceanTop") then view="Side"');
replace('for _,z in {76,68,56,44,32} do for x=-24,24,12 do',
'for _,z in {76,68,56,44,32,-32,-64,-96,-128} do for x=-24,24,12 do');
replace('p.Transparency=if tracing and mode=="Shoreline" then 0 else 1',
'p.Transparency=if tracing and mode=="Shoreline" and (q.Y>=32 or profile=="15" or profile=="20") then 0 else 1');
replace('for z=-240,80,8 do part("GridX",Vector3.new(160,0.04,0.08),CFrame.new(200,4,z),Color3.fromRGB(125,130,135)) end\nfor x=-80,80,8 do part("GridZ",Vector3.new(0.08,0.04,320),CFrame.new(200+x,4,-80),Color3.fromRGB(125,130,135)) end',
'local gridParts: {Part}={}\n'+
'for z=-240,80,8 do table.insert(gridParts,part("GridX",Vector3.new(160,0.04,0.08),CFrame.new(200,0,z),Color3.fromRGB(125,130,135))) end\n'+
'for x=-80,80,8 do table.insert(gridParts,part("GridZ",Vector3.new(0.08,0.04,320),CFrame.new(200+x,0,-80),Color3.fromRGB(125,130,135))) end\n'+
'local function setGrid(y: number)\n    for _,p in gridParts do p.Position=Vector3.new(p.Position.X,y,p.Position.Z) end\nend');
replace('profile=p; dirty=true; refresh()',
'profile=p; setGrid(if p=="15" or p=="20" then 0 else 4); dirty=true; refresh()');
fs.writeFileSync(path.join(__dirname,'Controller.client.luau'),s);
