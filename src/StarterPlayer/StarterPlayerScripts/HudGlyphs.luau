--!strict
-- Filled nautical pictograms on a 32-unit grid. All artwork is local UI geometry.
local Glyphs = {}
local HarborIconData = require(script.Parent:WaitForChild("HarborIconData")) :: { [string]: { { number } } }
export type Kind = "Menu" | "Compass" | "Pin" | "Coin" | "Net" | "Book" | "Boat" | "Bag" | "Map"
	| "Tasks" | "Settings" | "Camera" | "Shop" | "Gear" | "Check" | "Close" | "Wave" | "TideSignal" | "HarborCast" | "HarborNets" | "HarborBag" | "HarborBook" | "HarborTasks" | "HarborMap"

local function cross(a: Vector2, b: Vector2, c: Vector2): number
	return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X)
end

function Glyphs.Draw(parent: GuiObject, kind: Kind, position: UDim2, size: number, ink: Color3?, accent: Color3?): Frame
	local holder = Instance.new("Frame")
	holder.Name = "Glyph_" .. kind
	holder.BackgroundTransparency = 1
	holder.Size = UDim2.fromOffset(size, size)
	holder.Position = position
	holder.Active = false
	holder.Parent = parent
	local name = if kind == "TideSignal" then kind elseif string.sub(kind, 1, 6) == "Harbor" then string.sub(kind, 7) else ""
	local samples = HarborIconData[name]
	if samples then
		for _, sample in samples do
			local rect = Instance.new("Frame")
			rect.BackgroundColor3 = Color3.fromRGB(sample[5], sample[6], sample[7])
			rect.BackgroundTransparency = 1 - sample[8] / 3
			rect.BorderSizePixel = 0
			rect.Position = UDim2.fromScale(sample[1] / 24, sample[2] / 24)
			rect.Size = UDim2.fromScale(sample[3] / 24, sample[4] / 24)
			rect.ZIndex = parent.ZIndex + 2
			rect.Parent = holder
		end
		return holder
	end
	local canvas = Instance.new("Frame")
	canvas.BackgroundTransparency = 1
	canvas.Size = UDim2.fromOffset(32, 32)
	canvas.Active = false
	canvas.Parent = holder
	local scale = Instance.new("UIScale")
	scale.Scale = size / 32
	scale.Parent = canvas
	local light = ink or Color3.fromRGB(239, 226, 195)
	local gold = accent or Color3.fromRGB(181, 145, 92)
	local dark = Color3.fromRGB(25, 45, 48)
	local shade = light:Lerp(gold, 0.48)
	local z = parent.ZIndex + 2

	local function block(x: number, y: number, w: number, h: number, color: Color3, radius: number?, rotation: number?): Frame
		local frame = Instance.new("Frame")
		frame.AnchorPoint = Vector2.new(0.5, 0.5)
		frame.Position = UDim2.fromOffset(x + w / 2, y + h / 2)
		frame.Size = UDim2.fromOffset(w, h)
		frame.Rotation = rotation or 0
		frame.BackgroundColor3 = color
		frame.BorderSizePixel = 0
		frame.Active = false
		frame.ZIndex = z
		frame.Parent = canvas
		z += 1
		if radius and radius > 0 then
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, radius)
			corner.Parent = frame
		end
		return frame
	end
	local function oval(x: number, y: number, w: number, h: number, color: Color3)
		block(x, y, w, h, color, math.min(w, h) / 2)
	end
	local function bar(x: number, y: number, xx: number, yy: number, width: number, color: Color3)
		local dx, dy = xx - x, yy - y
		local length = math.sqrt(dx * dx + dy * dy)
		block((x + xx - length) / 2, (y + yy - width) / 2, length, width, color, width / 2, math.deg(math.atan2(dy, dx)))
	end

	-- A triangle is split into two right triangles. The hard alpha edge gives
	-- each half a clean diagonal while retaining native, resolution-independent UI.
	local function triangle(a: Vector2, b: Vector2, c: Vector2, color: Color3)
		if (b - a).Magnitude < (c - b).Magnitude and (c - b).Magnitude >= (a - c).Magnitude then
			a, b, c = b, c, a
		elseif (b - a).Magnitude < (a - c).Magnitude then
			a, b, c = c, a, b
		end
		if cross(a, b, c) < 0 then a, b = b, a end
		local base = (b - a).Magnitude
		if base < 0.01 then return end
		local u = (b - a) / base
		local v = Vector2.new(-u.Y, u.X)
		local d = math.clamp((c - a):Dot(u), 0, base)
		local h = (c - a):Dot(v)
		if h < 0.01 then return end
		local angle = math.deg(math.atan2(u.Y, u.X))
		local function half(start: number, width: number, first: boolean)
			if width < 0.01 then return end
			local center = a + u * (start + width / 2) + v * (h / 2)
			local frame = block(center.X - width / 2, center.Y - h / 2, width, h, color, nil, angle)
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = math.deg(math.atan2(if first then -width else width, h))
			gradient.Transparency = if first
				then NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.499, 1), NumberSequenceKeypoint.new(0.501, 0), NumberSequenceKeypoint.new(1, 0)})
				else NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0), NumberSequenceKeypoint.new(0.501, 1), NumberSequenceKeypoint.new(1, 1)})
			gradient.Parent = frame
		end
		half(0, d, true)
		half(d, base - d, false)
	end
	local function poly(coords: { number }, color: Color3)
		local points: { Vector2 } = {}
		for i = 1, #coords, 2 do table.insert(points, Vector2.new(coords[i], coords[i + 1])) end
		-- Ear clipping permits the concave silhouettes used by the pictograms.
		local area = 0
		for i, p in ipairs(points) do
			local q = points[i % #points + 1]
			area += p.X * q.Y - q.X * p.Y
		end
		if area < 0 then
			local reversed: { Vector2 } = {}
			for i = #points, 1, -1 do table.insert(reversed, points[i]) end
			points = reversed
		end
		while #points > 3 do
			local clipped = false
			for i = 1, #points do
				local a, b, c = points[(i - 2) % #points + 1], points[i], points[i % #points + 1]
				if cross(a, b, c) > 0.001 then
					local inside = false
					for _, p in ipairs(points) do
						if p ~= a and p ~= b and p ~= c and cross(a,b,p) >= 0 and cross(b,c,p) >= 0 and cross(c,a,p) >= 0 then
							inside = true
							break
						end
					end
					if not inside then
						triangle(a, b, c, color)
						table.remove(points, i)
						clipped = true
						break
					end
				end
			end
			if not clipped then return end
		end
		if #points == 3 then triangle(points[1], points[2], points[3], color) end
	end

	if kind == "TideSignal" then
		-- Icon geometry follows the Figma mark: broad mint crests, small gold flare.
		local darkMint = light:Lerp(Color3.fromRGB(29, 113, 119), 0.48)
		poly({3,18,8,16,12,13,16,14,20,17,25,17,29,15,29,20,25,23,21,23,16,19,12,19,8,22,3,24}, light)
		poly({3,26,8,24,12,22,16,22,21,26,25,26,29,24,29,27,25,30,21,30,16,27,12,27,8,30,3,30}, darkMint)
		poly({21,2,23,6,27,8,23,10,21,14,19,10,15,8,19,6}, gold)
		oval(6, 7, 3, 3, Color3.fromRGB(255, 243, 220))
	elseif kind == "Menu" then
		block(5, 7, 22, 3.6, light, 1.8)
		block(5, 14, 18, 3.6, light, 1.8)
		block(5, 21, 12, 3.6, gold, 1.8)
	elseif kind == "Pin" then
		poly({6,13,26,13,16,30}, shade)
		oval(5, 2, 22, 22, light)
		oval(11, 8, 10, 10, dark)
		oval(13, 10, 6, 6, gold)
	elseif kind == "Coin" then
		block(3, 8, 20, 15, gold, 4)
		oval(3, 17, 20, 9, gold)
		block(4, 14, 18, 2, dark, 1)
		block(4, 19, 18, 2, dark, 1)
		oval(3, 3, 20, 11, light)
		oval(7, 5, 12, 6, shade)
		block(20, 17, 9, 9, shade, 3)
		oval(20, 14, 9, 6, light)
	elseif kind == "Boat" then
		poly({13,3,13,19,4,19}, light)
		poly({16,2,27,18,16,18}, shade)
		block(13.5, 3, 2, 19, gold, 1)
		poly({2,21,30,21,25,27,8,27}, light)
		block(7, 28, 18, 2, gold, 1)
	elseif kind == "Bag" then
		block(9, 3, 14, 11, gold, 4)
		block(12, 6, 8, 7, dark, 2)
		block(4, 10, 24, 19, shade, 5)
		block(4, 10, 24, 10, light, 4)
		block(5, 19, 22, 2, dark, 1)
		block(13, 17, 6, 6, gold, 2)
		block(15, 18, 2, 3, dark, 1)
	elseif kind == "Map" then
		poly({3,8,11,4,11,24,3,28}, light)
		poly({11,4,21,8,21,28,11,24}, shade)
		poly({21,8,29,4,29,24,21,28}, light)
		bar(7,19,13,14,2,dark)
		bar(13,14,19,19,2,dark)
		oval(22, 10, 5, 5, gold)
	elseif kind == "Net" then
		bar(4,27,14,17,5,gold)
		bar(4,26,12,18,2,light)
		poly({11,12,29,12,26,23,19,27,12,21}, shade)
		poly({14,14,27,14,24,22,19,24,14,20}, dark)
		bar(15,15,23,22,1.6,gold)
		bar(20,15,26,19,1.6,gold)
		bar(15,20,23,15,1.6,gold)
		bar(19,23,26,17,1.6,gold)
		oval(9, 5, 22, 12, light)
		oval(12, 7, 16, 7, dark)
		bar(13,13,26,13,1.5,gold)
	elseif kind == "Book" then
		block(3, 5, 26, 23, gold, 3)
		poly({5,5,11,5,15,8,15,24,10,21,5,21}, light)
		poly({17,8,22,5,27,5,27,21,22,21,17,24}, light)
		bar(8,11,12,12,1.8,shade)
		bar(20,12,24,10,1.8,shade)
	elseif kind == "Tasks" then
		block(5, 5, 22, 25, shade, 4)
		block(8, 8, 16, 19, light, 2)
		block(11, 3, 10, 5, gold, 2)
		bar(10,15,13,18,2.5,dark)
		bar(13,18,18,12,2.5,dark)
		block(11, 22, 10, 2, gold, 1)
	elseif kind == "Settings" then
		for i = 0, 7 do
			local angle = i * math.pi / 4
			local x, y = 16 + math.cos(angle) * 11, 16 + math.sin(angle) * 11
			block(x - 3, y - 3, 6, 6, shade, 1.5, math.deg(angle))
		end
		oval(5, 5, 22, 22, light)
		oval(11, 11, 10, 10, dark)
		oval(13, 13, 6, 6, gold)
	elseif kind == "Camera" then
		block(3, 8, 26, 19, shade, 4)
		block(9, 5, 12, 6, light, 2)
		oval(10, 10, 14, 14, light)
		oval(13, 13, 8, 8, dark)
		oval(14, 14, 3, 3, gold)
	elseif kind == "Shop" then
		block(5, 13, 22, 16, shade, 3)
		poly({3,12,7,4,25,4,29,12}, light)
		block(3, 11, 26, 5, gold, 2)
		block(12, 19, 8, 10, dark, 2)
	elseif kind == "Gear" then
		bar(5,27,21,11,6,gold)
		oval(16, 3, 14, 14, light)
		poly({24,2,32,2,32,10,24,10}, dark)
		oval(4, 24, 4, 4, dark)
	elseif kind == "Compass" then
		oval(3, 3, 26, 26, gold)
		oval(6, 6, 20, 20, dark)
		poly({20,7,19,17,12,25,13,15}, light)
		poly({20,7,19,17,15,15}, shade)
	elseif kind == "Check" then
		bar(5,16,12,23,4.5,light)
		bar(12,23,27,8,4.5,light)
	elseif kind == "Close" then
		bar(8,8,24,24,4,light)
		bar(24,8,8,24,4,light)
	elseif kind == "Wave" then
		for _, y in { 10, 19 } do
			bar(4,y+3,10,y,3.5,light)
			bar(10,y,17,y+3,3.5,light)
			bar(17,y+3,25,y,3.5,light)
			bar(25,y,28,y+1,3.5,light)
		end
	end
	return holder
end

function Glyphs.Tile(parent: GuiObject, kind: Kind, position: UDim2, size: number): Frame
	local tile = Instance.new("Frame")
	tile.Name = "HarborIconTile"
	tile.Position = position
	tile.Size = UDim2.fromOffset(size, size)
	tile.BackgroundColor3 = Color3.fromRGB(32, 61, 71)
	tile.BorderSizePixel = 0
	tile.ZIndex = parent.ZIndex + 1
	tile.Parent = parent
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = tile
	Glyphs.Draw(tile, kind, UDim2.fromOffset(4, 4), size - 8)
	return tile
end

return Glyphs
