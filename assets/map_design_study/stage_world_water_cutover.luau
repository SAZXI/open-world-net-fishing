--!strict
-- Studio Edit command. Builds an isolated candidate in ServerStorage.
-- Source revisions remain intact. No workspace objects are moved.
local RunService=game:GetService("RunService")
local storage=game:GetService("ServerStorage")
local collection=game:GetService("CollectionService")
local http=game:GetService("HttpService")
assert(not RunService:IsRunning(),"Use Edit mode")
local stage=storage:FindFirstChild("HorizonBlockout_Staging")
assert(stage,"Missing map staging")
assert(not storage:FindFirstChild("HorizonWorld_10_6"),"Candidate already exists")
local function child(parent: Instance,name: string): Instance
 local found=parent:FindFirstChild(name)
 assert(found,"Missing "..parent:GetFullName().."."..name)
 return found
end
local sources={
 SunnyIsland=child(child(stage,"SunnyIsland"),"Art_9_1"),
 LanternHarbor=child(child(stage,"LanternHarbor"),"Art_9_2_Revision"),
 Driftshore=child(child(stage,"Driftshore"),"Art_9_3"),
 DeepReef=child(child(stage,"DeepReef"),"Art_9_3"),
 SunkenReach=child(child(stage,"SunkenReach"),"Art_ShopInPillar"),
 Seabed=child(child(stage,"Seabed"),"Blockout_8_6"),
 IslandShops=child(child(stage,"Integration_10_2"),"IslandShops"),
 BoatDocks=child(child(stage,"Integration_10_2"),"BoatDocks"),
}
-- Tags in ServerStorage are visible to CollectionService. Defer them until
-- installation so the candidate cannot register duplicate shops or NPCs.
local function deferTags(root: Instance,allowScripts: boolean)
 local all={root}
 for _,inst in root:GetDescendants() do table.insert(all,inst) end
 for _,inst in all do
  assert(allowScripts or not inst:IsA("LuaSourceContainer"),"Unexpected script in candidate: "..inst:GetFullName())
  local tags=collection:GetTags(inst)
  if #tags>0 then
   inst:SetAttribute("WorldCutoverTags",http:JSONEncode(tags))
   for _,tag in tags do collection:RemoveTag(inst,tag) end
  end
 end
end
local function clone(source: Instance,name: string,parent: Instance,allowScripts: boolean?): Instance
 local copy=source:Clone()
 assert(copy,"Cannot clone "..source:GetFullName())
 deferTags(copy,allowScripts==true)
 copy.Name=name
 copy.Parent=parent
 task.wait()
 return copy
end
local candidate=Instance.new("Folder")
candidate.Name="HorizonWorld_10_6"
candidate.Parent=storage
local outer=Instance.new("Folder")
outer.Name="OuterWaters"
outer.Parent=candidate
local ok,err=pcall(function()
 local sunny=clone(sources.SunnyIsland,"SunnyIsland",candidate)
 local placeholder= sunny:FindFirstChild("RecordBoard",true)
 if placeholder and placeholder:IsA("BasePart") then placeholder:Destroy() end
 local harbor=clone(sources.LanternHarbor,"LanternHarbor",candidate)
 for _,id in {"Driftshore","DeepReef","SunkenReach"} do clone(sources[id],id,outer) end
 -- Preserve the interactive dive feature at a proposed open-water site.
 local oldWaters=workspace:FindFirstChild("OuterWaters")
 local oldRift=oldWaters and oldWaters:FindFirstChild("DriftshoreRift")
 if oldRift then
  assert(oldRift:IsA("Model"),"Expected a rift model")
  local rift=clone(oldRift,"DriftshoreRift",outer,true)
  assert(rift:IsA("Model"))
  rift:ScaleTo(rift:GetScale()*0.45)
  local pearl=rift:FindFirstChild("TidePearl")
  assert(pearl and pearl:IsA("BasePart"),"Missing rift pearl")
  rift:PivotTo(CFrame.new(Vector3.new(200,-15,-1740)-pearl.Position)*rift:GetPivot())
 end
 clone(sources.Seabed,"Seabed",candidate)
 clone(sources.IslandShops,"IslandShops",candidate)
 clone(sources.BoatDocks,"BoatDocks",candidate)
 local fittings=harbor:FindFirstChild("LighthouseFittings",true)
 if fittings then
  fittings.Name="HarborLighthouse"
  local beacon=fittings:FindFirstChild("Beacon")
  if beacon then beacon.Name="BeaconCore" end
 end
 local spawn=Instance.new("SpawnLocation")
 spawn.Name="SpawnLocation"
 spawn.Size=Vector3.new(10,0.5,10)
 spawn.CFrame=CFrame.new(300,3.45,-340)
 spawn.Anchored=true
 spawn.CanCollide=false
 spawn.Transparency=1
 spawn.Neutral=true
 spawn.Parent=sunny
 -- Preserve the existing quest NPCs and record boards, including their
 -- visual children and attributes. Their new positions need visual review.
 local targets={
  OldManBarnaby=Vector3.new(300,3.1,-445),
  HarborKeeperMira=Vector3.new(-480,3.1,-910),
 }
 local found: {[string]:boolean}={}
 local function place(source: Instance,pos: Vector3,parent: Instance,tag: string,id: string?)
  local copy=clone(source,source.Name,parent,true)
  local cf: CFrame
  local size: Vector3
  if copy:IsA("Model") then cf,size=copy:GetBoundingBox()
  elseif copy:IsA("BasePart") then cf,size=copy.CFrame,copy.Size
  else error("Expected model or part for "..tag) end
  local bottom=cf.Position.Y-size.Y/2
  local delta=Vector3.new(pos.X-cf.Position.X,pos.Y-bottom,pos.Z-cf.Position.Z)
  if copy:IsA("Model") then copy:PivotTo(CFrame.new(delta)*copy:GetPivot())
  elseif copy:IsA("BasePart") then copy.CFrame=CFrame.new(delta)*copy.CFrame end
  local stored=copy:GetAttribute("WorldCutoverTags")
  local tags=if typeof(stored)=="string" then http:JSONDecode(stored) else {}
  if not table.find(tags,tag) then table.insert(tags,tag) end
  copy:SetAttribute("WorldCutoverTags",http:JSONEncode(tags))
  if id then copy:SetAttribute("QuestNpcId",id) end
 end
 for _,npc in collection:GetTagged("QuestNpc") do
  if npc:IsDescendantOf(workspace) then
   local id=npc:GetAttribute("QuestNpcId") or npc.Name
   if typeof(id)=="string" and targets[id] then
    assert(not found[id],"Duplicate quest NPC "..id)
    found[id]=true
    place(npc,targets[id],if id=="OldManBarnaby" then sunny else harbor,"QuestNpc",id)
   end
  end
 end
 for id in targets do assert(found[id],"Missing live quest NPC "..id) end
 local boards=0
 for _,board in collection:GetTagged("RecordBoardAnchor") do
  if board:IsDescendantOf(workspace) then
   local oldSunny=workspace:FindFirstChild("SunnyIsland")
   local onSunny=oldSunny~=nil and board:IsDescendantOf(oldSunny)
   place(board,if onSunny then Vector3.new(258,3.1,-315) else Vector3.new(-500,3.1,-920),
    if onSunny then sunny else harbor,"RecordBoardAnchor",nil)
   boards+=1
  end
 end
 assert(boards==2,"Expected two live record boards")
 candidate:SetAttribute("Stage","10.6")
end)
if not ok then candidate:Destroy();error(tostring(err)) end
return {path=candidate:GetFullName(),descendants=#candidate:GetDescendants()}
