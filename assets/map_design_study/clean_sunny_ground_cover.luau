--!strict
-- Studio Edit only. Keep the tree and rock compositions, archive older scattered props.
assert(not game:GetService("RunService"):IsRunning())
local tags=game:GetService("CollectionService")
local storage=game:GetService("ServerStorage")
local island=workspace:WaitForChild("SunnyIsland")
local old=island:WaitForChild("ShortlistLandscape")
assert(not storage:FindFirstChild("SunnyMeadowPreviousPass"),"Backup already exists")
local backup=Instance.new("Folder")
backup.Name="SunnyMeadowPreviousPass"
local count=0
local names={GrassMesh=true,LowPolyGrass=true,NatureGrassBed=true,RockCluster=true,UngroupedRocks=true}
for _,p in old:GetChildren() do
 if names[p.Name] and typeof(p:GetAttribute("CreatorAssetId"))=="number" then
  local function untag(v:Instance)
   if tags:HasTag(v,"HorizonWindGrass") then
    v:SetAttribute("CompositionBackupWindTag",true)
    tags:RemoveTag(v,"HorizonWindGrass")
   end
  end
  untag(p)
  for _,d in p:GetDescendants() do untag(d) end
  p.Parent=backup
  count+=1
 end
end
backup.Parent=storage
return {archived=count}
