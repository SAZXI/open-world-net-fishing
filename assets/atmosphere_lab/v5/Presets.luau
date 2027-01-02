--!strict
-- Fixed-camera atmosphere comparison. RGB values are sRGB bytes.
export type Preset = {
    brightness: number, ambient: Color3, outdoor: Color3, shift: Color3,
    density: number, offset: number, haze: number, glare: number,
    air: Color3, decay: Color3, cover: number, cloudDensity: number,
    cloudColor: Color3, tint: Color3, saturation: number, contrast: number, wind: Vector3,
}
local rgb = Color3.fromRGB
local original: {[string]: Preset} = {
    Clear = {
        brightness=2.4, ambient=rgb(110,106,101), outdoor=rgb(151,163,177), shift=rgb(12,8,2),
        density=0.24, offset=0.15, haze=1.1, glare=0.12,
        air=rgb(199,223,237), decay=rgb(128,173,207), cover=0.32, cloudDensity=0.38,
        wind=Vector3.new(80,0,0), cloudColor=rgb(255,244,227), tint=rgb(255,249,237), saturation=0.04, contrast=0.02,
    },
    CoastalMist = {
        brightness=2.1, ambient=rgb(112,119,124), outdoor=rgb(151,166,175), shift=rgb(3,5,6),
        density=0.48, offset=0.02, haze=2.3, glare=0.04,
        air=rgb(204,222,226), decay=rgb(155,184,194), cover=0.54, cloudDensity=0.38,
        wind=Vector3.new(160,0,0), cloudColor=rgb(223,230,230), tint=rgb(240,249,251), saturation=-0.10, contrast=0,
    },
    RoughStorm = {
        brightness=1.25, ambient=rgb(82,89,96), outdoor=rgb(106,116,125), shift=rgb(0,2,5),
        density=0.34, offset=0.08, haze=2.1, glare=0.02,
        air=rgb(142,157,166), decay=rgb(94,113,130), cover=0.82, cloudDensity=0.5,
        wind=Vector3.new(200,0,0), cloudColor=rgb(175,185,192), tint=rgb(229,234,238), saturation=-0.22, contrast=0.08,
    },
}

-- Color Study changes only the color channels of the approved Original.
local study: {[string]: {[string]: any}} = {
    Clear = {
        ambient=rgb(133,119,104), outdoor=rgb(178,170,156), shift=rgb(24,13,5),
        air=rgb(225,216,219), decay=rgb(145,181,205), cloudColor=rgb(255,231,218),
        tint=rgb(255,242,225), saturation=0.08, contrast=0.03,
    },
    CoastalMist = {
        ambient=rgb(111,126,126), outdoor=rgb(152,170,170), shift=rgb(3,8,7),
        air=rgb(201,224,220), decay=rgb(140,174,181), cloudColor=rgb(225,234,232),
        tint=rgb(239,250,246), saturation=-0.08, contrast=0.02,
    },
    RoughStorm = {
        ambient=rgb(82,89,96), outdoor=rgb(88,106,120), shift=rgb(0,4,12),
        air=rgb(117,144,158), decay=rgb(66,96,118), cloudColor=rgb(145,163,176),
        tint=rgb(218,236,245), saturation=-0.15, contrast=0.12,
    },
}
local presets: {[string]: Preset} = {}
for name, base in original do
    presets["Original" .. name] = base
    local candidate: any = table.clone(base)
    for key, value in study[name] do candidate[key] = value end
    presets["ColorStudy" .. name] = candidate
end
return presets
