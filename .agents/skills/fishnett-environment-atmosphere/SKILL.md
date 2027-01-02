---
name: fishnett-environment-atmosphere
description: Design, implement, or visually review Fishnett's outdoor lighting, coastal weather, regional atmosphere, and world-event sky or water effects in Roblox. Use for horizon readability, natural transitions, and water-only VFX; not for terrain geometry or fishing balance.
---

# Fishnett environmental atmosphere

## Choose what the player should see first

For fishing, preserve the pier, fish silhouettes and cast target. The weather should read from the horizon before particles are visible. Work in three bands: readable foreground, a distinct water or shoreline cue in the middle, then softer silhouettes and cloud shapes in the distance. Pick one sky cue and one surface cue per event instead of stacking several unrelated effects.

Study references at matching viewpoints. Label what is visible separately from how you would implement it; Frolic's footage demonstrates color separation and weather contrast, not its source code. The useful comparison: Sunshower keeps bright sky and sparse rain; Rain cools the distance; night uses a few local highlights rather than making everything glow.

## Layer the look, not the mechanics

- Start with the authored time of day and regional palette. Let base weather own light direction, cloud structure and precipitation; mist is a separate depth layer. Add event color or motion without replacing the regional identity. A visual override must not change server weather, catch odds, wave physics, or the cast waterline.
- Read the live composition in `WorldEnvironmentController.luau` before tuning. Its `Atmosphere` and Terrain `Clouds` already blend region, weather, time and event. Do not create a second controller that writes the same properties. Start with cloud cover and density, then use horizon color and haze to separate distance; tune exposure or bloom last. Cloud tint depends on lighting too. Verify any newer Atmosphere property against the installed Studio version before using it.
- Give each region a recognizable sky-to-water relationship rather than a screen-wide hue shift: warm clear Sunny Island, slate and amber Lantern Harbor, wind-washed Driftshore, open blue Bluewide, cooler/deeper Deep Reef and misty Sunken Reach. Use current zone config, not these descriptions, for exact colors and boundaries.
- Do not use sky billboards, repeated smoke puffs or decorative light columns as substitutes for natural weather. Keep a real landmark legible through the haze. For an event meant to be visible from shore, test the actual horizon in the camera direction players use.
- For water-only VFX, prefer a small pool of point emitters at individually validated positions. Use `OceanWaterQuery` to reject land and blocked water and `SampleVisibleHeight` to follow the displayed surface. Avoid wide camera-following emitters and uncontrolled horizontal velocity. Disable and clear before reassignment and when leaving the active state; never place decoration where it can be confused with the cast reticle or a real hotspot. Use the existing quality tiers and keep the primary silhouette legible without bloom.

## Review before generalizing

Get an authorized one-event pilot in Studio before rolling out a look. Lock the same camera, time, weather, graphics tier and exposure for baseline and candidate. On Sunny Island use (1) the pier approach at eye height, (2) the overhead casting view, and (3) the open-water boat view when the event extends offshore. Capture activation, steady state and exit separately. Repeat at low graphics and with Reduced Motion; also cross a shore edge, pass over dock decking and enter/leave the water. Confirm the effect clears on event change and that clear weather returns cleanly.

Reject a direction if it depends on its HUD label to read, makes ordinary sunlight look like a colored filter, puts decoration on dry surfaces, or competes with the fishing cue. Use controlled A/B captures rather than adding more effects to fix an unclear first pass. An Argon build is packaging evidence; report a visual pass only after seeing it in the running place. Follow the repository's test and save permissions.

## References

- [Roblox Atmosphere](https://create.roblox.com/docs/environment/atmosphere): aerial perspective, density, offset, haze, glare and scattering color.
- [Roblox dynamic clouds](https://create.roblox.com/docs/environment/clouds): coverage and density are distinct; clouds render under Terrain and respond to lighting.
- [Roblox post-processing](https://create.roblox.com/docs/environment/post-processing-effects) and [performance](https://create.roblox.com/docs/performance-optimization/improve): compare at the intended graphics settings and measure rendering cost.
- Fishnett's Frolic weather breakdown and Pixar Color and Attention Study are in `myrobloxgame/docs/06_References/`; use the current World Events and Weather notes for implemented behavior.
