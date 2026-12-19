--!strict
-- Original, scalable illustrations drawn in a 120 x 84 coordinate space.
-- Decorations have no input ownership and can be used inside buttons.
local Art = {}
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

export type Kind = "Book" | "Net" | "Boat" | "Tasks" | "Settings" | "Shop" | "Camera" | "Coin" | "Gear"
local ink = Color3.fromRGB(22, 40, 51)
local gold = Color3.fromRGB(224, 164, 76)
local light = Color3.fromRGB(255, 219, 143)
local paper = Color3.fromRGB(246, 225, 175)
local sea = Color3.fromRGB(73, 182, 173)
local coral = Color3.fromRGB(223, 112, 87)

local function part(parent: GuiObject, x: number, y: number, w: number, h: number, color: Color3, radius: number?, rotation: number?): Frame
	local p = Instance.new("Frame")
	p.AnchorPoint = Vector2.new(0.5, 0.5)
	p.Position = UDim2.fromOffset(x, y)
	p.Size = UDim2.fromOffset(w, h)
	p.Rotation = rotation or 0
	p.BackgroundColor3 = color
	p.BorderSizePixel = 0
	p.Active = false
	p.ZIndex = parent.ZIndex + 1
	p.Parent = parent
	if radius and radius > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, radius)
		c.Parent = p
	end
	return p
end

local function stroke(parent: GuiObject, x: number, y: number, xx: number, yy: number, width: number, color: Color3)
	local dx, dy = xx - x, yy - y
	part(parent, (x + xx) / 2, (y + yy) / 2, math.sqrt(dx * dx + dy * dy), width, color, width / 2, math.deg(math.atan2(dy, dx)))
end

local function hashKey(key: string): number
	local hash = 0
	for i = 1, #key do hash = (hash * 31 + string.byte(key, i)) % 997 end
	return hash
end

local function net(p: Frame, key: string, accent: Color3)
	-- Wooden handle, inset rim, clipped-by-math weave and tied floats.
	stroke(p, 16, 73, 43, 50, 10, ink)
	stroke(p, 16, 72, 43, 49, 7, gold)
	stroke(p, 18, 69, 39, 51, 2, light)
	part(p, 68, 36, 78, 49, ink, 24, -20)
	part(p, 68, 34, 76, 47, gold, 23, -20)
	part(p, 68, 34, 66, 37, Color3.fromRGB(48, 82, 84):Lerp(accent, 0.2), 19, -20)
	-- Lines are computed in the rim's local coordinates.
	local angle = math.rad(-20)
	local function point(x: number, y: number): (number, number)
		return 68 + x * math.cos(angle) - y * math.sin(angle), 34 + x * math.sin(angle) + y * math.cos(angle)
	end
	for direction = -1, 1, 2 do
		for offset = -24, 24, 16 + hashKey(key) % 3 do
			local firstX, firstY, lastX, lastY = 0, 0, 0, 0
			local found = false
			for step = -33, 33, 1 do
				local y = direction * step * 0.48 + offset * 0.5
				if (step / 31) ^ 2 + (y / 16) ^ 2 <= 1 then
					local px, py = point(step, y)
					if not found then firstX, firstY, found = px, py, true end
					lastX, lastY = px, py
				end
			end
			if found then stroke(p, firstX, firstY, lastX, lastY, 2.2, paper) end
		end
	end
	stroke(p, 38, 50, 47, 54, 3, light)
	for _, xy in ipairs({ { 41, 40 }, { 62, 12 }, { 95, 17 }, { 101, 38 } }) do
		part(p, xy[1], xy[2] + 1, 9, 9, ink, 5)
		part(p, xy[1], xy[2], 7, 7, accent, 4)
		part(p, xy[1] - 1, xy[2] - 2, 3, 2, light, 2)
	end
end

local function book(p: Frame)
	part(p, 59, 44, 66, 66, ink, 8, -10)
	part(p, 58, 42, 63, 64, gold, 7, -10)
	part(p, 59, 40, 59, 60, Color3.fromRGB(42, 113, 117), 6, -10)
	stroke(p, 36, 13, 46, 69, 3, light)
	stroke(p, 42, 67, 86, 59, 3, paper)
	part(p, 65, 37, 30, 30, gold, 15)
	part(p, 65, 37, 25, 25, ink, 13)
	part(p, 65, 37, 15, 8, sea, 4, -8)
	part(p, 56, 38, 7, 7, light, 1, 45)
	part(p, 71, 35, 2, 2, paper, 2)
end

local function boat(p: Frame, accent: Color3)
	stroke(p, 59, 13, 59, 57, 3, gold)
	-- Sails are layered tapered strips with a lit edge.
	for i = 0, 8 do
		local width = 3 + i * 2.2
		part(p, 57 - width / 2, 20 + i * 3.7, width, 4, paper, 1)
		part(p, 62 + width / 2, 24 + i * 3.2, width, 3.6, accent:Lerp(sea, 0.35), 1)
	end
	part(p, 60, 58, 75, 15, ink, 7, -3)
	part(p, 60, 55, 70, 12, gold, 6, -3)
	stroke(p, 27, 53, 92, 50, 2, light)
	stroke(p, 31, 68, 85, 67, 2, sea)
	stroke(p, 43, 73, 76, 73, 2, sea)
end

local function tasks(p: Frame)
	part(p, 60, 42, 54, 65, ink, 7, 5)
	part(p, 59, 40, 51, 63, gold, 6, 5)
	part(p, 59, 39, 46, 57, paper, 4, 5)
	part(p, 58, 12, 25, 8, gold, 4)
	for i = 0, 2 do
		local y = 24 + i * 15
		stroke(p, 40, y, 44, y + 4, 2.5, sea)
		stroke(p, 44, y + 4, 50, y - 3, 2.5, sea)
		stroke(p, 55, y + 1, 76, y + 3, 2, gold)
	end
end

local function settings(p: Frame)
	part(p, 60, 42, 46, 46, ink, 23)
	for i = 0, 7 do
		local a = i * math.pi / 4
		part(p, 60 + math.cos(a) * 24, 41 + math.sin(a) * 24, 11, 11, gold, 3, math.deg(a))
	end
	part(p, 60, 40, 43, 43, gold, 22)
	part(p, 60, 39, 32, 32, sea, 16)
	part(p, 60, 39, 16, 16, ink, 8)
	part(p, 57, 34, 7, 3, light, 2)
end

function Art.Draw(parent: GuiObject, kind: Kind, position: UDim2, size: Vector2, key: string?, color: Color3?, anchor: Vector2?): Frame
	local holder = Instance.new("Frame")
	holder.Name = "HarborArt_" .. kind
	holder.AnchorPoint = anchor or Vector2.zero
	holder.Position = position
	holder.Size = UDim2.fromOffset(size.X, size.Y)
	holder.BackgroundTransparency = 1
	holder.Active = false
	holder.ZIndex = parent.ZIndex + 2
	holder.Parent = parent
	local canvas = Instance.new("Frame")
	canvas.AnchorPoint = Vector2.new(0.5, 0.5)
	canvas.Position = UDim2.fromScale(0.5, 0.5)
	canvas.Size = UDim2.fromOffset(120, 84)
	canvas.BackgroundTransparency = 1
	canvas.ZIndex = holder.ZIndex
	canvas.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = math.min(size.X / 120, size.Y / 84)
	scale.Parent = canvas
	local accent = color or sea
	if kind == "Net" then net(canvas, key or "", accent)
	elseif kind == "Book" then book(canvas)
	elseif kind == "Boat" then boat(canvas, accent)
	elseif kind == "Tasks" then tasks(canvas)
	elseif kind == "Shop" then
		part(canvas, 60, 49, 70, 47, ink, 7)
		part(canvas, 60, 49, 62, 39, gold, 5)
		part(canvas, 60, 49, 50, 27, sea, 4)
		stroke(canvas, 40, 32, 44, 19, 5, gold)
		stroke(canvas, 44, 19, 76, 19, 5, gold)
		stroke(canvas, 76, 19, 80, 32, 5, gold)
	elseif kind == "Camera" then
		part(canvas, 60, 43, 78, 47, ink, 9)
		part(canvas, 60, 43, 70, 39, gold, 7)
		part(canvas, 48, 21, 22, 10, gold, 3)
		part(canvas, 64, 43, 32, 32, ink, 16)
		part(canvas, 64, 43, 23, 23, sea, 12)
		part(canvas, 59, 38, 7, 7, paper, 4)
	elseif kind == "Coin" then
		part(canvas, 60, 44, 52, 52, ink, 26)
		part(canvas, 60, 44, 46, 46, gold, 23)
		part(canvas, 60, 44, 34, 34, light, 17)
		stroke(canvas, 60, 33, 60, 55, 5, gold)
		stroke(canvas, 53, 40, 67, 40, 4, gold)
		stroke(canvas, 53, 49, 67, 49, 4, gold)
	elseif kind == "Gear" then
		stroke(canvas, 36, 65, 76, 25, 12, ink)
		stroke(canvas, 36, 65, 76, 25, 8, gold)
		part(canvas, 78, 25, 26, 26, gold, 13)
		part(canvas, 84, 19, 15, 15, ink, 7)
		part(canvas, 36, 65, 13, 13, sea, 7)
	else settings(canvas) end
	return holder
end

-- Small feedback on the primary controls, with a visible gamepad focus ring.
function Art.Feedback(button: GuiButton)
	local scale = button:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	scale.Parent = button
	local ring = Instance.new("Frame")
	ring.Name = "HarborFocus"
	ring.Size = UDim2.fromScale(1, 1)
	ring.BackgroundTransparency = 1
	ring.Active = false
	ring.Visible = false
	ring.ZIndex = button.ZIndex + 5
	ring.Parent = button
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = ring
	local strokeRing = Instance.new("UIStroke")
	strokeRing.Color = light
	strokeRing.Thickness = 2
	strokeRing.Parent = ring
	local tween: Tween? = nil
	local function resize(value: number)
		if tween then tween:Cancel() end
		local player = Players.LocalPlayer
		if player and player:GetAttribute("NauticalReducedMotion") == true then
			scale.Scale = 1
			return
		end
		local nextTween = TweenService:Create(scale, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = value })
		tween = nextTween
		nextTween:Play()
	end
	button.MouseButton1Down:Connect(function() resize(0.96) end)
	button.MouseButton1Up:Connect(function() resize(1) end)
	button.MouseLeave:Connect(function() resize(1) end)
	button.SelectionGained:Connect(function() ring.Visible = true end)
	button.SelectionLost:Connect(function() ring.Visible = false; resize(1) end)
end

return Art
