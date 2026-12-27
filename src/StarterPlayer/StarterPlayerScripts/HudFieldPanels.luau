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
local HeldFishController = require(script.Parent:WaitForChild("NetCasting"):WaitForChild("HeldFishController"))
local MutationVfx = require(script.Parent:WaitForChild("NetCasting"):WaitForChild("MutationVfx"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Zones = require(Shared:WaitForChild("ZoneMapConfig"))
local Fish = require(Shared:WaitForChild("FishConfig"))
local WorldStatus = require(script.Parent:WaitForChild("World"):WaitForChild("WorldStatusUiController"))
local Harbor = require(script.Parent:WaitForChild("HarborSignal")).Colors
local C = Ui.Colors
local Panels = {}
local bag: Frame? = nil
local map: Frame? = nil
local bagList: ScrollingFrame? = nil
local bagTitle: TextLabel? = nil
local bagSortLabel: TextLabel? = nil
local sortByValue = false
local marker: Frame? = nil
local regionLabel: TextLabel? = nil
local openFleetGuide: (() -> ())? = nil
local lastBagKey = "\0"
local page = 1
local pageLabel: TextLabel? = nil
local pageButtons: { TextButton } = {}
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

local function panelFor(parent: Instance, name: string, title: string, subtitle: string): Frame
	local panel = Instance.new("Frame")
	panel.Name = name
	panel:SetAttribute("HarborSignalStyled", true)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.new(0.92, 0, 1, -16)
	panel.Active = true
	panel.Visible = false
	panel.Parent = parent
	local bounds = Instance.new("UISizeConstraint")
	bounds.MaxSize = Vector2.new(444, 480)
	bounds.Parent = panel
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 11)
	round.Parent = panel
	panel.BackgroundColor3 = Harbor.Panel
	panel.BorderSizePixel = 0
	local edge = Instance.new("UIStroke")
	edge.Color = Harbor.Edge
	edge.Transparency = 0.35
	edge.Parent = panel
	local heading = label(panel, title, UDim2.fromOffset(54, 12), UDim2.new(1, -142, 0, 25), 19)
	heading.FontFace = Ui.Fonts.Strong
	local caption = label(panel, subtitle, UDim2.fromOffset(54, 38), UDim2.new(1, -142, 0, 16), 11)
	caption.TextColor3 = Harbor.Muted
	Glyphs.Tile(panel, if name == "HudBagPanel" then "HarborBag" else "HarborMap", UDim2.fromOffset(13, 14), 29)
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.AnchorPoint = Vector2.new(1, 0)
	close.Position = UDim2.new(1, -13, 0, 9)
	close.Size = UDim2.fromOffset(63, 44)
	close.Text = "Close"
	close.FontFace = Ui.Fonts.Strong
	close.TextSize = 13
	close.TextColor3 = Harbor.Shell
	close.BackgroundColor3 = Harbor.Raised
	close.Parent = panel
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 7)
	corner.Parent = close
	Ui.Button(close)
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

local function band(parent: GuiObject, name: string, status: string, icon: Glyphs.Kind, pos: UDim2, action: (() -> ())?): TextLabel
	local row: GuiObject
	if action then
		local button = Instance.new("TextButton")
		button.Text = ""
		button.Activated:Connect(action)
		Motion.Button(button)
		row = button
	else
		row = Instance.new("Frame")
	end
	row.Name = string.gsub(name, " ", "") .. "Row"
	row.BackgroundColor3 = Harbor.Raised
	row.BorderSizePixel = 0
	row.Position = pos
	row.Size = UDim2.new(1, -26, 0, 44)
	row.Parent = parent
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 7)
	round.Parent = row
	Glyphs.Tile(row, icon, UDim2.fromOffset(7, 10), 24)
	local heading = label(row, name, UDim2.fromOffset(41, 0), UDim2.new(1, -147, 1, 0), 13)
	heading.FontFace = Ui.Fonts.Strong
	local value = label(row, status, UDim2.new(1, -106, 0, 0), UDim2.new(0, 96, 1, 0), 11)
	value.FontFace = Ui.Fonts.Strong
	value.TextXAlignment = Enum.TextXAlignment.Right
	value.TextColor3 = Harbor.Sea
	return value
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
	heading.Text = string.format("%d / %d", #state.fish, state.bagCapacity)
	if bagSortLabel then
		bagSortLabel.Text = if sortByValue then "SORT: VALUE" else "SORT: RECENT"
	end
	local pages = math.max(1, math.ceil(#state.fish / PAGE_SIZE))
	page = math.clamp(page, 1, pages)
	if pageLabel then
		pageLabel.Text = string.format("%d / %d", page, pages)
		pageLabel.Visible = pages > 1
	end
	for _, button in ipairs(pageButtons) do button.Visible = pages > 1 end
	list.Size = UDim2.new(1, -26, 1, if pages > 1 then -236 else -195)
	local heldUid = HeldFishController.GetHeldUid()
	local keys = {}
	for _, fish in ipairs(state.fish) do
		table.insert(keys, fish.uid .. ":" .. tostring(fish.weight) .. ":" .. tostring(fish.value) .. ":" .. table.concat(fish.mutations, ","))
	end
	local key = tostring(sortByValue) .. ":" .. tostring(page) .. ":" .. tostring(heldUid) .. ":" .. table.concat(keys, "|")
	if key == lastBagKey then return end
	lastBagKey = key
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("GuiObject") then child:Destroy() end
	end
	if #state.fish == 0 then
		label(list, "Your bag is empty. Cast a net to catch fish.", UDim2.fromOffset(8, 8), UDim2.new(1, -16, 0, 44), 14)
		return
	end
	-- Sort an index view only; the replicated inventory remains untouched.
	local order: { number } = {}
	for index = #state.fish, 1, -1 do table.insert(order, index) end
	if sortByValue then
		table.sort(order, function(a, b)
			local valueA, valueB = state.fish[a].value, state.fish[b].value
			return if valueA == valueB then a > b else valueA > valueB
		end)
	end
	for index = (page - 1) * PAGE_SIZE + 1, math.min(page * PAGE_SIZE, #order) do
		local fish = state.fish[order[index]]
		local spec = Fish.Get(fish.fishId)
		local isHolding = heldUid ~= nil and heldUid == fish.uid
		local row = Instance.new("TextButton")
		row.Name = "FishRow"
		row.Text = ""
		row.AutoButtonColor = true
		row.LayoutOrder = index
		row.Size = UDim2.new(1, -8, 0, 52)
		row.BackgroundColor3 = if isHolding then Color3.fromRGB(48, 56, 44) else Harbor.Raised
		row.BorderSizePixel = 0
		row.Parent = list
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 9)
		corner.Parent = row
		if isHolding then
			local holdStroke = Instance.new("UIStroke")
			holdStroke.Color = Harbor.Gold
			holdStroke.Thickness = 1.4
			holdStroke.Transparency = 0.2
			holdStroke.Parent = row
		end
		Motion.Button(row)
		row.Activated:Connect(function()
			if HeldFishController.GetHeldUid() == fish.uid then
				HeldFishController.Stow()
			else
				HeldFishController.HoldFish(fish)
				if bag then
					Motion.SetOpen(bag, false)
				end
			end
		end)
		local left = if #fish.mutations > 0 then 53 else 41
		local tint = if fish.mutations[1] then MutationVfx.Color(fish.mutations[1]) else nil
		if tint then
			FishInventoryPreview.Mount(row, fish.fishId, fish.mutations, UDim2.fromOffset(5, 6), UDim2.fromOffset(43, 40))
		else
			Glyphs.Tile(row, "HarborBook", UDim2.fromOffset(7, 14), 24)
		end
		local name = if spec then spec.DisplayName else fish.fishId
		if #fish.mutations > 0 then name = table.concat(fish.mutations, " ") .. " " .. name end
		local title = label(row, name, UDim2.fromOffset(left, 4), UDim2.new(1, -left - 98, 0, 22), 14)
		if tint then title.TextColor3 = tint end
		local sizePrefix = if fish.sizeTier and fish.sizeTier ~= "Normal" then (fish.sizeTier .. " · ") else ""
		local detail = label(row, string.format("%s%.1f kg", sizePrefix, fish.weight),
			UDim2.fromOffset(left, 26), UDim2.new(1, -left - 98, 0, 18), 11)
		detail.TextColor3 = C.Muted
		local value = label(row, string.format("%d C", fish.value), UDim2.new(1, -90, 0, 5), UDim2.new(0, 80, 0, 18), 11)
		value.TextXAlignment = Enum.TextXAlignment.Right
		value.TextColor3 = Harbor.Sea
		local holdBadge = label(row, if isHolding then "HOLDING" else "TAP TO HOLD", UDim2.new(1, -94, 0, 26), UDim2.new(0, 84, 0, 18), 10)
		holdBadge.FontFace = Ui.Fonts.Strong
		holdBadge.TextXAlignment = Enum.TextXAlignment.Right
		holdBadge.TextColor3 = if isHolding then Harbor.Gold else Harbor.Muted
	end
end

function Panels.OpenBag(parent: Instance)
	if not bag then
		bag = panelFor(parent, "HudBagPanel", "Fish Bag", "Capacity and recent catches")
		bagTitle = band(bag, "Bag space", "", "HarborBag", UDim2.fromOffset(13, 62), nil)
		band(bag, "Sunny Market", "SELL AT COUNTER", "Shop", UDim2.new(0, 13, 1, -51), nil)
		bagSortLabel = band(bag, "Recent catches", "SORT: RECENT", "HarborBook", UDim2.fromOffset(13, 114), function()
			sortByValue = not sortByValue
			page = 1
			if bagList then bagList.CanvasPosition = Vector2.zero end
			refreshBag()
		end)
		local list = Instance.new("ScrollingFrame")
		list.BackgroundTransparency = 1
		list.BorderSizePixel = 0
		list.Position = UDim2.fromOffset(13, 164)
		list.Size = UDim2.new(1, -26, 1, -236)
		list.CanvasSize = UDim2.new()
		list.AutomaticCanvasSize = Enum.AutomaticSize.Y
		list.ScrollBarThickness = 4
		list.Parent = bag
		bagList = list
		local layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 6)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = list
		pageLabel = label(bag, "", UDim2.new(0.5, -36, 1, -99), UDim2.fromOffset(72, 44), 13)
		pageLabel.TextXAlignment = Enum.TextXAlignment.Center
		for _, direction in { -1, 1 } do
			local button = Instance.new("TextButton")
			button.AnchorPoint = Vector2.new(0.5, 1)
			button.Position = UDim2.new(0.5, direction * 62, 1, -55)
			button.Size = UDim2.fromOffset(44, 44)
			button.BackgroundColor3 = C.Deep
			button.TextColor3 = C.Cream
			button.Text = if direction < 0 then "‹" else "›"
			button.TextSize = 22
			button.Parent = bag
			table.insert(pageButtons, button)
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
		HeldFishController.Subscribe(function()
			if bag and bag.Visible then
				refreshBag()
			end
		end)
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
	if regionLabel then
		local zone = if marker.Visible and root and root:IsA("BasePart")
			then Zones.GetZoneSpec(Zones.GetZoneAtPosition(root.Position.X, root.Position.Z)) else nil
		regionLabel.Text = if zone then string.upper(zone.DisplayName) else "REGION CHART"
	end
	if root and root:IsA("BasePart") then
		local p = mapPoint(root.Position.X, root.Position.Z)
		marker.Position = UDim2.fromScale(math.clamp(p.X, 0, 1), math.clamp(p.Y, 0, 1))
	end
end

function Panels.OpenMap(parent: Instance, fleetGuide: (() -> ())?)
	openFleetGuide = fleetGuide
	if not map then
		local panel = panelFor(parent, "HudMapPanel", "Map & Explore", "Find destinations around Horizon")
		map = panel
		regionLabel = band(panel, "World map", "REGION CHART", "HarborMap", UDim2.fromOffset(13, 62), nil)
		band(panel, "World status", "WEATHER / TIDE", "TideSignal", UDim2.new(0, 13, 1, -51), function()
			Motion.SetOpen(panel, false)
			WorldStatus.OpenPopover()
		end)
		if fleetGuide then
			band(panel, "Boats", "FLEET GUIDE", "Boat", UDim2.new(0, 13, 1, -102), function()
				local launch = openFleetGuide
				if launch then
					Motion.SetOpen(panel, false)
					launch()
				end
			end)
		end
		local footer = if fleetGuide then 102 else 51
		local holder = Instance.new("Frame")
		holder.BackgroundTransparency = 1
		holder.Position = UDim2.fromOffset(13, 112)
		holder.Size = UDim2.new(1, -26, 1, -(136 + footer))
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
		local legend = label(map, "●  Your position", UDim2.new(0, 16, 1, -(footer + 22)), UDim2.new(1, -32, 0, 20), 12)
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
