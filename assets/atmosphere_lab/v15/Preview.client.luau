--!strict
-- Place1-only fixed-view controls.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("AtmospherePreviewV15")
local controller = require(folder:WaitForChild("Controller"))
local rain = require(folder:WaitForChild("Rain"))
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
gui.Name = "AtmospherePreviewV15"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "Controls"
frame.Position = UDim2.fromOffset(14, 12)
frame.Size = UDim2.fromOffset(378, 92)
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
local labels = {GradedClear="Clear", GradedCoastalMist="Coastal Mist", SlateStorm="Storm", Breezy="Breezy"}
local buttons: {[string]: TextButton} = {}
for i, key in {"GradedClear", "GradedCoastalMist", "SlateStorm", "Breezy"} do
    local b = Instance.new("TextButton")
    b.Name = key
    b.Position = UDim2.fromOffset(10 + (i-1)*91, 49)
    b.Size = UDim2.fromOffset(85, 34)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = Color3.fromRGB(241, 246, 249)
    b.Text = labels[key]
    b.BorderSizePixel = 0
    b.Parent = frame
    buttons[key] = b
    b.Activated:Connect(function() controller.Select(key) end)
end
local function describe(key: string): string
    return labels[key] or key
end
local function refresh()
    local state = controller.GetState()
    status.Text = "Current: " .. describe(state.current) .. "\nTarget: " .. describe(state.target)
    for key, b in buttons do
        b.BackgroundColor3 = if key == state.target then Color3.fromRGB(52, 102, 126) else Color3.fromRGB(48, 62, 73)
    end
end
local views = {
    Default = {Vector3.new(0, 11, 58), Vector3.new(-8, 8, -240)},
    Dock = {Vector3.new(8, 10, 72), Vector3.new(-12, 2, 45)},
    Middle = {Vector3.new(35, 14, 22), Vector3.new(0, 3, -60)},
    Distant = {Vector3.new(50, 18, -30), Vector3.new(0, 8, -140)},
    CloseRain = {Vector3.new(-10, 16, 30), Vector3.new(50, 8, 30)},
    MidRain = {Vector3.new(0, 18, -25), Vector3.new(60, 8, -25)},
    FarRain = {Vector3.new(0, 20, -120), Vector3.new(75, 8, -120)},
    UnderDock = {Vector3.new(-12, 1.2, 50), Vector3.new(-12, 5, 32)},
}
local view = views.Default
local cameraView = Instance.new("BindableEvent")
cameraView.Name = "CameraView"
cameraView.Parent = gui
cameraView.Event:Connect(function(name: string)
    if views[name] then view = views[name] end
end)
local sweepStarted: number? = nil
local function fixCamera()
    local camera = workspace.CurrentCamera
    if camera then
        camera.CameraType = Enum.CameraType.Scriptable
        camera.FieldOfView = 65
        local from, to = view[1], view[2]
        if sweepStarted then
            local t = math.clamp((os.clock() - sweepStarted) / 8, 0, 1)
            local k = (1 - math.cos(t * 2 * math.pi)) / 2
            from = views.Default[1]:Lerp(views.Middle[1], k)
            to = views.Default[2]:Lerp(views.Middle[2], k)
            if t >= 1 then sweepStarted = nil end
        end
        camera.CFrame = CFrame.lookAt(from, to)
    end
end
fixCamera()
RunService:BindToRenderStep("AtmospherePreviewV15Camera", Enum.RenderPriority.Camera.Value + 1, fixCamera)
controller.Start()
local sweep = Instance.new("BindableEvent")
sweep.Name = "CameraSweep"
sweep.Parent = gui
sweep.Event:Connect(function() view = views.Default; sweepStarted = os.clock() end)
local diagnostics = Instance.new("BindableFunction")
diagnostics.Name = "BreezyDiagnostics"
diagnostics.Parent = gui
diagnostics.OnInvoke = controller.GetDiagnostics
local stopPreview = Instance.new("BindableEvent")
stopPreview.Name = "StopPreview"
stopPreview.Parent = gui
stopPreview.Event:Connect(controller.Stop)
local selectPreset = Instance.new("BindableEvent")
selectPreset.Name = "SelectPreset"
selectPreset.Parent = gui
selectPreset.Event:Connect(function(name: string)
    controller.Select(name)
end)
local rainEnabled = Instance.new("BindableEvent")
rainEnabled.Name = "RainPreviewEnabled"
rainEnabled.Parent = gui
rainEnabled.Event:Connect(rain.SetPreviewEnabled)
local rainStatus = Instance.new("BindableFunction")
rainStatus.Name = "RainStatus"
rainStatus.Parent = gui
rainStatus.OnInvoke = rain.GetStatus
local changedConnection = controller.Changed:Connect(refresh)
refresh()
script.Destroying:Connect(function()
    changedConnection:Disconnect()
    RunService:UnbindFromRenderStep("AtmospherePreviewV15Camera")
    controller.Stop()
    gui:Destroy()
end)
