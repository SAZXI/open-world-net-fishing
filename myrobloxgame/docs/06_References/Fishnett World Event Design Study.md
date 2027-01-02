---
title: Fishnett World Event Design Study
status: reference
area: references
updated: 2026-12-27
---

# Fishnett World Event Design Study

The Tide Signal tells players an event is happening. The water and sky establish its identity. World Status and real hotspot markers tell players where they can benefit. Give these layers different jobs so the scene stays readable during a cast.

## What the current source does

- `WorldEventService` runs server-wide warning and active phases. Warnings last 15–20 seconds. Active phases last 150–180 seconds. Zone bonuses differ by event, and hotspots are spawned by separate gameplay logic.
- `WorldStatusUiController` shows a temporary Tide Signal and keeps the event details available in World Status. The compact active announcement takes the first item from the configured event summary. That makes the opening phrase especially important.
- `WorldEnvironmentController` already layers event-specific lighting, water color, atmosphere, particle profiles and sky geometry over weather and time of day. `OceanSurfaceVfx` adds event-specific shapes near the camera with a smaller patch count on touch devices. Those patches use water samples near the camera, so their positions do not indicate fishing rewards.
- The environment controller retains the outgoing lighting, water and sky profile through the exit fade. The previous fallback to Glowtide could tint the tail of another event. Warnings now build from 12% to 35% visual strength on the server countdown before the active ramp.
- Event companion audio is deferred in [[World Events]]. The audio studies below are original one-shots for evaluating onset and texture.

## Event direction

| Event | Water and sky | Information players need | Sound study |
| --- | --- | --- | --- |
| Glowtide Surge | Roll cyan light through a wide, slow arc. Keep gold flecks sparse and let the horizon veil support the water. | Star, Rainbow and Lantern mutations are favored. Sunken Reach has an additional bonus. | Bright water shimmer with a short rising ring. |
| Night Drift | Stretch paired wakes with a consistent direction and long spacing. Keep the cool sky veil soft enough for dock edges to read at night. | Faster outer-water bites and increased Bubble and Frost weights. | Soft wash with a hollow falling resonance. |
| Deep Frenzy | Use compact, broken bursts for the feeling of fish stirring the water. Treat offshore pillars as broad atmosphere and reserve hotspot markers for actual schools. | Lead with the outer-water luck and hotspot bonuses. Coral and Moss are favored. | Rising, irregular bubble pops with a short sea wash. |
| Storm Surge | Use wind-aligned strokes and a darker horizon. Keep rain contrast low around the aim area and provide a steady sky cue with reduced motion. | Storm mutation boost, wider Challenge timing window and Storm Net synergy. | A gust followed by one short distant rumble. |

Tide Signal warnings now show a short fishing hint. Night Drift and Deep Frenzy point to outer waters. Storm Surge points to the Storm Net perk. During surges, regular weather surface strokes become quieter. Storm chevrons follow world wind and the surface motifs hold a steady shape in reduced motion while following the waves.

### Deep Frenzy’s offshore cues

Two sky pillars point toward the approaches to Driftshore and Bluewide. The
game draws a distant pillar up to 680 studs away along the bearing to its
target so it has a better chance of staying legible through haze. Each pillar
fades as players get close, leaving the casting view clear for actual hotspot
effects. The pillars use steady texture and brightness with reduced motion.

![Plan view of the two Deep Frenzy bearings](../../../assets/vfx_study/deep-frenzy-bearings.png)

The approaches are about 64° apart from the illustrated Sunny Island review
point at X 385, Z −405. Review each route separately on narrow screens.

Studio confirmed the target points are valid water in their respective zones
and checked that the displayed pillars preserve the intended bearing from
two positions. The probe also checked the near fade and reduced-motion
texture settings. The first distant viewport preview did not show a readable
cue, which motivated the shorter display distance. The revised captures came
back blank, so the new brightness and scale still need a gameplay view.

## Design the transition

1. During Warning, lead with the name and countdown. Start with one restrained environmental cue. In a prototype, let that cue build according to elapsed warning time so a late join sees the correct stage.
2. At Active, give the existing event shape a clear arrival. Match one short local sound to the activation message. Deduplicate by event ID and phase start and skip the onset for stale join snapshots.
3. During Active, let the atmosphere hold while players fish. Keep the net, fish and actionable hotspot visible against the event. In low graphics or reduced motion, preserve a stable shape and the text countdown.
4. On exit, lower water, sky and ambience toward the current weather and time of day. Check transitions when weather changes during the event and when staff manually replace an event.

## Audio studies

Generate with `node assets/sfx_study/generate.mjs --world-events`. This mode writes four event WAVs under `assets/sfx_study/renders`. Run `node assets/sfx_study/check.mjs` for file format, clipping and boundary measurements.

[Glowtide](../../../assets/sfx_study/renders/event-glowtide.wav) · [Night Drift](../../../assets/sfx_study/renders/event-night-drift.wav) · [Deep Frenzy](../../../assets/sfx_study/renders/event-deep-frenzy.wav) · [Storm Surge](../../../assets/sfx_study/renders/event-storm-surge.wav)

The SFX Study Lab offers a solo cue and two versions of the same fishing mix. Both mixes play the shore loop, a net splash and a short catch confirmation at the same times and gains. One adds the event cue. The four event gains are adjusted to comparable RMS as a starting point for listening.

In the synthetic mix, the first 100 ms of each fishing cue measured at least 5 dB above the combined shore and event audio. Storm Surge gave the catch confirmation the least room. Combined peaks ranged from −4.2 to −2.9 dBFS before master gain. These measurements cover signal levels only. Replay the Storm Surge comparison first on small speakers to check whether the rumble masks the confirmation.

The name and phase must remain understandable with audio muted. If a sound represents a real hotspot, place it at that location and audition near and far. Treat the activation sound as local announcement feedback.

## Review priorities

1. Start with Deep Frenzy. From Sunny Island, verify players understand where to go. Offshore, verify they can distinguish broad event atmosphere from a real hotspot. Compare with color removed and audio muted.
2. Check Glowtide, Night Drift and Storm Surge at daytime and dusk with the same framing. Compare Warning, Active and exit against neutral weather and a squall. Look for a flash of the Glowtide palette at exit and for rain or bloom that obscures casting.
3. Repeat with a narrow mobile view and reduced motion, then check late joins, duplicate state messages and event replacement. Compare frame time with comparable nets, fish and weather active before adjusting effect budgets.

## Sunny Island Play Solo results

Studio Play Solo used the current synced event source, the built-in event
commands and the Sunny Island promenade and fishing pier. The Deep Frenzy
warning showed “Fish outer waters” and the countdown. The active event was
clear in the HUD and changed the water and atmosphere. Both offshore pillars
were enabled, but the daylight captures showed only a faint patch near the
Driftshore bearing and no obvious Bluewide cue. Neither was easy to pick
out from the pier at night. Give the pillar a narrower, higher-contrast core
and keep the broad haze soft. Compare against the horizon from both
bearings before increasing size or bloom.

Glowtide had the clearest sky shapes. Night Drift's low blue veil was visible
but subtler. Storm Surge's rain and haze communicated the storm clearly,
with reduced contrast on the pier and water. These observations use desktop
captures from the normal world cycle. Mobile and graphics-tier comparisons
remain open.

A normal cast and haul completed during Deep Frenzy and again during Storm
Surge. Client instrumentation counted one catch confirmation sound start for
each haul. No event-specific sound started when the four events were
triggered. The event WAVs are local prototypes, so their audible balance
with the shipped fishing sounds remains unverified in Studio. Console review
showed memory-only Studio persistence and a camera reset notice from the
test. Play Solo was stopped afterward.

## Visual upgrade

- **Glowtide Surge** has a teal surface arc that opens once over clear water, then settles into smaller strokes under the existing sky glow.
- **Night Drift** has paired pale trails and a lower sky veil. Its mist and water tint leave more contrast for the pier and fish.
- **Deep Frenzy** has a narrow core within each offshore pillar. A nearby server-backed hotspot can show a short boil around activation. The inner effect settles into the existing outer ring. This uses the normal hotspot lifecycle, so a local school is available only when the server has spawned one.
- **Storm Surge** uses camera-local diagonal rain and small expanding water impacts. Its horizon cloud bank stays soft and low. It replaces the ordinary rain presentation during Active and stops at event end. The base weather and fishing rules remain authoritative.

The desktop Play Solo pass exercised warning, activation, resync and manual
clear for each event. Glowtide and Night Drift each reached an eight-segment
opening with no replay on resync. Deep Frenzy's real offshore hotspot reached
18 inner boil segments before returning to its 24-segment outer marker.
The daylight pier view showed the Driftshore pillar and a real, naturally
spawned local hotspot. An isolated first-snapshot probe checked late-join
behavior. A second client joining a running server was not part of this test.

The iPhone 7 preset ran at a 666 × 374 viewport. With Reduced Motion and
Fishnett's low-effects setting active, the Deep Frenzy core stayed visible
with its haze disabled, and the banner text fit. This was a Studio emulation.
Event sounds remain local studies.

The revised Storm Surge was recorded from Sunny Island Pier during a real
cast in clear base weather. The rain streaks and small impact rings were
visible while the net soaked, and a haul completed. In the final checkout,
ordinary Light Rain and its ripples were disabled during the surge and
returned after the event ended. Clearing the base weather left both rain
emitters and the surge ripple pool inactive. The compact phone warning fit
and stayed dry over Clear. Reduced Motion with low effects kept the rain
at 62 particles per second and two steady eight-segment impact rings.
Play Solo ended in Edit mode with the simulator returned to its default.

Related notes include [[World Events]], [[Fishnett VFX Design Playbook]], [[Pixar Color and Attention Study]] and [[Sound Effects Learning Reference]].
