--!strict
-- Visual-only skin. Color and interaction state remain owned by the UI controller.
local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Motion = require(script.Parent.Parent:WaitForChild("HudMotion"))

local Harbor = require(script.Parent.Parent:WaitForChild("HarborSignal")).Colors
local ShopTheme = {}
ShopTheme.ButtonFaceName = "FishnettShopButtonFace"
ShopTheme.Tags = table.freeze({
	Panel = "FishnettShopPanel",
	Wallet = "FishnettShopWallet",
	Button = "FishnettShopButton",
})
ShopTheme.Colors = table.freeze({
	Ink = Harbor.Shell,
	Muted = Harbor.Muted,
	Panel = Harbor.Panel,
	Wallet = Harbor.Panel,
	Card = Harbor.Raised,
	Edge = Harbor.Edge,
	Quiet = Color3.fromRGB(45, 65, 77),
	Disabled = Color3.fromRGB(58, 68, 79),
	Teal = Color3.fromRGB(21, 108, 112),
	Gold = Harbor.Gold,
	GoldAction = Color3.fromRGB(140, 89, 27),
	Green = Color3.fromRGB(35, 113, 82),
})

type Control = {
	refresh: () -> (),
	clear: () -> (),
	release: (InputObject) -> (),
	gamepad: (InputObject) -> (),
}
local controls = {} :: { [GuiButton]: Control }
local configureByTag: { [string]: (Instance) -> (() -> ())? } = {}

local function gloss(gui: GuiObject, stronger: boolean): UIGradient
	local gradient = Instance.new("UIGradient")
	gradient.Name = "FishnettShopGloss"
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.28, Color3.new(0.995, 0.995, 0.995)),
		ColorSequenceKeypoint.new(0.43, Color3.new(0.95, 0.96, 0.97)),
		ColorSequenceKeypoint.new(1, if stronger then Color3.new(0.81, 0.86, 0.88) else Color3.new(0.89, 0.92, 0.93)),
	})
	gradient.Parent = gui
	return gradient
end

local function surface(instance: Instance): (() -> ())?
	if not instance:IsA("GuiObject") or instance:FindFirstChildOfClass("UIGradient") then return nil end
	local gradient = gloss(instance, true)
	return function() gradient:Destroy() end
end
configureByTag[ShopTheme.Tags.Panel] = surface
configureByTag[ShopTheme.Tags.Wallet] = surface

configureByTag[ShopTheme.Tags.Button] = function(instance: Instance): (() -> ())?
	if not instance:IsA("GuiButton") then return nil end
	local button = instance
	local oldAutoButtonColor = button.AutoButtonColor
	-- The Figma card can be smaller than its accessible hit area. Animate
	-- the visible face, not the invisible GuiButton behind it.
	local child = button:FindFirstChild(ShopTheme.ButtonFaceName)
	local face = if child and child:IsA("GuiObject") then child else button
	local gradient = face:FindFirstChildOfClass("UIGradient")
	local customGradient = gradient == nil
	if not gradient then
		gradient = gloss(face, false)
	end
	local activeGradient = gradient :: UIGradient
	local restingOffset = activeGradient.Offset
	if customGradient then button.AutoButtonColor = false end
	local hovered = false
	local press: InputObject? = nil
	local tween: Tween? = nil
	local connections: { RBXScriptConnection } = {}
	local function refresh()
		if tween then tween:Cancel(); tween = nil end
		local enabled = button.Active and button.Interactable and button.Visible
		if not customGradient then return end -- Do not override custom decoration.
		activeGradient.Enabled = enabled
		local isHot = enabled and (hovered or GuiService.SelectedObject == button)
		local y = if enabled and press then -0.20 elseif isHot then 0.20 else 0
		local offset = Vector2.new(restingOffset.X, restingOffset.Y + y)
		if not enabled or Motion.IsReduced() then
			activeGradient.Offset = restingOffset
			return
		end
		tween = TweenService:Create(activeGradient, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Offset = offset,
		})
		tween:Play()
	end
	local function reset()
		press = nil
		hovered = false
		refresh()
	end
	table.insert(connections, button.MouseEnter:Connect(function() hovered = true; refresh() end))
	table.insert(connections, button.MouseLeave:Connect(reset))
	table.insert(connections, button.SelectionGained:Connect(refresh))
	table.insert(connections, button.SelectionLost:Connect(reset))
	table.insert(connections, button.InputBegan:Connect(function(input: InputObject)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			press = input
			refresh()
		end
	end))
	table.insert(connections, button:GetPropertyChangedSignal("Active"):Connect(reset))
	table.insert(connections, button:GetPropertyChangedSignal("Interactable"):Connect(reset))
	table.insert(connections, button:GetPropertyChangedSignal("Visible"):Connect(reset))

	-- Shared input listeners route only to the focused or currently pressed button.
	local function endPress(input: InputObject)
		if press == input then press = nil; refresh() end
	end
	local function beginFocusedPress(input: InputObject)
		press = input
		refresh()
	end
	controls[button] = { refresh = refresh, clear = reset, release = endPress, gamepad = beginFocusedPress }
	refresh()
	return function()
		controls[button] = nil
		for _, connection in connections do connection:Disconnect() end
		if tween then tween:Cancel() end
		if customGradient then activeGradient:Destroy() end
		if customGradient then button.AutoButtonColor = oldAutoButtonColor end
	end
end

local started = false

function ShopTheme.Start(playerGui: PlayerGui)
	if started then return end
	started = true
	for tag, configure in configureByTag do
		local tracked: { [Instance]: { cleanup: () -> (), destroying: RBXScriptConnection } } = {}
		local function remove(instance: Instance)
			local entry = tracked[instance]
			if not entry then return end
			tracked[instance] = nil
			entry.destroying:Disconnect()
			entry.cleanup()
		end
		local function add(instance: Instance)
			if tracked[instance] or not instance:IsDescendantOf(playerGui) then return end
			local cleanup = configure(instance)
			if not cleanup then return end
			tracked[instance] = {
				cleanup = cleanup,
				destroying = instance.Destroying:Connect(function() remove(instance) end),
			}
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(add)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(remove)
		-- A tagged StarterGui or out-of-tree template may enter PlayerGui without a new tag.
		playerGui.DescendantAdded:Connect(function(instance)
			if CollectionService:HasTag(instance, tag) then add(instance) end
		end)
		playerGui.DescendantRemoving:Connect(remove)
		for _, instance in CollectionService:GetTagged(tag) do add(instance) end
	end
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			or input.KeyCode == Enum.KeyCode.ButtonA or input.KeyCode == Enum.KeyCode.Return
			or input.KeyCode == Enum.KeyCode.KeypadEnter or input.KeyCode == Enum.KeyCode.Space then
			for _, control in controls do control.release(input) end
		end
	end)
	UserInputService.InputBegan:Connect(function(input)
		local key = input.KeyCode
		if key ~= Enum.KeyCode.ButtonA and key ~= Enum.KeyCode.Return
			and key ~= Enum.KeyCode.KeypadEnter and key ~= Enum.KeyCode.Space then return end
		local selected = GuiService.SelectedObject
		if selected and selected:IsA("GuiButton") then
			local control = controls[selected]
			if control then control.gamepad(input) end
		end
	end)
	local function refreshMotion()
		for _, control in controls do control.refresh() end
	end
	GuiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refreshMotion)
	Players.LocalPlayer:GetAttributeChangedSignal("NauticalReducedMotion"):Connect(refreshMotion)
	UserInputService.WindowFocusReleased:Connect(function()
		for _, control in controls do control.clear() end
	end)
end

function ShopTheme.Tag(instance: Instance, tag: string)
	CollectionService:AddTag(instance, tag)
end

function ShopTheme.WatchButtons(panel: GuiObject)
	local function tagButton(instance: Instance)
		if not instance:IsA("GuiButton") then return end
		-- Constructors usually parent the hit target before they build its face.
		task.defer(function()
			if instance:IsDescendantOf(panel) then ShopTheme.Tag(instance, ShopTheme.Tags.Button) end
		end)
	end
	panel.DescendantAdded:Connect(tagButton)
	panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if panel.Visible then return end
		for button, control in controls do
			if button:IsDescendantOf(panel) then control.clear() end
		end
	end)
	for _, instance in panel:GetDescendants() do tagButton(instance) end
end

return ShopTheme
