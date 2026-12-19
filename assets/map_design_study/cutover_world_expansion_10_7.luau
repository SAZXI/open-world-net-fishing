--!strict
-- Studio Edit only. Inspect first. Activate after matching disk sources are synced.
local MODE: "Inspect" | "Activate" | "Restore" = "Inspect"
local RunService=game:GetService("RunService")
local storage=game:GetService("ServerStorage")
local collection=game:GetService("CollectionService")
local http=game:GetService("HttpService")
assert(not RunService:IsRunning(),"Use Edit mode")
local stage=assert(storage:FindFirstChild("HorizonExpansion_10_7"),"Missing expansion stage")
local backup=storage:FindFirstChild("HorizonExpansionBackup_10_7")
local names={"SunnyIsland","LanternHarbor","OuterWaters","Seabed","IslandShops","BoatDocks"}
local function tags(root:Instance,attribute:string,mode:"Save"|"Restore"|"Remove")
 local all={root}
 for _,inst in root:GetDescendants() do table.insert(all,inst) end
 for i,inst in all do
  if mode=="Save" then
   local current=collection:GetTags(inst)
   if #current>0 then
    inst:SetAttribute(attribute,http:JSONEncode(current))
    for _,tag in current do collection:RemoveTag(inst,tag) end
   end
  else
   local saved=inst:GetAttribute(attribute)
   if typeof(saved)=="string" then
    for _,tag in http:JSONDecode(saved) do
     if mode=="Restore" then collection:AddTag(inst,tag) else collection:RemoveTag(inst,tag) end
    end
    if mode=="Restore" and attribute=="ExpansionBackupTags_10_7" then inst:SetAttribute(attribute,nil) end
   end
  end
  if i%500==0 then task.wait() end
 end
end
if MODE=="Inspect" then
 local counts={}
 for _,name in names do
  local candidate=stage:FindFirstChild(name)
  local live=workspace:FindFirstChild(name)
  counts[name]={candidate=candidate and #candidate:GetDescendants() or -1,live=live and #live:GetDescendants() or -1}
 end
 return {roots=counts,backup=backup~=nil}
end
if MODE=="Restore" then
 assert(backup,"Missing backup")
 for _,name in names do
  local live=assert(workspace:FindFirstChild(name),"Missing live "..name)
  assert(live:GetAttribute("ExpansionInstalled_10_7")==true,"Unexpected live root "..name)
  tags(live,"ExpansionTags_10_7","Remove")
  live:SetAttribute("ExpansionInstalled_10_7",nil)
  live.Parent=stage
 end
 for _,name in names do
  local old=assert(backup:FindFirstChild(name),"Missing backup "..name)
  old.Parent=workspace
  tags(old,"ExpansionBackupTags_10_7","Restore")
 end
 backup:Destroy()
 return "Previous world restored"
end
assert(MODE=="Activate" and not backup,"Backup already exists")
for _,name in names do
 assert(stage:FindFirstChild(name) and workspace:FindFirstChild(name),"Missing root "..name)
end
assert(#stage.Seabed:GetDescendants()>=3000,"Incomplete seabed")
local b=Instance.new("Folder")
b.Name="HorizonExpansionBackup_10_7"
b.Parent=storage
local moved={}
local installed={}
local ok,err=pcall(function()
 for _,name in names do
  local old=assert(workspace:FindFirstChild(name))
  tags(old,"ExpansionBackupTags_10_7","Save")
  old.Parent=b
  table.insert(moved,old)
 end
 for _,name in names do
  local root=assert(stage:FindFirstChild(name))
  root:SetAttribute("ExpansionInstalled_10_7",true)
  root.Parent=workspace
  table.insert(installed,root)
  tags(root,"ExpansionTags_10_7","Restore")
 end
end)
if not ok then
 for _,root in installed do
  tags(root,"ExpansionTags_10_7","Remove")
  root:SetAttribute("ExpansionInstalled_10_7",nil)
  root.Parent=stage
 end
 for _,old in moved do old.Parent=workspace;tags(old,"ExpansionBackupTags_10_7","Restore") end
 b:Destroy()
 error(tostring(err))
end
return {installed=#installed,backup=b:GetFullName()}
