# Atmosphere V12 world-space rain study

V12 is a first depth and motion candidate. The V9 weather fields remain exact, including V8 Clear and Coastal Mist and V7 Slate Storm. [Presets](Presets.luau) and [Controller](Controller.luau) are byte-identical to V11. The default remains Coastal Mist and the single five-second smoothstep supports retargeting. V11 remains the reversible control.

## Workflow

1. **Depth layers.** [Rain](Rain.luau) creates stationary world-space emission regions. The origins do not follow the camera. Near, middle and distant regions use adjacent tilted tiles to aim the initial velocity while keeping origin heights bounded. Native particles retain world motion and depth testing.
2. **Gravity and spacing.** Initial downward speed varies by tile from approximately 65 to 85 studs/sec. Horizontal velocity points +X, matching the approved wind, and is capped near 50 studs/sec. Acceleration is (0, -30, 0). Lifetime is derived per tile from its lowest emission height and fastest downward speed, with a short range and fading ends. Calculated lifetimes span approximately 0.62–0.81s. Native spread is 1 degree. Some drops may fade slightly above the surface.
3. **Rhythm.** Each layer uses continuous noise sampled at 10 Hz, with independent time offsets. Factors stay within ±10% and are weighted to preserve the 600/sec total at full intensity. There are no synchronized bursts. The existing weather scalar fades emission to zero.
4. **Surface interaction.** Splashes and ripples are deferred.
5. **Material and light response.** Wet materials and grading changes are deferred. V11 silver-gray particle color and lighting are retained.

## Geometry and rates

Coordinates below describe projected emission footprints in world studs. The emitter boxes tilt, so actual origin heights vary around the listed center.

| Layer | X | Z | Center Y | Tiles | Nominal rate/sec | Size |
|---|---|---|---:|---:|---:|---:|
| Near | -65 to -15 | 10 to 52 | 70 | 4 | 140 | 0.27 |
| Middle | -50 to 50 | -60 to 10 | 72 | 5 | 240 | 0.40 |
| Distant | -85 to 85 | -180 to -60 | 73 | 9 | 220 | 0.45 |

The near footprint was moved upwind and extended over the dock edge because the source dock is centered at (-12, 2.4, 52), with a 9×1×31 stud size. Without this adjustment, the wind carried near drops away from the dock before reaching it. The distant sizes were kept modest after a larger trial produced conspicuous rods in a close alternate view.

At full Storm intensity the client read back approximately 600/sec across 18 native emitters. Layer rates vary around their nominal values. The engine does not expose the actual rendered count in this check. The calculated mean lifetime gives roughly 425 active drops before native limits. Clear and Mist read zero with emission disabled.

## Evidence and limits

- [V11 control still](../v11/V11Storm.jpg) and [normal-speed transition](../v11/V11-Transition.mp4) use the same default camera as [V12 Storm](FinalDefault.jpg) and [V12 transition](FinalTransition.mp4).
- [Camera study](FinalCameraStudy.mp4) translates and rotates the camera independently of the rain. All 18 emitter transforms were unchanged across the scripted camera move.
- Alternate views [close](FinalCloseRain.jpg), [middle](FinalMidRain.jpg), [far](FinalFarRain.jpg) and [under the dock](FinalUnderDock.jpg) show the full effect. [Near](FinalLayerNear.jpg), [middle](FinalLayerMiddle.jpg) and [distant](FinalLayerDistant.jpg) were captured separately at the default camera by temporarily hiding the other layers, then restoring them.
- The dock and buoy remain readable. No streaks appeared across the opaque underside in the under-dock frame. Rain beyond its edge was sparse, so that frame alone gives limited evidence of occlusion. The distant layer is faint, and close alternate views can still show a large native streak. The visual depth cue is therefore less certain than the verified stationary transforms.
- If Felix finds depth insufficient, a next study could use pooled world-space streak geometry with per-drop distance fading and explicit surface termination. That technique was not added here.
- Earlier placement and size trials are retained in [initial evidence](initial_evidence). Their captures predate the final upwind placement and should not be used as the final comparison.

## Desktop sample

Two brief dry/wet pairs in the final build varied substantially. The first mean frame intervals were 43.04/31.61 ms with P95 40.59/67.20 ms. The repeat was 18.04/16.77 ms with P95 23.15/20.87 ms. Reported memory also varied from roughly 679 to 1108 MB. These noisy client-wide samples cannot isolate rain GPU cost or establish a reliable performance delta.

Place1 is left in Play on Storm at the default camera. Console output was clear. To roll back the lab preview in Edit, disable the V12 runner and enable the preserved V11 runner. No place was saved or published.
