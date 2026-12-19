--!strict
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Motion = {}

local function reduced(): boolean
	return GuiService.ReducedMotionEnabled or Players.LocalPlayer:GetAttribute("NauticalReducedMotion") == true
end
Motion.IsReduced = reduced

local function scaleFor(gui: GuiObject): UIScale
	local existing = gui:FindFirstChild("HudMotionScale")
	if existing and existing:IsA("UIScale") then return existing end
	local scale = Instance.new("UIScale")
	scale.Name = "HudMotionScale"
	scale.Parent = gui
	return scale
end

function Motion.Button(button: GuiButton)
	local scale = scaleFor(button)
	local stroke = button:FindFirstChildOfClass("UIStroke")
	local resting = if stroke then stroke.Transparency else 0.65
	local tween: Tween? = nil
	local edgeTween: Tween? = nil
	local hovered, selected, pressed = false, false, false
	local function refresh()
		if tween then tween:Cancel() end
		if edgeTween then edgeTween:Cancel() end
		local target = if pressed then 0.96 elseif hovered or selected then 1.035 else 1
		local edge = if hovered or selected or pressed then 0.08 else resting
		if reduced() then
			scale.Scale = 1
			if stroke then stroke.Transparency = edge end
			return
		end
		local info = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween = TweenService:Create(scale, info, { Scale = target })
		tween:Play()
		if stroke then
			edgeTween = TweenService:Create(stroke, info, { Transparency = edge })
			edgeTween:Play()
		end
	end
	button.MouseEnter:Connect(function() hovered = true; refresh() end)
	button.MouseLeave:Connect(function() hovered = false; pressed = false; refresh() end)
	button.SelectionGained:Connect(function() selected = true; refresh() end)
	button.SelectionLost:Connect(function() selected = false; pressed = false; refresh() end)
	button.MouseButton1Down:Connect(function() pressed = true; refresh() end)
	button.MouseButton1Up:Connect(function() pressed = false; refresh() end)
	button.Destroying:Connect(function()
		if tween then tween:Cancel() end
		if edgeTween then edgeTween:Cancel() end
	end)
end

local panelTweens: { [GuiObject]: Tween } = {}
function Motion.SetOpen(panel: GuiObject, open: boolean)
	if panel:GetAttribute("HudOpen") == open then return end
	panel:SetAttribute("HudOpen", open)
	local previous = panelTweens[panel]
	if previous then previous:Cancel(); panelTweens[panel] = nil end
	if not open and not panel.Visible then return end
	local scale = scaleFor(panel)
	if open then panel.Visible = true end
	if reduced() then
		scale.Scale = 1
		panel.Visible = open
		return
	end
	if open then scale.Scale = 0.96 end
	local tween = TweenService:Create(scale, TweenInfo.new(if open then 0.2 else 0.13, Enum.EasingStyle.Quad,
		if open then Enum.EasingDirection.Out else Enum.EasingDirection.In), { Scale = if open then 1 else 0.96 })
	panelTweens[panel] = tween
	tween.Completed:Once(function(state)
		if panelTweens[panel] ~= tween then return end
		panelTweens[panel] = nil
		if state == Enum.PlaybackState.Completed and not open and panel.Parent then panel.Visible = false end
	end)
	tween:Play()
end

return Motion
