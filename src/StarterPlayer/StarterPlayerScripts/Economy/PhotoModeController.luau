--!strict
--[[
	Client-side Photo Mode controller (D5).
	Toggles via [P] or bottom-right Photo pill:
	- Safely snapshots & hides other PlayerGui ScreenGuis + standard CoreGui bars
	- Adjusts Camera.FieldOfView (50°–85°) and allows [H] UI-free screenshots
	- Restores everything cleanly on [P], [Esc], Exit, or CharacterRemoving
]]

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local MIN_FOV = 50
local MAX_FOV = 85
local FOV_STEP = 5
local DEFAULT_FOV = 70

local CORE_GUI_TYPES: { Enum.CoreGuiType } = {
	Enum.CoreGuiType.PlayerList,
	Enum.CoreGuiType.Backpack,
	Enum.CoreGuiType.Chat,
	Enum.CoreGuiType.EmotesMenu,
}

local PhotoModeController = {}

local localPlayer = Players.LocalPlayer
local isActive = false
local isBarHidden = false

local photoGui: ScreenGui
local photoPill: TextButton
local controlBar: Frame
local fovLabel: TextLabel
local hideBarBtn: TextButton

local savedGuiEnabled: { [ScreenGui]: boolean } = {}
local savedCoreGui: { [Enum.CoreGuiType]: boolean } = {}
local savedFov: number = DEFAULT_FOV
local childAddedConn: RBXScriptConnection? = nil

local function isTouchOnlyDevice(): boolean
	return UserInputService.PreferredInput == Enum.PreferredInput.Touch
		or (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
end

local function createCorner(parent: Instance, radius: UDim)
	local c = Instance.new("UICorner")
	c.CornerRadius = radius
	c.Parent = parent
end

local function createStroke(parent: Instance, color: Color3?)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(115, 145, 178)
	s.Transparency = 0.45
	s.Thickness = 1
	s.Parent = parent
end

local function updateFovLabel()
	local camera = workspace.CurrentCamera
	local fov = if camera then math.floor(camera.FieldOfView + 0.5) else DEFAULT_FOV
	if fovLabel then
		fovLabel.Text = string.format("FOV %d°", fov)
	end
end

local function setCameraFov(newFov: number)
	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = math.clamp(newFov, MIN_FOV, MAX_FOV)
	end
	updateFovLabel()
end

local function disconnectChildAdded()
	if childAddedConn then
		childAddedConn:Disconnect()
		childAddedConn = nil
	end
end

local function exitPhotoMode()
	if not isActive then
		return
	end
	isActive = false
	isBarHidden = false
	localPlayer:SetAttribute("PhotoModeActive", false)
	disconnectChildAdded()

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	for gui, wasEnabled in pairs(savedGuiEnabled) do
		if gui ~= photoGui and gui.Parent == playerGui then
			gui.Enabled = wasEnabled
		end
	end
	table.clear(savedGuiEnabled)

	for _, coreType in ipairs(CORE_GUI_TYPES) do
		local wasEnabled = savedCoreGui[coreType]
		if wasEnabled ~= nil then
			pcall(function()
				StarterGui:SetCoreGuiEnabled(coreType, wasEnabled)
			end)
		end
	end
	table.clear(savedCoreGui)

	local camera = workspace.CurrentCamera
	if camera then
		camera.FieldOfView = savedFov
	end

	if photoPill then
		photoPill.Visible = true
	end
	if controlBar then
		controlBar.Visible = false
	end
end

local function enterPhotoMode()
	if isActive then
		return
	end
	isActive = true
	isBarHidden = false
	localPlayer:SetAttribute("PhotoModeActive", true)

	-- Zero-penalty safe cancel if player opens Photo Mode during an active cast
	local remotesRoot = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
	local netFolder = remotesRoot and remotesRoot:FindFirstChild("NetCasting")
	local cancelRemote = netFolder and netFolder:FindFirstChild("RequestCancelCast")
	if cancelRemote and cancelRemote:IsA("RemoteEvent") then
		cancelRemote:FireServer({ reason = "PhotoMode" })
	end

	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	table.clear(savedGuiEnabled)
	if playerGui then
		for _, child in ipairs(playerGui:GetChildren()) do
			if child:IsA("ScreenGui") and child ~= photoGui then
				savedGuiEnabled[child] = child.Enabled
				child.Enabled = false
			end
		end
		disconnectChildAdded()
		childAddedConn = playerGui.ChildAdded:Connect(function(child: Instance)
			if isActive and child:IsA("ScreenGui") and child ~= photoGui then
				if savedGuiEnabled[child] == nil then
					savedGuiEnabled[child] = child.Enabled
				end
				child.Enabled = false
			end
		end)
	end

	table.clear(savedCoreGui)
	for _, coreType in ipairs(CORE_GUI_TYPES) do
		local ok, enabled = pcall(function()
			return StarterGui:GetCoreGuiEnabled(coreType)
		end)
		savedCoreGui[coreType] = if ok and typeof(enabled) == "boolean" then enabled else true
		pcall(function()
			StarterGui:SetCoreGuiEnabled(coreType, false)
		end)
	end

	local camera = workspace.CurrentCamera
	savedFov = if camera then camera.FieldOfView else DEFAULT_FOV
	updateFovLabel()

	if photoPill then
		photoPill.Visible = false
	end
	if controlBar then
		controlBar.Visible = true
	end
	if hideBarBtn then
		hideBarBtn.Text = if isTouchOnlyDevice() then "Hide Bar" else "Hide Bar [H]"
	end
end

local function toggleBarHidden()
	if not isActive or not controlBar then
		return
	end
	isBarHidden = not isBarHidden
	controlBar.Visible = not isBarHidden
end

local function buildUi()
	local playerGui = localPlayer:WaitForChild("PlayerGui")

	photoGui = Instance.new("ScreenGui")
	photoGui.Name = "PhotoModeHUD"
	photoGui.DisplayOrder = 40
	photoGui.ResetOnSpawn = false
	photoGui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	photoGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	photoGui.Parent = playerGui

	-- Bottom-right frosted pill positioned cleanly left of CosmeticShopHUD.ShopPill
	photoPill = Instance.new("TextButton")
	photoPill.Name = "PhotoPill"
	photoPill.AnchorPoint = Vector2.new(1, 1)
	photoPill.Position = UDim2.new(1, -122, 1, -18)
	photoPill.Size = UDim2.fromOffset(88, 44)
	photoPill.BackgroundColor3 = Color3.fromRGB(18, 24, 34)
	photoPill.BackgroundTransparency = 0.18
	photoPill.Font = Enum.Font.GothamBold
	photoPill.TextSize = 12
	photoPill.TextColor3 = Color3.fromRGB(224, 238, 255)
	photoPill.Text = if isTouchOnlyDevice() then "Photo" else "Photo [P]"
	photoPill.AutoButtonColor = true
	photoPill.Parent = photoGui
	createCorner(photoPill, UDim.new(0, 12))
	createStroke(photoPill)
	photoPill.MouseButton1Click:Connect(enterPhotoMode)

	controlBar = Instance.new("Frame")
	controlBar.Name = "PhotoControlBar"
	controlBar.AnchorPoint = Vector2.new(0.5, 1)
	controlBar.Position = UDim2.new(0.5, 0, 1, -18)
	controlBar.Size = UDim2.new(1, -24, 0, 54)
	local barBounds = Instance.new("UISizeConstraint")
	barBounds.MaxSize = Vector2.new(420, 54)
	barBounds.Parent = controlBar
	controlBar.BackgroundColor3 = Color3.fromRGB(16, 22, 32)
	controlBar.BackgroundTransparency = 0.2
	controlBar.Visible = false
	controlBar.Parent = photoGui
	createCorner(controlBar, UDim.new(0, 12))
	createStroke(controlBar)

	local layout = Instance.new("UIListLayout")
	layout.FillDirection = Enum.FillDirection.Horizontal
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.VerticalAlignment = Enum.VerticalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.Parent = controlBar

	local function makeBarBtn(name: string, text: string, width: number, bg: Color3): TextButton
		local btn = Instance.new("TextButton")
		btn.Name = name
		btn.Size = UDim2.new(width / 358, -4, 0, 44)
		local touchBounds = Instance.new("UISizeConstraint")
		touchBounds.MinSize = Vector2.new(44, 44)
		touchBounds.Parent = btn
		btn.BackgroundColor3 = bg
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = Color3.fromRGB(238, 244, 255)
		btn.Text = text
		btn.AutoButtonColor = true
		btn.Parent = controlBar
		createCorner(btn, UDim.new(0, 8))
		return btn
	end

	local fovMinus = makeBarBtn("FovMinus", "FOV -", 56, Color3.fromRGB(34, 46, 62))
	fovMinus.MouseButton1Click:Connect(function()
		local cam = workspace.CurrentCamera
		setCameraFov((if cam then cam.FieldOfView else DEFAULT_FOV) - FOV_STEP)
	end)

	local fovReset = makeBarBtn("FovReset", "FOV 70°", 74, Color3.fromRGB(34, 46, 62))
	fovLabel = fovReset
	fovReset.MouseButton1Click:Connect(function()
		setCameraFov(savedFov)
	end)

	local fovPlus = makeBarBtn("FovPlus", "FOV +", 56, Color3.fromRGB(34, 46, 62))
	fovPlus.MouseButton1Click:Connect(function()
		local cam = workspace.CurrentCamera
		setCameraFov((if cam then cam.FieldOfView else DEFAULT_FOV) + FOV_STEP)
	end)

	hideBarBtn = makeBarBtn("HideBarBtn", if isTouchOnlyDevice() then "Hide Bar" else "Hide Bar [H]", 96, Color3.fromRGB(46, 62, 84))
	hideBarBtn.MouseButton1Click:Connect(toggleBarHidden)

	local exitBtn = makeBarBtn("ExitPhotoBtn", if isTouchOnlyDevice() then "Exit" else "Exit [P]", 76, Color3.fromRGB(168, 68, 72))
	exitBtn.MouseButton1Click:Connect(exitPhotoMode)
end

function PhotoModeController.Enter()
	enterPhotoMode()
end

function PhotoModeController.Init()
	localPlayer:SetAttribute("PhotoModeActive", false)
	buildUi()

	localPlayer.CharacterRemoving:Connect(function()
		exitPhotoMode()
	end)

	UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessedEvent: boolean)
		if UserInputService:GetFocusedTextBox() ~= nil then
			return
		end

		if input.KeyCode == Enum.KeyCode.P then
			if gameProcessedEvent and not isActive then
				return
			end
			if isActive then
				exitPhotoMode()
			else
				enterPhotoMode()
			end
		elseif isActive and input.KeyCode == Enum.KeyCode.H then
			toggleBarHidden()
		elseif isActive and input.KeyCode == Enum.KeyCode.Escape then
			exitPhotoMode()
		elseif isActive and isBarHidden and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			toggleBarHidden()
		end
	end)
end

return PhotoModeController
