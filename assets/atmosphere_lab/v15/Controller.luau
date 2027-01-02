--!strict
-- Place1 V15 Breezy candidate, explicitly requested by Felix.
-- Adds only Breezy wind cues, bounded native water ripples and local ambience.
-- Existing weather endpoints and V13 rain are retained; no production integration.
-- One client-side writer for the native atmosphere properties.
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local presets = require(script.Parent:WaitForChild("Presets"))
local rain = require(script.Parent:WaitForChild("Rain"))
local windField = require(script.Parent:WaitForChild("WindField"))
local ambience = require(script.Parent:WaitForChild("Ambience"))
local rainState = {Intensity = 0}
local breezeState = {Intensity = 0}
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
local originalWaveSize = 0
local originalWaveSpeed = 0

local function snapshot(): {any}
    local values = {}
    for i, b in bindings do values[i] = b.object[b.property] end
    return values
end

local function breezyWind(): Vector3
    -- Continuous phase, including across selections and retargets.
    return Vector3.new(170 + 10 * windField.Gust(), 0, 0)
end

local function targetValue(name: string, key: string): any
    if key == "breezeIntensity" then return if name == "Breezy" then 1 else 0 end
    if key == "waveSize" then return if name == "Breezy" then 0.10 + 0.015 * windField.Gust() else originalWaveSize end
    if key == "waveSpeed" then return if name == "Breezy" then 7 + 0.7 * windField.Gust() else originalWaveSpeed end
    if name == "Breezy" and key == "wind" then return breezyWind() end
    return presets[name][key]
end

local function effects(dt: number)
    local gust = windField.Gust()
    windField.Step(dt, breezeState.Intensity, gust)
    ambience.Step(breezeState.Intensity, gust)
end

function Controller.GetDiagnostics()
    return {state=Controller.GetState(), intensity=breezeState.Intensity, gust=windField.Gust(),
        wind=Workspace.GlobalWind.X, waveSize=Workspace.Terrain.WaterWaveSize,
        waveSpeed=Workspace.Terrain.WaterWaveSpeed, field=windField.GetStatus(), audio=ambience.GetStatus()}
end

local function endpoint(name: string)
    for _, b in bindings do
        b.object[b.property] = targetValue(name, b.key)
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
    originalWaveSize = Workspace.Terrain.WaterWaveSize
    originalWaveSpeed = Workspace.Terrain.WaterWaveSpeed
    bind(Workspace.Terrain, {WaterColor="waterColor", WaterWaveSize="waveSize", WaterWaveSpeed="waveSpeed"})
    bind(Workspace, {GlobalWind="wind"})
    bind(Lighting, {Brightness="brightness", Ambient="ambient", OutdoorAmbient="outdoor", ColorShift_Top="shift"})
    bind(air, {Density="density", Offset="offset", Haze="haze", Glare="glare", Color="air", Decay="decay"})
    bind(clouds, {Cover="cover", Density="cloudDensity", Color="cloudColor"})
    bind(grade, {TintColor="tint", Saturation="saturation", Contrast="contrast"})
    windField.Start()
    ambience.Start()
    bind(breezeState, {Intensity="breezeIntensity"})
    rain.Start()
    bind(rainState, {Intensity="rainIntensity"})
    endpoint("GradedCoastalMist")
    reached = "GradedCoastalMist"
    connection = RunService.RenderStepped:Connect(function(dt)
        local a = active
        if not a then
            if reached == "Breezy" then
                Workspace.GlobalWind = breezyWind()
                Workspace.Terrain.WaterWaveSize = targetValue("Breezy", "waveSize")
                Workspace.Terrain.WaterWaveSpeed = targetValue("Breezy", "waveSpeed")
            end
            effects(dt)
            return
        end
        local t = math.clamp((os.clock() - a.started) / DURATION, 0, 1)
        if t >= 1 then
            endpoint(a.target)
            reached = a.target
            active = nil
            changed:Fire()
            effects(dt)
            return
        end
        local s = t * t * (3 - 2 * t)
        for i, b in bindings do
            local first, last = a.from[i], targetValue(a.target, b.key)
            if typeof(first) == "Color3" or typeof(first) == "Vector3" then
                b.object[b.property] = first:Lerp(last, s)
            else
                b.object[b.property] = first + (last - first) * s
            end
        end
        rain.SetIntensity(rainState.Intensity)
        effects(dt)
    end)
end

function Controller.Stop()
    if not connection then return end
    if connection then connection:Disconnect() end
    connection = nil
    active = nil
    if originalWind then Workspace.GlobalWind = originalWind end
    originalWind = nil
    if originalWaterColor then Workspace.Terrain.WaterColor = originalWaterColor end
    originalWaterColor = nil
    Workspace.Terrain.WaterWaveSize = originalWaveSize
    Workspace.Terrain.WaterWaveSpeed = originalWaveSpeed
    windField.Stop()
    ambience.Stop()
    rain.Stop()
    table.clear(bindings)
end
return Controller
