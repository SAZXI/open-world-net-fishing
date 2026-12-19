--!strict
-- Read-only field views for the navigation shortcuts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("NauticalUi"))
local Motion = require(script.Parent:WaitForChild("HudMotion"))
local Glyphs = require(script.Parent:WaitForChild("HudGlyphs"))
local State = require(script.Parent:WaitForChild("Economy"):WaitForChild("EconomyStateStore"))
local FishInventoryPreview = require(script.Parent:WaitForChild("Economy"):WaitForChild("FishInventoryPreview"))
local MutationVfx = require(script.Parent:WaitForChild("NetCasting"):WaitForChild("MutationVfx"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("ZoneMapConfig"))
local Fish = require(Shared:WaitForChild("FishConfig"))
local C = Ui.Colors
local Panels = {}
local bag: Frame? = nil
local map: Frame? = nil
local bagList: ScrollingFrame? = nil
local bagTitle: TextLabel? = nil
local marker: Frame? = nil
local lastBagKey = "\0"
local page = 1
local pageLabel: TextLabel? = nil
local PAGE_SIZE = 60

local function label(parent: GuiObject, text: string, pos: UDim2, size: UDim2, fontSize: number): TextLabel
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Position = pos
	item.Size = size
	item.FontFace = Ui.Fonts.Text
	item.TextSize = fontSize
	item.TextColor3 = C.Cream
	item.TextXAlignment = Enum.TextXAlignment.Left
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.Text = text
	item.Parent = parent
	return item
end

local function panelFor(parent: Instance, name: string, title: string): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.88, 0.82)
	panel.Active = true
	panel.Visible = false
	panel.Parent = parent
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(420, 480)
	bounds.Parent = panel
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 16)
	round.Parent = panel
	Ui.Surface(panel, true)
	local heading = label(panel, title, UDim2.fromOffset(16, 5), UDim2.new(1, -70, 0, 44), 22)
	heading.FontFace = Ui.Fonts.Display
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -8, 0, 5)
	close.Size = UDim2.fromOffset(42, 42)
	close.Text = ""
	close.BackgroundColor3 = C.Deep
	close.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = close
	Ui.Button(close)
	Glyphs.Draw(close, "Close", UDim2.fromOffset(10, 10), 22)
	Motion.Button(close)
	close.Activated:Connect(function() Motion.SetOpen(panel, false) end)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
			local toggle = parent:FindFirstChild("ExploreToggle")
			if toggle and toggle:IsA("GuiObject") then GuiService.SelectedObject = toggle end
		end
	end)
	return panel
end

local function focusClose(panel: Frame)
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return end
	local close = panel:FindFirstChild("Close")
	if close and close:IsA("GuiObject") then GuiService.SelectedObject = close end
end

local function refreshBag()
	local list, heading = bagList, bagTitle
	if not list or not heading then return end
	local state = State.GetState()
	heading.Text = string.format("%d / %d fish", #state.fish, state.bagCapacity)
	local pages = math.max(1, math.ceil(#state.fish / PAGE_SIZE))
	page = math.clamp(page, 1, pages)
	if pageLabel then pageLabel.Text = string.format("%d / %d", page, pages) end
	local keys = {}
	for _, fish in ipairs(state.fish) do
		table.insert(keys, fish.uid .. ":" .. tostring(fish.weight) .. ":" .. tostring(fish.value) .. ":" .. table.concat(fish.mutations, ","))
	end
	local key = tostring(page) .. ":" .. table.concat(keys, "|")
	if key == lastBagKey then return end
	lastBagKey = key
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	if #state.fish == 0 then
		label(list, "Your bag is empty. Cast a net to catch fish.", UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 44), 14)
		return
	end
	for index = (page - 1) * PAGE_SIZE + 1, math.min(page * PAGE_SIZE, #state.fish) do
		local fish = state.fish[index]
		local spec = Fish.Get(fish.fishId)
		local row = Instance.new("Frame")
		row.Name = "FishRow"
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -8, 0, 48)
		row.BackgroundColor3 = C.Deep
		row.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 9)
		corner.Parent = row
		local left = if #fish.mutations > 0 then 58 else 10
		local tint = if fish.mutations[1] then MutationVfx.Color(fish.mutations[1]) else nil
		if tint then
			FishInventoryPreview.Mount(row, fish.fishId, fish.mutations, UDim2.fromOffset(5, 4), UDim2.fromOffset(43, 40))
		end
		local name = if spec then spec.DisplayName else fish.fishId
		if #fish.mutations > 0 then name = table.concat(fish.mutations, " ") .. " " .. name end
		local title = label(row, name, UDim2.fromOffset(left, 2), UDim2.new(1, -left - 10, 0, 23), 15)
		if tint then title.TextColor3 = tint end
		local detail = label(row, string.format("%.1f kg · %d C", fish.weight, fish.value),
			UDim2.fromOffset(left, 24), UDim2.new(1, -left - 10, 0, 19), 12)
		detail.TextColor3 = C.Muted
	end
end

function Panels.OpenBag(parent: Instance)
	if not bag then
		bag = panelFor(parent, "HudBagPanel", "Fish Bag")
		bagTitle = label(bag, "", UDim2.fromOffset(16, 48), UDim2.new(1, -32, 0, 26), 14)
		bagTitle.TextColor3 = C.Sea
		local list = Instance.new("ScrollingFrame")
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Position = UDim2.fromOffset(14, 80)
		list.Size = UDim2.new(1, -28, 1, -142)
		list.CanvasSize = UDim2.new()
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.ScrollBarThickness = 4
		list.Parent = bag
		bagList = list
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = list
		pageLabel = label(bag, "", UDim2.new(0.5, -36, 1, -42), UDim2.fromOffset(72, 34), 13)
		pageLabel.TextXAlignment = Enum.TextXAlignment.Center
		for _, direction in { -1, 1 } do
			local button = Instance.new("TextButton")
			button.AnchorPoint = Vector2.new(0.5, 1)
			button.Position = UDim2.new(0.5, direction * 62, 1, -8)
			button.Size = UDim2.fromOffset(40, 34)
			button.BackgroundColor3 = C.Deep
			button.TextColor3 = C.Cream
			button.Text = if direction < 0 then "‹" else "›"
			button.TextSize = 22
			button.Parent = bag
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0, 8)
			corner.Parent = button
			Motion.Button(button)
			button.Activated:Connect(function()
				page += direction
				list.CanvasPosition = Vector2.zero
				refreshBag()
			end)
		end
	end
	refreshBag()
	Motion.SetOpen(bag, true)
	focusClose(bag)
end

local function mapPoint(x: number, z: number): Vector2
	return Vector2.new((x - Zones.WORLD_MIN_X) / (Zones.WORLD_MAX_X - Zones.WORLD_MIN_X),
		(z - Zones.WORLD_MIN_Z) / (Zones.WORLD_MAX_Z - Zones.WORLD_MIN_Z))
end

local function updateMarker()
	if not marker or not map or not map.Visible then return end
	local character = Players.LocalPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	marker.Visible = root ~= nil and root:IsA("BasePart") and Zones.IsWithinWorldBounds(root.Position.X, root.Position.Z)
	if root and root:IsA("BasePart") then
		local p = mapPoint(root.Position.X, root.Position.Z)
		marker.Position = UDim2.fromScale(math.clamp(p.X, 0, 1), math.clamp(p.Y, 0, 1))
	end
end

function Panels.OpenMap(parent: Instance)
	if not map then
		map = panelFor(parent, "HudMapPanel", "World Map")
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Position = UDim2.fromOffset(14, 56)
		holder.Size = UDim2.new(1, -28, 1, -88)
		holder.Parent = map
		local chart = Instance.new("Frame")
		chart.AnchorPoint = Vector2.new(0.5, 0.5)
		chart.Position = UDim2.fromScale(0.5, 0.5)
		chart.Size = UDim2.fromScale(1, 1)
		chart.BackgroundColor3 = C.Deep
		chart.ClipsDescendants = true
		chart.Parent = holder
		local ratio = Instance.new("UIAspectRatioConstraint")
		ratio.AspectRatio = (Zones.WORLD_MAX_X - Zones.WORLD_MIN_X) / (Zones.WORLD_MAX_Z - Zones.WORLD_MIN_Z)
		ratio.AspectType = Enum.AspectType.FitWithinMaxSize
		ratio.Parent = chart
		local function drawLines()
			local dimensions = chart.AbsoluteSize
			if dimensions.X < 1 or dimensions.Y < 1 then return end
			for _, child in ipairs(chart:GetChildren()) do
				if child.Name == "Boundary" then child:Destroy() end
			end
			for _, seam in ipairs(Zones.GetSeamPolylines()) do
				for i = 2, #seam.Points do
					local a, b = seam.Points[i - 1], seam.Points[i]
					local p, q = mapPoint(a.X, a.Z) * dimensions, mapPoint(b.X, b.Z) * dimensions
					local delta = q - p
					local line = Instance.new("Frame")
					line.Name = "Boundary"
					line.AnchorPoint = Vector2.new(0.5, 0.5)
					line.Position = UDim2.fromOffset((p.X + q.X) / 2, (p.Y + q.Y) / 2)
					line.Size = UDim2.fromOffset(delta.Magnitude + 1, 1)
					line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
					line.BackgroundColor3 = C.Brass
					line.BorderSizePixel = 0
					line.Parent = chart
				end
			end
		end
		chart:GetPropertyChangedSignal("AbsoluteSize"):Connect(drawLines)
		drawLines()
		for _, zone in ipairs(Zones.ORDERED_ZONES) do
			local p = mapPoint(zone.AnchorPos.X, zone.AnchorPos.Z)
			local name = label(chart, zone.DisplayName, UDim2.fromScale(p.X, p.Y), UDim2.fromOffset(94, 17), 10)
			name.AnchorPoint = Vector2.new(0.5, 0.5)
			name.TextXAlignment = Enum.TextXAlignment.Center
		end
		marker = Instance.new("Frame")
		marker.Name = "PlayerPosition"
		marker.AnchorPoint = Vector2.new(0.5, 0.5)
		marker.Size = UDim2.fromOffset(10, 10)
		marker.BackgroundColor3 = C.Sea
		marker.ZIndex = 5
		marker.Parent = chart
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = marker
		local legend = label(map, "●  Your position", UDim2.new(0, 16, 1, -29), UDim2.new(1, -32, 0, 20), 12)
		legend.TextColor3 = C.Sea
		task.spawn(function()
			while chart.Parent do
				updateMarker()
				task.wait(0.5)
			end
		end)
	end
	Motion.SetOpen(map, true)
	focusClose(map)
	updateMarker()
end

State.Subscribe(function()
	if bag and bag.Visible then refreshBag() end
end)

function Panels.Close(): boolean
	if bag and bag.Visible then Motion.SetOpen(bag, false); return true end
	if map and map.Visible then Motion.SetOpen(map, false); return true end
	return false
end

return Panels
