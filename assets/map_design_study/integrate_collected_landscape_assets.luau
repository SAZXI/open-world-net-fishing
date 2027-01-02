--!strict
-- Studio Edit. Introduce the collected pine, grass and rock meshes into the approved landscape.
local S=game:GetService("ServerStorage")
local C=game:GetService("CollectionService")
local gallery=workspace.ImportedMapAssetGallery
local landscape=workspace.ApprovedLandscapeDetails
assert(not S:FindFirstChild("LandscapeImportedReplaced"),"Imported landscape already applied")
local pines=gallery["10 Low Poly Pine Tree Set"]["Low Poly Pine Tree Set"]
local grass=gallery:FindFirstChild("Grass",true)
local rock=gallery["13 Low Poly Rocks"]["Low Poly Rocks"]:FindFirstChild("default",true)
assert(grass and grass:IsA("MeshPart") and rock and rock:IsA("MeshPart"))
local terrain={workspace.SunnyIsland.Terrain,workspace.LanternHarbor.Terrain,
 workspace.OuterWaters.Driftshore.RebuiltTerrain21,workspace.OuterWaters.DeepReef.RiftTerrain}
local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances=terrain
local op=OverlapParams.new();op.FilterType=Enum.RaycastFilterType.Include
op.FilterDescendantsInstances={workspace.SunnyIsland.Paths,workspace.SunnyIsland.Plots,workspace.SunnyIsland.Facilities,
 workspace.SunnyIsland.Docks,workspace.LanternHarbor.Trails,workspace.LanternHarbor.Facilities,
 workspace.LanternHarbor.Docks,workspace:FindFirstChild("IslandShops") or workspace.LanternHarbor.Landmarks}
local backup=Instance.new("Folder",S);backup.Name="LandscapeImportedReplaced"
local rng=Random.new(44021)
local treeNames={BroadPine=true,CoastalPine=true,WindPine=true,YoungPine=true,CoastalCanopy=true}
local grassNames={MeadowGrass=true,CoastalGrass=true,WindGrass=true}
local rockNames={CoastalRock=true,SmallStone=true}
local candidates={}
for _,p in landscape:GetDescendants() do if p:IsA("BasePart") and (treeNames[p.Name] or grassNames[p.Name] or rockNames[p.Name]) then table.insert(candidates,p) end end
table.sort(candidates,function(a,b) if a.Position.X==b.Position.X then return a.Position.Z<b.Position.Z end return a.Position.X<b.Position.X end)
local counts={trees=0,grass=0,rocks=0}
local function archive(p:BasePart,group:Instance)
 for _,tag in {"HorizonWindTree","HorizonWindGrass","HorizonWindCrown"} do
  if C:HasTag(p,tag) then C:RemoveTag(p,tag);p:SetAttribute("ArchivedWindTag",tag) end
 end
 local v=Instance.new("ObjectValue");v.Name="OriginalParent";v.Value=group;v.Parent=p
 p.Parent=backup
end
local function prepare(p:BasePart)
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
end
for i,p in candidates do
 local parent=p.Parent
 if not parent then continue end
 local v=p.Position
 local h=workspace:Raycast(Vector3.new(v.X,35,v.Z),Vector3.new(0,-100,0),rp)
 if not h or h.Position.Y<0 then continue end
 if treeNames[p.Name] and rng:NextNumber()<.34 then
  local m=pines["LP pine tree V"..rng:NextInteger(1,3)]:Clone()
  local _,sz=m:GetBoundingBox()
  m:ScaleTo(m:GetScale()*math.clamp(p.Size.Y,10,21)/sz.Y)
  local cf,size=m:GetBoundingBox()
  local base=h.Position-Vector3.yAxis*.24
  m:PivotTo(CFrame.new(base+Vector3.yAxis*size.Y/2)*CFrame.Angles(0,rng:NextNumber(0,2*math.pi),0)*CFrame.new(-cf.Position)*m:GetPivot())
  for _,q in m:GetDescendants() do if q:IsA("BasePart") then prepare(q) end end
  m.Name="ImportedPine";m:SetAttribute("WindPivot",base);C:AddTag(m,"HorizonWindTree")
  m.Parent=parent;archive(p,parent);counts.trees+=1
 elseif grassNames[p.Name] and rng:NextNumber()<.12 then
  local width=rng:NextNumber(2.8,4.8)
  if #workspace:GetPartBoundsInBox(CFrame.new(h.Position+Vector3.yAxis),Vector3.new(width,3,width),op)>0 then continue end
  local q=grass:Clone();prepare(q)
  q.Size=Vector3.new(width,rng:NextNumber(.65,1.05),width*rng:NextNumber(.8,1.15))
  q.Color=Color3.fromRGB(rng:NextInteger(105,122),rng:NextInteger(135,151),rng:NextInteger(68,79))
  local base=h.Position-Vector3.yAxis*.12
  q.CFrame=CFrame.new(base+Vector3.yAxis*q.Size.Y/2)*CFrame.Angles(0,rng:NextNumber(0,2*math.pi),0)
  q.Name="ImportedGrass";q:SetAttribute("WindPivot",base);C:AddTag(q,"HorizonWindGrass")
  q.Parent=parent;archive(p,parent);counts.grass+=1
 elseif rockNames[p.Name] and rng:NextNumber()<.38 then
  local q=rock:Clone();prepare(q);q.Size=p.Size;q.CFrame=p.CFrame
  q.Color=Color3.fromRGB(173,163,139);q.Name="ImportedCoastalRock"
  q.Parent=parent;archive(p,parent);counts.rocks+=1
 end
 if i%150==0 then task.wait() end
end
return counts
