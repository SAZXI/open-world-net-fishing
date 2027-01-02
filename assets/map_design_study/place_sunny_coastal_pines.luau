--!strict
-- Run in Studio Edit after approval of the coastal pine.
-- Existing decorative tree folders are retained in ServerStorage for recovery.
local AssetService=game:GetService("AssetService")
local ServerStorage=game:GetService("ServerStorage")
local gallery=workspace:FindFirstChild("SunnyTreeReview_10_12")
local features=workspace:FindFirstChild("DriftIslesFeatures_10_11")
local landforms=workspace:FindFirstChild("DriftIslesLandforms_10_11")
local sunny=workspace:FindFirstChild("SunnyIsland")
assert(gallery and features and landforms and sunny,"Missing Sunny Island anchors")
local source=gallery:FindFirstChild("03_CoastalCanopy")
local trees=features:FindFirstChild("SunnyIsland")
local land=landforms:FindFirstChild("SunnyIsland")
local ground=sunny:FindFirstChild("Terrain")
assert(source and source:IsA("MeshPart") and trees and land and ground,"Missing tree or ground")
assert(not sunny:FindFirstChild("ApprovedCoastalPines"),"Pines already placed")
assert(not ServerStorage:FindFirstChild("SunnyTreeBackup_10_12"),"Tree backup already exists")

local params=RaycastParams.new()
params.FilterType=Enum.RaycastFilterType.Include
params.FilterDescendantsInstances={ground,land}
local sites: {{tree: Instance,foot: Vector3}}={}
for _,tree in trees:GetChildren() do
    if tree.Name~="Tree" then continue end
    local low=math.huge
    local foot: Vector3?=nil
    for _,p in tree:GetDescendants() do
        if p:IsA("BasePart") and p.Name=="Branch" then
            local a=p.Position+p.CFrame.LookVector*p.Size.Z/2
            local b=p.Position-p.CFrame.LookVector*p.Size.Z/2
            local v=if a.Y<b.Y then a else b
            if v.Y<low then low=v.Y;foot=v end
        end
    end
    assert(foot,"Tree has no root")
    local hit=workspace:Raycast(Vector3.new(foot.X,60,foot.Z),Vector3.new(0,-90,0),params)
    assert(hit,"Tree site has no ground")
    table.insert(sites,{tree=tree,foot=hit.Position})
end
assert(#sites==12,"Unexpected tree count")
table.sort(sites,function(a,b)
    if math.abs(a.foot.X-b.foot.X)<.01 then return a.foot.Z<b.foot.Z end
    return a.foot.X<b.foot.X
end)
local result,content=AssetService:CreateDataModelContentAsync(source.MeshContent)
assert(result==Enum.CreateContentResult.Success,"Could not freeze pine mesh")
local template=AssetService:CreateMeshPartAsync(content)
template.Color=source.Color
template.Material=source.Material
template.Anchored=true
template.CanCollide=false;template.CanTouch=false;template.CanQuery=false
local placed=Instance.new("Folder")
placed.Name="ApprovedCoastalPines"
local backup=Instance.new("Folder")
backup.Name="SunnyTreeBackup_10_12"
local rng=Random.new(1012)
local scales={.9,1.08,.84,1.15,.96,1.05,.87,1.12,.92,1.03,.88,1.1}
for i,site in sites do
    local p=template:Clone()
    p.Name=string.format("CoastalPine_%02d",i)
    local scale=scales[i]
    p.Size=template.Size*scale
    p.CFrame=CFrame.new(site.foot-Vector3.yAxis*.18)
        *CFrame.Angles(0,rng:NextNumber(0,math.pi*2),0)*CFrame.new(0,8*scale,0)
    p.Parent=placed
end
template:Destroy()
backup.Parent=ServerStorage
for _,site in sites do site.tree.Parent=backup end
placed.Parent=sunny
return {placed=#placed:GetChildren(),backedUp=#backup:GetChildren()}
