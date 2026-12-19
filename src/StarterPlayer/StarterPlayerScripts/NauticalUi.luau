--!strict
-- Lightweight, asset-free nautical UI ornament. All decoration is non-interactive.
local Ui = {}

-- Display type carries the maritime character. Controls and small labels use
-- a clear sans serif at consistent weights.
Ui.Fonts = table.freeze({
	Display = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.SemiBold),
	Text = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium),
	Strong = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.SemiBold),
})

Ui.Colors = table.freeze({
	Deep = Color3.fromRGB(12, 29, 34),
	Panel = Color3.fromRGB(21, 44, 49),
	Brass = Color3.fromRGB(167, 139, 97),
	LightBrass = Color3.fromRGB(221, 192, 143),
	Cream = Color3.fromRGB(244, 236, 217),
	Muted = Color3.fromRGB(169, 191, 191),
	Sea = Color3.fromRGB(91, 222, 185),
	Coral = Color3.fromRGB(249, 137, 119),
})
local C = Ui.Colors

export type Icon = "Book" | "Net" | "Boat" | "Tasks" | "Coin" | "Sun" | "Fish" | "Cast" | "Star" | "Settings"

local function corner(parent: Instance, radius: number)
	local item = Instance.new("UICorner")
	item.CornerRadius = UDim.new(0, radius)
	item.Parent = parent
end

local function shape(parent: GuiObject, x: number, y: number, w: number, h: number, color: Color3, radius: number?, rotation: number?): Frame
	local part = Instance.new("Frame")
	part.BorderSizePixel = 0
	part.BackgroundColor3 = color
	part.Position = UDim2.fromOffset(x, y)
	part.Size = UDim2.fromOffset(w, h)
	part.Rotation = rotation or 0
	part.Active = false
	part.ZIndex = parent.ZIndex + 1
	part.Parent = parent
	if radius then
		corner(part, radius)
	end
	return part
end

local function line(parent: GuiObject, x1: number, y1: number, x2: number, y2: number, width: number, color: Color3)
	local dx, dy = x2 - x1, y2 - y1
	local length = math.sqrt(dx * dx + dy * dy)
	shape(parent, (x1 + x2 - length) / 2, (y1 + y2 - width) / 2, length, width, color, width / 2, math.deg(math.atan2(dy, dx)))
end

-- Icons are drawn in a 32-unit square. Place the returned frame where space is reserved.
function Ui.Icon(parent: GuiObject, kind: Icon, position: UDim2, size: number?): Frame
	local holder = Instance.new("Frame")
	holder.Name = "NauticalIcon_" .. kind
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Position = position
	holder.Size = UDim2.fromOffset(size or 32, size or 32)
	holder.Active = false
	holder.ZIndex = parent.ZIndex + 2
	holder.Parent = parent
	local drawing = Instance.new("Frame")
	drawing.BackgroundTransparency = 1
	drawing.Size = UDim2.fromOffset(32, 32)
	drawing.ZIndex = holder.ZIndex
	drawing.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = (size or 32) / 32
	scale.Parent = drawing
	if kind == "Book" then
		shape(drawing, 3, 6, 26, 22, C.Brass, 4, -5)
		shape(drawing, 5, 5, 21, 20, C.Cream, 3, -5)
		line(drawing, 15, 7, 16, 24, 2, C.Brass)
		shape(drawing, 7, 11, 7, 4, C.Sea, 3, -12)
		line(drawing, 19, 12, 24, 11, 1.5, C.Panel)
		line(drawing, 19, 16, 24, 15, 1.5, C.Panel)
	elseif kind == "Net" or kind == "Cast" then
		line(drawing, 7, 25, 13, 19, 3, C.Brass)
		shape(drawing, 10, 4, 19, 18, C.Brass, 9, -15)
		shape(drawing, 12, 6, 15, 14, C.Panel, 7, -15)
		line(drawing, 13, 9, 24, 18, 1.5, C.LightBrass)
		line(drawing, 17, 7, 27, 15, 1.5, C.LightBrass)
		line(drawing, 13, 16, 23, 7, 1.5, C.LightBrass)
		line(drawing, 18, 19, 26, 11, 1.5, C.LightBrass)
	elseif kind == "Boat" then
		line(drawing, 16, 3, 16, 23, 2, C.Brass)
		shape(drawing, 6, 8, 8, 13, C.Cream, 3, 22)
		shape(drawing, 18, 7, 8, 13, C.Sea, 3, -20)
		shape(drawing, 4, 22, 24, 6, C.Brass, 3)
		line(drawing, 5, 30, 27, 30, 2, C.Sea)
	elseif kind == "Tasks" then
		shape(drawing, 6, 4, 20, 25, C.Brass, 4, -5)
		shape(drawing, 8, 5, 16, 21, C.Cream, 3, -5)
		for y = 10, 20, 5 do
			line(drawing, 10, y, 12, y + 2, 1.5, C.Panel)
			line(drawing, 12, y + 2, 15, y - 1, 1.5, C.Panel)
			line(drawing, 17, y, 22, y - 1, 1.5, C.Brass)
		end
	elseif kind == "Settings" then
		for i = 0, 7 do
			local angle = i * math.pi / 4
			line(drawing, 16 + math.cos(angle) * 8, 16 + math.sin(angle) * 8,
				16 + math.cos(angle) * 14, 16 + math.sin(angle) * 14, 4, C.Brass)
		end
		shape(drawing, 7, 7, 18, 18, C.Brass, 9)
		shape(drawing, 12, 12, 8, 8, C.Panel, 4)
	elseif kind == "Coin" or kind == "Sun" or kind == "Star" then
		if kind ~= "Coin" then
			for i = 0, 7 do
				local angle = i * math.pi / 4
				line(drawing, 16 + math.cos(angle) * 10, 16 + math.sin(angle) * 10,
					16 + math.cos(angle) * 15, 16 + math.sin(angle) * 15, 2, C.Brass)
			end
		end
		shape(drawing, 5, 5, 22, 22, C.Brass, 11)
		shape(drawing, 8, 8, 16, 16, C.LightBrass, 8)
		if kind == "Coin" then
			line(drawing, 16, 10, 16, 22, 2, C.Panel)
			line(drawing, 12, 17, 16, 21, 2, C.Panel)
			line(drawing, 16, 21, 20, 17, 2, C.Panel)
		end
	elseif kind == "Fish" then
		shape(drawing, 3, 12, 9, 9, C.Brass, 2, 45)
		shape(drawing, 8, 10, 20, 12, C.Sea, 6, -8)
		shape(drawing, 22, 12, 3, 3, C.Deep, 2)
	end
	return holder
end

local function edging(target: GuiObject, thickness: number)
	local stroke = target:FindFirstChildOfClass("UIStroke")
	if not stroke then
		stroke = Instance.new("UIStroke")
		stroke.Parent = target
	end
	stroke.Color = C.Brass
	stroke.Transparency = 0.48
	stroke.Thickness = thickness
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
end

function Ui.Surface(target: GuiObject, panel: boolean)
	if target:FindFirstChild("NauticalShade") then
		return
	end
	target.BackgroundColor3 = C.Panel
	target.BackgroundTransparency = 0.04
	target.BorderSizePixel = 0
	edging(target, if panel then 1.5 else 1)
	local shade = Instance.new("UIGradient")
	shade.Name = "NauticalShade"
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 197, 209))
	shade.Parent = target
end

function Ui.Button(button: GuiButton)
	if button:FindFirstChild("NauticalButtonShade") then
		return
	end
	local shade = Instance.new("UIGradient")
	shade.Name = "NauticalButtonShade"
	shade.Rotation = 90
	shade.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(184, 198, 208))
	shade.Parent = button
end

return Ui
