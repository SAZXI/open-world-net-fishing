--!strict
-- Studio Edit. The baked shallow-ground meshes render a checkerboard.
-- Restore the existing shaped facets for rendering and keep the baked copies hidden.
assert(not game:GetService("RunService"):IsRunning(), "Use Edit mode")
local w=workspace
local roots={w.SunnyIsland.Terrain,w.LanternHarbor.Terrain,
    w.OuterWaters.Driftshore.RebuiltTerrain21,w.OuterWaters.DeepReef.RiftTerrain}
local restored=0
for _,root in ipairs(roots) do
    local originals={}
    local children=root:GetChildren()
    for i,p in ipairs(children) do
        local v=p:GetAttribute("SubmergedOriginalTransparency")
        if p:IsA("BasePart") and v~=nil then
            originals[tostring(p:GetAttribute("DepthOriginalCFrame"))]=v
            if p:GetAttribute("CheckerRepairPreviousTransparency")==nil then
                p:SetAttribute("CheckerRepairPreviousTransparency",p.Transparency)
            end
            p.Transparency=v
            restored+=1
        end
        if i%2000==0 then task.wait() end
    end
    for i,p in ipairs(children) do
        if p:IsA("BasePart") and p:GetAttribute("DepthGenerated") then
            local v=originals[tostring(p:GetAttribute("DepthOriginalCFrame"))]
            if v~=nil then
                if p:GetAttribute("CheckerRepairPreviousTransparency")==nil then
                    p:SetAttribute("CheckerRepairPreviousTransparency",p.Transparency)
                end
                p.Transparency=v
                restored+=1
            end
        end
        if i%2000==0 then task.wait() end
    end
end
for _,p in ipairs(w.SubmergedGroundMeshes:GetChildren()) do
    if p:IsA("BasePart") then
        if p:GetAttribute("CheckerRepairPreviousTransparency")==nil then
            p:SetAttribute("CheckerRepairPreviousTransparency",p.Transparency)
        end
        p.Transparency=1
    end
end
return {restoredFacets=restored}
