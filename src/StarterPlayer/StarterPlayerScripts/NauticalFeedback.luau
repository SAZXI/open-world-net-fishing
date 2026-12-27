--!strict
-- Small, non-interactive celebrations for confirmed player actions.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

export type Kind = "Reward" | "Level" | "Upgrade" | "Cosmetic" | "Story"
local NauticalFeedback = {}
local colors: { [Kind]: Color3 } = {
	Reward = Color3.fromRGB(248, 202, 108),
	Level = Color3.fromRGB(115, 226, 203),
	Upgrade = Color3.fromRGB(130, 196, 242),
	Cosmetic = Color3.fromRGB(220, 163, 244),
	Story = Color3.fromRGB(242, 182, 118),
}
local current: Frame? = nil
local serial = 0
local gui: ScreenGui? = nil

local function getGui(): ScreenGui
	if gui and gui.Parent then return gui end
	local g = Instance.new("ScreenGui")
	g.Name = "NauticalFeedback"
	g.ResetOnSpawn = false
	g.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	g.DisplayOrder = 18
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui = g
	return g
end

function NauticalFeedback.Show(kind: Kind, title: string, detail: string?)
	serial += 1
	local ticket = serial
	if current then current:Destroy(); current = nil end
	local accent = colors[kind]
	local panel = Instance.new("Frame")
	panel.Name = kind .. "Feedback"
	panel.AnchorPoint = Vector2.new(1, 0)
	panel.Position = UDim2.new(1, -18, 0.28, 0)
	panel.Size = UDim2.new(0.74, 0, 0, 60)
	panel.BackgroundColor3 = Color3.fromRGB(22, 39, 51)
	panel.BackgroundTransparency = 0.08
	panel.BorderSizePixel = 0
	panel.Parent = getGui()
	current = panel
	local limit = Instance.new("UISizeConstraint")
	limit.MaxSize = Vector2.new(310, 60)
	limit.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = panel
	local stroke = Instance.new("UIStroke")
	stroke.Color = accent
	stroke.Transparency = 0.48
	stroke.Parent = panel
	local gem = Instance.new("Frame")
	gem.AnchorPoint = Vector2.new(0.5, 0.5)
	gem.Position = UDim2.new(0, 24, 0.5, 0)
	gem.Size = UDim2.fromOffset(15, 15)
	gem.Rotation = 45
	gem.BackgroundColor3 = accent
	gem.BorderSizePixel = 0
	gem.Parent = panel
	local function line(text: string, y: number, size: number, tint: Color3, font: Enum.Font)
		local l = Instance.new("TextLabel")
		l.Position = UDim2.new(0, 46, 0, y)
		l.Size = UDim2.new(1, -56, 0, 22)
		l.BackgroundTransparency = 1
		l.Font = font
		l.TextSize = size
		l.TextColor3 = tint
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.TextTruncate = Enum.TextTruncate.AtEnd
		l.Text = text
		l.Parent = panel
	end
	line(title, if detail then 7 else 19, 15, accent, Enum.Font.GothamBold)
	if detail then line(detail, 30, 12, Color3.fromRGB(218, 232, 238), Enum.Font.GothamMedium) end
	local scale = Instance.new("UIScale")
	scale.Scale = 0.96
	scale.Parent = panel
	TweenService:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(2.2, function()
		if ticket ~= serial or not panel.Parent then return end
		TweenService:Create(panel, TweenInfo.new(0.24), { BackgroundTransparency = 1 }):Play()
		for _, child in panel:GetChildren() do
			if child:IsA("TextLabel") then TweenService:Create(child, TweenInfo.new(0.24), { TextTransparency = 1 }):Play()
			elseif child:IsA("Frame") then TweenService:Create(child, TweenInfo.new(0.24), { BackgroundTransparency = 1 }):Play()
			elseif child:IsA("UIStroke") then TweenService:Create(child, TweenInfo.new(0.24), { Transparency = 1 }):Play() end
		end
		task.delay(0.25, function()
			if panel.Parent then panel:Destroy() end
			if current == panel then current = nil end
		end)
	end)
end

return NauticalFeedback
