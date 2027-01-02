--!strict
-- Studio Edit. Remove superseded decoration and reseat the existing asset variants.
local S=game:GetService("ServerStorage")
local C=game:GetService("CollectionService")
assert(not S:FindFirstChild("ApprovedDecorationBackup"))
local backup=Instance.new("Folder");backup.Name="ApprovedDecorationBackup";backup.Parent=S
local function archive(p:BasePart,section:string)
 local f=backup:FindFirstChild(section) or Instance.new("Folder")
 f.Name=section;f.Parent=backup;p.Parent=f
end
local remove={
 {root=workspace.SunnyIsland.ArtDetails,section="SunnyIsland",pattern={"^Frond","^Trunk","^GrassBlade","^RockCap","^RockFace"}},
 {root=workspace.LanternHarbor.HarborDetails,section="LanternHarbor",pattern={"^RockFacet"}},
 {root=workspace.OuterWaters.Driftshore.ArtDetails,section="Driftshore",pattern={"^StoneFacet"}},
 {root=workspace.OuterWaters.DeepReef.ArtDetails,section="DeepRift",pattern={"^StoneFacet"}},
 {root=workspace.OuterWaters.SunkenReach.ArtDetails,section="SunkenReach",pattern={"^StoneFacet"}},
}
local removed=0
for _,r in remove do
 local parts={}
 for _,p in r.root:GetDescendants() do
  if p:IsA("BasePart") then for _,pat in r.pattern do
   if p.Name:match(pat) then table.insert(parts,p);break end
  end end
 end
 for _,p in parts do removed+=1;archive(p,r.section);if removed%500==0 then task.wait() end end
end
local land={
 {root=workspace.SunnyIsland.Terrain,x0=-380,x1=1120,z0=-860,z1=260},
 {root=workspace.LanternHarbor.Terrain,x0=-1300,x1=-460,z0=-1780,z1=-990},
 {root=workspace.OuterWaters.Driftshore.RebuiltTerrain21,x0=310,x1=1020,z0=-2760,z1=-2110},
}
for _,v in land do
 local q=RaycastParams.new();q.FilterType=Enum.RaycastFilterType.Include;q.FilterDescendantsInstances={v.root};v.rp=q
end
local function hit(x:number,z:number):RaycastResult?
 for _,v in land do
  if x>=v.x0 and x<=v.x1 and z>=v.z0 and z<=v.z1 then
   return workspace:Raycast(Vector3.new(x,400,z),Vector3.new(0,-500,0),v.rp)
  end
 end
 return nil
end
local roots={workspace.HorizonLandscape_10_18.GroundCover,workspace.HorizonLandscape_10_18.VariantPlacement,
 workspace.HorizonLandscape_10_18.GroveClusters,workspace.SunnyIsland.ApprovedCoastalPines}
local moved,unplaced=0,0
for _,r in roots do
 local parts={}
 for _,p in r:GetDescendants() do if p:IsA("BasePart") then table.insert(parts,p) end end
 for i,p in parts do
  local h=hit(p.Position.X,p.Position.Z)
  local grass=C:HasTag(p,"HorizonWindGrass")
  local tree=C:HasTag(p,"HorizonWindTree")
  if not h or h.Position.Y< (if tree or grass then 1.7 else -1.5) or h.Normal.Y<(if tree then .75 else .65) then
   unplaced+=1;archive(p,"Unplaced")
  else
   local pivot=p:GetAttribute("WindPivot")
   local bottom=if typeof(pivot)=="Vector3" then pivot.Y else p.Position.Y-p.Size.Y/2
   local bury=if tree then .18 elseif grass then .08 else p.Size.Y*.20
   local dy=h.Position.Y-bury-bottom
   p:SetAttribute("ApprovedPreviousCFrame",p.CFrame)
   if typeof(pivot)=="Vector3" then
    p:SetAttribute("ApprovedPreviousWindPivot",pivot)
    p:SetAttribute("WindPivot",pivot+Vector3.new(0,dy,0))
   end
   p.CFrame=p.CFrame+Vector3.new(0,dy,0);moved+=1
  end
  if i%500==0 then task.wait() end
 end
end
return {removed=removed,reseated=moved,unplaced=unplaced}
