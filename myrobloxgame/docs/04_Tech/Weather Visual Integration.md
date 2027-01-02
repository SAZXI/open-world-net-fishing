# Weather visual integration

The main Fishnett client uses the approved V8 Grade Clear, V8 Grade Coastal Mist
and V7 Slate Storm values in `WeatherLooks.luau`. Coastal Mist is the visual
reference. The authoritative server still selects the existing weather IDs
and independently rolls the mist modifier. The client composes the look with
the existing time, region, underwater and world-event layers.

## Selection and compatibility

| Gameplay state | Appearance |
| --- | --- |
| Clear | Clear, or Coastal Mist when `hasMist` is true |
| Breezy | Clear, or Coastal Mist when `hasMist` is true |
| LightRain | Clear, or Coastal Mist when `hasMist` is true |
| Misty | Coastal Mist |
| Rain | Slate Storm |
| Squall | Slate Storm |
| Active event with `ForceSquallVisuals` | Slate Storm regardless of base weather |

The HUD names the underlying weather appearance. The event HUD continues to
identify active events. Weather bonuses, mutation weights, rotation weights,
durations, event IDs and persistence are unchanged. A storm event does not
replace the fishing weather. The original Breezy, LightRain, Rain, Misty and
Squall definitions remain in `WorldEnvironmentConfig.WEATHERS` and the previous
rendering path remains in `WorldEnvironmentController` for later refinement.
Legacy IDs are still valid for server callers and debug commands.

## Blending and rain

The client blends current values to the new target over five seconds with
smoothstep. Retargeting starts from the current values, including cloud wind.
The existing phase and region layers remain active. The V13 geometry rain uses
up to 450 pooled streaks, world-space ballistic motion and two solid-surface
ray segments. The footprint follows the camera heading at spawn, and existing
streaks stay in world space. Ocean area checks and the visible wave sampler
bound the water surface. Quality and reduced-motion settings scale the spawn
rate. Underwater views stop spawning rain. The legacy weather emitters and
wind ribbons are not started with approved looks enabled. No splash, ripple
or wet-material effects were added.

## Rollback

Set `WorldEnvironmentConfig.USE_APPROVED_WEATHER_LOOKS` to false on disk and
restart the playtest after sync. This restores the previous renderer and HUD
names. The underlying server state and saved data need no migration.

## Main-place review

Matched Sunny Island views are in `assets/atmosphere_lab/main_clear.jpg`,
`main_mist.jpg` and `main_storm.jpg`. The camera position and target match.
The screenshots were captured in the main Studio playtest at different
times in the running day and tide cycles.

The main entry point was used for the three looks, a mid-transition wind
retarget, Storm Surge activation and recovery, and the existing time and
weather debug paths. Studio reported memory-only persistence. Physical-device
performance, extended rain profiling, roof traversal and a full fishing
round remain unverified.
