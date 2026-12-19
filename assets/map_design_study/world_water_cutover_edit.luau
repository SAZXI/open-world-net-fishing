--!strict
-- Studio Edit command. Default mode only reports the current state.
-- Install the matching disk source before choosing Activate.
local MODE: "Inspect" | "Activate" | "Restore" = "Inspect"
local RunService=game:GetService("RunService")
local storage=game:GetService("ServerStorage")
local collection=game:GetService("CollectionService")
local http=game:GetService("HttpService")
assert(not RunService:IsRunning(),"Use Edit mode")
local names={"SunnyIsland","LanternHarbor","OuterWaters","Seabed","IslandShops","BoatDocks"}
local candidate=storage:FindFirstChild("HorizonWorld_10_6")
local backup=storage:FindFirstChild("HorizonWorldBackup_10_6")
local function belongs(inst: Instance,roots: {Instance}): boolean
 for _,root in roots do if inst==root or inst:IsDescendantOf(root) then return true end end
 return false
end
local function saveTags(root: Instance)
 local all={root}
 for _,inst in root:GetDescendants() do table.insert(all,inst) end
 for _,inst in all do
  local tags=collection:GetTags(inst)
  if #tags>0 then
   inst:SetAttribute("WorldBackupTags_10_6",http:JSONEncode(tags))
   for _,tag in tags do collection:RemoveTag(inst,tag) end
  end
 end
end
local function restoreTags(root: Instance,attribute: string,clear: boolean)
 local all={root}
 for _,inst in root:GetDescendants() do table.insert(all,inst) end
 for _,inst in all do
  local encoded=inst:GetAttribute(attribute)
  if typeof(encoded)=="string" then
   for _,tag in http:JSONDecode(encoded) do collection:AddTag(inst,tag) end
   if clear then inst:SetAttribute(attribute,nil) end
  end
 end
end
local old: {Instance}={}
local missing: {string}={}
for _,name in names do
 local live=workspace:FindFirstChild(name)
 if live then table.insert(old,live) end
 if not candidate or not candidate:FindFirstChild(name) then table.insert(missing,name) end
end
local outside: {string}={}
for _,tag in {"Water","QuestNpc","RecordBoardAnchor","BoatDock","NetShopAnchor","FishBuyer","GearStall","PlayerPlot"} do
 for _,inst in collection:GetTagged(tag) do
  if inst:IsDescendantOf(workspace) and not belongs(inst,old) then
   table.insert(outside,tag.." "..inst:GetFullName())
  end
 end
end
local scripts: {string}={}
for _,root in old do
 for _,inst in root:GetDescendants() do
  if inst:IsA("LuaSourceContainer") then table.insert(scripts,inst:GetFullName()) end
 end
end
local shared=game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local sourceReady=shared~=nil and shared:FindFirstChild("OceanWaterQuery")~=nil
  and shared:FindFirstChild("SailingRoutePlanner")~=nil
if MODE=="Inspect" then
 return {candidate=candidate and candidate:GetFullName(),backup=backup and backup:GetFullName(),
  missing=missing,externalTaggedObjects=outside,legacyScripts=scripts,sourceModulesPresent=sourceReady}
end
if MODE=="Restore" then
 assert(candidate and backup,"Missing candidate or backup")
 for _,name in names do
  local live=workspace:FindFirstChild(name)
  if live and live:GetAttribute("WorldInstalled_10_6")==true then
   -- Remove candidate tags before returning it to storage.
   local all={live}
   for _,inst in live:GetDescendants() do table.insert(all,inst) end
   for _,inst in all do
    local encoded=inst:GetAttribute("WorldCutoverTags")
    if typeof(encoded)=="string" then
     for _,tag in http:JSONDecode(encoded) do collection:RemoveTag(inst,tag) end
    end
   end
   live:SetAttribute("WorldInstalled_10_6",nil)
   live.Parent=candidate
  end
 end
 for _,name in names do
  local prior=backup:FindFirstChild(name)
  if prior then
   assert(not workspace:FindFirstChild(name),"Conflicting root "..name)
   prior.Parent=workspace
   restoreTags(prior,"WorldBackupTags_10_6",true)
  end
 end
 backup:Destroy()
 return "Previous world restored"
end
assert(MODE=="Activate")
assert(candidate and #missing==0 and not backup,"Candidate incomplete or backup already exists")
assert(sourceReady,"Install matching source files first")
assert(#outside==0,"Review tagged world objects outside the replacement roots")
assert(#scripts==0,"Review legacy scripts before replacing their roots")
backup=Instance.new("Folder")
backup.Name="HorizonWorldBackup_10_6"
backup.Parent=storage
local moved: {Instance}={}
local installed: {Instance}={}
local ok,err=pcall(function()
 for _,root in old do
  saveTags(root)
  root.Parent=backup
  table.insert(moved,root)
 end
 for _,name in names do
  local root=candidate:FindFirstChild(name)
  assert(root,"Missing candidate root "..name)
  root:SetAttribute("WorldInstalled_10_6",true)
  root.Parent=workspace
  table.insert(installed,root)
 end
 for _,root in installed do restoreTags(root,"WorldCutoverTags",false) end
end)
if not ok then
 for _,root in installed do
  local all={root}
  for _,inst in root:GetDescendants() do table.insert(all,inst) end
  for _,inst in all do
   local encoded=inst:GetAttribute("WorldCutoverTags")
   if typeof(encoded)=="string" then
    for _,tag in http:JSONDecode(encoded) do collection:RemoveTag(inst,tag) end
   end
  end
  root:SetAttribute("WorldInstalled_10_6",nil)
  root.Parent=candidate
 end
 for _,root in moved do root.Parent=workspace;restoreTags(root,"WorldBackupTags_10_6",true) end
 backup:Destroy()
 error(tostring(err))
end
return {installed=#installed,backup=backup:GetFullName()}
