// Copy the preserved Lab 06 sources into this separate revision.
const fs=require('node:fs');
const src=__dirname+'/../fluid_kinematics_lab_06',dst=__dirname;
for(const name of ['ShoreField.luau','ShoreRender.luau','Validation.luau','Coordinator.client.luau']){
 let s=fs.readFileSync(src+'/'+name,'utf8');
 if(name==='ShoreField.luau') s=s.replace('(80-z)/48','(80-z)/80').replace('return u*u*(3-2*u),-6*u*(1-u)/48','return u^3*(4-3*u),-12*u*u*(1-u)/80');
 if(name==='Validation.luau'){
  s=s.replace('{0,12,24,36,48,72}','{0,20,40,60,80,96}').replace('q.Y<=32','q.Y<=0').replace('{80,32}','{80,0}');
  s=s.replace('expected[tostring(d)]=shore.envelope(q.Y)','local u=math.clamp(d/80,0,1)\n\t\texpected[tostring(d)]=u^3*(4-3*u)');
  s=s.replace('return {minShorewardDirection=minShoreward',`local old=require(game:GetService("ReplicatedStorage"):WaitForChild("FluidShorelineLab06"):WaitForChild("ShoreField"))
    local profile={}
    for _,d in {0,10,20,30,40,48,60,80,96} do
        local z=80-d
        local e06=old.envelope(z)
        local e07=shore.envelope(z)
        local sum=0; local n=0
        for x=-40,40,20 do for ti=0,119 do
            local h=base.sample(Vector2.new(x,z),ti/6,false).position.Y
            sum+=h*h; n+=1
        end end
        local rms=math.sqrt(sum/n)
        profile[tostring(d)]={envelope06=e06,envelope07=e07,baseRms=rms,rms06=e06*rms,rms07=e07*rms}
    end
    return {heightProfile=profile,minShorewardDirection=minShoreward`);
  s=s.replace('passed=minShoreward>0','passed=shore.envelope(60)<0.1 and minShoreward>0');
 }
 if(name==='Coordinator.client.luau'){
  s=s.replaceAll('06','07');
  s=s.replace('local Check=require(Lab:WaitForChild("Validation"))',`local Check=require(Lab:WaitForChild("Validation"))
local Lab06=Storage:WaitForChild("FluidShorelineLab06")
local Shore06=require(Lab06:WaitForChild("ShoreField"))
local Render06=require(Lab06:WaitForChild("ShoreRender"))`);
  s=s.replace('local cache=Render.prepare(coords,Base)','local cache=Render.prepare(coords,Base)\nlocal cache06=Render06.prepare(coords,Base)');
  s=s.replace('local sf=panel(shoreGui,12,112)','local sf=panel(shoreGui,12,148)');
  s=s.replace('local t=0','local t=0\nlocal profile="07"');
  s=s.replace('string.format("Shoreline | %.1f s\\n%s | %s",t','string.format("Shoreline %s | %.1f s\\n%s | %s",profile,t');
  s=s.replace('button(sf,"Reset time",200,48,function() shoreCommand("Reset") end)',`button(sf,"Reset time",200,48,function() shoreCommand("Reset") end)
local function selectProfile(p: string)
    if validating then return end
    profile=p; dirty=true; refresh()
end
button(sf,"Lab 06",4,80,function() selectProfile("06") end)
button(sf,"Lab 07",102,80,function() selectProfile("07") end)`);
  s=s.replace('Render.write(cache,t,false,positions,values)','if profile=="06" then Render06.write(cache06,t,false,positions,values) else Render.write(cache,t,false,positions,values) end');
  s=s.replace('if tracing then p.Position=Shore.sample(q,t,false).position+offset end','if tracing then p.Position=(if profile=="06" then Shore06.sample(q,t,false) else Shore.sample(q,t,false)).position+offset end');
  s=s.replace('elseif cmd=="ShoreTrace"','elseif cmd=="Profile06" then selectProfile("06")\n\telseif cmd=="Profile07" then selectProfile("07")\n\telseif cmd=="ShoreTrace"');
  s=s.replace('elseif cmd=="Validate" and not validating then',`elseif cmd=="Benchmark" and not validating then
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
    elseif cmd=="Validate" and not validating then`);
 }
 fs.writeFileSync(dst+'/'+name,s);
}
