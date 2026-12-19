--!strict
-- Small static previews use geometry because ViewportFrames do not render world particles.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local FishConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("FishConfig"))
local MutationVfx = require(script.Parent.Parent:WaitForChild("NetCasting"):WaitForChild("MutationVfx"))

local Preview = {}

function Preview.Mount(parent: Instance, fishId: string, mutations: { string }, position: UDim2, size: UDim2)
	local color = if mutations[1] then MutationVfx.Color(mutations[1]) else nil
	local visual = FishConfig.GetVisualSpec(fishId)
	if not color or not visual then return end
	local assets = ReplicatedStorage:FindFirstChild(FishConfig.AssetPaths.Root)
	local models = if assets then assets:FindFirstChild(FishConfig.AssetPaths.FishModels) else nil
	local tier = if models then models:FindFirstChild(visual.HeroFolder) else nil
	local template = if tier then tier:FindFirstChild(visual.HeroModelName) else nil
	if not template or not template:IsA("Model") then return end
	local original = template.PrimaryPart or template:FindFirstChildWhichIsA("MeshPart", true)
	if not original or not original:IsA("MeshPart") then return end

	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "MutationPreview"
	viewport.Position, viewport.Size = position, size
	viewport.BackgroundColor3 = color:Lerp(Color3.fromRGB(18, 29, 42), 0.78)
	viewport.BorderSizePixel = 0
	viewport.Ambient = Color3.fromRGB(185, 195, 210)
	viewport.LightColor = Color3.fromRGB(255, 241, 220)
	viewport.LightDirection = Vector3.new(-1, -1, -1)
	viewport.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = viewport
	local world = Instance.new("WorldModel")
	world.Parent = viewport
	local mesh = original:Clone()
	for _, child in ipairs(mesh:GetDescendants()) do
		if not child:IsA("Bone") and not child:IsA("SurfaceAppearance") then child:Destroy() end
	end
	mesh.Anchored = true
	mesh.CanCollide, mesh.CanQuery, mesh.CanTouch = false, false, false
	mesh.CFrame = CFrame.identity
	mesh.Color = color:Lerp(Color3.new(1, 1, 1), 0.22)
	mesh.Material = if mutations[1] == "Gold" then Enum.Material.Metal else Enum.Material.SmoothPlastic
	mesh.Parent = world

	local dimensions = mesh.Size
	local kind = mutations[1]
	for i = 1, 6 do
		local z = ((i - 3.5) / 6) * dimensions.Z * 0.68
		local accent = if mutations[2] then MutationVfx.Color(mutations[2]) or color else color
		if kind == "Rainbow" then accent = Color3.fromHSV((i - 1) / 6, 0.8, 1) end
		local mark = Instance.new("Part")
		mark.Name = "MutationMark"
		mark.Anchored = true
		mark.CanCollide, mark.CanQuery, mark.CanTouch = false, false, false
		mark.CastShadow = false
		mark.Material = if kind == "Gold" or kind == "Lantern" or kind == "Star" then Enum.Material.Neon else Enum.Material.SmoothPlastic
		mark.Color = accent:Lerp(Color3.new(1, 1, 1), 0.35)
		local height = if kind == "Gold" or kind == "Frost" or kind == "Rainbow" or kind == "Shadow" then 0.52 else 0.17
		mark.Size = Vector3.new(dimensions.X * 0.045, dimensions.Y * height, dimensions.Z * 0.045)
		if kind == "Bubble" or kind == "Moss" or kind == "Coral" or kind == "Lantern" then
			mark.Shape = Enum.PartType.Ball
			mark.Size = Vector3.new(dimensions.X * 0.09, dimensions.Y * 0.17, dimensions.Z * 0.09)
		elseif kind == "Frost" or kind == "Star" then
			mark.Shape = Enum.PartType.Wedge
		end
		local y = math.sin(i * 2.1) * dimensions.Y * (if kind == "Storm" or kind == "Star" then 0.25 else 0.10)
		local side = dimensions.X * 0.47 * math.sqrt(math.max(0.25, 1 - (2 * z / dimensions.Z) ^ 2))
		mark.CFrame = CFrame.new(side, y, z) * CFrame.Angles(math.rad(if i % 2 == 0 then 15 else -15), 0, 0)
		mark.Parent = world
	end
	local camera = Instance.new("Camera")
	local distance = math.max(dimensions.X, dimensions.Y, dimensions.Z) * 1.8
	camera.CFrame = CFrame.lookAt(Vector3.new(1, 0.38, -0.55).Unit * distance, Vector3.zero)
	camera.FieldOfView = 35
	camera.Parent = viewport
	viewport.CurrentCamera = camera
end

return Preview
