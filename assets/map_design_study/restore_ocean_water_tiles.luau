--!strict
-- Studio Edit. Restore the flat, tagged water surface used by the world systems.
local CollectionService = game:GetService("CollectionService")
local ZoneMapConfig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("ZoneMapConfig"))
local outer = workspace:WaitForChild("OuterWaters")
assert(not outer:FindFirstChild("OceanWaterTiles"), "Ocean tiles already exist")
local tagged = CollectionService:GetTagged("Water")
assert(#tagged == 0, "Water surfaces already exist. Review them before rebuilding")
local folder = Instance.new("Folder")
folder.Name = "OceanWaterTiles"
folder.Parent = outer
local minX, maxX = ZoneMapConfig.WORLD_MIN_X, ZoneMapConfig.WORLD_MAX_X
local minZ, maxZ = ZoneMapConfig.WORLD_MIN_Z, ZoneMapConfig.WORLD_MAX_Z
local nx = math.ceil((maxX-minX)/1800)
local nz = math.ceil((maxZ-minZ)/1800)
local width, depth = (maxX-minX)/nx, (maxZ-minZ)/nz
local color = Color3.fromRGB(65, 177, 194)
for x=0,nx-1 do
 for z=0,nz-1 do
  local p = Instance.new("Part")
  p.Name = string.format("OceanWater_%d_%d",x+1,z+1)
  p.Size = Vector3.new(width, .2, depth)
  p.CFrame = CFrame.new(minX+(x+.5)*width, -.1, minZ+(z+.5)*depth)
  p.Material = Enum.Material.SmoothPlastic
  p.Color = color
  p.Transparency = .23
  p.Anchored = true
  p.CanCollide = false
  p.CanTouch = false
  p.CanQuery = true
  p.CastShadow = false
  p:SetAttribute("BaseWaterColor", color)
  p:SetAttribute("BaseWaterTransparency", .23)
  CollectionService:AddTag(p, "Water")
  p.Parent = folder
 end
end
return {tiles=nx*nz, width=width, depth=depth}
