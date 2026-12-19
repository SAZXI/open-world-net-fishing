const fs=require('node:fs'),path=require('node:path'),dir=__dirname;
const root=path.resolve(dir,'../..'),out=path.join(dir,'plot_cutover');
const manifest=[];
const read=p=>fs.readFileSync(p,'utf8').replace(/\r\n/g,'\n');
const source=rel=>read(path.join(root,'src',rel));
const shop=rel=>read(path.join(dir,'shop_cutover',rel));
function write(rel,s){
 const p=path.join(out,rel);fs.mkdirSync(path.dirname(p),{recursive:true});
 fs.writeFileSync(p,s);manifest.push(rel);
}
function replace(s,a,b){if(!s.includes(a))throw Error('Missing '+a.slice(0,90));return s.replace(a,b)}
function section(s,a,b,repl=''){
 const i=s.indexOf(a),j=s.indexOf(b,i);
 if(i<0||j<0)throw Error('Missing section '+a+' '+b);
 return s.slice(0,i)+repl+s.slice(j);
}
const server='ServerScriptService/Economy/';
for(const name of ['PlotAllocator','PlotService'])
 write(server+name+'.luau',read(path.join(dir,name+'.proposed.luau')));
let s=shop(server+'EconomyService.luau');
s=replace(s,'local PlayerInventoryService = require(script.Parent:WaitForChild("PlayerInventoryService"))',
 'local PlayerInventoryService = require(script.Parent:WaitForChild("PlayerInventoryService"))\nlocal PlotService = require(script.Parent:WaitForChild("PlotService"))');
s=section(s,'local function findShowcaseSlotPart','local function registerIslandShops');
s=section(s,'\t\tfor idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do','\n\tend\n\n\t-- 2. Lantern Harbor');
s=s.replaceAll('findShowcaseSlotPart(slotIndex)','PlotService.GetOwnedSlot(player, slotIndex)');
s=replace(s,'\tremotes = economyRemotes\n\tensureWorldPrompts()','\tremotes = economyRemotes\n\tPlotService.Init()\n\tensureWorldPrompts()');
write(server+'EconomyService.luau',s);
const client='StarterPlayer/StarterPlayerScripts/Economy/';
s=source(client+'ShowcaseVisualController.luau');
s=replace(s,'local ReplicatedStorage = game:GetService("ReplicatedStorage")','local Players = game:GetService("Players")\nlocal ReplicatedStorage = game:GetService("ReplicatedStorage")');
s=section(s,'local function setupSlotVisuals()','\tfor idx = 1, EconomyConstants.SHOWCASE_SLOT_COUNT do',
 'local function setupSlotVisuals(slotsFolder: Instance)\n');
s=replace(s,'slotsFolder:WaitForChild("Slot" .. tostring(idx), 10)','slotsFolder:FindFirstChild("Slot" .. tostring(idx))');
s=replace(s,'\t\t\t\tlocal prompt = slotModel:FindFirstChild("ShowcaseSlotPrompt", true)',`\t\t\t\tlocal prompt = Instance.new("ProximityPrompt")
\t\t\t\tprompt.Name="ShowcaseSlotPrompt"
\t\t\t\tprompt.ActionText="Place Fish"
\t\t\t\tprompt.ObjectText="Showcase Slot "..idx
\t\t\t\tprompt.HoldDuration=0
\t\t\t\tprompt.MaxActivationDistance=9
\t\t\t\tprompt.RequiresLineOfSight=false
\t\t\t\tprompt:SetAttribute("SlotIndex",idx)
\t\t\t\tprompt:SetAttribute("PlotId",Players.LocalPlayer:GetAttribute("ShowcasePlotId"))
\t\t\t\tprompt.Parent=adornee`);
s=replace(s,`function ShowcaseVisualController.Init()
\tensureVisualsFolder()
\ttask.spawn(function()
\t\tsetupSlotVisuals()
\t\trefreshFromState(EconomyStateStore.GetState())
\tend)
`,`local currentSlots: Instance? = nil
local scheduled = false
local function reconcileSlots()
 local id=Players.LocalPlayer:GetAttribute("ShowcasePlotId")
 local sunny=workspace:FindFirstChild("SunnyIsland")
 local plots=sunny and sunny:FindFirstChild("Plots")
 local plot=if plots and typeof(id)=="number" then plots:FindFirstChild(string.format("Plot_%02d",id)) else nil
 local slots=plot and plot:FindFirstChild("ShowcaseSlots")
 if slots then
  for i=1,EconomyConstants.SHOWCASE_SLOT_COUNT do
   local model=slots:FindFirstChild("Slot"..i)
   local water=model and model:FindFirstChild("PoolWater")
   if not model or not model:IsA("Model") or not water or not water:IsA("BasePart") then slots=nil;break end
  end
 end
 if slots==currentSlots then return end
 for _,sv in slotVisuals do
  clearSlotFish(sv)
  if sv.prompt then sv.prompt:Destroy() end
  sv.statusGui:Destroy()
 end
 table.clear(slotVisuals)
 currentSlots=slots
 if slots then
  setupSlotVisuals(slots)
  refreshFromState(EconomyStateStore.GetState())
 end
end
local function scheduleReconcile()
 if scheduled then return end
 scheduled=true
 task.defer(function() scheduled=false;reconcileSlots() end)
end

function ShowcaseVisualController.Init()
\tensureVisualsFolder()
 Players.LocalPlayer:GetAttributeChangedSignal("ShowcasePlotId"):Connect(scheduleReconcile)
 local function changed(inst: Instance)
  if inst.Name=="ShowcaseSlots" or inst.Name=="PoolWater" or string.match(inst.Name,"^Slot[123]$") then
   scheduleReconcile()
  end
 end
 workspace.DescendantAdded:Connect(changed)
 workspace.DescendantRemoving:Connect(changed)
 scheduleReconcile()
`);
write(client+'ShowcaseVisualController.luau',s);
s=shop(client+'EconomyClient.client.luau');
s=replace(s,'local ProximityPromptService = game:GetService("ProximityPromptService")','local Players = game:GetService("Players")\nlocal ProximityPromptService = game:GetService("ProximityPromptService")');
s=replace(s,'\telseif prompt.Name == "ShowcaseSlotPrompt" then','\telseif prompt.Name == "ShowcaseSlotPrompt" then\n\t\tif prompt:GetAttribute("PlotId") ~= Players.LocalPlayer:GetAttribute("ShowcasePlotId") then return end');
s=replace(s,'ShowcaseVisualController.Init()',`ShowcaseVisualController.Init()
local lastPlotStatus: string? = nil
local function showPlotStatus()
 local player=Players.LocalPlayer
 local id=player:GetAttribute("ShowcasePlotId")
 local queued=player:GetAttribute("ShowcasePlotQueued")==true
 local status=if typeof(id)=="number" then "Plot "..id elseif queued then "Queued" else nil
 if not status or status==lastPlotStatus then return end
 lastPlotStatus=status
 if status=="Queued" then
  Feedback.Show("Story","Showcase plot waitlist","A plot will be assigned when one opens.")
 else
  Feedback.Show("Reward","Showcase plot assigned",status)
 end
end
Players.LocalPlayer:GetAttributeChangedSignal("ShowcasePlotId"):Connect(showPlotStatus)
Players.LocalPlayer:GetAttributeChangedSignal("ShowcasePlotQueued"):Connect(showPlotStatus)
showPlotStatus()`);
write(client+'EconomyClient.client.luau',s);
fs.writeFileSync(path.join(out,'manifest.json'),JSON.stringify(manifest,null,2)+'\n');
console.log('Prepared '+manifest.length+' files');
