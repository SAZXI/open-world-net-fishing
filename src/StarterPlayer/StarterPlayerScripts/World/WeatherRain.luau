--!strict
-- Bounded world-space streak study. Camera position affects visibility only.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local Rain = {}
local CAP = 450
local STEP = "FishnettWeatherGeometryRain"
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local OceanWaterQuery = require(Shared:WaitForChild("OceanWaterQuery"))
local sampleWater: ((number, number, number) -> number)? = nil
local GRAVITY = Vector3.new(0, -30, 0)
local specs = {
    {x0=-65, x1=-15, z0=10, z1=52, y=70, rate=95},
    {x0=-50, x1=50, z0=-60, z1=10, y=72, rate=245},
    {x0=-85, x1=85, z0=-180, z1=-60, y=73, rate=260},
}
type Drop = {
    part: Part, origin: Vector3, velocity: Vector3, born: number,
    lifetime: number, length: number, opacity: number,
}
local root: Folder? = nil
local free: {Part} = {}
local active: {Drop} = {}
local moveParts: {BasePart} = {}
local moveFrames: {CFrame} = {}
local random = Random.new(13271)
local params = RaycastParams.new()
local factors = {1, 1, 1}
local credits = {0, 0, 0}
local intensity = 0
local qualityScale = 1
local available = false
local lastMod = 0
local started = 0
local frames = 0
local cpuTotal = 0
local cpuPeak = 0
local spawned = 0
local skipped = 0
local casts = 0
local lastCharacter: Model? = nil

local function smooth(x: number): number
    x = math.clamp(x, 0, 1)
    return x*x*(3-2*x)
end

local function modulate(t: number)
    local raw = {}
    local mean = 0
    for i, s in specs do
        raw[i] = math.noise(t*(0.27+i*0.037), i*17.31, 4.7)
        mean += raw[i]*s.rate/600
    end
    local scale = 1
    for _, v in raw do scale = math.max(scale, math.abs(v-mean)) end
    for i, v in raw do factors[i] = 1 + 0.1*(v-mean)/scale end
end

local function position(origin: Vector3, velocity: Vector3, t: number): Vector3
    return origin + velocity*t + GRAVITY*(0.5*t*t)
end

local function surfaceTime(y: number, down: number): number
    return (-down + math.sqrt(down*down + 60*math.max(0, y))) / 30
end

local function spawn(layer: number, born: number)
	local camera = Workspace.CurrentCamera
	if not camera then return end
    local part = table.remove(free)
    if not part then skipped += 1 return end
    local s = specs[layer]
	local look = camera.CFrame.LookVector
	local forward = Vector3.new(look.X, 0, look.Z)
	if forward.Magnitude < 0.01 then forward = Vector3.new(0, 0, -1) end
	forward = forward.Unit
	local right = forward:Cross(Vector3.yAxis)
	local origin = camera.CFrame.Position
		+ right * random:NextNumber(s.x0,s.x1)
		- forward * random:NextNumber(s.z0,s.z1)
		+ Vector3.yAxis * (s.y+random:NextNumber(-2,2))
    local down = random:NextNumber(65,85)
    local velocity = Vector3.new(math.min(50, down*50/85), -down, random:NextNumber(-0.5,0.5))
	-- Limit the visible volume below the camera. Solid raycasts handle terrain
	-- and roofs; the rendered ocean surface can differ from the query plane.
	local floorY = camera.CFrame.Position.Y - 45
	local life = surfaceTime(origin.Y-floorY, down)
	local projected = position(origin, velocity, life)
	if sampleWater and OceanWaterQuery.IsOceanArea(projected.X, projected.Z) then
		local waterY = sampleWater(projected.X, projected.Z, workspace:GetServerTimeNow())
		life = math.min(life, surfaceTime(origin.Y-waterY, down))
	end
    -- Two straight segments approximate the ballistic path for solid hits.
    -- Water is the measured Y=0 surface in this lab.
    local previous = origin
    for segment = 1, 2 do
        local nextPoint = position(origin, velocity, life*segment/2)
        local hit = Workspace:Raycast(previous, nextPoint-previous, params)
        casts += 1
        if hit then
            life = math.min(life, surfaceTime(origin.Y-hit.Position.Y+0.03, down))
            break
        end
        previous = nextPoint
    end
    table.insert(active, {
        part=part, origin=origin, velocity=velocity, born=born, lifetime=life,
        length=random:NextNumber(0.9,1.8), opacity=random:NextNumber(0.42,0.58),
    })
    part.Size = Vector3.new(random:NextNumber(0.022,0.038), active[#active].length, 0.028)
    spawned += 1
end

local function step(dt: number)
	if intensity <= 0 and #active == 0 then return end
    local begin = os.clock()
    local now = begin
    if now-lastMod >= 0.1 then
        modulate(now)
        lastMod = now
    end
    local character = Players.LocalPlayer.Character
    if character ~= lastCharacter then
        lastCharacter = character
		params = OceanWaterQuery.CreateParams(if character then {root :: Folder, character} else {root :: Folder})
    end
    -- Reclaim expired slots before admitting this frame's new drops.
    local expired = #active
    while expired >= 1 do
        local d = active[expired]
        if now-d.born >= d.lifetime then
            d.part.Transparency = 1
            table.insert(free,d.part)
            active[expired] = active[#active]
            table.remove(active)
        end
        expired -= 1
    end
	if intensity > 0 then
        local spawnDt = math.min(dt, 0.1)
        for i, s in specs do
			local rate = s.rate*factors[i]*intensity*qualityScale
            local old = credits[i]
            local total = old + rate*spawnDt
            local count = math.floor(total)
            credits[i] = total-count
            for j = 1, count do
                local age = if rate > 0 then spawnDt-(j-old)/rate else 0
                spawn(i, now-math.max(0,age))
            end
        end
    else
        table.clear(credits)
        credits[1], credits[2], credits[3] = 0, 0, 0
    end
    local camera = Workspace.CurrentCamera
    local cameraPosition = if camera then camera.CFrame.Position else Vector3.zero
    table.clear(moveParts)
    table.clear(moveFrames)
    local i = #active
    while i >= 1 do
        local d = active[i]
        local age = now-d.born
        if age >= d.lifetime then
            d.part.Transparency = 1
            table.insert(free, d.part)
            active[i] = active[#active]
            table.remove(active)
        else
            local tip = position(d.origin,d.velocity,age)
            local up = (d.velocity + GRAVITY*age).Unit
            local center = tip - up*d.length*0.5
            local distance = (center-cameraPosition).Magnitude
            local visibility = smooth((distance-4)/6)
                * smooth(age/0.055) * smooth((d.lifetime-age)/0.065)
            if visibility > 0 then
                local right = up:Cross(Vector3.zAxis).Unit
                local back = right:Cross(up)
                table.insert(moveParts,d.part)
                table.insert(moveFrames,CFrame.fromMatrix(center,right,up,back))
                local transparency = 1 - (1-d.opacity)*visibility
                if math.abs(d.part.Transparency-transparency)>0.02 then
                    d.part.Transparency = transparency
                end
            else
                d.part.Transparency = 1
            end
        end
        i -= 1
    end
    if #moveParts > 0 then
        Workspace:BulkMoveTo(moveParts,moveFrames,Enum.BulkMoveMode.FireCFrameChanged)
    end
    frames += 1
    local ms = (os.clock()-begin)*1000
    cpuTotal += ms
    cpuPeak = math.max(cpuPeak, ms)
end

function Rain.SetIntensity(value: number)
    intensity = math.clamp(value,0,1)
end
function Rain.SetQualityScale(value: number)
	qualityScale = math.clamp(value, 0, 1)
end
function Rain.GetStatus()
    local rates = {}
	for i, s in specs do rates[({"Near","Middle","Distant"})[i]] = s.rate*factors[i]*intensity*qualityScale end
    local seconds = math.max(0.001,os.clock()-started)
	return {available=available, intensity=intensity, enabled=qualityScale > 0 and intensity>0,
        rate=rates.Near+rates.Middle+rates.Distant, rates=rates, active=#active,
        capacity=CAP, spawned=spawned, skipped=skipped, raycasts=casts,
        meanCpuMs=if frames>0 then cpuTotal/frames else 0, peakCpuMs=cpuPeak,
        submittedPerSecond=spawned/seconds, frames=frames}
end
function Rain.Stop()
    RunService:UnbindFromRenderStep(STEP)
    if root then root:Destroy() end
    root = nil
    table.clear(free)
    table.clear(active)
    table.clear(moveParts)
    table.clear(moveFrames)
    available = false
    intensity = 0
	qualityScale = 1
	sampleWater = nil
end
function Rain.Start()
    assert(not root, "Rain already started")
    local ok, err = pcall(function()
        local f = Instance.new("Folder")
        root = f
		f.Name = "FishnettWeatherRainGeometry"
        for i=1,CAP do
            local p = Instance.new("Part")
            p.Name = "Streak"
            p.Anchored = true
            p.CanCollide = false
            p.CanTouch = false
            p.CanQuery = false
            p.CastShadow = false
            p.Material = Enum.Material.SmoothPlastic
            p.Color = Color3.fromRGB(191,207,214)
            p.Transparency = 1
            p.Parent = f
            table.insert(free,p)
        end
        f.Parent = Workspace
		lastCharacter = Players.LocalPlayer.Character
		params = OceanWaterQuery.CreateParams(if lastCharacter then {f, lastCharacter} else {f})
		params.IgnoreWater = true
		sampleWater = require(script.Parent:WaitForChild("OceanWaveVisualController")).SampleVisibleHeight
        started = os.clock()
        lastMod = started
        modulate(started)
        RunService:BindToRenderStep(STEP,Enum.RenderPriority.Camera.Value+3,step)
        available = true
    end)
    if not ok then
        Rain.Stop()
        warn("Geometry rain unavailable; dry baseline retained: " .. tostring(err))
    end
end
return Rain
