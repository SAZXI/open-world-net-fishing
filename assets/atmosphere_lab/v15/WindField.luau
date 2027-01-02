--!strict
-- Small, world-space wind cues. Camera distance affects opacity only.
local Workspace = game:GetService("Workspace")
local WindField = {}
local random = Random.new(15015)
local root: Folder? = nil
type Mote = {part: Part, position: Vector3, age: number, life: number, length: number, width: number, opacity: number}
local motes: {Mote} = {}
local totalMs, samples, peakMs = 0, 0, 0
local wasVisible = false
local centers = {Vector3.new(-20, 0, -25), Vector3.new(20, 0, 12)}
local radii = {22, 26}

function WindField.Gust(): number
    return math.sin(os.clock() * 2 * math.pi / 10)
end

local function flow(pos: Vector3, gust: number): Vector3
    local velocity = Vector3.new(14 + 1.5 * gust, 0, 0)
    for i, center in centers do
        local delta = Vector3.new(pos.X - center.X, 0, pos.Z - center.Z)
        local distance = delta.Magnitude
        local radius = radii[i]
        if distance > 0.01 and distance < radius then
            local weight = (1 - distance / radius)^2
            local tangent = Vector3.new(-delta.Z, 0, delta.X).Unit
            velocity += tangent * (if i == 1 then 6 else -6) * weight
        end
    end
    return velocity
end

local function respawn(m: Mote)
    m.position = Vector3.new(random:NextNumber(-85, -65), random:NextNumber(3, 24), random:NextNumber(-85, 45))
    m.age = 0
    m.life = random:NextNumber(4, 7)
end

function WindField.Start()
    assert(not root)
    local folder = Instance.new("Folder")
    folder.Name = "LocalBreezyWindV15"
    folder.Parent = Workspace
    root = folder
    for i = 1, 24 do
        local part = Instance.new("Part")
        part.Name = "WindWisp"
        part.Shape = Enum.PartType.Ball
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.CastShadow = false
        part.Material = Enum.Material.SmoothPlastic
        part.Color = Color3.fromRGB(219, 232, 235)
        part.Transparency = 1
        part.Parent = folder
        local m: Mote = {part=part, position=Vector3.zero, age=0, life=1,
            length=random:NextNumber(1.8, 3.2), width=random:NextNumber(0.08, 0.13),
            opacity=random:NextNumber(0.26, 0.42)}
        respawn(m)
        -- Stagger lifetimes and positions so the field never starts as a sheet.
        m.age = random:NextNumber(0, m.life)
        m.position += flow(m.position, 0) * m.age
        motes[i] = m
    end
end

function WindField.Step(dt: number, intensity: number, gust: number)
    if not root then return end
    if intensity <= 0 then
        if wasVisible then
            for _, m in motes do m.part.Transparency = 1 end
            wasVisible = false
        end
        return
    end
    wasVisible = true
    local started = os.clock()
    local camera = Workspace.CurrentCamera
    for _, m in motes do
        if intensity <= 0 then
            m.part.Transparency = 1
        else
            m.age += math.min(dt, 0.1)
            if m.age >= m.life then respawn(m) end
            local v = flow(m.position, gust)
            m.position += v * math.min(dt, 0.1)
            local fade = math.min(1, m.age / 0.8, (m.life - m.age) / 0.9)
            local distance = if camera then (camera.CFrame.Position - m.position).Magnitude else 100
            fade *= math.clamp((distance - 4) / 6, 0, 1)
            m.part.Size = Vector3.new(m.width, m.width, m.length)
            m.part.CFrame = CFrame.lookAt(m.position, m.position + v)
            m.part.Transparency = 1 - m.opacity * math.clamp(fade, 0, 1) * intensity
        end
    end
    local ms = (os.clock() - started) * 1000
    totalMs += ms
    samples += 1
    peakMs = math.max(peakMs, ms)
end

function WindField.GetStatus()
    return {pool=#motes, meanCpuMs=totalMs / math.max(1,samples), peakCpuMs=peakMs, samples=samples, eddies=#centers}
end

function WindField.Stop()
    if root then root:Destroy(); root = nil end
    table.clear(motes)
end

return WindField
