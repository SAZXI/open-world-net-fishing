--!strict
-- Project surf loop plus unassigned, muted wind layers. No new asset IDs.
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")
local Ambience = {}
local root: Folder? = nil
local surf: Sound? = nil
local eq: EqualizerSoundEffect? = nil
local windGroup: SoundGroup? = nil
local windBase: Sound? = nil
local gustLayer: Sound? = nil

function Ambience.Start()
    assert(not root)
    local folder = Instance.new("Folder")
    folder.Name = "LocalBreezyAudioV15"
    folder.Parent = SoundService
    root = folder
    local coast = Instance.new("SoundGroup")
    coast.Name = "Coast"
    coast.Volume = 1
    coast.Parent = folder
    local wind = Instance.new("SoundGroup")
    wind.Name = "Wind"
    wind.Volume = 0
    wind.Parent = folder
    windGroup = wind
    local filter = Instance.new("EqualizerSoundEffect")
    filter.Name = "GustFilter"
    filter.LowGain = 0
    filter.MidGain = -2
    filter.HighGain = -8
    filter.Parent = wind
    eq = filter
    local function layer(name: string, asset: string, group: SoundGroup, volume: number): Sound
        local sound = Instance.new("Sound")
        sound.Name = name
        sound.SoundId = asset
        sound.Looped = true
        sound.Volume = volume
        sound.SoundGroup = group
        sound.Parent = folder
        return sound
    end
    -- Same surf asset used by the project's AmbientLife.client.luau.
    local coastSound = layer("CoastalSurf", "rbxassetid://9119677305", coast, 0)
    surf = coastSound
    windBase = layer("WindBaseUnassigned", "", wind, 0)
    gustLayer = layer("WindGustUnassigned", "", wind, 0)
    task.spawn(function()
        pcall(function() ContentProvider:PreloadAsync({coastSound}) end)
    end)
end

function Ambience.Step(intensity: number, gust: number)
    local coastSound, filter, wind = surf, eq, windGroup
    if not coastSound or not filter or not wind then return end
    local strength = math.clamp((gust + 1) / 2, 0, 1)
    -- Gain and filtering use the same phase as the cloud and surface cues.
    coastSound.Volume = 0.12 * intensity
    if intensity > 0 and coastSound.IsLoaded and not coastSound.IsPlaying then
        coastSound:Play()
    elseif intensity <= 0 and coastSound.IsPlaying then
        coastSound:Stop()
    end
    wind.Volume = intensity
    filter.HighGain = -8 + 6 * strength
    filter.MidGain = -2 + strength
    if windBase then windBase.Volume = 0.10 * intensity end
    if gustLayer then gustLayer.Volume = 0.05 * intensity * strength end
    -- Unassigned wind layers never play. They remain silent until approved assets exist.
end

function Ambience.GetStatus()
    return {
        surfLoaded=if surf then surf.IsLoaded else false,
        surfPlaying=if surf then surf.IsPlaying else false,
        surfVolume=if surf then surf.Volume else 0,
        windGain=if windGroup then windGroup.Volume else 0,
        highGain=if eq then eq.HighGain else 0,
        windAssigned=false,
    }
end

function Ambience.Stop()
    if root then root:Destroy(); root = nil end
    surf, eq, windGroup, windBase, gustLayer = nil, nil, nil, nil, nil
end

return Ambience
