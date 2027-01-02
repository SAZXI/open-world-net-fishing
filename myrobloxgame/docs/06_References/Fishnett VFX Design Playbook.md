---
title: Fishnett VFX Design Playbook
status: reference
area: references
updated: 2026-12-27
---

# Fishnett VFX Design Playbook

Use [[Fishnett VFX Design Studies]] for the implementation inventory and
[[VFX Learning Reference]] for the underlying techniques. The directions below
are design recommendations unless explicitly marked as implemented.

## Design a beat

1. Name what the player should notice first. During a cast it is the net and its
   landing location. During a reveal it is the fish and its rarity.
2. Sketch preparation, contact, follow-through and decay at normal camera size.
   Use a strong shape for contact, fewer secondary shapes for movement, and
   small accents only where they clarify direction or material.
3. Offset the layers. A splash starts at contact, droplets follow ballistic
   arcs, and the trailing ripple spreads and breaks up. Avoid making every
   layer peak together.
4. Check the silhouette in grayscale against bright shallows and dark water.
   Keep the fish, net and aiming marker readable with effects overlapping.
5. Compare normal playback, paused frames and reduced motion. Repeat at
   distance and with several simultaneous casts.

## Directions by effect

| Effect | Shape and timing | Review question |
| --- | --- | --- |
| Cast and impact | Taper the motion trail toward its tail. Keep contact crisp; let the trailing ripple fragment as it expands. | Can the player distinguish impact from the persistent landing marker? |
| Haul | Follow the rim with short downward drips; let water lag behind the lift. | Do drips read as water at the normal camera distance? |
| Mutations | Anchor the distinctive shape to the fish. Gold uses a traveling glint, Frost uses dorsal crystals, Storm uses a diagonal charge. | Can each mutation be identified in silhouette with two mutations active? |
| Rare reveal | Keep the fish central. Reserve the strongest accent for the existing Glowtide Crest tiers. | Does the reveal remain legible without camera motion? |
| Boat wake | Shape the wake along the hull's travel direction. Break and fade it as speed falls. | Does it follow a turn without appearing detached? |
| Shore and underwater | Use broken foam along the shoreline; use slow caustics on surfaces and sparse bubbles at depth. | Do the effects stay attached to the visible surface? |
| Weather and events | Keep rain and atmosphere broad and restrained. Use distinct local shapes for event accents. | Are casting targets and hotspots still visible during a storm? |
| Landmarks and UI | Use slow distance cues for landmarks and short confirmation accents for UI. | Is the important information readable with motion disabled? |

## Implemented ripple study

Open the [Fishnett comparison lab](../../../assets/vfx_study/fishnett-design.html)
to scrub simplified splash, frost, wake and storm treatments side by side.
Switch backgrounds and grayscale to check value contrast. The uniform
treatments are illustrative controls, and the sketches do not reproduce
the current Roblox renderer.

The secondary delayed ripple in `NetVisualController` now narrows and fades
unevenly as it expands. The initial contact stays more continuous. The same
surface sampling and distance limits remain in use. This is a source-level
design change awaiting a visual check in Studio.

## Frost silhouette study

Frost now adds a short dorsal ridge made of paired glass wedges. The middle
crystal is largest, and a secondary mutation uses two smaller crystals.
The falling motes remain as a secondary cue. Frost uses fewer motes and
smaller, lower-rate mist to keep the crystal silhouette visible. Review side and top
views on several fish sizes to check that the ridge clears the body and
does not obscure the natural fin. Check glass appearance at low graphics
quality and with reduced motion. This source change has not been visually
verified in Studio.

## Moss and Coral silhouette study

Moss adds flank fronds that sway around their roots. Coral uses stationary
forked stalks with lighter tips. Both retain their existing motes. Secondary
mutations use fewer attached shapes. Check both sides of small and large fish,
especially overlap with fins, and compare the number of visible instances
with several fish nearby.

### Studio design review

A temporary Edit-mode preview on the Carp showed that the first moss wedges
looked like large triangles and the coral branches stood too far out from
the body. Moss now uses smaller flattened leaves and coral has shorter forks.
The second preview showed the wedge leaves still read as triangles.
Flattened leaf meshes gave a clearer leaf shape in the next preview.
The roots were then moved inward and checked on Bluegill and Carp in a
temporary Edit-mode preview. The Minnow mesh did not appear in that capture,
so its result remains unverified. Temporary preview objects were removed.
Animated swimming, gameplay lighting and performance remain unverified.

## Review in Studio

Capture a near and far cast in daylight and at night, then compare the first
contact, the delayed ripple and the end of decay. Check grazing angles and
offshore swell for clipping. Repeat with reduced motion, touch simulation and
several simultaneous casts. Record frame time and instance counts before
claiming a performance improvement. Physical mobile and multiplayer checks
require their respective environments.
