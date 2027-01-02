--!strict
-- Studio Edit only. Match land materials to the sculpted terrain and ground Harbor rocks.
local storage=game:GetService("ServerStorage")
local terrain=workspace:FindFirstChild("HorizonTerrainNatural_10_16")
assert(terrain and storage:FindFirstChild("HorizonTerrainBackup_10_15"),"Missing terrain")
local harbor=workspace.LanternHarbor
local changes=0
local function material(p: BasePart,m: Enum.Material)
    if p.Material==m then return end
    if p:GetAttribute("Coast17OriginalMaterial")==nil then
        p:SetAttribute("Coast17OriginalMaterial",p.Material.Name)
    end
    p.Material=m
    changes+=1
end
for _,p in harbor.Terrain:GetDescendants() do
    if p:IsA("BasePart") then
        local kind=p.Name:match("^([^_]+)")
        if kind=="Grass" then material(p,Enum.Material.Grass)
        elseif kind=="Beach" then material(p,Enum.Material.Sand)
        elseif kind=="Hill" or kind=="Summit" or kind=="ShoreWall" then material(p,Enum.Material.Slate) end
    end
end
for _,p in workspace.OuterWaters.Driftshore:GetDescendants() do
    if p:IsA("BasePart") then
        if p.Name:match("^Driftshore_Land_") then material(p,Enum.Material.Ground)
        elseif p.Name:match("^Driftshore_Shore_") then material(p,Enum.Material.Sand)
        elseif p.Name=="StoneFacet" then material(p,Enum.Material.Slate) end
    end
end
for _,root in {workspace.OuterWaters.DeepReef,workspace.OuterWaters.SunkenReach} do
    for _,p in root:GetDescendants() do
        if p:IsA("BasePart") and (p.Name=="StoneFacet" or p.Name:match("^DeepRift_Land_")
            or p.Name:match("^DeepRift_Shore_") or p.Name:match("^SunkenReach_Apron_")
            or p.Name:match("^SunkenReach_Spur_") or p.Name:match("^SunkenReach_Column_")) then
            material(p,Enum.Material.Slate)
        end
    end
end
local rp=RaycastParams.new()
rp.FilterType=Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances={harbor.Terrain,terrain:FindFirstChild("LanternHarbor") :: Instance}
local features=workspace:FindFirstChild("DriftIslesFeatures_10_11")
local rocks=features and features:FindFirstChild("LanternHarbor")
local moved=0
if rocks then
    for _,g in rocks:GetChildren() do
        if g.Name:find("StratifiedRock") then
            local lo=math.huge
            local xmin,xmax,zmin,zmax=math.huge,-math.huge,math.huge,-math.huge
            local parts: {BasePart}={}
            for _,p in g:GetDescendants() do
                if p:IsA("BasePart") then
                    table.insert(parts,p)
                    local cf,s=p.CFrame,p.Size
                    local e=cf.RightVector:Abs()*s.X/2+cf.UpVector:Abs()*s.Y/2+cf.LookVector:Abs()*s.Z/2
                    lo=math.min(lo,p.Position.Y-e.Y)
                    xmin=math.min(xmin,p.Position.X-e.X);xmax=math.max(xmax,p.Position.X+e.X)
                    zmin=math.min(zmin,p.Position.Z-e.Z);zmax=math.max(zmax,p.Position.Z+e.Z)
                end
            end
            if #parts>0 then
                local x,z=(xmin+xmax)/2,(zmin+zmax)/2
                local hit=workspace:Raycast(Vector3.new(x,300,z),Vector3.new(0,-450,0),rp)
                if hit and lo-hit.Position.Y>1.5 then
                    local dy=hit.Position.Y-lo-.4
                    for _,p in parts do
                        if p:GetAttribute("Coast17OriginalCFrame")==nil then p:SetAttribute("Coast17OriginalCFrame",p.CFrame) end
                        p.CFrame=p.CFrame+Vector3.new(0,dy,0)
                    end
                    moved+=1
                end
            end
        end
        task.wait()
    end
end
return {materialChanges=changes,groundedRockGroups=moved}

