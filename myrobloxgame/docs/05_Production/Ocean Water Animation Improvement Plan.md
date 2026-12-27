---
title: Ocean Water Animation Improvement Plan
status: implemented
area: production
updated: 2026-12-27
---

# Ocean Water Animation Improvement Plan

> Shelter-based wave presentation is represented in `OceanWaveMath`; this is not evidence that it was playtested against the latest map. Keep the fixed casting waterline and route/swim validation separate from visual wave tuning. See [[Current Build and Next Steps]].

Improve the motion and surface lighting of Horizon's ocean while keeping sheltered water, weather transitions, and gameplay queries consistent with [[Ocean Wave Animation and Performance Study]].

## Steps

1. Inspect the current wave field, rendering tiers, and existing tests. Preserve the current weather profiles and water level.
2. Cache spatial attenuation for each snapped mesh origin. Rebuild it when the origin changes and verify the calculations remain equivalent.
3. Animate the clear surface using the shared wave geometry and its calculated normals. Keep surface textures disabled.
4. Use elapsed time for the medium tier's update cadence so it remains consistent across frame rates. Keep the high and fallback tiers available.
5. Run mathematical checks and inspect the result in Studio where available. Record visual and performance limitations, including target device testing.

## Review criteria

- Waves maintain phase through weather changes and camera movement.
- The detail follows the surface without distracting distant shimmer.
- Boats, nets, and fish continue using the existing shared height contract.
- Studio playback and mobile performance require separate visual and device checks.

## Verification

- The existing wave lab passed its inverse, normal, height and period checks.
- The [ripple probe](../../../assets/ocean_wave_study/ripple_probe.txt) checked 200 samples in Studio. Maximum slope error was approximately 5.1 × 10⁻¹¹.
- Studio Play Solo created the high-quality mesh without logged errors. The viewport was reviewed near Sunny Island and in deep water.
- The world bootstrap starts the ocean renderer. The separate surface accent effect was removed from the bootstrap after visual review showed unnatural streaks.
- The procedural texture and extra lighting ripples were removed at the user's request. Boats, nets and fish retain the existing height queries. Mobile performance, storm transitions and published-client rendering remain unverified.
