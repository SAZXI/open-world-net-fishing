# Atmosphere V8 Clear and Coastal Mist

V8 adds two reversible color grades to the Place1 preview. Original and V6 Bold remain selectable, and V7 Slate Storm remains unchanged. V8 Grade starts in Coastal Mist. Selecting Storm under Grade uses the existing Slate Storm endpoint.

## Five-stage review

1. **Correct first.** Compare Original and V6 at the fixed camera. Original Clear has a cool blue horizon and bright cyan water. V6 gives the dock warmth but pushes the water toward vivid turquoise and the horizon toward red. Original Mist is blue-heavy; V6 introduces a greener water tone while the island remains faint. Neither time nor exposure was changed.
2. **Grade second.** Clear uses a quieter blue-green water and warmer atmospheric colors. The capture shows a blue upper sky and a subdued peach-gray horizon. The dock reads warmer than Original. Mist uses a muted teal water and pale cool haze. Its silver-blue intent is modest in the rendered view, which still reads substantially blue. The lamp remains warm.
3. **Shape luminance and depth.** Inspect the grayscale images and fixed-region measurements below. Clear retains a distinct island silhouette and dock texture. Mist keeps the dock and buoy readable, with the island only faintly separated from the horizon. Its higher horizon and island luminance slightly reduces their separation from the surrounding haze.
4. **Split tones.** The warm lamp is unchanged. Clear's warmer diffuse color is visible on the dock, while Mist retains cooler shadows and a localized warm lamp. No global exposure or time adjustment was made.
5. **Keep it restrained.** Compared with V6, Clear has less saturated-looking water and a less red horizon. Mist remains fairly close to V6 in overall appearance. Neither grade is a visual approval. No further tuning was applied.

## Matched Studio captures

| View | Color | Grayscale |
|---|---|---|
| Original Clear | [Color](evidence/OriginalClear.jpg) | [Gray](evidence/OriginalClear_Gray.png) |
| V6 Bold Clear | [Color](evidence/V6BoldClear.jpg) | [Gray](evidence/V6BoldClear_Gray.png) |
| V8 Clear | [Color](evidence/GradedClear.jpg) | [Gray](evidence/GradedClear_Gray.png) |
| Original Coastal Mist | [Color](evidence/OriginalCoastalMist.jpg) | [Gray](evidence/OriginalCoastalMist_Gray.png) |
| V6 Bold Coastal Mist | [Color](evidence/V6BoldCoastalMist.jpg) | [Gray](evidence/V6BoldCoastalMist_Gray.png) |
| V8 Coastal Mist | [Color](evidence/GradedCoastalMist.jpg) | [Gray](evidence/GradedCoastalMist_Gray.png) |

## Mean relative luminance

| Region | Clear Original | Clear V6 | Clear V8 | Mist Original | Mist V6 | Mist V8 |
|---|---:|---:|---:|---:|---:|---:|
| Dock | .18810 | .16430 | .17874 | .17085 | .16711 | .17325 |
| Midwater | .34200 | .38563 | .36192 | .27575 | .27328 | .28587 |
| Sky | .30206 | .24702 | .27822 | .26556 | .26706 | .28672 |
| Horizon | .36907 | .32164 | .35423 | .27182 | .27304 | .29371 |
| Island | .22129 | .17723 | .20324 | .25087 | .25357 | .27136 |
| Lamp | .69889 | .63167 | .67595 | .62185 | .60814 | .65129 |

The [CSV](evidence/Luminance.csv) includes percentiles and near-black/near-white fractions. The [analysis script](evidence/GradeLuminance.ps1) uses the same fixed scene regions and linearized sRGB luminance calculation as V7. These are screenshot measurements, not renderer HDR data. No sampled region contained pixels below Y=.01 or above Y=.95. This does not rule out individual channel clipping. Native cloud and water details can vary between captures.

## Settings and scope

Exact candidate colors and scalar values are in [Presets.luau](Presets.luau). The client confirmed the V8 color endpoints, and the Mist endpoint matched its non-color values. Both candidates have the same brightness, atmosphere density, offset, haze, glare, cloud cover, cloud density and wind as their V6 counterparts. All previous preset values, including Slate Storm, matched V7. The fixed camera, clock, exposure, lamp and water shape were retained.

The [controller](Controller.luau) retains the single five-second smoothstep writer and current-value retargeting. The [preview](Preview.client.luau) provides reversible selection. Place1 was left in Play on V8 Coastal Mist. No place was saved or published.

Clear's horizon warmth remains restrained under the fixed daylight sky. If a stronger peach horizon or more silver-blue Mist is needed, review that separately. Exposure and time changes were outside this pass and were not applied.
