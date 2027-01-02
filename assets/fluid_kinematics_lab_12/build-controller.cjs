const fs=require('node:fs'),path=require('node:path');
let s=fs.readFileSync(path.join(__dirname,'../fluid_kinematics_lab_11/Controller.client.luau'),'utf8');
function replace(a,b){if(!s.includes(a))throw Error('Missing '+a);s=s.replace(a,b)}
for(const name of ['FluidShorelineLab','FluidShorelinePreview','FluidShorelineControls','FluidLabCoordinator','FluidShoreCamera','ShoreNear','ShoreFar'])
    s=s.replaceAll(name+'11',name+'12');
replace('local profile="11"','local profile="12"');
replace('NewLab:WaitForChild("ShoalingRender")','NewLab:WaitForChild("TurningRender")');
replace('local Swash=require(NewLab:WaitForChild("SwashField"))',
`local Swash=require(NewLab:WaitForChild("SwashField"))
local OldLab=Storage:WaitForChild("FluidShorelineLab11")
local Swash11=require(OldLab:WaitForChild("SwashField"))
local Render11=require(OldLab:WaitForChild("ShoalingRender"))`);
replace('local shoalCache: any=nil','local shoalCache: any=nil\nlocal oldShoalCache: any=nil');
replace('if profile=="11" then ShoalRender.write(shoalCache,t,tile.positions,tile.normals) end',
`if profile=="12" then ShoalRender.write(shoalCache,t,tile.positions,tile.normals)
        elseif profile=="11" then Render11.write(oldShoalCache,t,tile.positions,tile.normals) end`);
replace('local v=if profile=="11" then Swash.sample(tile.coords[i],t,false) else Swash10.sample(tile.coords[i],t,false)',
`local v=if profile=="12" then Swash.sample(tile.coords[i],t,false)
                elseif profile=="11" then Swash11.sample(tile.coords[i],t,false) else Swash10.sample(tile.coords[i],t,false)`);
replace('shoalCache=ShoalRender.prepare(near.coords,Base)','shoalCache=ShoalRender.prepare(near.coords,Base)\noldShoalCache=Render11.prepare(near.coords,Base)');
replace('local v=if profile=="11" then Swash.sample(q,t,false) else Swash10.sample(q,t,false)',
`local v=if profile=="12" then Swash.sample(q,t,false)
                elseif profile=="11" then Swash11.sample(q,t,false) else Swash10.sample(q,t,false)`);
replace('button(sf,"Lab 11",102,80,function() chooseProfile("11") end)',
'button(sf,"Lab 11",102,80,function() chooseProfile("11") end)\nbutton(sf,"Lab 12",200,80,function() chooseProfile("12") end)');
replace('elseif c=="Profile11" then chooseProfile("11")','elseif c=="Profile11" then chooseProfile("11") elseif c=="Profile12" then chooseProfile("12")');
replace('for _,p in {"10","11"} do','for _,p in {"11","12"} do');
s=s.replaceAll('[FluidShorelineLab11Bench]','[FluidShorelineLab12Bench]').replaceAll('[FluidShoreline11]','[FluidShoreline12]');
fs.writeFileSync(path.join(__dirname,'Controller.client.luau'),s);
