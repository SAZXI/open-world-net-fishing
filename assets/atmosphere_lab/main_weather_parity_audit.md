# Main game weather verification

## Scope and result

Tested `NET FISHING GAME DEV.rbxl` (Studio ID `57edadbe-e0c8-48d5-b7c4-b491393fa0c6`). Restored to Edit. No source changes, place save, publish, host changes or other Studio interactions.

**Visual parity failed.** The approved endpoint constants transferred correctly, but final rendered properties and water differ substantially. Runtime checks mostly passed with the limits below. No correction was applied.

## Matched main views

All three used the same camera, 65° FOV, client ClockTime 9.2, neutral Day, mid tide, Sunny region and no event after settling. The existing world-state event supplied temporary client snapshots during Play. The server remained authoritative.

![Clear](parity_clear.jpg)

![Coastal Mist](parity_mist.jpg)

![Slate Storm](parity_storm.jpg)

## Final properties

Values are prototype → main, in Clear / Coastal Mist / Slate Storm order. Colors are RGB bytes. Main values were read from the running client after settling.

| Property | Prototype | Main |
|---|---|---|
| Lighting brightness | 2.4 / 2.1 / 1.25 | 2.496 / 2.184 / 1.3 |
| Atmosphere color | 241,210,184 / 214,231,233 / 139,145,151 | 244,215,186 / 226,228,218 / 178,173,165 |
| Atmosphere decay | 204,166,143 / 148,177,184 / 72,81,87 | 166,166,171 / 135,172,194 / 92,118,139 |
| Density | .24 / .48 / .34 | .22 / .46 / .32 |
| Glare | .12 / .04 / .02 | .44 / .36 / .119 |
| Cloud color | 249,230,207 / 229,234,231 / 128,133,139 | 249,229,203 / 234,232,221 / 157,155,151 |
| CC tint | 255,240,222 / 239,248,244 / 239,240,239 | 255,242,225 / 242,248,243 / 242,242,239 |
| Water color | 45,137,146 / 69,120,125 / 47,77,83 | mesh 38,155,202 for all three |

Atmosphere offset and haze, cloud cover and density, wind, and lighting color shifts matched. CC saturation was .04 higher and contrast .01 higher than the grade. Clear looks cooler than the warm reference, Mist has a heavier blue cast instead of silver sage, and storm water remains bright blue.

Main LightingStyle was Realistic, latitude 0, exposure 0, sun direction approximately (.614,.682,-.399), and sky textures were main-game assets. The prototype scene sets ClockTime 9.2, exposure 0 and shadows on. Its scene source does not establish latitude, sky textures or lighting style, so exact prototype sun altitude and renderer settings remain unverified. Main sky uses existing textures and sun/moon asset 11. Main Terrain water remains RGB 12,84,92 with transparency .30 and reflectance 1, while the prototype uses its grade water color, transparency .28 and reflectance .18. The visible main ocean mesh uses SmoothPlastic, transparency .24 and no SurfaceAppearance or texture in the inspected mesh.

## Responsible layers and proposed correction

The client applies phase color and regional modifiers after the approved constants. Sunny multiplies brightness by 1.04, subtracts .02 density and adds .32 glare. Regional atmosphere color and decay blends alter the grade, and weather-ID glare scaling further changes the storm. Regional cloud blending and baseline CC offsets also change the result. The existing ocean mesh independently combines zone tint, tide tint and darkening, so the grade water color never reaches the visible mesh. Existing OceanRainRipples also runs at rate 42 in Squall at high/medium quality, alongside the single world-space rain pool.

For review, make neutral Day/Sunny reproduce the exact grade by applying regional deltas relative to Sunny and phase deltas relative to Day. Retain phase, region and event responses outside that reference. Remove weather-ID glare scaling only for the approved appearance path. Route grade water color through the existing environment snapshot to the visible mesh and Terrain fallback while retaining tide, zone, underwater and event effects. Review sky and water material differences separately before changing them. Resolve existing ripple behavior against the approved no-new-ripples scope. Keep all old IDs and gameplay rules. These are proposals only.

## Runtime checks

| Check | Result | Evidence |
|---|---|---|
| Final synced rain filter | Pass | Disk and Studio matched, including rain 9669 bytes / hash 453130593. Roof raycasts and water sampling exercised the final filter in Play. |
| Roof and outdoors | Partial | Actual walk into Sunny Market roof gave 0 streaks across 7 covered samples versus 1308 open. Dock walk passed. Collision prevented a clean walk back out, so a server pivot returned the player to the dock. |
| Water and underwater | Pass | 4348 ocean samples, none below Y=-1 and 8 within 2 studs of the surface. Underwater camera at Y=-7.57 showed 0 rain. |
| Fishing | Pass | Native mouse Easy cast, soak and haul produced Minnow +2 during Slate Storm. All seven existing ChallengeRound tests passed. Six weather modifiers matched config; LightRain plus mist .11 luck, Bubble 1.5 and Gold 1.35 remained unchanged during Surge. |
| Blending | Pass | Wind moved from 80 to 106.7 at 1.5 seconds, then 113.9 after .6 seconds of retargeting and 160 after 5.5 seconds. |
| Storm Surge | Pass with limits | `/event stormsurge` activated on Clear. Both audio players were ready and playing, wired to local AudioDeviceOutput, at .16 rain and .19 thunder. AudioAnalyzer peaks .0512 and .1870 showed nonzero signals. Catch ducking reached .0288 and recovered. 14 core/glow beam pairs were created, 28 samples enabled and 15 on-screen, peak opacity 1. Reduced motion suppressed beams while audio continued. `/event clear` stopped audio, set volume to zero, removed beams and restored wind 80. No duplicate WorldWeatherVFX emitter was found. Human audibility was not verified. |
| Desktop performance | Measured | Same stationary dock camera, quality 10. First 5-second dry mean 21.38 ms / P95 37.42 ms, wet 23.44 ms / P95 30.24 ms. A second profiler sample had 297 dry and 243 wet frames. Rain step inclusive .733 s (3.02 ms/frame), raycasts .048 s (.20 ms/frame), BulkMoveTo .471 s (1.94 ms/frame), spawning .105 s (.43 ms/frame). Nested costs must not be added. Profiler overhead and short samples limit comparison. |
| Mobile | Not run | Paused by request. |

Storm flashes start only in Active, after .8–2 seconds, then every 2.6–5.8 seconds for .32–.44 seconds. Underwater and reduced motion suppress flashes. The reported missing effect was not reproduced in the tested event, though timing and accessibility can make it absent from a given view. The original session remains unverified.

The [event recording](main_storm_surge_audit.mp4) contains audio, with 772 capture drops over approximately 30 seconds. It is supporting evidence with capture limitations.

## Sync and limitations

Disk and Studio hashes matched for WorldEnvironmentConfig (14244 / 1735776034), WorldEnvironmentService (12841 / 1239049230), WorldEnvironmentController (88186 / 2010745124), WeatherLooks (2833 / 958698517), and rain (9669 / 453130593). Hash is rolling bytes, h = (31h + byte) mod 2147483647. The final rain filter was tested in Play.

Main fishing scripts were untouched. Full visual parity, a complete physical roof exit, original-session audio perception and exact prototype renderer settings remain unverified or failed as described. No game errors were observed. The native Lighting Technology read was restricted. Skills used were fishnett-environment-atmosphere, studio-playtest and roblox-perf-profiling.
