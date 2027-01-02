--!strict
-- Fixed-camera atmosphere comparison. RGB values are sRGB bytes.
export type Preset = {
    brightness: number, ambient: Color3, outdoor: Color3, shift: Color3,
    density: number, offset: number, haze: number, glare: number,
    air: Color3, decay: Color3, cover: number, cloudDensity: number,
    cloudColor: Color3, tint: Color3, saturation: number, contrast: number, wind: Vector3, waterColor: Color3, rainIntensity: number,
}
local rgb = Color3.fromRGB
local original: {[string]: Preset} = {
    Clear = {
        rainIntensity=0, waterColor=rgb(45,122,139), brightness=2.4, ambient=rgb(110,106,101), outdoor=rgb(151,163,177), shift=rgb(12,8,2),
        density=0.24, offset=0.15, haze=1.1, glare=0.12,
        air=rgb(199,223,237), decay=rgb(128,173,207), cover=0.32, cloudDensity=0.38,
        wind=Vector3.new(80,0,0), cloudColor=rgb(255,244,227), tint=rgb(255,249,237), saturation=0.04, contrast=0.02,
    },
    CoastalMist = {
        rainIntensity=0, waterColor=rgb(45,122,139), brightness=2.1, ambient=rgb(112,119,124), outdoor=rgb(151,166,175), shift=rgb(3,5,6),
        density=0.48, offset=0.02, haze=2.3, glare=0.04,
        air=rgb(204,222,226), decay=rgb(155,184,194), cover=0.54, cloudDensity=0.38,
        wind=Vector3.new(160,0,0), cloudColor=rgb(223,230,230), tint=rgb(240,249,251), saturation=-0.10, contrast=0,
    },
    RoughStorm = {
        rainIntensity=1, waterColor=rgb(45,122,139), brightness=1.25, ambient=rgb(82,89,96), outdoor=rgb(106,116,125), shift=rgb(0,2,5),
        density=0.34, offset=0.08, haze=2.1, glare=0.02,
        air=rgb(142,157,166), decay=rgb(94,113,130), cover=0.82, cloudDensity=0.5,
        wind=Vector3.new(200,0,0), cloudColor=rgb(175,185,192), tint=rgb(229,234,238), saturation=-0.22, contrast=0.08,
    },
}

-- Bold Color is a color-only variation of the approved Original.
local bold: {[string]: {[string]: any}} = {
    Clear = {
        waterColor=rgb(27,158,148), ambient=rgb(145,116,88), outdoor=rgb(183,155,117),
        shift=rgb(48,25,8), air=rgb(252,196,167), decay=rgb(220,148,123),
        cloudColor=rgb(255,218,178), tint=rgb(255,226,198), saturation=0.10, contrast=0.06,
    },
    CoastalMist = {
        waterColor=rgb(78,119,121), ambient=rgb(110,128,124), outdoor=rgb(147,173,165),
        shift=rgb(4,10,8), air=rgb(211,231,224), decay=rgb(130,173,177),
        cloudColor=rgb(225,232,222), tint=rgb(232,245,239), saturation=-0.14, contrast=0.02,
    },
    RoughStorm = {
        waterColor=rgb(23,58,89), ambient=rgb(70,85,105), outdoor=rgb(86,107,133),
        shift=rgb(3,8,17), air=rgb(120,137,156), decay=rgb(48,71,98),
        cloudColor=rgb(118,135,155), tint=rgb(205,224,249), saturation=-0.14, contrast=0.14,
    },
}
local presets: {[string]: Preset} = {}
for name, base in original do
    presets["Original" .. name] = base
    local candidate: any = table.clone(base)
    for key, value in bold[name] do candidate[key] = value end
    presets["BoldColor" .. name] = candidate
end
local slate: any = table.clone(presets.BoldColorRoughStorm)
slate.waterColor = rgb(47,77,83)
slate.ambient = rgb(88,91,96)
slate.outdoor = rgb(115,123,126)
slate.shift = rgb(14,10,6)
slate.air = rgb(139,145,151)
slate.decay = rgb(72,81,87)
slate.cloudColor = rgb(128,133,139)
slate.tint = rgb(239,240,239)
slate.saturation = -0.24
slate.contrast = 0.10
presets.SlateStorm = slate
local clear: any = table.clone(presets.BoldColorClear)
clear.waterColor = rgb(45,137,146)
clear.ambient = rgb(135,119,101)
clear.outdoor = rgb(174,157,134)
clear.shift = rgb(24,14,7)
clear.air = rgb(241,210,184)
clear.decay = rgb(204,166,143)
clear.cloudColor = rgb(249,230,207)
clear.tint = rgb(255,240,222)
clear.saturation = 0.02
clear.contrast = 0.04
presets.GradedClear = clear
local mist: any = table.clone(presets.BoldColorCoastalMist)
mist.waterColor = rgb(69,120,125)
mist.ambient = rgb(114,127,123)
mist.outdoor = rgb(154,171,164)
mist.shift = rgb(8,9,5)
mist.air = rgb(214,231,233)
mist.decay = rgb(148,177,184)
mist.cloudColor = rgb(229,234,231)
mist.tint = rgb(239,248,244)
mist.saturation = -0.10
mist.contrast = 0.05
presets.GradedCoastalMist = mist
-- V14: dry coastal daylight, derived from the approved GradedClear.
local breezy: any = table.clone(presets.GradedClear)
breezy.waterColor = rgb(49,139,153)
breezy.ambient = rgb(124,132,140)
breezy.outdoor = rgb(160,174,187)
breezy.shift = rgb(8,12,16)
breezy.air = rgb(195,220,235)
breezy.decay = rgb(126,176,202)
breezy.tint = rgb(246,250,252)
breezy.cloudColor = rgb(245,249,250)
breezy.brightness = 2.4
breezy.density = 0.22
breezy.haze = 0.9
breezy.cover = 0.45
breezy.cloudDensity = 0.35
breezy.wind = Vector3.new(170,0,0)
breezy.rainIntensity = 0
presets.Breezy = breezy
-- V15 retains V14's neutral-cool grade with more legible coastal cloud cover.
local breeze: any = table.clone(presets.Breezy)
breeze.cover = 0.53
presets.Breezy = breeze
return presets
