--!strict
-- One client-side writer for the native atmosphere properties.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local presets = require(script.Parent:WaitForChild("Presets"))
local rain = require(script.Parent:WaitForChild("Rain"))
local rainState = {Intensity = 0}
local Controller = {}
local DURATION = 5
local changed = Instance.new("BindableEvent")
Controller.Changed = changed.Event

type Binding = { object: any, property: string, key: string }
local bindings: {Binding} = {}
local active: {from: {any}, target: string, started: number}?
local reached = "GradedCoastalMist"
local connection: RBXScriptConnection? = nil
local originalWind: Vector3? = nil
local originalWaterColor: Color3? = nil

local function snapshot(): {any}
    local values = {}
    for i, b in bindings do values[i] = b.object[b.property] end
    return values
end

local function breezyWind(): Vector3
    -- Continuous phase, including across selections and retargets.
    return Vector3.new(170 + 10 * math.sin(os.clock() * 2 * math.pi / 10), 0, 0)
end

local function endpoint(name: string)
    local p = presets[name]
    for _, b in bindings do
        b.object[b.property] = if name == "Breezy" and b.key == "wind" then breezyWind() else p[b.key]
    end
    rain.SetIntensity(rainState.Intensity)
end

function Controller.GetState()
    local a = active
    return {
        current = if a then "Blending" else reached,
        target = if a then a.target else reached,
        progress = if a then math.clamp((os.clock() - a.started) / DURATION, 0, 1) else 1,
    }
end

function Controller.Select(name: string)
    assert(presets[name], "Unknown atmosphere preset")
    assert(connection, "Controller has not started")
    if active and active.target == name then return end
    if not active and reached == name then return end
    active = {from = snapshot(), target = name, started = os.clock()}
    changed:Fire()
end

function Controller.Start()
    assert(not connection, "Controller already started")
    assert(game.PlaceId == 0 and Workspace:FindFirstChild("AtmosphereLab"), "Expected local atmosphere lab")
    local air = Lighting:WaitForChild("Atmosphere")
    local clouds = Workspace.Terrain:WaitForChild("AtmosphereLabClouds")
    local grade = Lighting:WaitForChild("AtmosphereLabGrade")
    local function bind(object: any, properties: {[string]: string})
        for property, key in properties do
            table.insert(bindings, {object=object, property=property, key=key})
        end
    end
    originalWind = Workspace.GlobalWind
    originalWaterColor = Workspace.Terrain.WaterColor
    bind(Workspace.Terrain, {WaterColor="waterColor"})
    bind(Workspace, {GlobalWind="wind"})
    bind(Lighting, {Brightness="brightness", Ambient="ambient", OutdoorAmbient="outdoor", ColorShift_Top="shift"})
    bind(air, {Density="density", Offset="offset", Haze="haze", Glare="glare", Color="air", Decay="decay"})
    bind(clouds, {Cover="cover", Density="cloudDensity", Color="cloudColor"})
    bind(grade, {TintColor="tint", Saturation="saturation", Contrast="contrast"})
    rain.Start()
    bind(rainState, {Intensity="rainIntensity"})
    endpoint("GradedCoastalMist")
    reached = "GradedCoastalMist"
    connection = RunService.RenderStepped:Connect(function()
        local a = active
        if not a then
            if reached == "Breezy" then Workspace.GlobalWind = breezyWind() end
            return
        end
        local t = math.clamp((os.clock() - a.started) / DURATION, 0, 1)
        if t >= 1 then
            endpoint(a.target)
            reached = a.target
            active = nil
            changed:Fire()
            return
        end
        local s = t * t * (3 - 2 * t)
        local p = presets[a.target]
        for i, b in bindings do
            local first, last = a.from[i], p[b.key]
            if a.target == "Breezy" and b.key == "wind" then last = breezyWind() end
            if typeof(first) == "Color3" or typeof(first) == "Vector3" then
                b.object[b.property] = first:Lerp(last, s)
            else
                b.object[b.property] = first + (last - first) * s
            end
        end
        rain.SetIntensity(rainState.Intensity)
    end)
end

function Controller.Stop()
    if connection then connection:Disconnect() end
    connection = nil
    active = nil
    if originalWind then Workspace.GlobalWind = originalWind end
    originalWind = nil
    if originalWaterColor then Workspace.Terrain.WaterColor = originalWaterColor end
    originalWaterColor = nil
    rain.Stop()
    table.clear(bindings)
end
return Controller
