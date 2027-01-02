--!strict
-- Isolated comparison scene, translated away from the saved baseline.
local Scene = {}
function Scene.build()
	local root = workspace:FindFirstChild("OceanMeshGate")
	assert(root and root:FindFirstChild("NativeComparison"), "Expected isolated lab")
	assert(not root:FindFirstChild("ContinuousCandidate"), "Candidate already exists")
	local folder = Instance.new("Model")
	folder.Name = "ContinuousCandidate"
	folder.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	for _, child in root:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "Seabed" then
			local copy = child:Clone()
			copy.Position += Vector3.new(2048, 0, 0)
			copy.Parent = folder
		end
	end
	folder.Parent = root
end
return Scene
