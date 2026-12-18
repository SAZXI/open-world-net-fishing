---
title: VFX Learning Reference
status: reference
area: references
updated: 2026-12-17
tags: [vfx, roblox, learning, art]
---

# VFX Learning Reference

Visual effects communicate an event, establish atmosphere, or guide attention through changes in light, shape, motion and sound. This reference covers general principles and their application to Drift Isles. The offline [practice lab](../../../assets/vfx_study/index.html) demonstrates simplified 2D motion and timing. The [family lab](../../../assets/vfx_study/families.html) compares smoke, fire, rain and magic. Studio behavior must be tested in Studio.

## 1. Read an effect

Identify its purpose, audience, trigger, location, duration and importance. Describe its silhouette at gameplay distance, then watch its anticipation, main action, secondary motion and decay. Scrub a reference frame by frame and sketch the largest shapes. Check the effect in grayscale and without audio. Compare against the background and adjacent effects.

- **Anticipation** prepares the eye through a brief gather, dip or change of shape.
- **Impact** gives the event a clear moment through a fast change in shape or value.
- **Follow-through** carries energy into smaller elements, rings or drifting particles.
- **Decay** reduces size, opacity or brightness and returns the scene to rest.

Use timing and spacing together. Equal distances per frame suggest constant speed. Increasing spacing suggests acceleration. An expanding ring that slows as it grows can suggest dissipating energy. Hold important shapes long enough to read. Offset secondary layers so every element does not begin or end together.

## 2. Visual language

Build with primary, secondary and accent shapes. A splash can use one broad crown, several arcs and a few droplets. Shape language matters: rounded forms feel soft, sharp forms feel energetic, and thin lines suggest direction. Preserve a clear silhouette and leave negative space. Use contrast in value before relying on hue. Reserve the brightest accents for the focal moment. Avoid continuous flashing and provide reduced-motion options for prominent camera or screen effects.

## 3. Motion and simple physics

Use normalized age u = clamp(age / lifetime, 0, 1) to drive curves. Linear interpolation is a + (b - a) * u. Ease-out can be 1 - (1 - u)^3. A ballistic point follows p(t) = p0 + v0*t + 0.5*g*t^2 for constant acceleration. In Roblox, Y is up. Use consistent units and elapsed seconds. A drag approximation reduces velocity over time. Vary initial direction, speed and lifetime within controlled ranges. Size and transparency curves make particles grow, peak and fade. Randomness should support the silhouette.

## 4. Effect families and construction

| Family | Main visual ingredients | Typical concerns |
| --- | --- | --- |
| Splash | surface ring, crown, ballistic droplets | align to surface normal and water height |
| Smoke or mist | soft sprites, slow rise, expansion | alpha overlap and depth sorting |
| Fire or magic | shaped sprites, core, drifting accents, light | avoid excessive glow and unclear silhouettes |
| Trails | moving attachments, fading ribbon | attachment spacing and lifetime |
| Beams | two endpoints, curved strip, texture | width from different viewing angles |
| Shockwave | expanding ring or disc with fading edge | ground clipping and clear timing |
| Weather | camera-local rain, surface impacts, ambient haze | density, shelter, performance |
| Environment | scrolling textures, animated geometry, lighting | repetition, seams and motion comfort |
| Screen feedback | restrained overlays, UI, optional sound | accessibility and obstruction |

## 5. Roblox tools

- **ParticleEmitter** emits sprites from a Part or Attachment. Rate controls continuous emission. Emit(count) triggers a burst. Lifetime, Speed and Rotation accept NumberRange values. Size and Transparency use NumberSequence, Color uses ColorSequence. Direction, SpreadAngle, Acceleration, Drag and LockedToPart affect motion. Disabling continuous emission leaves existing particles alive.
- **Beam** spans two Attachments. Width0 and Width1 shape the strip. CurveSize0 and CurveSize1 bend it using attachment orientations. Texture, TextureSpeed and TextureLength control surface motion. Check FaceCamera and viewing angles.
- **Trail** records the movement of two attachments. Lifetime and transparency control the ribbon. Clear it when reusing an object to avoid old streaks.
- **Parts and meshes** support rings, arcs and shaped silhouettes. Anchor cosmetic geometry and disable collision, touch and query where appropriate. Use TweenService or elapsed-time interpolation for controlled motion. Avoid creating a new object every frame.
- **Lighting** supports Atmosphere and post-processing such as BloomEffect, ColorCorrectionEffect and BlurEffect. Local lights illuminate nearby geometry. Neon and particle LightEmission affect appearance and do not replace a light source. Evaluate effects under the actual lighting and graphics settings.
- **Textures and flipbooks** carry shape and motion. Use transparent edges, consistent padding and suitable resolution. Flipbooks depend on the supported emitter layout and texture settings. Verify asset permissions in the target experience.
- **Sound** adds timing and material cues. Spatial sound belongs near the source when appropriate. Keep volume restrained and avoid stacking repeated sounds.

## 6. Build and inspect

1. Write a one-sentence purpose and choose camera distance, palette and duration.
2. Sketch three key frames. Block the main shape with a simple primitive.
3. Add one secondary layer and a small accent layer. Adjust timing before adding detail.
4. Test on light and dark backgrounds, at multiple angles, and from the normal gameplay camera.
5. Test repeated triggers and simultaneous players. Remove effects and connections after use.
6. Inspect on low graphics and real mobile hardware. Compare frame time with effects on and off.

Texture creation can use painted masks, vector shapes or rendered sequences. Inspect alpha on contrasting backgrounds. Export only assets you have rights to use. In Blender, model a low-detail ring or crown, set origin and scale deliberately, export and inspect the imported mesh in Studio. A rendered Blender glow may require a different treatment in Roblox.

## 7. Performance and lifecycle

Approximate live particles as emission rate multiplied by average lifetime for a steady emitter. A burst adds its count until particles expire. This estimate excludes engine limits and culling. Large translucent sprites can be expensive because of overdraw even at low counts. Test overlap, fill rate, lighting, geometry, instance count, script time and memory together.

Use distance culling and quality tiers with a readable minimum effect. Prefer event-driven bursts and bounded pools for frequent effects. Reset pooled state and clear trails or particles before reuse. Disconnect callbacks and destroy abandoned instances on respawn or cancellation. Avoid unbounded loops and per-frame remote traffic. Profile realistic concurrency and record device, scene, graphics quality and frame-time distribution.

## 8. Networking and authority

The server validates gameplay requests and determines outcomes. Clients can render cosmetic effects from validated state, a position, an event time and optional seed. Clamp values and rate-limit requests. Render late arrivals at the appropriate age or skip expired effects. Never let a cosmetic hit determine inventory or currency. Keep remote schemas documented when changed. Streaming can remove targets, so support missing instances and clean up safely.

## 9. Drift Isles applications

| Moment | Study direction | Existing project location |
| --- | --- | --- |
| Net cast | arc, widening net, restrained tether | `NetVisualController` |
| Water impact | staggered rings and sparse droplets | `NetVisualController` |
| Haul | cinch, pull and catch pulse | `NetVisualController` |
| Weather | local rain and gradual lighting changes | `WorldEnvironmentController` |
| Ocean | camera-local wave geometry and quality tiers | `OceanWaveVisualController` |

These locations identify code to inspect, not approval to modify production. Keep Sunny Island calm and readable. Reserve stronger contrast and denser motion for optional outer-water events. See [[Net Casting System]], [[Tides, Day-Night, and Weather]], [[Underwater Scene Art Practice Guide]] and [[Drift Isles VFX Design Studies]].

## 10. Practice sequence

1. In the [practice lab](../../../assets/vfx_study/index.html), compare linear and eased rings, then inspect a splash at low and high particle counts.
2. In a separate Studio test place, insert an anchored Part and Attachment. Add a ParticleEmitter with Rate zero and trigger a small burst using Emit. Adjust lifetime, speed, size and transparency one at a time.
3. Add two Attachments to a test object and connect a Beam. Move them, vary width and curve, and inspect from the side.
4. Animate a ring with TweenService. Compare its timing with the burst and add a delayed second ring.
5. Build a weather sample with a camera-local emitter. Test indoor shelter and distance behavior.
6. Profile repeated effects with several players and record the visual result and cost. Repeat at lower quality.

## Further reading

Official Roblox references for verification as APIs change

- [Particle emitters](https://create.roblox.com/docs/effects/particle-emitters)
- [Beams](https://create.roblox.com/docs/effects/beams)
- [Trails](https://create.roblox.com/docs/effects/trails)
- [Lighting and effects](https://create.roblox.com/docs/environment/lighting)
- [TweenService](https://create.roblox.com/docs/reference/engine/classes/TweenService)
- [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- [Performance optimization](https://create.roblox.com/docs/performance-optimization)

The particle, beam, trail and lighting guides and the ParticleEmitter, Beam, Trail, BloomEffect, Atmosphere, ColorCorrectionEffect, DepthOfFieldEffect, SunRaysEffect, SurfaceAppearance, TweenService, PointLight and Highlight class references were retrieved through Roblox Studio on 2026-12-17. The other links are further reading. Check current property availability and limits before production use.

### Notes from the Roblox guides

- The particle guide describes normal blending at LightEmission 0 and additive blending at 1. Additive particles can disappear against bright backgrounds.
- Particle orientation can face the camera, face it while preserving world up, or align parallel or perpendicular to velocity. Compare the same droplet in each mode.
- Shape can be Box, Sphere, Cylinder or Disc. An Attachment gives a point origin. Rotating an Attachment changes the emission direction.
- The guide reports a per-emitter rate of up to 400 particles per second, or 100 on mobile. These are documented ceilings, not recommended budgets. Visible overlap can still cause expensive overdraw.
- Flipbook frames need spacing to prevent adjacent frames bleeding through filtering. Low-memory clients may disable flipbooks. Provide a readable static appearance.
- Global wind affects particles when WindAffectsDrag is enabled and Drag is greater than zero.
- Beam texture, width and curvature can be adjusted independently. Trail width depends on the separation of its two attachments. Review both from side and end-on views.
- ColorCorrectionEffect adjusts saturation, tint, brightness and contrast. DepthOfFieldEffect blurs regions based on focus distance. SunRaysEffect creates a sun halo affected by intervening objects. Evaluate screen effects at multiple graphics settings and preserve clear gameplay information.
- SurfaceAppearance supplies PBR textures to a MeshPart. PointLight illuminates spherically within its range when parented appropriately. Highlight provides a silhouette outline and interior fill. TweenService interpolates instance properties, with easing configured through TweenInfo.

## 11. The wider VFX pipeline

Film effects often combine camera tracking, animation, simulation, rendering and compositing. A compositor integrates rendered elements into footage using masks, color correction, grain and matching light. Games must also respond to input and arbitrary cameras within a frame budget. A baked texture sequence can carry expensive offline simulation into a real-time effect.

- **Simulation** models motion. Rigid bodies approximate solid objects, cloth models deformable surfaces, and fluid solvers model flow. Artists often art-direct a simpler approximation for gameplay.
- **Rendering** turns geometry, materials and lights into pixels. Surface normals affect lighting. Roughness affects reflection spread. Emission adds apparent brightness. A normal map changes shading without changing the silhouette.
- **Compositing** combines image layers. Standard alpha blending interpolates foreground and background. Additive blending brightens the background and can wash out on bright surfaces. Overlapping transparent surfaces can sort incorrectly.
- **Tracking** estimates camera or object movement from footage. Match the effect's perspective, motion blur, scale and lighting to the plate. In a game, attachment transforms provide a similar placement reference.
- **Color management** affects brightness and appearance across tools. Distinguish display-encoded color from linear light. Check imported textures in the target renderer and use appropriate settings for data maps.

## 12. Texture and geometry workflow

Paint or render a grayscale shape mask with a clean transparent border. Test it over black, white and saturated backgrounds. For a sprite sheet, lay out equally sized frames with padding and verify playback order. Inspect mipmaps and compression at distance. A soft circular sprite works for haze, while an asymmetric sprite can give a splash or spark more character.

For a mesh effect, establish a readable profile, UVs and a useful pivot. Apply scale before export, check normals, and test the imported orientation. A ring can expand in its local plane while its transparency rises. Align it to the hit surface and offset it slightly to reduce depth fighting. Large transparent planes can intersect nearby objects and reveal their edges.

## 13. Roblox study recipes

### Water impact

1. Choose a verified water position and surface normal. Place a cosmetic ring just above the surface.
2. Expand the ring quickly at first and fade it over roughly one second. These are starting study values.
3. Emit a small upward burst from an Attachment. Set Rate to zero for one-shot emission and tune Speed, Lifetime, Acceleration and SpreadAngle.
4. Delay a second ring slightly. Compare the result from the casting camera and remove accents that obscure fish.
5. Destroy temporary instances after their longest effect lifetime or return them to a bounded pool.

### Lantern shimmer

Use a warm core, a modest local light and a few slow motes. Animate brightness gently around a stable baseline. Check at noon and night. Keep the light radius restrained and disable distant motes. Avoid rapid flashes.

### Boat wake

Place two emitters or trails near the stern. Drive their intensity from visual speed, fading toward idle. Keep wake geometry on the water surface and test turns, reverse motion and waves. The server continues to own boat movement.

### Rain

Use a small camera-local volume with downward motion. Gate it by weather and shelter, and fade it during transitions. Add sparse surface impacts near the viewer. Check that rain does not appear indoors and that moving the camera does not drag existing particles unnaturally.

## 14. Review and mastery exercises

For each exercise, save a before-and-after observation in your own study notes.

| Exercise | Evidence of understanding |
| --- | --- |
| Timing | Sketch anticipation, impact, follow-through and decay and explain their spacing. |
| Shape | Make a splash readable in grayscale with accents disabled. |
| Materials | Compare a soft sprite, a mesh ring and a beam at oblique angles. |
| Physics | Predict where a droplet lands from its initial velocity and acceleration. |
| Lighting | Compare daylight and night without losing the main silhouette. |
| Optimization | Compare low and high density with frame-time measurements on a target device. |
| Networking | Explain which data the server validates and how a late client renders the effect. |
| Accessibility | Demonstrate a reduced-motion presentation and check that gameplay cues remain clear. |

The browser lab covers timing and simplified motion only. Complete Studio exercises in a separate test place to verify engine behavior, and use a device profiler for performance claims.

## 15. Advanced study topics

### Shaders and materials

The rendering pipeline transforms vertices, rasterizes primitives and shades visible pixels. A shader can compute color from textures, lighting and time. Vertex displacement changes geometry when the renderer supports it. A normal map changes apparent lighting. A roughness map changes how sharp reflections appear. A mask controls where a layer is visible. Scrolling UV coordinates animate a texture across a surface. Roblox exposes selected material and effect controls, so use supported instances and assets when a custom shader is unavailable.

### Simulation and caching

A simulation advances state in time steps. Smaller steps can improve stability at greater cost. Collision response and constraints determine interactions. Fluid simulations may use velocity and density fields or particles. Cloth and soft bodies use deformable constraints. Cache expensive offline results as geometry, sprite sequences or animation where the destination supports them. Check scale, sampling rate and loop boundaries after export.

### Compositing and image quality

Alpha describes coverage or opacity. Straight alpha stores color separately from opacity. Premultiplied alpha stores color multiplied by alpha. Mixing these conventions can produce dark or bright fringes. Mask edges, match exposure and direction of light, and compare on contrasting backgrounds. Motion blur, depth of field and grain can help integrate film elements. In games, evaluate their effect on aiming and readability.

### Debugging visual artifacts

| Symptom | Investigate |
| --- | --- |
| Flickering coplanar surfaces | Depth fighting, surface separation and camera distance |
| Dark fringe around a sprite | Alpha convention, texture edge colors and filtering |
| Beam vanishes at some angles | Facing, width, attachment positions and occlusion |
| Repeated texture looks mechanical | Tile scale, phase, rotation and repetition |
| Sudden pop | Spawn timing, culling thresholds and fade envelope |
| Particles follow a moving source oddly | LockedToPart, inherited velocity and source motion |
| Effect looks different on mobile | Graphics quality, memory, particle limits and overdraw |
| Frame spikes on repeated casts | Instance creation, connections, allocation and cleanup |

### Art direction and production review

Maintain a short effect brief with reference frames, trigger, timing, scale, palette, visibility and performance target. Capture the effect against representative backgrounds. Review a single trigger, rapid repeats, multiple simultaneous players, camera movement and cancellation. Keep a versioned source for textures and meshes and record ownership and permissions. Track measured results separately from visual judgments.

### Blender offline studies

The bundled Blender manual describes Alpha Over as placing a foreground over a background using its alpha. Its Straight Alpha option is for explicitly straight-alpha foregrounds. Check the input convention before correcting edge fringes.

The fluid domain cache supports Replay, Modular and All workflows. Replay depends on playing every frame. For reproducible rendered sequences, choose an appropriate baked cache and preserve the settings and files with the scene. Confirm the current Blender version's options before baking.

Motion blur samples motion over a shutter interval. The shutter curve controls the relative exposure through that interval. Additional time samples can increase render cost. Compare a still, a short shutter and a longer shutter at the intended playback rate.

Manual topics consulted include Alpha Over Node, Fluid Domain Cache, and EEVEE and Cycles Motion Blur. See the [Blender manual](https://docs.blender.org/manual/en/latest/) for the complete workflows.

## 16. Rendered comparisons

These controlled studies were rendered in Blender 5.3.1 with fixed cameras and seeded positions. They illustrate visual principles. They do not measure Roblox rendering cost.

### Shape and emphasis

| Rings alone | Crown and droplets | Dense droplets | Bright accents |
| --- | --- | --- | --- |
| ![Rings](../../../assets/blender/vfx_study/01_rings_only.png) | ![Layered](../../../assets/blender/vfx_study/02_layered.png) | ![Dense](../../../assets/blender/vfx_study/03_dense.png) | ![Bright](../../../assets/blender/vfx_study/04_bright_accents.png) |

The rings establish the surface location. The crown adds a vertical silhouette. The dense version competes with that silhouette. Bright droplets draw more attention even at the same count. The crown is intentionally faceted and reads like a solid shape, so a production water effect would need a more translucent or thinner treatment if realism is desired.

### Transparency and screen coverage

| Soft | More opaque | Larger sprites | Larger, limited bounces |
| --- | --- | --- | --- |
| ![Soft](../../../assets/blender/vfx_study/05_soft.png) | ![Opaque](../../../assets/blender/vfx_study/06_opaque.png) | ![Large](../../../assets/blender/vfx_study/07_large.png) | ![Limited](../../../assets/blender/vfx_study/08_large_limited_bounces.png) |

The first three use the same 35 positions. Increasing opacity hides more of the checker pattern. Increasing sprite size covers more of it and increases overlap. The last image uses eight transparent bounces in Cycles and shows an artifact where overlapping paths exceed the limit. Raising the limit to 64 removes the visible artifact in the preceding image. Roblox uses a different renderer and requires separate profiling.

### Timing samples

| 0.03 s | 0.12 s | 0.30 s |
| --- | --- | --- |
| ![Start](../../../assets/blender/vfx_study/timing_00.png) | ![Impact](../../../assets/blender/vfx_study/timing_01.png) | ![Expansion](../../../assets/blender/vfx_study/timing_02.png) |

| 0.60 s | 0.95 s | 1.30 s |
| --- | --- | --- |
| ![Follow-through](../../../assets/blender/vfx_study/timing_03.png) | ![Decay](../../../assets/blender/vfx_study/timing_04.png) | ![End](../../../assets/blender/vfx_study/timing_05.png) |

The crown peaks early, droplets follow ballistic arcs, and delayed rings expand with an ease-out curve. At late times the rings bunch together because the same easing curve slows each one. Reduce the number of late rings or vary their durations to avoid a tight cluster. These samples use stylized geometry and a simplified gravity model.

Reproduce the renders with [splash study](../../../assets/blender/vfx_study/render_splash_study.py) and [alpha study](../../../assets/blender/vfx_study/render_alpha_study.py) using Blender 5.3 in background mode. The scripts start from a fresh scene and write their PNGs beside the scripts.

### Effect families

| Smoke | Fire | Rain | Magic |
| --- | --- | --- | --- |
| ![Smoke](../../../assets/blender/vfx_study/15_smoke.png) | ![Fire](../../../assets/blender/vfx_study/16_fire.png) | ![Rain](../../../assets/blender/vfx_study/17_rain.png) | ![Magic](../../../assets/blender/vfx_study/18_magic.png) |

The [family study](../../../assets/blender/vfx_study/render_family_study.py) uses a fixed camera and a shared platform. Smoke uses expanding soft billboards, fire uses warm emissive billboards, rain uses narrow directional strokes, and magic uses curved strokes and motes. These are stylized stills. The smoke lacks internal turbulence, and the fire has a hard intersection near the platform. Animate the sprites and add varied shape masks to address those limitations. Rain needs surface impacts and shelter handling for a complete weather effect.

## 17. Read the current Drift Isles implementation

### Net impact

In `NetVisualController`, the server's Splash action creates two 16-segment rings, with the second delayed by 0.14 seconds, and four animated droplets. The rings use cubic ease-out and fade over 0.65 and 0.60 seconds. The droplets follow a parabolic arc over 0.42 seconds. The visual net then bobs and rocks during the soak. A catch pulse briefly dips it and adds another ring.

Each splash can create 36 temporary Parts for the two rings and droplets, plus their containers. Each ring and droplet has a Heartbeat connection while active. These are code-derived counts for one splash, excluding the net itself and later catch pulses. Observe simultaneous casts and profile before changing the implementation. A shared update loop or a ring mesh are study alternatives if profiling finds a bottleneck.

The server's `broadcastVisual` uses `FireAllClients`. Each client receives the visual action and builds its own representation. Check distance filtering and late arrivals when evaluating scale. The contract is documented in [[RemoteEvent Contracts]].

### Weather

`WorldEnvironmentController` configures a camera-attached invisible Part with rain and storm emitters. Light rain has Rate 95 and Lifetime 0.75–1.05 seconds. Outer storm rain uses a variable rate up to 280 and Lifetime 0.55–0.85 seconds. With steady emission and no engine limits, the rough average live counts at those rates are 86 and 196 respectively. The estimate does not establish actual visible counts or device performance.

The code gates emitters by weather and outer-storm blend. Compare the sheltered and outer cases in the gameplay camera, including movement and graphics quality. The Roblox particle guide documents lower mobile emission ceilings, making device checks particularly useful.

### Ocean

`OceanWaveVisualController` defines high and medium editable-mesh grids and a low fallback. Its visual geometry, underwater effects, rain ripples and quality switching have separate lifecycle responsibilities. Inspect the current controller and `OceanWaveMath` together when studying wave phase continuity. Verify actual engine behavior and frame time on the target device.

These observations come from reading the current source on 2026-12-17. They have not been confirmed by a playtest or device profile.

## 18. Film and compositing workflows

### Shot preparation

Inspect the source plate for frame rate, resolution, shutter blur, lens distortion, exposure and color space. Identify foreground occluders and the direction of illumination. Keep an untouched original. A clean plate provides background pixels for paint and removal work.

### Tracking and matchmove

Track stable details through the shot. For a 3D camera solve, use features distributed across the image and at different depths. Set or estimate the lens parameters, solve the camera, then inspect a test object against the footage. Reprojection error measures the distance between projected reconstructed points and their tracks. A low average can conceal a drifting track or weak scene geometry. Check the actual overlay across the shot. A planar track is useful for a flat screen or sign.

### Rotoscoping and keying

Rotoscoping uses animated shapes to isolate an object. Chroma keying estimates a matte from color separation. Use a garbage matte to exclude irrelevant regions, and a core matte to preserve solid areas. Inspect the edge for hair, motion blur, transparency and spill. Despill suppresses reflected screen color. Restore natural color where needed and preserve partial coverage at edges.

Try the [compositing lab](../../../assets/vfx_study/compositing.html). Its synthetic plate makes the key threshold, softness, despill and blending space visible. It omits the noise and complex edges of real footage.

### Lighting and rendering

Match the camera, scale, exposure and direction of light. Render a shadow catcher or reflection contribution when interaction with the plate matters. Render passes can separate diffuse, specular, emission and other contributions for adjustments. Cryptomatte provides object or material masks and can represent multiple objects in a pixel. Depth and motion vectors support additional operations, with limitations at overlapping edges.

### Compositing and delivery

Work in an appropriate scene-linear space for light-based operations. For straight foreground color F, background B and opacity a, ordinary over is a × F + (1 − a) × B. For premultiplied foreground Fp, the expression is Fp + (1 − a) × B. Convert conventions deliberately. Match grain and lens characteristics after integrating the layers. Review the full sequence for flicker, edge chatter, tracking drift and discontinuities. Deliver in the requested color space and retain source plates, renders and project settings.

The bundled Blender manual topics consulted include [Color Spill](https://docs.blender.org/manual/en/latest/compositing/types/keying/color_spill.html), [render passes](https://docs.blender.org/manual/en/latest/render/layers/passes.html), [tracking](https://docs.blender.org/manual/en/latest/movie_clip/tracking/clip/editing/track.html) and [lens distortion](https://docs.blender.org/manual/en/latest/compositing/types/transform/lens_distortion.html).

### Camera fitting exercise

The [matchmove lab](../../../assets/vfx_study/matchmove.html) projects known 3D points through a pinhole camera. It fits six pose parameters by minimizing image-space reprojection error with iterative least squares. Green circles mark observations and orange crosses mark projections from the fitted pose.

At zero noise and the correct focal length, the fit recovers the synthetic pose. With a wrong focal length, points at different depths expose a larger residual. A flat scene can produce a small residual with an incorrect pose. This illustrates why a low error alone does not prove a reliable camera solve. The exercise uses known geometry and does not reconstruct unknown points or lens distortion.

### Shutter and temporal sampling

The [shutter lab](../../../assets/vfx_study/shutter.html) compares a single instant with samples across an exposure interval. At frame rate f and shutter angle θ, exposure duration is θ / (360 × f) seconds. A 180° shutter at 24 fps exposes for about 1/48 second.

Repeated shapes can alias in time. A three-blade rotor at 480 RPM turns one blade spacing per frame at 24 fps, making the sharp pattern appear stationary. Shorter exposures preserve sharper motion. Longer exposures integrate more of the path. Too few time samples can produce distinct ghosts.

Motion-vector blur can be efficient, but disocclusions, transparency and complex deformation can be difficult. A rolling shutter exposes different image rows at different times. Match the plate's shutter behavior when integrating rendered elements. The lab averages display-space canvas samples and does not model rolling shutter.

## 19. Light transport and rendering

The [light transport lab](../../../assets/vfx_study/pathtrace.html) progressively traces rays through a fixed scene. It includes diffuse reflection, a mirror, refraction with a Fresnel approximation, an area light and a sky gradient. It can sample the light directly or rely on randomly scattered rays.

![Light transport comparisons](../../../assets/blender/vfx_study/light_transport.png)

The [comparison generator](../../../assets/vfx_study/render_transport_sheet.cjs) renders one sample with direct lighting at top left and 32 samples at top right. Bottom left uses 32 samples without direct light sampling. Bottom right uses 32 samples with one bounce. The low sample image has visible noise. Direct sampling helps find the small light. Limiting bounces removes indirect paths and changes reflections.

### Rendering principles

- A ray intersects geometry and evaluates a material. A diffuse event scatters light over a hemisphere. A perfect mirror reflects around the surface normal. A dielectric can reflect or refract, depending on angle and index of refraction.
- The rendering equation balances emitted light with light scattered from incoming directions. A Monte Carlo renderer estimates the integral using samples and their probabilities.
- More independent samples usually reduce noise. The standard error scales approximately with one over the square root of sample count. Four times the samples can halve the error under the usual finite-variance assumptions.
- Direct light sampling targets a known source. Multiple importance sampling combines sampling strategies to reduce variance. The study uses direct sampling and cosine-weighted diffuse sampling without a full multiple-importance implementation.
- A finite bounce limit truncates paths. Production renderers can use Russian roulette to terminate paths probabilistically with corresponding weight adjustment. Denoising can remove noise while also removing detail.
- The study treats glass as opaque to direct shadow rays and omits participating media and dedicated caustic sampling. Its tone mapping is a simple compression followed by a display transfer function.

Run `node assets/vfx_study/render_transport_sheet.cjs` to reproduce the comparison. The renderer is a teaching implementation and does not reproduce a production renderer's complete material or color pipeline.

### Lab verification

Run `node assets/vfx_study/test_study.cjs`, `node assets/vfx_study/test_sprite_studies.cjs` and `node assets/vfx_study/test_pages.cjs` from the workspace root. The page check executes scripts with a minimal DOM and canvas stub. It verifies script integration and initial frames, including the progressive renderer. It does not replace visual testing in a browser or Studio.

## 20. Simulation and animation in production

### Rigid bodies and destruction

Rigid bodies have position, orientation and linear and angular velocity. Collision detection finds contacts. A solver estimates impulses that prevent interpenetration and model friction and restitution. Fast, thin objects can pass through a collider between steps. Smaller time steps or continuous collision detection can help when supported.

For a destruction shot, choose the fracture pattern and piece scale before simulation. Animate or simulate the intact object, release pieces at the impact, then add smaller debris and dust as separate layers. Cache the result for repeatable review. In a game, a small set of authored pieces and client-only debris can convey the same impact while the server owns collision and damage.

### Cloth and nets

Cloth solvers approximate a deformable surface with constraints for stretch, shear and bending. Pins attach selected points to animated supports. Collision thickness and self-collision affect clipping and apparent stiffness. Higher simulation quality can catch fast contacts at greater cost. Test at the intended object scale and animation speed.

For a cast net, a simulated cloth study can provide reference for opening, sag and cinching. A real-time version can use authored poses, a deforming mesh or procedural geometry. Check the silhouette and attachment points during fast transitions. Retain a simplified fallback for distant views.

### Liquids and spray

Liquid simulations represent a moving free surface as well as velocity. Surface tension, viscosity, gravity and boundaries influence the result. Meshing converts sampled fluid state into a renderable surface. Spray, foam and bubbles are often separate secondary systems driven by velocity or curvature. Match scale and gravity to the shot. A small splash and an ocean swell have different time scales.

For real-time water, combine a surface approximation with local impact cues. Keep authoritative buoyancy and hit tests independent of purely visual foam. Study clipping at shorelines and on moving boats.

### Procedural simulation

Geometry Nodes simulation zones can carry state between frames. The Blender manual describes Delta Time as the time between frames. Multiply rates by elapsed time when updating quantities such as position. Preserve caches and dependencies for repeatable renders. A deterministic seed makes comparisons easier.

### Hand-drawn effects

Draw the main shapes on key frames first. Use breakdowns to define the path between them, then add in-betweens where the motion needs continuity. A smear can stretch a fast shape across the direction of travel. Hold selected drawings for emphasis. Onion skinning shows neighboring drawings while editing. Keep line weight and shape language consistent across the sequence.

The same timing principles apply to motion graphics, animated UI and sprite sheets. Check the sequence at its actual playback rate and size. A drawing that reads in isolation may flicker in motion.

### Source notes

The bundled Blender manual entries consulted include Rigid Body World, Cloth Collisions, Fluid Domain Settings, Geometry Nodes Simulation Zone, Grease Pencil Onion Skinning, Cycles Adaptive Sampling and Render Denoising. The cloth entry notes that increasing quality reduces simulation step size and can improve collision detection. The sampling entry describes adaptive sampling as stopping work in regions that meet a noise threshold.

## 21. Volume rendering

The [volume lab](../../../assets/vfx_study/volume.html) integrates single scattering through a bounded medium. It compares a uniform medium with a procedural plume. Extinction controls the loss of light along a path. Scattering redirects some light toward the viewer.

For constant extinction σ and distance d, transmittance is exp(−σd). In a varying medium, integrate extinction along the ray. The lab approximates that integral with steps. It also traces a short path toward the light to estimate how much light reaches each sample.

The Henyey–Greenstein phase function models directional scattering. In this study, positive g favors forward scattering and negative g favors backward scattering. The lab keeps the scattering albedo at 0.85. It omits multiple scattering and external shadow casters.

![Volume scattering comparisons](../../../assets/blender/vfx_study/volume_scattering.png)

The top row shows uniform density and a plume with isotropic scattering. The bottom row shows the plume with positive and negative g. The [sheet generator](../../../assets/vfx_study/render_volume_sheet.cjs) uses the same integrator as the lab.

The automated checks compare uniform transmittance with the analytic expression and numerically integrate the phase function to check normalization. Production volumes also need appropriate density fields, integration quality, light transport and temporal stability.

## 22. Production disciplines and handoffs

VFX production spans planning, acquisition, asset creation, shot work and delivery. The scope of a shot determines which disciplines are needed.

| Discipline | Output and review |
| --- | --- |
| Previsualization | Rough cameras, staging and timing to evaluate a shot before production |
| On-set data | Lens and camera information, lighting references, scale measurements and clean plates |
| Preparation and paint | Cleaned plates, removed rigs and reconstructed background regions |
| Rotoscoping | Animated mattes with stable edges and correct motion blur |
| Matchmove and rotomation | Camera or object motion aligned to the plate, checked with test geometry |
| Modeling and look development | Geometry, UVs, textures and materials reviewed under representative lighting |
| Rigging and animation | Controls, deformation and performance checked across the shot |
| FX simulation | Cached motion, particles, cloth, fluids or destruction with reproducible settings |
| Lighting and rendering | Rendered images and passes with matching perspective, exposure and shadows |
| Compositing | Integrated layers, edge treatment, lens response, grain and final color review |
| Delivery | Versioned frames, color-space information and technical quality checks |

Practical effects are created physically during capture. Digital effects can extend or replace them. A clean plate and reference lighting help integrate both. Virtual production can use real-time environments and camera tracking during capture. Display calibration, parallax, latency and synchronization affect the result.

### Digital humans and environments

Digital humans require consistent anatomy, skin shading, hair, eye response and believable motion. Capture or animation can drive the performance. Review across angles and lighting, including close-ups. For environments, combine set extensions, matte painting, 3D geometry and atmospheric depth according to camera movement. A flat projection can break when the camera reveals new surfaces.

### Color and image interchange

Scene-linear values support light-based calculations. A display transform maps them to a screen. Keep the working color space, input transforms and viewing transform documented. OpenEXR can store floating-point channels and multiple render passes. Verify channel names, alpha convention and color interpretation at handoff. Review both the working image and the intended display transform.

### Stereo and temporal review

Stereo shots need consistent depth and occlusion in both eyes. A convincing single frame can still cause discomfort if disparity is inconsistent. Review sequences at delivery speed for flicker, texture swimming, edge chatter and unstable denoising. Track revisions so that changes to a camera or asset can be propagated to dependent shots.

### Real-time production

Real-time effects need stable frame time, responsive input and predictable memory use. Profile CPU simulation, render submission, GPU shading and transparency separately. Reuse assets where appropriate, limit simultaneous effects, and retain a readable low-cost presentation. Check the same scene at different distances and graphics settings.

The bundled Blender manual's display-view entry describes conversion from scene-linear values to display color space. Its tracking entry describes location, rotation, affine and perspective motion models. The choice should reflect the feature being tracked.

## 23. Read-only Studio observation

The existing Play session was already running when inspected on 2026-12-17. A client snapshot counted 17 ParticleEmitters, 19 Beams, no Trails and 20 PointLights in Workspace. This is a transient count of instances, including disabled emitters. It does not measure rendered particles or performance.

The snapshot included enabled camera-local breeze and surge motes, hotspot sparkles, and disabled rain emitters. The captured view showed a thin polygonal ring in the water and a bright lantern near the camera. The ring's source was not established from the still image. No effect was triggered, no play session was stopped, and no place was saved. Motion quality and device performance remain unverified.

## 24. Fluid simulation study

The [fluid lab](../../../assets/vfx_study/fluid.html) uses a 64 × 64 grid with velocity components and a smoke-density field. Dragging injects a local velocity and density. A continuous source near the bottom feeds the plume.

1. Apply buoyancy to the vertical velocity using density.
2. Diffuse velocity to smooth neighboring values.
3. Solve a pressure approximation and subtract its gradient to reduce divergence.
4. Advect velocity by tracing backward through the field and interpolating values.
5. Project again, then diffuse and advect density. Apply a small density decay.

The grid uses closed boundaries and a fixed time step. Semi-Lagrangian advection is stable for larger steps but can soften fine detail. More pressure iterations improve the approximation at additional cost. This study has no combustion, temperature field, free surface or 3D light scattering.

For a production smoke simulation, study temperature, density, velocity and pressure fields, source and collision geometry, turbulence, and cache management. Fire also needs a model for fuel and heat or an art-directed emission field. Render density and emission with appropriate lighting and inspect the sequence for temporal consistency.

The offline checks exercise finite values and divergence reduction. Run `node assets/vfx_study/test_study.cjs` from the workspace root. These checks do not establish physical accuracy or browser performance.

## 25. Procedural textures and shader masks

The [shader lab](../../../assets/vfx_study/shader.html) evaluates UV-based patterns on the CPU. It compares fractal noise, a threshold dissolve, cellular caustics, a ring distance field and a flowing mask. The controls expose edge width, distortion and repetition.

### Coordinates and noise

UV coordinates locate a point on a texture. Sampling at UV plus a time-dependent offset scrolls the pattern. Increasing UV scale repeats it more frequently. A tileable function agrees at opposite edges of the tile. The lab wraps its lattice indices so its noise repeats continuously.

Fractal noise combines several frequency bands. Each octave increases frequency and usually reduces amplitude. The lab doubles frequency and halves amplitude. More high-frequency detail can shimmer at distance. Filter or omit detail that occupies less than a pixel.

### Masks and distance fields

- A mask is a scalar controlling visibility or a material property. Smooth interpolation across a threshold gives a soft transition.
- A dissolve compares noise with a moving threshold. A narrow band around the threshold can drive an edge color or emission.
- A signed distance field records distance to a boundary with a sign for inside and outside. For a circle, distance is length(position − center) − radius. Taking its absolute value produces a ring band.
- Cellular patterns can use distances to the nearest and second-nearest feature points. The lab uses their difference to approximate cell boundaries. That difference is not the exact distance to a Voronoi edge.
- Distorting coordinates with a second noise field breaks regularity. Compare the result with distortion disabled to see the contribution.

### Material and texture delivery

Base color describes diffuse color for common dielectric materials. Roughness controls the spread of reflections. Metallic changes the reflection model. Normal maps alter shading directions. Data maps require the correct non-color interpretation in a renderer. Check the destination's supported channels and color handling.

In Blender, the Noise Texture controls scale, detail, roughness and distortion. Voronoi offers F1, F2 and Distance to Edge modes. Mapping transforms can move the sampled coordinates in the opposite apparent direction to the visible texture. The [Blender manual](https://docs.blender.org/manual/en/latest/render/shader_nodes/) describes these nodes.

Roblox's [Textures and decals guide](https://create.roblox.com/docs/parts/textures-decals) describes repeating Texture images, surface-fitting Decals and tweened texture offsets. Its streaming guidance favors individual textures unless an atlas can be applied to batchable parts. Check the target use case before choosing an atlas. Bake procedural patterns into images or supported mesh material maps when the destination does not expose the shader graph. Verify asset permissions, filtering, repetition and appearance in Studio.

The [texture guide](https://create.roblox.com/docs/parts/textures-decals) and Blender Noise, Voronoi and Mapping manual entries were consulted on 2026-12-17. The lab's shader math is illustrative and does not reproduce either engine's exact implementation.

### Pattern comparison

![Six shader mask studies](../../../assets/blender/vfx_study/shader_masks.png)

The top row shows noise, dissolve and unwarped caustics. The bottom row shows the ring mask, flowing mask and warped caustics. The [sheet generator](../../../assets/vfx_study/render_shader_sheet.cjs) uses the same functions as the interactive lab.

The warped caustics bend the cell edges strongly at the selected setting. For calm water, lower the warp and compare the result at gameplay distance. The dissolve's warm band follows the threshold. A narrow band can alias when the object becomes small.

### Sprite sheet production

![Sprite studies composited over dark](../../../assets/blender/vfx_study/sprite_preview.png)

The [generator](../../../assets/vfx_study/build_sprite_studies.cjs) writes three 512 × 512 RGBA sheets with 4 × 4 frames. The preview shows burst, smoke and fire from left to right. Each frame has a transparent gutter. The burst expands and fades, smoke varies its noise mask, and fire changes its tapered shape. The preview composites the alpha over a dark background to make it visible.

The [burst](../../../assets/blender/vfx_study/burst_flipbook.png), [smoke](../../../assets/blender/vfx_study/smoke_flipbook.png) and [fire](../../../assets/blender/vfx_study/fire_flipbook.png) sheets are local study files. The smoke and fire sequences have no seamless loop guarantee. Check the first and last frames before selecting a playback mode. The burst is a flat radial sprite. A water-surface ring needs appropriate surface alignment.

Run `node assets/vfx_study/test_sprite_studies.cjs` to check dimensions, transparent borders and the burst's final frame. Importing and validating a texture in Roblox requires an authorized asset upload and a Studio test. These files have not been uploaded.
