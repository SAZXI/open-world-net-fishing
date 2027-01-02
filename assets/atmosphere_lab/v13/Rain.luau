--!strict
-- Stationary world-space precipitation. No camera dependency.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Rain = {}
local BUDGET = 600
local specs = {
    {name="Near", x=25, centerX=-40, z0=10, z1=52, y=70, tiles=4, rate=95},
    {name="Middle", x=50, z0=-60, z1=10, y=72, tiles=5, rate=245},
    {name="Distant", x=85, z0=-180, z1=-60, y=73, tiles=9, rate=260},
}
local folder: Folder? = nil
local tickConnection: RBXScriptConnection? = nil
local emitters: {{emitter: ParticleEmitter, layer: number}} = {}
local factors = {1, 1, 1}
local intensity = 0
local previewEnabled = true
local available = false
local elapsed = 0

local function updateRates()
    for _, entry in emitters do
        local spec = specs[entry.layer]
        local rate = if previewEnabled then spec.rate * factors[entry.layer] * intensity / spec.tiles else 0
        entry.emitter.Rate = rate
        entry.emitter.Enabled = rate > 0
    end
end

local function modulate(t: number)
    local raw = {}
    local weighted = 0
    for i, spec in specs do
        raw[i] = math.noise(t * (0.27 + i * 0.037), i * 17.31, 4.7)
        weighted += raw[i] * spec.rate / BUDGET
    end
    local scale = 1
    for _, v in raw do scale = math.max(scale, math.abs(v - weighted)) end
    for i, v in raw do factors[i] = 1 + 0.1 * (v - weighted) / scale end
end

function Rain.SetIntensity(value: number)
    intensity = math.clamp(value, 0, 1)
    updateRates()
end

function Rain.SetPreviewEnabled(value: boolean)
    previewEnabled = value
    updateRates()
end

function Rain.GetStatus()
    local rates = {Near=0, Middle=0, Distant=0}
    local enabled = false
    for _, entry in emitters do
        local name = specs[entry.layer].name
        rates[name] += entry.emitter.Rate
        enabled = enabled or entry.emitter.Enabled
    end
    return {available=available, intensity=intensity, enabled=enabled,
        rate=rates.Near + rates.Middle + rates.Distant, rates=rates,
        emitterCount=#emitters, previewEnabled=previewEnabled}
end

function Rain.Stop()
    if tickConnection then tickConnection:Disconnect() end
    tickConnection = nil
    for _, entry in emitters do entry.emitter:Clear() end
    if folder then folder:Destroy() end
    folder = nil
    table.clear(emitters)
    available = false
    intensity = 0
    elapsed = 0
    previewEnabled = true
end

function Rain.Start()
    assert(not folder, "Rain already started")
    local ok, err = pcall(function()
        local root = Instance.new("Folder")
        folder = root
        root.Name = "AtmosphereLabRain"
        for layer, spec in specs do
            local width = 2 * spec.x / spec.tiles
            for tile = 1, spec.tiles do
                -- All approved winds point +X. Vary initial downward speed
                -- between tiles, with at most 50 studs/sec horizontal speed.
                local downSpeed = 69 + ((tile * 7 + layer * 3) % 17)
                local angle = math.atan(50 / downSpeed)
                local cosine = math.cos(angle)
                local localWidth = width / cosine
                local x = (spec.centerX or 0) - spec.x + (tile - 0.5) * width
                local part = Instance.new("Part")
                part.Name = spec.name .. "_" .. tile
                part.Size = Vector3.new(localWidth, 1, spec.z1 - spec.z0)
                part.CFrame = CFrame.new(x, spec.y, (spec.z0 + spec.z1) / 2) * CFrame.Angles(0, 0, angle)
                part.Anchored = true
                part.Transparency = 1
                part.CanCollide = false
                part.CanTouch = false
                part.CanQuery = false
                part.CastShadow = false
                part.Parent = root

                local e = Instance.new("ParticleEmitter")
                e.Name = "WorldStreaks"
                e.Enabled = false
                e.Rate = 0
                e.Texture = "rbxasset://textures/particles/smoke_main.dds"
                e.Orientation = Enum.ParticleOrientation.VelocityParallel
                e.Squash = NumberSequence.new(-4.5)
                -- Larger distant streaks remain thin but survive subpixel loss.
                e.Size = NumberSequence.new(if layer == 1 then 0.18 elseif layer == 2 then 0.32 else 0.40)
                e.Color = ColorSequence.new(Color3.fromRGB(191, 207, 214))
                e.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 1),
                    NumberSequenceKeypoint.new(0.10, if layer == 1 then 0.40 else 0.30),
                    NumberSequenceKeypoint.new(0.75, if layer == 1 then 0.47 else 0.37),
                    NumberSequenceKeypoint.new(1, 1),
                })
                local minY = spec.y - math.sin(angle) * localWidth / 2 - cosine / 2
                local surfaceTime = (-downSpeed + math.sqrt(downSpeed^2 + 60 * minY)) / 30
                e.Lifetime = NumberRange.new(surfaceTime * 0.89, surfaceTime)
                e.Speed = NumberRange.new(
                    math.sqrt((downSpeed - 4)^2 + 50^2),
                    math.sqrt(downSpeed^2 + 50^2)
                )
                e.Acceleration = Vector3.new(0, -30, 0)
                e.EmissionDirection = Enum.NormalId.Bottom
                e.SpreadAngle = Vector2.new(1, 1)
                e.LightInfluence = 0.65
                e.LightEmission = 0
                e.VelocityInheritance = 0
                e.LockedToPart = false
                e.WindAffectsDrag = false
                e.Parent = part
                table.insert(emitters, {emitter=e, layer=layer})
            end
        end
        root.Parent = Workspace
        modulate(os.clock())
        tickConnection = RunService.Heartbeat:Connect(function(dt)
            if intensity <= 0 or not previewEnabled then return end
            elapsed += dt
            if elapsed < 0.1 then return end
            elapsed = 0
            modulate(os.clock())
            updateRates()
        end)
        available = true
        updateRates()
    end)
    if not ok then
        Rain.Stop()
        warn("World rain unavailable; dry baseline retained: " .. tostring(err))
    end
end
return Rain
