--!strict
-- Place1-only fixed-view controls.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("AtmospherePreviewV2")
local controller = require(folder:WaitForChild("Controller"))
local player = Players.LocalPlayer
local function hideCharacter(character: Model)
    local function hide(instance: Instance)
        if instance:IsA("BasePart") or instance:IsA("Decal") then instance.Transparency = 1 end
    end
    for _, instance in character:GetDescendants() do hide(instance) end
    character.DescendantAdded:Connect(hide)
end
player.CharacterAdded:Connect(hideCharacter)
if player.Character then hideCharacter(player.Character) end
local gui = Instance.new("ScreenGui")
gui.Name = "AtmospherePreviewV2"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "Controls"
frame.Position = UDim2.fromOffset(14, 12)
frame.Size = UDim2.fromOffset(292, 94)
frame.BackgroundColor3 = Color3.fromRGB(27, 37, 46)
frame.BackgroundTransparency = 0.12
frame.BorderSizePixel = 0
frame.Parent = gui
local status = Instance.new("TextLabel")
status.Position = UDim2.fromOffset(10, 5)
status.Size = UDim2.new(1, -20, 0, 40)
status.BackgroundTransparency = 1
status.TextColor3 = Color3.fromRGB(236, 242, 246)
status.Font = Enum.Font.GothamMedium
status.TextSize = 13
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = frame
local labels = {Clear="Clear", CoastalMist="Coastal Mist", RoughStorm="Storm"}
local buttons: {[string]: TextButton} = {}
local order = {"Clear", "CoastalMist", "RoughStorm"}
for i, name in order do
    local b = Instance.new("TextButton")
    b.Name = name
    b.Position = UDim2.fromOffset(10 + (i-1)*91, 49)
    b.Size = UDim2.fromOffset(85, 34)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = Color3.fromRGB(241, 246, 249)
    b.Text = labels[name]
    b.BorderSizePixel = 0
    b.Parent = frame
    buttons[name] = b
    b.Activated:Connect(function() controller.Select(name) end)
end
local function refresh()
    local state = controller.GetState()
    local current = labels[state.current] or "Blending"
    status.Text = "Current: " .. current .. "\nTarget: " .. labels[state.target]
    for name, b in buttons do
        b.BackgroundColor3 = if name == state.target then Color3.fromRGB(52, 102, 126) else Color3.fromRGB(48, 62, 73)
    end
end
local cameraPosition = Vector3.new(0, 11, 58)
local lookAt = Vector3.new(-8, 8, -240)
local function fixCamera()
    local camera = workspace.CurrentCamera
    if camera then
        camera.CameraType = Enum.CameraType.Scriptable
        camera.FieldOfView = 65
        camera.CFrame = CFrame.lookAt(cameraPosition, lookAt)
    end
end
fixCamera()
RunService:BindToRenderStep("AtmospherePreviewV2Camera", Enum.RenderPriority.Camera.Value + 1, fixCamera)
controller.Start()
local selectPreset = Instance.new("BindableEvent")
selectPreset.Name = "SelectPreset"
selectPreset.Parent = gui
selectPreset.Event:Connect(function(name: string)
    controller.Select(name)
end)
local changedConnection = controller.Changed:Connect(refresh)
refresh()
script.Destroying:Connect(function()
    changedConnection:Disconnect()
    RunService:UnbindFromRenderStep("AtmospherePreviewV2Camera")
    controller.Stop()
    gui:Destroy()
end)
