# Atmosphere V5 Color Study

Original preserves V4. Color Study changes only the listed color and correction values. The supplied RGB values are visual candidates informed by the documented Frolicgame observations. No new playback or reference RGB measurement was performed.

The preview starts on Original Coastal Mist. Select a weather and palette in the panel. Both use the same five-second smoothstep controller and can be retargeted while blending.

## Matched endpoint captures

| Weather | Original | Color Study |
|---|---|---|
| Clear | [Original](evidence/OriginalClear.jpg) | [Color Study](evidence/ColorStudyClear.jpg) |
| Coastal Mist | [Original](evidence/OriginalCoastalMist.jpg) | [Color Study](evidence/ColorStudyCoastalMist.jpg) |
| Storm | [Original](evidence/OriginalRoughStorm.jpg) | [Color Study](evidence/ColorStudyRoughStorm.jpg) |

The camera, clock, exposure, brightness, atmosphere density, offset, haze and glare, cloud cover and density, and wind match between palettes. Native clouds and water can vary between captures. The warm marker light and water properties were unchanged.

## Color Study settings

RGB values use sRGB bytes. [Presets.luau](Presets.luau) contains the complete Original and Color Study values.

| Property | Clear | Coastal Mist | Storm |
|---|---|---|---|
| Ambient | 133,119,104 | 111,126,126 | 82,89,96 |
| OutdoorAmbient | 178,170,156 | 152,170,170 | 88,106,120 |
| ColorShift_Top | 24,13,5 | 3,8,7 | 0,4,12 |
| Atmosphere.Color | 225,216,219 | 201,224,220 | 117,144,158 |
| Atmosphere.Decay | 145,181,205 | 140,174,181 | 66,96,118 |
| Clouds.Color | 255,231,218 | 225,234,232 | 145,163,176 |
| TintColor | 255,242,225 | 239,250,246 | 218,236,245 |
| Saturation | .08 | -.08 | -.15 |
| Contrast | .03 | .02 | .12 |

## Visual observations

Clear has a warmer dock and a slight pastel horizon shift. Mist is a little greener and retains the softened distant island. Storm has a deeper blue-slate horizon and darker foreground shadows. The dock edge and warm marker remain readable in these captures. The sparse Clear clouds limit how much of the pastel cloud color is visible.

## Verification

All six endpoint screenshots were captured in Place1 Play at the same camera. A cross-palette midpoint retarget reached Original Coastal Mist. Original values and the non-color Study values were checked against V4 with no mismatches. The console was clear.

V4 remains intact and disabled as a preview runner. V5 uses one active controller. The preview was returned to Original Coastal Mist. No place was saved or published. Felix's palette decision remains pending.
