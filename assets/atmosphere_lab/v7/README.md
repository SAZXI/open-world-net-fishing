# Atmosphere V7 Slate Storm

Slate Storm is a reversible additional Storm endpoint. Original and V6 Bold remain selectable. Clear and Coastal Mist retain their V6 values. The single five-second controller is unchanged apart from its startup endpoint.

## Matched evidence

| View | Color | Grayscale |
|---|---|---|
| Original Storm | [Color](evidence/OriginalStorm.jpg) | [Gray](evidence/OriginalStorm_Gray.png) |
| V6 Bold Storm | [Color](evidence/V6BoldStorm.jpg) | [Gray](evidence/V6BoldStorm_Gray.png) |
| Slate Storm | [Color](evidence/SlateStorm.jpg) | [Gray](evidence/SlateStorm_Gray.png) |

[Luminance measurements](evidence/Luminance.csv) and [analysis script](evidence/GradeLuminance.ps1) use fixed scene-only regions of the actual Studio screenshots. The camera, lighting intensity, clock, exposure, haze, cloud coverage and water shape were held fixed. Native cloud and water animation can vary.

## Exact Slate endpoint

RGB values are sRGB bytes. WaterColor 47,77,83. Ambient 88,91,96. OutdoorAmbient 115,123,126. ColorShift_Top 14,10,6. Atmosphere.Color 139,145,151. Decay 72,81,87. Clouds.Color 128,133,139. TintColor 239,240,239. Saturation -0.24. Contrast 0.10. [Presets.luau](Presets.luau) contains the source.

## Result

Slate is visibly less saturated and less blue than V6 Bold. Water remains cool and somewhat blue in the fixed scene. The dock and lamp read clearly. The distant island is soft and has modest contrast against the horizon. The warm lamp remains distinct without a global warm tint.

Mean relative luminance from the sampled screenshot regions

| Region | Original | V6 Bold | Slate |
|---|---:|---:|---:|
| Dock | .05348 | .03273 | .04939 |
| Midwater | .15055 | .02597 | .05327 |
| Sky | .19250 | .11249 | .14010 |
| Horizon | .09710 | .04656 | .06523 |
| Island | .06961 | .04430 | .05799 |
| Lamp | .55428 | .46863 | .55725 |

These are linearized sRGB screenshot luminances, not scene-linear HDR measurements. The sampled regions had no pixels below Y=.01 or above Y=.95. This does not prove the renderer has no clipped channels or that all viewpoints retain detail.

## Scope and verification

The client reported the exact approved Slate colors. Non-color settings matched V6, and all prior preset values matched. The console was clear. Place1 remains on Slate Storm for review. No place was saved or published.

No exposure or time adjustment was applied. If greater island separation or shadow detail is needed, review that separately before changing the approved lighting settings.

See [the grading workflow](Grading Workflow.md).
