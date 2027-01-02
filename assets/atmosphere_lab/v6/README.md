# Atmosphere V6 Bold Color

The preview starts on Bold Color Coastal Mist. Original remains selectable. The single five-second controller now blends client Terrain.WaterColor alongside the existing color and lighting channels. It captures the original water color and restores it on Stop.

## Matched captures

| Weather | Original | Bold Color |
|---|---|---|
| Clear | [Original](evidence/OriginalClear.jpg) | [Bold](evidence/BoldColorClear.jpg) |
| Coastal Mist | [Original](evidence/OriginalCoastalMist.jpg) | [Bold](evidence/BoldColorCoastalMist.jpg) |
| Storm | [Original](evidence/OriginalRoughStorm.jpg) | [Bold](evidence/BoldColorRoughStorm.jpg) |

[Full Original-to-Bold Mist blend](evidence/OriginalToBold_MistBlend.mp4)

## Exact Bold Color settings

RGB values are sRGB bytes. The reference notes informed the direction. These values are the approved test inputs, not measured reference colors.

| Property | Clear | Coastal Mist | Storm |
|---|---|---|---|
| Terrain.WaterColor | 27,158,148 | 78,119,121 | 23,58,89 |
| Ambient | 145,116,88 | 110,128,124 | 70,85,105 |
| OutdoorAmbient | 183,155,117 | 147,173,165 | 86,107,133 |
| ColorShift_Top | 48,25,8 | 4,10,8 | 3,8,17 |
| Atmosphere.Color | 252,196,167 | 211,231,224 | 120,137,156 |
| Atmosphere.Decay | 220,148,123 | 130,173,177 | 48,71,98 |
| Clouds.Color | 255,218,178 | 225,232,222 | 118,135,155 |
| TintColor | 255,226,198 | 232,245,239 | 205,224,249 |
| Saturation | .10 | -.14 | -.14 |
| Contrast | .06 | .02 | .14 |

Original WaterColor is (45,122,139) for all three looks. Other Original values match V4. [Presets.luau](Presets.luau) contains both complete palettes.

## Observations

Clear has a peach horizon and warmer dock, with vivid turquoise water. The upper sky remains blue at the fixed clock time. Mist has muted sage-teal water and softer silver-blue distance. Storm has deep navy water and a cool slate sky. The dock remains visible, while the distant island has lower contrast in the darkest view. The warm lamp remains unchanged.

Native cloud and water animation can vary between captures. Camera and scene settings were fixed. No time, brightness, atmosphere density/offset/haze/glare, cloud cover/density, wind or water shape properties were changed.

## Verification

The client water color moved from the Original value through an intermediate value to Bold Mist during the recorded blend. Original and non-color values were checked against V4 with no mismatches. The console was clear. V4 and V5 source and evidence remain intact. No place was saved or published.
