--!strict
-- Run only in the verified blank local Place1 Edit session.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local ServerStorage = game:GetService("ServerStorage")
local Terrain = Workspace.Terrain
local rgb = Color3.fromRGB
local lab = {}
lab.cameraPosition = Vector3.new(0, 11, 58)
lab.lookAt = Vector3.new(-8, 8, -240)

function lab.build()
    assert(game.Name == "Place1" and game.PlaceId == 0, "Expected local Place1")
    assert(not game:GetService("RunService"):IsRunning(), "Expected Edit")
    assert(not Workspace:FindFirstChild("AtmosphereLab"), "Lab already exists")
    assert(Workspace:FindFirstChild("Baseplate") and Workspace:FindFirstChild("SpawnLocation"), "Expected blank template")
    assert(not ServerStorage:FindFirstChild("AtmosphereLabTemplate"), "Template backup already exists")
    local backup = Instance.new("Folder")
    backup.Name = "AtmosphereLabTemplate"
    backup.Parent = ServerStorage
    Workspace.Baseplate.Parent = backup
    Workspace.SpawnLocation.Parent = backup
    local root = Instance.new("Folder")
    root.Name = "AtmosphereLab"
    root.Parent = Workspace
    local function part(name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material, wedge: boolean?)
        local p = Instance.new(if wedge then "WedgePart" else "Part") :: BasePart
        p.Name = name
        p.Size = size
        p.CFrame = cf
        p.Color = color
        p.Material = material
        p.Anchored = true
        p.Parent = root
        return p
    end
    -- Native, static Terrain water, surface datum Y=0.
    Terrain:FillBlock(CFrame.new(0,-8,0), Vector3.new(1600,16,1600), Enum.Material.Water)
    Terrain.WaterColor = rgb(45,122,139)
    Terrain.WaterTransparency = 0.28
    Terrain.WaterReflectance = 0.18
    Terrain.WaterWaveSize = 0.08
    Terrain.WaterWaveSpeed = 6
    -- Low neutral shore at the left edge of the view.
    part("ShoreRock", Vector3.new(66,12,70), CFrame.new(-48,-4,65), rgb(105,112,114), Enum.Material.Slate)
    part("ShoreCap", Vector3.new(62,3,66), CFrame.new(-48,3,65), rgb(151,150,136), Enum.Material.Sand)
    -- A small dock edge provides a foreground value reference.
    part("Dock", Vector3.new(9,1,31), CFrame.new(-12,2.4,52), rgb(134,119,99), Enum.Material.WoodPlanks)
    for _, z in {39,51,63} do
        part("Post", Vector3.new(1,7,1), CFrame.new(-16,0,z), rgb(91,84,72), Enum.Material.Wood)
    end
    -- Distant overlapping angular ridges, kept fixed across looks.
    local rock = rgb(76,92,96)
    for _, v in {
        {-155,-385,78,35,57,0}, {-103,-395,86,55,62,180},
        {-44,-408,70,31,55,180}, {-203,-404,54,24,45,0},
    } do
        part("IslandRidge", Vector3.new(v[5],v[4],v[3]),
            CFrame.new(v[1],v[4]/2-3,v[2])*CFrame.Angles(0,math.rad(v[6]+90),0), rock, Enum.Material.Slate, true)
    end
    -- One fixed marker with a warm light to assess local contrast.
    part("MarkerBase", Vector3.new(3,1.2,3), CFrame.new(15,0.4,-5), rgb(66,75,79), Enum.Material.Metal)
    part("MarkerMast", Vector3.new(0.45,5,0.45), CFrame.new(15,3,-5), rgb(93,97,94), Enum.Material.Metal)
    local lamp = part("MarkerLamp", Vector3.new(0.9,1.1,0.9), CFrame.new(15,5.5,-5), rgb(255,185,92), Enum.Material.Neon)
    local light = Instance.new("PointLight")
    light.Color = rgb(255,177,88)
    light.Brightness = 2
    light.Range = 19
    light.Parent = lamp
    local clouds = Instance.new("Clouds")
    clouds.Name = "AtmosphereLabClouds"
    clouds.Parent = Terrain
    local correction = Instance.new("ColorCorrectionEffect")
    correction.Name = "AtmosphereLabGrade"
    correction.Parent = Lighting
    for _, child in Lighting:GetChildren() do
        if child:IsA("BloomEffect") or child:IsA("DepthOfFieldEffect") or child:IsA("SunRaysEffect") then
            child.Enabled = false
        end
    end
end

function lab.apply(name: string, p: any)
    assert(game.Name == "Place1" and game.PlaceId == 0 and Workspace:FindFirstChild("AtmosphereLab"))
    local air = Lighting:FindFirstChildOfClass("Atmosphere") :: Atmosphere
    local clouds = Terrain:FindFirstChild("AtmosphereLabClouds") :: Clouds
    local grade = Lighting:FindFirstChild("AtmosphereLabGrade") :: ColorCorrectionEffect
    assert(air and clouds and grade)
    Lighting.ClockTime = 9.2
    Lighting.ExposureCompensation = 0
    Lighting.Brightness = p.brightness
    Lighting.Ambient = p.ambient
    Lighting.OutdoorAmbient = p.outdoor
    Lighting.ColorShift_Top = p.shift
    Lighting.GlobalShadows = true
    air.Density = p.density
    air.Offset = p.offset
    air.Haze = p.haze
    air.Glare = p.glare
    air.Color = p.air
    air.Decay = p.decay
    clouds.Cover = p.cover
    clouds.Density = p.cloudDensity
    clouds.Color = p.cloudColor
    grade.TintColor = p.tint
    grade.Saturation = p.saturation
    grade.Contrast = p.contrast
    Workspace.AtmosphereLab:SetAttribute("Look", name)
    local camera = Workspace.CurrentCamera
    if camera then
        camera.CameraType = Enum.CameraType.Scriptable
        camera.FieldOfView = 65
        camera.CFrame = CFrame.lookAt(lab.cameraPosition, lab.lookAt)
    end
end
return lab
