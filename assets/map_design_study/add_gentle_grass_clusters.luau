--!strict
-- Studio Edit. Add small wind-animated grass clusters to the approved terrain.
local C=game:GetService("CollectionService")
local rng=Random.new(23188)
local root=workspace.ApprovedLandscapeDetails
assert(not root:FindFirstChild("GrassClusters"))
local templates={}
for _,p in root.SunnyIsland:GetChildren() do
 if p:IsA("BasePart") and C:HasTag(p,"HorizonWindGrass") and typeof(p:GetAttribute("WindPivot"))=="Vector3" then
  table.insert(templates,p)
 end
end
assert(#templates>20)
local bins={}
local function key(x,z) return math.floor(x/32)..":"..math.floor(z/32) end
local function protect(p)
 if not p:IsA("BasePart") or p.Position.Y>15 or p.Position.Y<0 then return end
 local cf,s=p.CFrame,p.Size
 local ext=cf.RightVector:Abs()*s.X/2+cf.UpVector:Abs()*s.Y/2+cf.LookVector:Abs()*s.Z/2
 local b={x=p.Position.X,z=p.Position.Z,ex=ext.X+3,ez=ext.Z+3}
 for i=math.floor((b.x-b.ex)/32),math.floor((b.x+b.ex)/32) do
  for j=math.floor((b.z-b.ez)/32),math.floor((b.z+b.ez)/32) do
   local k=i..":"..j;bins[k]=bins[k] or {};table.insert(bins[k],b)
  end
 end
end
local roots={workspace.SunnyIsland.Paths,workspace.SunnyIsland.Plots,workspace.SunnyIsland.Facilities,
 workspace.SunnyIsland.Docks,workspace.LanternHarbor.Trails,workspace.LanternHarbor.Facilities,
 workspace.LanternHarbor.Docks,workspace.LanternHarbor.HarborKeeperMira,workspace.LanternHarbor.RecordBoardPad,
 workspace.OuterWaters.Driftshore,workspace.OuterWaters.DeepReef}
for _,r in roots do
 protect(r)
 for _,p in r:GetDescendants() do
  if not p:IsDescendantOf(workspace.OuterWaters.Driftshore.RebuiltTerrain21)
   and not p:IsDescendantOf(workspace.OuterWaters.DeepReef.RiftTerrain) then protect(p) end
 end
end
local function clear(x,z)
 for _,b in bins[key(x,z)] or {} do
  if math.abs(x-b.x)<b.ex and math.abs(z-b.z)<b.ez then return false end
 end
 return true
end
local group=Instance.new("Folder");group.Name="GrassClusters";group.Parent=root
local targets={
 {"SunnyIsland",workspace.SunnyIsland.Terrain,-190,940,-690,-220,105},
 {"LanternHarbor",workspace.LanternHarbor.Terrain,-1300,-460,-1780,-990,65},
 {"Driftshore",workspace.OuterWaters.Driftshore.RebuiltTerrain21,310,1020,-2760,-2110,55},
 {"DeepReef",workspace.OuterWaters.DeepReef.RiftTerrain,-1070,-280,-4520,-3670,115},
}
local report={}
for _,t in targets do
 local f=Instance.new("Folder");f.Name=t[1];f.Parent=group
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={t[2]}
 local made,clusters=0,0
 for attempt=1,t[7]*25 do
  if clusters>=t[7] then break end
  local x,z=rng:NextNumber(t[3],t[4]),rng:NextNumber(t[5],t[6])
  if math.noise(x*.019,z*.019,31)<-.12 then continue end
  local n=0
  for j=1,rng:NextInteger(3,6) do
   local a=rng:NextNumber(0,math.pi*2);local r=rng:NextNumber(0,5)
   local xx,zz=x+math.cos(a)*r,z+math.sin(a)*r
   if not clear(xx,zz) then continue end
   local h=workspace:Raycast(Vector3.new(xx,50,zz),Vector3.new(0,-80,0),rp)
   if not h or h.Position.Y<1.8 or h.Normal.Y<.95 then continue end
   local p=templates[rng:NextInteger(1,#templates)]:Clone()
   local pivot=p:GetAttribute("WindPivot")
   if typeof(pivot)~="Vector3" then p:Destroy();continue end
   local scale=rng:NextNumber(.65,1.25)
   local rot=CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)
   local pos=h.Position-Vector3.new(0,.08,0)
   local cf=p.CFrame
   p.Size*=scale
   p.CFrame=CFrame.new(pos+rot:VectorToWorldSpace((cf.Position-pivot)*scale))*rot*cf.Rotation
   p:SetAttribute("WindPivot",pos)
   p:SetAttribute("GentlePreviousCFrame",nil);p:SetAttribute("ApprovedPreviousCFrame",nil)
   p:SetAttribute("ApprovedPreviousWindPivot",nil)
   p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CastShadow=false
   C:AddTag(p,"HorizonWindGrass")
   p.Parent=f;made+=1;n+=1
  end
  if n>0 then clusters+=1 end
  if attempt%100==0 then task.wait() end
 end
 table.insert(report,t[1].." clusters="..clusters.." grass="..made)
end
return table.concat(report,"\n")