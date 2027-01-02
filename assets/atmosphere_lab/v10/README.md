# Atmosphere V10 rain candidate

V10 retains V9's three-button preview and approved V8 Clear, V8 Coastal Mist and V7 Slate Storm. Coastal Mist is the default. V9 and earlier versions remain available for rollback. The only new weather channel is rainIntensity, zero for Clear and Mist and one for Storm.

## Rain implementation

[Rain.luau](Rain.luau) owns a client-local invisible emitter part and one native ParticleEmitter. Its projected footprint is approximately 60 by 60 studs, above and ahead of the camera. Velocity is aligned with horizontal GlobalWind, capped at 40 studs/sec of nominal drift. The chosen speed range gives approximately 90–110 studs/sec downward and 36–44 studs/sec horizontally for the approved positive-X wind. Lifetime is 0.6–0.85 seconds. The maximum rate is 400/sec, giving roughly 290 active particles at steady state before engine limits.

The native Roblox smoke texture is reshaped into thin, silver-gray velocity-aligned streaks with fading ends. Streak size was reduced from 0.48 to 0.32 after the first visual inspection. No external texture was uploaded. Emission stops when intensity reaches zero and remaining drops expire naturally. Stop clears and destroys the local emitter. If initialization fails, the approved dry atmosphere remains available.

[Controller.luau](Controller.luau) blends the scalar alongside the existing properties with the same five-second smoothstep and current-value retargeting. [Presets](Presets.luau) retains the approved fields. [Preview](Preview.client.luau) has only the three weather buttons. A lab-only test hook temporarily disables emission for the matched dry capture.

## Actual Place1 evidence

- [Dry Storm](V10DryStorm.jpg) and [wet Storm](V10WetStorm.jpg) use the same fixed camera and Storm palette. The diagonal streaks are visible across the view. The dock and warm buoy remain readable in the captured frame.
- [Mist → Storm → Mist recording](Mist-Storm-Mist.mp4) was captured at normal play speed by Studio. The recorder reported completed with no warnings.
- All original endpoint fields matched V9 in the client. All 18 existing live properties matched at startup and the tested endpoints. Storm wind was (200, 0, 0).
- At the midpoint toward Storm, rain intensity was 0.4992 and rate 199.7/sec. Immediately after retargeting to Clear, intensity remained 0.4992. Clear and final Mist reached zero with emission disabled. Storm reached one and 400/sec. The console was clear.

## Brief desktop timing

| Five-second sample | Mean frame interval | P95 interval | Client-reported memory |
|---|---:|---:|---:|
| Dry Storm | 16.664 ms | 17.873 ms | 2318.46 MB |
| Wet Storm | 16.663 ms | 17.552 ms | 2323.34 MB |

Both samples ran at approximately 60 FPS. Frame pacing was capped near 60 FPS, so these results do not establish GPU headroom or isolate rain memory. The memory difference is approximately 4.88 MB in these samples and may include unrelated allocations. No mobile QA or detailed profiling was performed.

Place1 was left on Coastal Mist in Play. No sound, lightning, fog, splashes, production changes, place saves or publishes were added.
