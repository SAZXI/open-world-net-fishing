# Atmosphere V11 wind-driven rain

V11 changes the rain layer only. [Presets](Presets.luau) and [Controller](Controller.luau) are byte-identical to V10. The approved V8 Clear and Coastal Mist and V7 Slate Storm values remain intact. V10 remains available as the reversible control. The preview still has three weather buttons and starts in Coastal Mist.

## Native emission

The [rain module](Rain.luau) divides the original footprint into two adjacent halves, each with one native ParticleEmitter at 300/sec at full intensity. This is an explicit two-emitter arrangement because Roblox documents a 400/sec desktop limit per emitter. The native property accepted a value of 600 on a temporary unparented emitter, but that readback did not establish rendered throughput. No overlapping emitter stack was used.

The client read back 300/sec per half and 600/sec total at Storm. The engine does not expose an actual rendered-particle count here. The theoretical steady count is approximately 435 at mean lifetime 0.725s, with an upper bound of 510 at 0.85s, before engine limits.

The 0.6–0.85s lifetime and approximate 60×60 footprint remain. The capped horizontal component follows GlobalWind up to 50 studs/sec. The velocity range yields approximately 90–110 down and 40.9–50 horizontal at the cap. Streak size is 0.27 and midlife transparency is 0.40–0.47, preserving the soft ends.

## Matched evidence

| Version | Fixed-camera still | Normal-speed transition |
|---|---|---|
| V10 | [Storm](V10Storm.jpg) | [Mist → Storm → Mist](V10-Transition.mp4) |
| V11 | [Storm](V11Storm.jpg) | [Mist → Storm → Mist](V11-Transition.mp4) |

Both recordings completed without recorder warnings. V11 showed thin diagonal streaks across the view, with the dock and warm buoy readable. Individual frames vary with native particle and cloud motion. Felix's visual approval remains pending.

The client matched the approved source fields and all 18 original live Storm properties. Storm wind remained (200, 0, 0), clock 9.2 and exposure 0. Mid-transition rain intensity was 0.50447 and remained 0.50447 immediately after retargeting to Clear. Clear reached zero with both emitters disabled. The settled Clear view showed no visible residual streaks. Coastal Mist startup also reported zero rate.

## Brief desktop cost

| Five-second Storm sample | Mean frame interval | P95 interval | Reported client memory |
|---|---:|---:|---:|
| Dry | 16.668 ms | 18.073 ms | 2288.37 MB |
| V11 wet | 16.663 ms | 17.916 ms | 2283.86 MB |

Both samples were near 60 FPS. Frame pacing was capped near 60 FPS, and the memory readings include unrelated allocations. These samples do not isolate GPU cost or establish spare headroom.

Place1 was left in Play with Storm rain visible. Console output was clear. No mobile testing, production changes, place saves or publishes were performed.
