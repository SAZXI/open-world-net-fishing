--!strict
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local ShowcasePulse = {}

function ShowcasePulse.Emit(position: Vector3, color: Color3)
	local camera = workspace.CurrentCamera
	if not camera or (camera.CFrame.Position - position).Magnitude > 75 then return end
	local folder = Instance.new("Folder")
	folder.Name = "LocalShowcasePulse"
	folder.Parent = workspace
	for i = 1, 12 do
		local a = (i - 1) * math.pi * 2 / 12
		local radial = Vector3.new(math.cos(a), 0, math.sin(a))
		local tangent = Vector3.new(-math.sin(a), 0, math.cos(a))
		local p = Instance.new("Part")
		p.Name = "WaterGlint"
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = 0.35
		p.Size = Vector3.new(0.07, 0.025, 0.35)
		local start = position + radial * 0.8
		p.CFrame = CFrame.lookAt(start, start + tangent)
		p.Parent = folder
		local finish = position + radial * 2.7
		TweenService:Create(p, TweenInfo.new(0.85, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			CFrame = CFrame.lookAt(finish, finish + tangent),
			Size = Vector3.new(0.04, 0.02, 0.60),
			Transparency = 1,
		}):Play()
	end
	Debris:AddItem(folder, 1)
end

return ShowcasePulse
