--!strict
-- Client-only native particles. The controller supplies the blended intensity.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Rain = {}
local RATE = 400
local STEP = "AtmospherePreviewV10Rain"
local holder: Part? = nil
local emitter: ParticleEmitter? = nil
local intensity = 0
local previewEnabled = true
local available = false

local function updateRate()
    local e = emitter
    if not e then return end
    local rate = if previewEnabled then RATE * intensity else 0
    e.Rate = rate
    e.Enabled = rate > 0
end

function Rain.SetIntensity(value: number)
    intensity = math.clamp(value, 0, 1)
    updateRate()
end

-- Reversible comparison control, exposed only through the lab's test hook.
function Rain.SetPreviewEnabled(value: boolean)
    previewEnabled = value
    updateRate()
end

function Rain.GetStatus()
    local e = emitter
    return {available=available, intensity=intensity, enabled=e ~= nil and e.Enabled,
        rate=if e then e.Rate else 0, previewEnabled=previewEnabled}
end

function Rain.Stop()
    RunService:UnbindFromRenderStep(STEP)
    if emitter then emitter:Clear() end
    if holder then holder:Destroy() end
    emitter = nil
    holder = nil
    available = false
    intensity = 0
    previewEnabled = true
end

function Rain.Start()
    assert(not holder, "Rain already started")
    local ok, err = pcall(function()
        local part = Instance.new("Part")
        holder = part
        part.Name = "AtmosphereLabRain"
        part.Size = Vector3.new(65, 1, 60)
        part.Anchored = true
        part.Transparency = 1
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        local e = Instance.new("ParticleEmitter")
        emitter = e
        e.Name = "DiagonalStreaks"
        e.Enabled = false
        e.Rate = 0
        -- Native Roblox texture, reshaped into thin velocity-aligned streaks.
        e.Texture = "rbxasset://textures/particles/smoke_main.dds"
        e.Orientation = Enum.ParticleOrientation.VelocityParallel
        e.Squash = NumberSequence.new(-4.5)
        e.Size = NumberSequence.new(0.32)
        e.Color = ColorSequence.new(Color3.fromRGB(191, 207, 214))
        e.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.10, 0.48),
            NumberSequenceKeypoint.new(0.75, 0.55),
            NumberSequenceKeypoint.new(1, 1),
        })
        e.Lifetime = NumberRange.new(0.6, 0.85)
        e.Speed = NumberRange.new(96.9, 118.5)
        e.EmissionDirection = Enum.NormalId.Bottom
        e.SpreadAngle = Vector2.zero
        e.LightInfluence = 0.65
        e.LightEmission = 0
        e.VelocityInheritance = 0
        e.LockedToPart = false
        e.WindAffectsDrag = false
        e.Parent = part
        part.Parent = Workspace
        local down = Vector3.new(0, -1, 0)
        local function place()
            local camera = Workspace.CurrentCamera
            if not camera then return end
            local wind = Workspace.GlobalWind
            local horizontal = Vector3.new(wind.X, 0, wind.Z)
            local drift = if horizontal.Magnitude > 0.001
                then horizontal.Unit * math.min(horizontal.Magnitude, 40) else Vector3.zero
            local direction = (down * 100 + drift).Unit
            local axis = down:Cross(direction)
            local rotation = if axis.Magnitude > 0.0001
                then CFrame.fromAxisAngle(axis.Unit, math.acos(math.clamp(down:Dot(direction), -1, 1)))
                else CFrame.identity
            part.CFrame = CFrame.new(camera.CFrame.Position + camera.CFrame.LookVector * 22 + Vector3.new(0, 38, 0)) * rotation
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
