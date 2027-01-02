--!strict
-- Replace the trial broad-leaf grass with the selected fine grass mesh.
-- Studio Edit only. Operates solely on the ReferenceGroundCover pass.
local RunService=game:GetService("RunService")
local CollectionService=game:GetService("CollectionService")
local storage=game:GetService("ServerStorage")
assert(not RunService:IsRunning(),"Studio Edit only")
local source=storage:WaitForChild("Grass Patch Mesh"):FindFirstChildWhichIsA("MeshPart",true)
assert(source,"Missing selected grass mesh")
local rng=Random.new(91733)
local result={}
for _,island in {workspace.SunnyIsland,workspace.LanternHarbor,workspace.OuterWaters.Driftshore,workspace.OuterWaters.DeepReef} do
 local folder=island:FindFirstChild("ReferenceGroundCover")
 assert(folder,"Missing reference pass")
 assert(not folder:FindFirstChild("FineGrass"),"Fine grass already installed")
 local terrain=island:FindFirstChild("Terrain") or island
 local rp=RaycastParams.new()
 rp.FilterType=Enum.RaycastFilterType.Include
 rp.FilterDescendantsInstances={terrain}
 local trials={}
 for _,p in folder:GetChildren() do
  if p.Name=="ReferenceGrass" and p:IsA("BasePart") then table.insert(trials,p) end
 end
 table.sort(trials,function(a,b)
  if a.Position.X==b.Position.X then return a.Position.Z<b.Position.Z end
  return a.Position.X<b.Position.X
 end)
 local fine=Instance.new("Folder");fine.Name="FineGrass";fine.Parent=folder
 local count=0
 for i,p in trials do
  if i%4~=0 then continue end
  local hit=workspace:Raycast(Vector3.new(p.Position.X,60,p.Position.Z),Vector3.new(0,-90,0),rp)
  if not hit then continue end
  local tuft=source:Clone()
  local w=rng:NextNumber(5.1,7.7)
  tuft.Size=Vector3.new(w,rng:NextNumber(0.8,1.35),w*rng:NextNumber(0.82,1.08))
  tuft.CFrame=CFrame.new(hit.Position+Vector3.yAxis*(tuft.Size.Y/2-0.12))*CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
  for _,d in tuft:GetDescendants() do if d:IsA("LuaSourceContainer") or d:IsA("ParticleEmitter") then d:Destroy() end end
  tuft.Name="FineGrassPatch"
  tuft.Anchored=true;tuft.CanCollide=false;tuft.CanTouch=false;tuft.CanQuery=false;tuft.CastShadow=false
  tuft.Color=Color3.fromRGB(rng:NextInteger(101,113),rng:NextInteger(132,146),rng:NextInteger(48,61))
  tuft:SetAttribute("CreatorAssetId",6461638343)
  tuft:SetAttribute("ReferenceGrassPatch",true)
  tuft:SetAttribute("WindPivot",hit.Position-Vector3.yAxis*0.12)
  CollectionService:AddTag(tuft,"HorizonWindGrass")
  tuft.Parent=fine
  count+=1
 end
 for _,p in trials do p:Destroy() end
 local rocks=0
 for _,item in folder:GetChildren() do
  if item.Name=="ReferenceOutcrop" then
   rocks+=1
   for _,p in item:GetDescendants() do
    if p:IsA("BasePart") then
     p.Material=Enum.Material.Slate
     p.Color=Color3.fromRGB(105,113,110)
    end
   end
  end
 end
 for _,p in folder:GetChildren() do
  if string.match(p.Name,"^GrassMeshPreview") then p:Destroy() end
 end
 result[island.Name]={finePatches=count,rocks=rocks,removedTrials=#trials}
 task.wait()
end
return result
