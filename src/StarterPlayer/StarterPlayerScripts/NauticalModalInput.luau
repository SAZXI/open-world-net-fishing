--!strict

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Ui = require(script.Parent:WaitForChild("NauticalUi"))

local ModalInput = {}
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local active: GuiObject? = nil
local ownerVersion = 0
local bindings: { [GuiObject]: { close: () -> (), initialFocus: GuiObject? } } = {}
local focusOverrides: { [GuiObject]: GuiObject } = {}

local function addFocusOutline(button: GuiButton)
	if button:FindFirstChild("NauticalFocusOutline") then return end
	local outline = Instance.new("UIStroke")
	outline.Name = "NauticalFocusOutline"
	outline.Color = Ui.Colors.Cream
	outline.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outline.Thickness = 2
	outline.Enabled = GuiService.SelectedObject == button
	outline.Parent = button
	button.SelectionGained:Connect(function() outline.Enabled = true end)
	button.SelectionLost:Connect(function() outline.Enabled = false end)
end

function ModalInput.IsVisible(object: GuiObject): boolean
	local current: Instance? = object
	while current and current ~= playerGui do
		if current:IsA("GuiObject") and not current.Visible then return false end
		if current:IsA("LayerCollector") and not current.Enabled then return false end
		current = current.Parent
	end
	return current == playerGui
end

function ModalInput.CanFocus(object: GuiObject?): boolean
	if not object or not object.Selectable or not ModalInput.IsVisible(object) then return false end
	local current: Instance? = object
	while current and current ~= playerGui do
		if current:GetAttribute("HudOpen") == false then return false end
		current = current.Parent
	end
	return true
end

function ModalInput.GetOwner(): GuiObject?
	return active
end

function ModalInput.Owns(panel: GuiObject): boolean
	return active == panel and ModalInput.IsVisible(panel)
end

function ModalInput.Register(panel: GuiObject, close: () -> (), initialFocus: GuiObject?, focusOutline: boolean?)
	bindings[panel] = { close = close, initialFocus = initialFocus }
	if focusOutline then
		for _, child in panel:GetDescendants() do
			if child:IsA("GuiButton") then addFocusOutline(child) end
		end
		panel.DescendantAdded:Connect(function(child)
			if child:IsA("GuiButton") then addFocusOutline(child) end
		end)
	end
	panel.Destroying:Once(function()
		bindings[panel] = nil
		focusOverrides[panel] = nil
	end)
end

function ModalInput.SetFocusOverride(panel: GuiObject, control: GuiObject?)
	focusOverrides[panel] = control
end

local function initialFocus(panel: GuiObject): GuiObject?
	local binding = bindings[panel]
	return focusOverrides[panel] or (if binding then binding.initialFocus else nil)
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return end
	task.defer(function()
		local owner = active
		if UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad
			or not owner or not ModalInput.Owns(owner) then return end
		local selected = GuiService.SelectedObject
		if selected and selected:IsDescendantOf(owner) and ModalInput.CanFocus(selected) then return end
		local target = initialFocus(owner)
		if ModalInput.CanFocus(target) then GuiService.SelectedObject = target end
	end)
end)

function ModalInput.SetOwner(owner: GuiObject?, closingOpener: GuiObject?, explore: GuiObject)
	if owner == active then return end
	local previous = active
	local restore = previous ~= nil and bindings[previous] ~= nil and not ModalInput.IsVisible(previous)
	active = owner
	ownerVersion += 1
	local version = ownerVersion
	task.defer(function()
		if ownerVersion ~= version or UserInputService.PreferredInput ~= Enum.PreferredInput.Gamepad then return end
		if restore and closingOpener and ModalInput.CanFocus(closingOpener)
			and (not owner or closingOpener:IsDescendantOf(owner)) then
			GuiService.SelectedObject = closingOpener
		elseif owner then
			local target = initialFocus(owner)
			if ModalInput.CanFocus(target) then
				GuiService.SelectedObject = target
			end
		elseif restore then
			GuiService.SelectedObject = if ModalInput.CanFocus(explore) then explore else nil
		end
	end)
end

function ModalInput.CloseActive()
	local owner = active
	local binding = if owner then bindings[owner] else nil
	if owner and binding then
		task.defer(function()
			if ModalInput.Owns(owner) then binding.close() end
		end)
	end
end

-- Legacy shortcuts defer their close as well, so input dispatch cannot fall through
-- to a second panel after the first panel has closed.
function ModalInput.CloseIfActive(panel: GuiObject, close: () -> ())
	if ModalInput.Owns(panel) then
		task.defer(function()
			if ModalInput.Owns(panel) then close() end
		end)
	end
end

return table.freeze(ModalInput)
