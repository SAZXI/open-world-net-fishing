--!strict
-- Place1-only fixed-view controls.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = ReplicatedStorage:WaitForChild("AtmospherePreviewV7")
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
gui.Name = "AtmospherePreviewV7"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local frame = Instance.new("Frame")
frame.Name = "Controls"
frame.Position = UDim2.fromOffset(14, 12)
frame.Size = UDim2.fromOffset(292, 130)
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
local weather = "RoughStorm"
local palette = "Slate"
local labels = {Clear="Clear", CoastalMist="Coastal Mist", RoughStorm="Storm"}
local palettes = {Original="Original", BoldColor="V6 Bold", Slate="Slate Storm"}
local choices: {[string]: {palette: string, weather: string}} = {}
for _, p in {"Original", "BoldColor"} do
    for _, w in {"Clear", "CoastalMist", "RoughStorm"} do
        choices[p .. w] = {palette=p, weather=w}
    end
end
choices.SlateStorm = {palette="Slate", weather="RoughStorm"}
local weatherButtons: {[string]: TextButton} = {}
local paletteButtons: {[string]: TextButton} = {}
local function makeButton(name: string, label: string, x: number, y: number, width: number): TextButton
    local b = Instance.new("TextButton")
    b.Name = name
    b.Position = UDim2.fromOffset(x, y)
    b.Size = UDim2.fromOffset(width, 34)
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.TextColor3 = Color3.fromRGB(241, 246, 249)
    b.Text = label
    b.BorderSizePixel = 0
    b.Parent = frame
    return b
end
for i, name in {"Clear", "CoastalMist", "RoughStorm"} do
    local b = makeButton(name, labels[name], 10 + (i-1)*91, 49, 85)
    weatherButtons[name] = b
    b.Activated:Connect(function()
        if palette == "Slate" then
            controller.Select(if name == "RoughStorm" then "SlateStorm" else "BoldColor" .. name)
        else
            controller.Select(palette .. name)
        end
    end)
end
for i, name in {"Original", "BoldColor", "Slate"} do
    local b = makeButton(name, palettes[name], 10 + (i-1)*91, 88, 85)
    paletteButtons[name] = b
    b.Activated:Connect(function()
        controller.Select(if name == "Slate" then "SlateStorm" else name .. weather)
    end)
end
local function describe(key: string): string
    if key == "Blending" then return "Blending" end
    local choice = choices[key]
    if not choice then return key end
    if choice.palette == "Slate" then return "Slate Storm" end
    return palettes[choice.palette] .. " " .. labels[choice.weather]
end
local function refresh()
    local state = controller.GetState()
    local choice = choices[state.target]
    if choice then
        palette = choice.palette
        weather = choice.weather
    end
    status.Text = "Current: " .. describe(state.current) .. "\nTarget: " .. describe(state.target)
    local selected = Color3.fromRGB(52, 102, 126)
    local idle = Color3.fromRGB(48, 62, 73)
    for name, b in weatherButtons do b.BackgroundColor3 = if name == weather then selected else idle end
    for name, b in paletteButtons do b.BackgroundColor3 = if name == palette then selected else idle end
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
RunService:BindToRenderStep("AtmospherePreviewV7Camera", Enum.RenderPriority.Camera.Value + 1, fixCamera)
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
    RunService:UnbindFromRenderStep("AtmospherePreviewV7Camera")
    controller.Stop()
    gui:Destroy()
end)
