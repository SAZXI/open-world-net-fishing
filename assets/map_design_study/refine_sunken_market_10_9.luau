--!strict
-- Run in Studio Edit. Set RESTORE to true to restore the original fittings.
local RESTORE = false
local fittings = workspace:WaitForChild("OuterWaters"):WaitForChild("SunkenReach")
    :WaitForChild("PillarCave"):WaitForChild("MarketFittings")
local sign = fittings:FindFirstChild("MarketSign")
assert(sign and sign:IsA("BasePart"), "Missing market sign")
local gui = sign:FindFirstChildOfClass("SurfaceGui")
assert(gui, "Missing sign surface")
local parts: { BasePart } = { sign }
for _, child in fittings:GetChildren() do
    if child.Name == "TimberPost" and child:IsA("BasePart") then
        table.insert(parts, child)
    end
end
assert(#parts == 3, "Unexpected market posts")
if RESTORE then
    for _, part in parts do
        local original = part:GetAttribute("Market109CFrame")
        local size = part:GetAttribute("Market109Size")
        assert(typeof(original) == "CFrame" and typeof(size) == "Vector3", "Missing backup")
        part.CFrame = original
        part.Size = size
        part:SetAttribute("Market109CFrame", nil)
        part:SetAttribute("Market109Size", nil)
    end
    local face = gui:GetAttribute("Market109Face")
    assert(typeof(face) == "string", "Missing surface backup")
    gui.Face = Enum.NormalId[face]
    gui:SetAttribute("Market109Face", nil)
    return "Restored market fittings"
end
assert(sign:GetAttribute("Market109CFrame") == nil, "Market refinement already applied")
local forward = sign.CFrame.LookVector
for _, part in parts do
    part:SetAttribute("Market109CFrame", part.CFrame)
    part:SetAttribute("Market109Size", part.Size)
    part.CFrame += forward * 3.5
end
sign.CFrame -= Vector3.new(0, 1.2, 0)
sign.Size = Vector3.new(10, 1.8, 0.6)
gui:SetAttribute("Market109Face", gui.Face.Name)
gui.Face = Enum.NormalId.Back
return "Refined market sign and posts"
