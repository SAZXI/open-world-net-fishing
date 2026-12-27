# Ocean wave animation and performance study

## Surface motion and lighting

The [American Meteorological Society ocean sciences text](https://geo.libretexts.org/Courses/American_Meteorological_Society/Introduction_to_Ocean_Sciences_6e_(Segar)/09%3A_Waves/9.03%3A_What_is_Wave_Motion) describes the orbital motion of water particles as wave energy travels. Its [wave generation chapter](https://geo.libretexts.org/Courses/American_Meteorological_Society/Introduction_to_Ocean_Sciences_6e_(Segar)/09%3A_Waves/9.04%3A_Making_Waves) explains how wind creates smaller surface waves and builds longer waves.

Fishnett currently uses the shared Gerstner field to move the clear water mesh and calculate its lighting normals. The ocean surface has no color map, normal map, scrolling texture or separate drawn streaks. Low quality uses a flat fallback.

Open the [interactive wave lab](../../../assets/ocean_wave_study/index.html)
to compare the displaced surface with the height approximation and explore
estimated mesh setter counts. The lab uses a constant spatial scale and is
checked against [Studio samples](../../../assets/ocean_wave_study/studio_surface_fixture.json).
Run `node assets/ocean_wave_study/test_wave_lab.cjs` for the mathematical checks.

## Fishnett implementation

The ocean uses a deterministic four-component Gerstner-style field in
`src/ReplicatedStorage/Shared/OceanWaveMath.luau`. The client renders a
camera-centered editable mesh in `OceanWaveVisualController`. The shared
math also supplies height samples to boats and visual effects. Gameplay
water queries and the nominal water level remain separate from the visual mesh.
Inspect the current source before changing any of these contracts.

The older weather design note lists different shelter coordinates, ramp
boundaries and some amplitudes. Current source uses an outer ramp from
Z = −1020 to −3450, a clear amplitude of 0.40, and a sheltered floor of 0.06.
Use the current configuration and math modules for tuning.

## How a wave moves

For a horizontal parameter point p, unit direction D, wavelength L and time t,
use k = 2π/L, angular frequency ω = √(gk), and phase θ = k(D · p) − ωt.
Constant phase travels along D at speed ω/k. The vertical displacement of a
component is A sin(θ). Gerstner-style horizontal displacement is
D q A cos(θ), where q controls crest sharpening. Sum the components. The
project uses g = 32 studs/s² and fixed wavelengths of 120, 72, 38 and
20 studs. Their weights are 0.48, 0.28, 0.16 and 0.08.

The code wraps time by each component's period before calculating phase.
Weather and surge changes blend amplitude and steepness while keeping
frequency and direction fixed. This preserves phase during a transition.
Spatial smoothstep attenuation calms sheltered areas. The normal is computed
from surface tangents. The current tangent calculation treats local amplitude
as constant, so it omits spatial attenuation derivatives near transitions.

Height sampling evaluates vertical displacement at the requested XZ parameter
coordinate. Horizontal displacement means this can differ from the true
surface height at that world XZ. For exact queries, invert the horizontal
mapping and check convergence. The cheaper approximation can be appropriate
for visual contact when the measured error is small.

## Rendering and coupling

- High uses 40 × 40 vertices over a 560-stud span and updates each render
  frame. Medium uses 24 × 24 over 360 studs and updates on alternate frames.
  The actual update rate depends on frame rate.
- The mesh loop evaluates spatial attenuation, wave displacement and normals,
  then writes position and normal per vertex. High therefore makes
  3,200 mesh setter calls per update. Medium makes 1,152 per update.
- Low uses clear, flat fallback tiles without surface textures.
- Boats sample four hull locations in PreSimulation and derive bounded
  pitch, roll and heave. Keep gameplay authority and physics independent of
  cosmetic mesh collision. Visual ocean parts are non-collidable.
- The visual mesh is camera-snapped. Nearby fish and net effects sample
  height separately. Check low-tier behavior across all consumers because
  visible height and analytic height may differ.

## Performance decisions

1. Start from a fixed scene, camera, weather, graphics setting and device.
   Capture frame time distributions and CPU/GPU profiler scopes with waves
   enabled and disabled. Repeat after warm-up. Frame caps can hide costs.
2. Cache grid-local coordinates and spatial factors when the snapped origin
   changes. Invalidate on changes to any input to those factors. Keep time
   and live weather parameters dynamic.
3. Test whether UV writes are needed. A static UV field changes appearance
   when scrolling was driven by UVs. Consider supported texture offsets or
   authored material detail, then compare visually. Empty PBR maps do not
   provide a visible reason to update UVs in the current configuration.
4. Consider updating at a fixed time cadence and interpolating between
   samples. Check seams and camera movement. Lower update rates reduce work
   and can introduce visible stepping. Avoid catch-up loops after stalls.
5. Evaluate grid density together with extent and shortest projected
   wavelength. A coarse mesh cannot resolve all short waves. Favor geometry
   for silhouette and nearby swell, with restrained surface detail for
   smaller ripples. Roblox does not expose arbitrary custom vertex shaders
   for this workflow.
6. Recheck low-end devices, memory, draw calls, transparency overdraw,
   startup and tier switching. Reduce distant effects and avoid per-frame
   instance creation, server vertex updates and per-vertex replication.

The current LOD monitor uses frame-time hysteresis. Check its behavior under
manual graphics settings and failed editable-mesh creation. Published
experiences require the applicable mesh/image permissions and settings.
Use a flat fallback when creation fails.

## Local observations

The [probe artifacts](../../../assets/ocean_wave_study/observations.json)
record one Studio Play Solo client session. The accompanying text files
contain the temporary client probes. Run them only in a disposable local
playtest with the project modules available. The frame comparison briefly
unparents the visual mesh and moves the local camera, then restores both.
The mesh benchmark creates and destroys an unparented temporary mesh.

| Isolated mesh loop | Baseline median | Cached spatial data, no UV writes |
| --- | --- | --- |
| 40 × 40 | 3.30 ms, repeat 3.17 ms | 2.20 ms |
| 24 × 24 | 1.22 ms, repeat 1.22 ms | 0.83 ms |

These are CPU-side timings for 12 iterations on an unparented mesh. They
exclude actual rendering and do not establish end-to-end savings. The test
changes two factors together, so it cannot attribute savings to either
factor individually. It also does not prove equivalent appearance.

The [follow-up probe](../../../assets/ocean_wave_study/mesh_split_probe.txt)
and [results](../../../assets/ocean_wave_study/mesh_split_observations.json)
separate spatial caching from UV writes.

| Grid | Baseline | Cached spatial, UV retained | Cached spatial, no UV | Baseline repeat |
| --- | --- | --- | --- | --- |
| 40 × 40 | 3.45 ms | 2.60 ms | 2.17 ms | 3.25 ms |
| 24 × 24 | 1.30 ms | 0.94 ms | 0.82 ms | 1.22 ms |

Spatial caching preserves the sampled coordinates for a stationary grid.
Rebuild the cache when the snapped origin changes. The probe excludes
rebuilding costs, so measure moving-camera behavior before adopting it.
Skipping UV writes can change the appearance of a textured mesh.

The [rendered comparison](../../../assets/ocean_wave_study/rendered_cache_probe.txt)
used a temporary 40 × 40 mesh in Play Solo, retaining UV writes in both
versions. The [recorded results](../../../assets/ocean_wave_study/rendered_cache_observations.json)
include cache rebuilding. The first 10 frames of each 70-frame window were
excluded from timing statistics.

| Camera | Baseline mean loop | Cached mean loop | Baseline repeat |
| --- | --- | --- | --- |
| Stationary | 3.36 ms | 2.60 ms | 3.31 ms |
| Moving at 32 studs/s | 3.27 ms | 2.61 ms | 3.38 ms |

These are local times for the scripted update loop, including setter calls.
The test replaced the original visual mesh temporarily and restored it
afterward. Moving-camera coverage included only two cache rebuilds. Full frame
times remained near the 60 Hz cap. GPU time, other devices and visual parity
under all weather conditions remain unverified.

A [LibMP follow-up](../../../assets/ocean_wave_study/profiler_probe.txt)
returned no frame descriptors in its [snapshot results](../../../assets/ocean_wave_study/profiler_observations.json).
The backend reported ready, but the snapshot contained no usable frame IDs.
The zero counts mean unavailable data. They do not indicate zero GPU cost.
Use Studio's MicroProfiler capture UI or a working LibMP capture for
independent CPU/GPU scope analysis on the target hardware.

The deep-water frame comparison used four 120-frame windows. Mean frame
times were approximately 16.64–16.67 ms with the mesh on and off. This
near-60 Hz result is consistent with a frame cap and cannot prove zero
performance cost. The test removed both mesh rendering and the mesh update
loop. It did not isolate GPU work or measure mobile hardware.

At one time in deep water, 1,000 random triangle samples per configuration
gave the following vertical error against the continuous displaced surface.
The reference inverted horizontal displacement and checked convergence.

| Grid | Amplitude | Mesh RMS | Mesh max | Height sampler RMS |
| --- | --- | --- | --- | --- |
| 40 | 0.4 | 0.0295 | 0.0888 | 0.0023 |
| 24 | 0.4 | 0.0332 | 0.0981 | 0.0023 |
| 40 | 3.0 | 0.2254 | 0.6140 | 0.1295 |
| 24 | 3.0 | 0.2449 | 0.7098 | 0.1296 |

Distances are in studs. These sampled errors vary with time, direction,
location and amplitude. They do not measure normal quality or visual
preference. A small vertical error alone does not validate boat behavior.

The [normal probe](../../../assets/ocean_wave_study/normal_probe.txt)
compared analytical normals to finite differences at 500 points per region
under a storm profile. The [results](../../../assets/ocean_wave_study/normal_observations.json)
showed a mean angular difference of 0.15° on the outer ramp, with a sampled
maximum of 1.07°. Deep-water differences were near floating-point precision.
The result supports checking attenuation derivatives if the ramp looks visibly
incorrect. It does not establish that a correction is visually necessary.

## Repeating the study

Use a local Studio Play Solo client with the current project modules synced.
The probe text files are temporary command snippets. Run each in the client
DataModel and stop Play Solo afterward. The mesh probes allocate and destroy
temporary editable meshes. The frame comparison changes the local camera and
temporarily unparents the ocean mesh, which also affects its consumers.
Do not use it in a live session. Check the returned restoration flag.
The rendered cache probe also replaces the visual mesh temporarily and
requires the High tier. Check its restoration flag before ending Play Solo.
Record hardware, graphics level, weather, camera and engine version for
comparisons across sessions. No production scripts or place files were saved
as part of these probes.

## Avoid

- Animating thousands of replicated server parts or sending vertex positions
  over remotes every frame.
- Assuming fewer vertices always look better or that increasing wave speed
  during a weather change preserves phase.
- Making a visual mesh collidable to obtain water height. Use the shared
  query contract and validate gameplay on the server.
- Treating a capped FPS reading, Studio-only test or isolated loop benchmark
  as proof of no performance regression.
- Leaving connections, temporary meshes or camera overrides alive after a
  test. Never save the place without an explicit request.

## Sources

- [EditableMesh](https://create.roblox.com/docs/reference/engine/classes/EditableMesh.md)
- [Terrain water properties](https://create.roblox.com/docs/reference/engine/classes/Terrain.md)
- [RunService](https://create.roblox.com/docs/reference/engine/classes/RunService.md)
- [Improve performance](https://create.roblox.com/docs/performance-optimization/improve.md)
- [Existing weather and ocean design](../02_Systems/Tides%2C%20Day-Night%2C%20and%20Weather.md)
