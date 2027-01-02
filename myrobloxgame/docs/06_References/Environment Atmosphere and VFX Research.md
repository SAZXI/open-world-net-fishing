---
title: Environment Atmosphere and VFX Research
status: reference
area: references
---

# Environment Atmosphere and VFX Research

## Research findings

- [The National Gallery on aerial perspective](https://www.nationalgallery.org.uk/paintings/glossary/aerial-perspective) describes gradual tonal and color changes with distance. In a harbor view, compare the near pier, far island and horizon. Preserve intermediate values so the depth transition feels continuous.
- [NVIDIA's water simulation chapter](https://developer.nvidia.com/gpugems/gpugems/part-i-natural-effects/chapter-1-effective-water-simulation-physical-models) separates large geometric waves from smaller surface detail. Independent wave motion avoids a single visibly sliding pattern. Depth and viewing angle influence opacity and reflection in its example. Filter detail that the mesh cannot represent. These are general rendering lessons from an older shader pipeline, not Roblox shader features to enable.
- [Pixar lighting lessons](https://www.khanacademy.org/computing/pixar/art-of-lighting/introduction-to-virtual-lighting/v/light-quality) describe light through intensity, color and softness. For Fishnett, use these as separate decisions when lighting a dock. Check the shadow side of the fish and the dock entrance before adjusting the whole scene. The course also covers color scripts and master versus shot lighting.
- [Valve's Dota 2 character art guide](https://help.steampowered.com/en/faqs/view/9334-YDXV-8590) emphasizes silhouette, value grouping, restrained saturation and areas of rest. Its character-specific gradients need not be copied onto scenery. Apply the broader principle to a pier view by keeping the fishing target distinct from the water and concentrating fine detail near landmarks.
- [GDC Lighting Design for Level Designers](https://gdcvault.com/play/1016450/Lighting-Design-for-Level) frames lighting as a way to connect spatial design with player behavior. The session description was reviewed; this note does not claim a full video analysis.
- [Roblox atmospheric effects](https://create.roblox.com/docs/environment/atmosphere) distinguishes density, offset, haze, color, glare and decay. Density affects terrain visibility. Haze and color shape the horizon; glare requires haze, and decay also requires glare. The current guide describes StartDistance. Verify engine support before adopting it.
- [Roblox clouds](https://create.roblox.com/docs/environment/clouds) distinguishes cover from density. Clouds render under Terrain and respond to scene lighting. Test both controls independently against a fixed camera.
- [Roblox lighting](https://create.roblox.com/docs/environment/lighting) separates exposure, brightness, ambient color, shadows and environmental response. Evaluate local lights against the global lighting at both day and night.
- [Roblox particles](https://create.roblox.com/docs/effects/particle-emitters) describes shape, lifetime, speed, opacity and blending. Large overlapping transparent particles cost GPU fill rate. Flipbooks can be disabled on low-memory devices. Rain splashes need carefully placed surfaces.
- [Roblox beams](https://create.roblox.com/docs/effects/beams) describes attachment orientation, width, curvature and facing. Inspect from the side and end-on to detect thin or disappearing strips.
- [Roblox trails](https://create.roblox.com/docs/effects/trails) records the motion between two attachments. Their spacing controls width. Use a fading trail for a moving net or wake and check its shape during turns.
- [Post-processing](https://create.roblox.com/docs/environment/post-processing-effects) separates bloom, color correction, depth of field and sun rays. Test bloom for bright accents and keep blur away from active fishing views. Camera effects can be local to a player.
- [Performance guidance](https://create.roblox.com/docs/performance-optimization/improve) recommends limiting expensive frame callbacks and cleaning up connections and retained tables. Measure script time, rendering and memory separately as effects repeat.

## Design decisions for Horizon

1. Choose the player's first read, such as the net landing point or harbor entrance. Sketch foreground, middle distance and horizon in grayscale. Keep the near silhouette clear and let distant forms soften progressively.
2. Establish the light direction and shadow values. Compare the same view at clear noon, dusk and rain. Adjust cloud cover and density, then atmosphere and local lights. Use post-processing only after checking the scene without it.
3. Give each weather state a distinct combination of cues. A sunshower can retain bright sky with sparse rain; squalls can use a muted horizon and angled streaks. Keep mist independent where the existing weather state supports it.
4. Build an effect with a main shape, supporting motion and a few accents. For a net impact, use a brief splash, falling droplets and a delayed fading ring. Compare timing with accents disabled. Check the ring on the visible water surface at oblique angles.
5. Review gameplay framing, low graphics and reduced motion. Compare identical views with effects on and off. Record frame times and screen coverage under overlapping casts before making performance claims.

## Practice and review

### Water comparison

Compare three studies of the same shoreline with the camera fixed. Start with broad waves alone, add a finer moving pattern at a different direction and speed, then reduce the fine pattern toward the horizon. Inspect the shoreline at a grazing angle and from above. Keep fish silhouettes visible in the shallows. Roblox's available water and mesh controls differ from the shader in NVIDIA's chapter, so treat this as a visual experiment.

Use the existing environment controller and configuration as the production owners of lighting and weather. Study in a separate preview before changing production. Keep cosmetics independent of catch odds and water physics.

For a useful comparison, hold camera, time, weather and graphics constant. Change one variable at a time, then inspect the combined result. Record what is visible, what remains ambiguous and the next adjustment. Review Sunny Island's pier approach, casting view and offshore boat view. Check entry, steady state and exit for events.

These are research-based recommendations. No new Studio visual or performance test was run for this research.

Related notes include [[Fishnett VFX Design Playbook]], [[Frolicgame Roblox Weather System Reference]], [[Pixar Color and Attention Study]] and [[Underwater Scene Art Practice Guide]].
