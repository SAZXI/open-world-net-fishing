--!strict
-- Run once in the verified empty lab's Edit DataModel.
local Scene = {}
function Scene.build()
	local workspace = game:GetService("Workspace")
	local lighting = game:GetService("Lighting")
	assert(not workspace:FindFirstChild("OceanMeshGate"), "Lab already exists")
	local base = workspace:FindFirstChild("Baseplate")
	if base and base:IsA("BasePart") then base:Destroy() end
	local spawn = workspace:FindFirstChild("SpawnLocation")
	if spawn and spawn:IsA("SpawnLocation") then spawn:Destroy() end
	local root = Instance.new("Folder")
	root.Name = "OceanMeshGate"
	root.Parent = workspace
	local function block(name: string, size: Vector3, pos: Vector3, color: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.Position = pos
		part.Color = color
		part.Material = material
		part.Parent = root
		return part
	end
	local terrain = workspace.Terrain
	terrain.WaterColor = Color3.fromRGB(28, 111, 135)
	terrain.WaterTransparency = 0.3
	terrain.WaterReflectance = 0.15
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 10
	terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(1024, 16, 1024), Enum.Material.Water)
	block("Seabed", Vector3.new(1024, 4, 1024), Vector3.new(0, -18, 0), Color3.fromRGB(124, 151, 135), Enum.Material.Sand)
	block("Shore", Vector3.new(112, 10, 40), Vector3.new(0, -1, 120), Color3.fromRGB(218, 191, 137), Enum.Material.Sand)
	local wood = Color3.fromRGB(123, 79, 48)
	for i = 0, 23 do
		block("PierPlank", Vector3.new(12, 0.6, 2.8), Vector3.new(0, 3, 43 + i * 3), wood, Enum.Material.WoodPlanks)
	end
	for z = 44, 110, 11 do
		for _, x in {-5, 5} do
			block("Pile", Vector3.new(1.1, 20, 1.1), Vector3.new(x, -5, z), wood, Enum.Material.Wood)
		end
	end
	block("BeaconBase", Vector3.new(3, 1, 3), Vector3.new(5, 3.8, 46), wood, Enum.Material.Wood)
	block("Beacon", Vector3.new(0.65, 5, 0.65), Vector3.new(5, 6.5, 46), Color3.fromRGB(230, 174, 74), Enum.Material.Wood)
	local lamp = block("Lamp", Vector3.new(1.5, 1.8, 1.5), Vector3.new(5, 9, 46), Color3.fromRGB(255, 211, 121), Enum.Material.Neon)
	local light = Instance.new("PointLight")
	light.Brightness = 1
	light.Range = 12
	light.Parent = lamp
	-- Identical translated scene for a native-water comparison.
	local native = Instance.new("Folder")
	native.Name = "NativeComparison"
	for _, child in root:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "Seabed" then
			local copy = child:Clone()
			copy.Position += Vector3.new(160, 0, 0)
			copy.Parent = native
		end
	end
	native.Parent = root
	-- The custom patch has no native surface underneath it.
	terrain:FillBlock(CFrame.new(0, -8, 0), Vector3.new(96, 16, 96), Enum.Material.Air)
	lighting.ClockTime = 15
	lighting.Brightness = 2
	lighting.Ambient = Color3.fromRGB(103, 119, 132)
end
return Scene
