---
title: Fishnett VFX Design Studies
status: reference
area: references
updated: 2026-12-17
tags: [vfx, roblox, art-direction]
---

# Fishnett VFX Design Studies

> **Catch result:** Glowtide Crest is the signature reveal for Double Rare and Super Rare only. It is not a permanent HUD or a new rarity mechanic. Low FX and Reduced Motion remain in scope; physical low-end phone and live audio checks are open. See [[Current Build and Next Steps]].

These are proposed art studies for the fishing game. They describe possible visual treatments and review methods. They do not change gameplay, balance, assets or the current implementation. See [[VFX Learning Reference]] for the underlying techniques.

## 1. Casting and hauling

The net is the main action. The trajectory should remain readable against bright sky, dark water and the player's avatar. The current `NetVisualController` already animates the cast, soak and haul and builds the splash locally from server visual events.

| Phase | Visual study | Review |
| --- | --- | --- |
| Launch | Brief directional arc, expanding net silhouette and visible tether | Check near and far casts from the normal camera |
| Impact | Surface-aligned rings, sparse upward droplets and a short crown | Check shoreline clipping and overlap with fish shadows |
| Soak | Gentle bob and slight rotation | Check that the water remains calm and the net stays legible |
| Catch | Small localized dip and pulse | Check that repeated catches remain readable without flashing |
| Haul | Cinch, accelerate toward the player and lift near the end | Check the tether and fish at short and long haul durations |

The current splash uses two 16-segment rings and four droplets. The second ring starts after 0.14 seconds. The ring durations are 0.65 and 0.60 seconds, and droplets last 0.42 seconds. These are source values. A crown is a study proposal.

### Estimate concurrency

For the splash alone, the source implies 32 ring Parts and four droplet Parts per cast. The approximate Part-seconds per splash are 16 × (0.65 + 0.60) + 4 × 0.42 = 21.68. The corresponding Heartbeat connection-seconds are 0.65 + 0.60 + 4 × 0.42 = 2.93.

If four splashes arrive per second steadily, the estimated average is about 87 temporary Parts and 12 Heartbeat connections per client. A synchronized burst can be much larger. This estimate excludes containers, net models, catch pulses, delays in scheduling and other effects. It is not a frame-time measurement. The server currently broadcasts visual actions to all clients, so distance and concurrency matter.

### Compare alternatives

Compare the existing segmented ring with a single surface-aligned mesh ring and a texture-based ring. Hold camera, radius, duration and color constant. Inspect edge quality, clipping, setup cost and frame time. A mesh may reduce instance updates while changing the visual shape and asset requirements. Choose only after testing the actual scene.

## 2. Fish and mutations

`FishVisualRigUtil` adds the primary mutation's body tint and attaches local `MutationVfx`. A second mutation adds its own detail at a smaller scale.

| Mutation | Visual treatment |
| --- | --- |
| Gold | Brass tint with a traveling flank glint and small flecks |
| Bubble | Translucent bubbles rise from the gills |
| Moss | Rooted kelp fronds sway along the back |
| Frost | Embedded dorsal ice with falling crystals |
| Lantern | A warm light near the gills pulses and sheds embers |
| Coral | Rooted pink branches sway together |
| Storm | A diagonal flank charge pulses and sheds wake sparks |
| Star | Three points on each flank brighten in sequence |
| Shadow | A dim body with a concentrated violet tail wake |
| Rainbow | The body and a fixed sheen along each flank cycle through the spectrum |

Particle rates scale down on touch devices. Nearby motion updates each frame and beyond 24 studs updates at 20 Hz. Effects switch off beyond 45 studs, and reduced motion holds the shapes in a fixed pose and disables continuous emitters. The haul reveal adds a short particle bloom.

### References

[Roblox particle emitters](https://create.roblox.com/docs/effects/particle-emitters) explains texture choice, fading, lifetime, shape, and overdraw. [Riot Games visual effects](https://www.riotgames.com/en/artedu/visual-effects) provides further visual development references. [[Fisch Mutation VFX Catalog]] remains a reference for readability and motion. No external game assets are copied.

The Studio gallery uses a Minnow for all ten effects. Check the treatments on other species and during a full catch and haul.

## 3. Hotspots and world events

Hotspots already have rings and rising sparkles in `FishShadowVisualController`. The current world event configuration includes Glowtide Surge, Night Drift, Deep Frenzy and Storm Surge. Each has its own tint and mote colors.

For a proposed visual hierarchy, keep hotspot rings local to the actionable area. Use a broader, slower atmosphere change for a world event. During a warning, gradually introduce the event color. During the active phase, maintain a stable cue. On exit, fade toward the current weather state. Test an event during rain, dusk and a net impact so the layers remain distinguishable.

Glowtide Surge's configured cyan-to-warm mote palette offers a starting point. Avoid making every mote as bright as the hotspot cue. Use event state and existing configuration when designing a future implementation.

## 4. Water, weather and boats

The ocean controller already has quality tiers, underwater motes and beams, and rain ripples. The world environment controller drives camera-local weather emitters. Proposed boat-wake study directions include a narrow stern trail at low speed and wider, broken foam at higher speed.

Inspect the wake from behind, sideways and during a turn. Check the fixed gameplay water plane and visible wave surface separately. Fade the wake as the boat slows. Test shelter at the islands, underwater transitions and low-quality ocean fallback. Visual foam should not determine buoyancy or movement.

For rain, compare streak angle, density and nearby impacts. Preserve a clear view of fish and casting targets. Evaluate camera movement under shelter so particles do not appear to drag with the viewer. Check night lighting and the bright daytime sea.

## 5. Review and evidence

For each proposed effect, capture a short sequence at the normal camera distance and inspect its key frames. Record the scene, graphics setting, device and number of simultaneous effects. Compare an effects-off baseline with the same scenario. Report frame-time distribution, memory and visible defects alongside visual judgments.

Check rapid repetition, player departure, cancellation, respawn and streaming. For remote effects, verify server-owned outcomes and client-only presentation. Record whether a result came from source inspection, a synthetic study, Studio or a target device.

The estimates and treatments in this note are design studies. They have not been measured in a production playtest. Relevant sources include `NetVisualController`, `FishVisualRigUtil`, `FishShadowVisualController`, `WorldEnvironmentController`, `OceanWaveVisualController` and `WorldEventConfig`.

## P1 implementation

- `BoatWaterVfx` follows nearby hulls with broken waterline foam, stern wakes, bow and reverse spray, docking ripples and lantern reflections. It limits active boats to 12 on desktop and 6 on touch devices.
- `OceanSurfaceVfx` adds local surface accents to existing weather and event lighting. Glowtide uses curling arcs, Night Drift uses paired strokes, Deep Frenzy uses teal and coral arcs, and Storm Surge uses wind-facing chevrons. Warning and exit strength follow the existing event blend.
- `NetThemeVfx` draws brief cast, impact, bite and haul accents from the approved motifs in `NetVisualMotifs`. It covers all 15 active nets and limits concurrent accents.

Studio checks exercised all 15 net impact messages, all four weather types and all four event visuals using test state messages. Boat checks covered forward and reverse spray, waterline foam, the desktop boat limit and cleanup. Event and net test objects cleared afterward. These checks used Studio and synthetic inputs. Physical mobile performance and live multiplayer visibility still need device and multiplayer testing.

## 6. Worked review cases

### A splash looks like a glowing target

Inspect the ring silhouette, color and timing separately. A uniformly bright closed circle can resemble a targeting marker. Compare a lower-value ring with a short crown and fewer droplets. Check that the effect still communicates impact in daylight. Preserve a distinct targeting marker if one is already used for aiming.

### A rare fish is hard to identify

Compare the fish with mutation effects disabled, then with one mutation and two. Inspect its silhouette and palette at normal distance. If the outline obscures the body, reduce the fill or move accents to a few landmarks. Test the cue in grayscale and against both shallow and deep water.

### Storm rain hides the cast target

Compare rain disabled with rain enabled at the same camera angle. Reduce the projected coverage near the center of the view, shorten streaks or lower their density. Check that the weather still reads at the edges. Test the sheltered island and outer sea separately.

### Several players cast together

Record a baseline and a synchronized burst. The source-derived 36 Parts per splash describe allocation, while frame-time measurements reveal the actual cost. Inspect CPU updates, GPU transparency and memory separately. If a change helps, repeat it with distant casts and with the same visual quality target.

### A water ring flickers

Inspect the ring at grazing angles and against the actual water surface. Check coplanar depth fighting, wave intersections and segment gaps. Compare a small surface offset and a surface-aligned mesh. An offset that works in a still can look detached during a swell.

### A glowing event overwhelms the scene

Compare the event with ordinary weather and with a hotspot active. Keep the actionable hotspot clear. Reduce broad bloom or mote brightness, then review the warning and active transitions. Test whether the event remains understandable with reduced motion and without relying on color alone.

## 7. P2 and P3 implementation

- UnderwaterDetailVfx samples anchored surfaces for moving caustics and uses pooled bubbles. Depth, daylight, weather and the wave quality tier control visibility and density.
- NauticalFeedback displays brief notifications for confirmed rewards, license levels, upgrades and cosmetic equipment. ShowcasePulse adds a local water glint when a displayed fish changes.
- StoryUiController animates the episode unlock banner and dialogue progress using the existing story state.
- ShorelineVfx samples nearby shoreline geometry for broken foam strokes. DistantLandmarkVfx adds distance and time-of-day cues to existing landmarks as their geometry streams in.
- Studio checks covered underwater visibility and surface exit, a streamed raft cue, day/night lighthouse brightness, reward and cosmetic notifications, story progress, and showcase pulse cleanup. The shoreline sampler produced visible strokes in the runtime instance check. Its viewport capture was blank, so shoreline appearance still needs visual review. Tests used temporary runtime inputs. Mobile performance and multiplayer behavior remain unverified. No place was saved or published.
