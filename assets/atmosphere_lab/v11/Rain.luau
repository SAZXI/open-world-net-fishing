--!strict
-- Two adjacent native emission regions keep each rate below the documented cap.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Rain = {}
local RATE_PER_HALF = 300
local STEP = "AtmospherePreviewV11Rain"
local container: Folder? = nil
local parts: {Part} = {}
local emitters: {ParticleEmitter} = {}
local intensity = 0
local previewEnabled = true
local available = false

local function updateRate()
    local rate = if previewEnabled then RATE_PER_HALF * intensity else 0
    for _, e in emitters do
        e.Rate = rate
        e.Enabled = rate > 0
    end
end

function Rain.SetIntensity(value: number)
    intensity = math.clamp(value, 0, 1)
    updateRate()
end

function Rain.SetPreviewEnabled(value: boolean)
    previewEnabled = value
    updateRate()
end

function Rain.GetStatus()
    local rate = 0
    local enabled = false
    local rates = {}
    for _, e in emitters do
        rate += e.Rate
        enabled = enabled or e.Enabled
        table.insert(rates, e.Rate)
    end
    return {available=available, intensity=intensity, enabled=enabled,
        rate=rate, rates=rates, previewEnabled=previewEnabled}
end

function Rain.Stop()
    RunService:UnbindFromRenderStep(STEP)
    for _, e in emitters do e:Clear() end
    if container then container:Destroy() end
    container = nil
    table.clear(parts)
    table.clear(emitters)
    available = false
    intensity = 0
    previewEnabled = true
end

function Rain.Start()
    assert(not container, "Rain already started")
    local ok, err = pcall(function()
        local folder = Instance.new("Folder")
        container = folder
        folder.Name = "AtmosphereLabRain"
        for i = 1, 2 do
            local part = Instance.new("Part")
            part.Name = "FootprintHalf" .. i
            part.Size = Vector3.new(32.5, 1, 60)
            part.Anchored = true
            part.Transparency = 1
            part.CanCollide = false
            part.CanTouch = false
            part.CanQuery = false
            part.CastShadow = false
            part.Parent = folder
            table.insert(parts, part)
            local e = Instance.new("ParticleEmitter")
            e.Name = "DiagonalStreaks"
            e.Enabled = false
            e.Rate = 0
            e.Texture = "rbxasset://textures/particles/smoke_main.dds"
            e.Orientation = Enum.ParticleOrientation.VelocityParallel
            e.Squash = NumberSequence.new(-4.5)
            e.Size = NumberSequence.new(0.27)
            e.Color = ColorSequence.new(Color3.fromRGB(191, 207, 214))
            e.Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.10, 0.40),
                NumberSequenceKeypoint.new(0.75, 0.47),
                NumberSequenceKeypoint.new(1, 1),
            })
            e.Lifetime = NumberRange.new(0.6, 0.85)
            -- Direction ratio is 50 horizontal to 110 down. Speed range
            -- yields 90–110 down and 40.9–50 horizontal at capped wind.
            e.Speed = NumberRange.new(102.91, 120.83)
            e.EmissionDirection = Enum.NormalId.Bottom
            e.SpreadAngle = Vector2.zero
            e.LightInfluence = 0.65
            e.LightEmission = 0
            e.VelocityInheritance = 0
            e.LockedToPart = false
            e.WindAffectsDrag = false
            e.Parent = part
            table.insert(emitters, e)
        end
        folder.Parent = Workspace
        local down = Vector3.new(0, -1, 0)
        local function place()
            local camera = Workspace.CurrentCamera
            if not camera then return end
            local wind = Workspace.GlobalWind
            local horizontal = Vector3.new(wind.X, 0, wind.Z)
            local drift = if horizontal.Magnitude > 0.001
                then horizontal.Unit * math.min(horizontal.Magnitude, 50) else Vector3.zero
            local direction = (down * 110 + drift).Unit
            local axis = down:Cross(direction)
            local rotation = if axis.Magnitude > 0.0001
                then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(down:Dot(direction), -1, 1)))
                else CFrame.identity
            local center = CFrame.new(camera.CFrame.Position + camera.CFrame.LookVector * 22 + Vector3.new(0, 38, 0)) * rotation
            for i, part in parts do
                part.CFrame = center * CFrame.new(if i == 1 then -16.25 else 16.25, 0, 0)
            end
        end
        place()
        RunService:BindToRenderStep(STEP, Enum.RenderPriority.Camera.Value + 2, function()
            if intensity > 0 and previewEnabled then place() end
        end)
        available = true
        updateRate()
    end)
    if not ok then
        Rain.Stop()
        warn("Atmosphere rain unavailable; dry baseline retained: " .. tostring(err))
    end
end
return Rain
