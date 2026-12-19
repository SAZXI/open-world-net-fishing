--!strict
--[[
	Lightweight responsive viewport scaler for all game ScreenGuis.
	- Keeps Scale = 1.0 on desktop viewports (>= 1020x600).
	- Automatically scales down proportionally on phone/small-tablet viewports
	  so top/bottom HUD pills never overlap and modals fit cleanly inside the viewport.
]]

local Players = game:GetService("Players")

local TARGET_WIDTH = 1020
local TARGET_HEIGHT = 600
local MIN_SCALE = 0.55
local SCALE_NAME = "ResponsiveViewportScale"

local MANAGED_GUI_NAMES: { [string]: boolean } = {
	-- Fishing controls reflow at native touch sizes in NetHudController.
	EconomyHUD = true,
	-- Fish Book reflows its own modal at native touch sizes.
	LicenseHUD = true,
	DailyTasksHUD = true,
	NpcQuestHUD = true,
	-- Cosmetic Shop sizes its modal and controls at native pixel sizes.
	RecordBoardHUD = true,
	-- Photo controls use native touch sizes.
	BoatHUD = true,
	-- WorldStatusHUD uses its own layout to stay aligned with navigation.
	StoryHUD = true,
}

local localPlayer = Players.LocalPlayer
local playerGui = localPlayer:WaitForChild("PlayerGui")

local cameraViewportConn: RBXScriptConnection? = nil

local function computeScale(): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 1.0
	end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then
		return 1.0
	end
	local rawScale = math.min(1.0, vp.X / TARGET_WIDTH, vp.Y / TARGET_HEIGHT)
	if rawScale >= 0.995 then
		return 1.0
	end
	return math.clamp(rawScale, MIN_SCALE, 1.0)
end

local function applyScaleToGui(gui: Instance, scale: number)
	if not gui:IsA("ScreenGui") or not MANAGED_GUI_NAMES[gui.Name] then
		return
	end
	local uiScale = gui:FindFirstChild(SCALE_NAME)
	if not uiScale or not uiScale:IsA("UIScale") then
		uiScale = Instance.new("UIScale")
		uiScale.Name = SCALE_NAME
		uiScale.Parent = gui
	end
	(uiScale :: UIScale).Scale = scale
end

local function refreshAllGuis()
	local scale = computeScale()
	for _, child in ipairs(playerGui:GetChildren()) do
		applyScaleToGui(child, scale)
	end
end

local function bindCamera(cam: Camera?)
	if cameraViewportConn then
		cameraViewportConn:Disconnect()
		cameraViewportConn = nil
	end
	if cam then
		cameraViewportConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(refreshAllGuis)
	end
	refreshAllGuis()
end

playerGui.ChildAdded:Connect(function(child: Instance)
	applyScaleToGui(child, computeScale())
end)

workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	bindCamera(workspace.CurrentCamera)
end)

bindCamera(workspace.CurrentCamera)
