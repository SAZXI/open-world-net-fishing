--!strict
-- Fixed-camera atmosphere comparison. RGB values are sRGB bytes.
export type Preset = {
    brightness: number, ambient: Color3, outdoor: Color3, shift: Color3,
    density: number, offset: number, haze: number, glare: number,
    air: Color3, decay: Color3, cover: number, cloudDensity: number,
    cloudColor: Color3, tint: Color3, saturation: number, contrast: number, wind: Vector3,
}
local rgb = Color3.fromRGB
local presets: {[string]: Preset} = {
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
return presets
