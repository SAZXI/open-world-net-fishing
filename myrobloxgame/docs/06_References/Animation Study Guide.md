---
title: Animation Study Guide
status: active
tags: [animation, learning, blender, roblox]
---

# Animation study guide

Animation creates the perception of change through a sequence of images. This guide covers visual motion, production methods, technical implementation and review. The [motion lab](../../../assets/animation_study/index.html) lets you scrub twenty simplified experiments. Open it directly in a browser. The [Blender study](../../../assets/blender/animation_study/animation_study.blend) contains a bouncing ball, pendulum and skinned fish. Press Space in the viewport to play. See the [sample frame](../../../assets/blender/animation_study/study_frame_07.png). The [fish reference](Fish%20Animation%20and%20Locomotion%20Reference.md) contains project-specific proposals that need separate runtime verification.

## 1. Time and motion

- Frame rate is the number of displayed or sampled frames per second. At 24 fps, 12 frames occupy half a second. Playback speed, render frame rate and simulation step are distinct.
- A key defines a property at a time. A breakdown controls how a motion travels between important poses. Interpolation supplies values between keys.
- Timing is when events happen. Spacing is the distance traveled between samples. Equal spacing suggests constant speed. Increasing spacing suggests acceleration.
- Velocity is change in position per unit time. Acceleration is change in velocity. A sharp change in velocity can communicate impact. Gravity produces a parabolic path under constant gravity without drag.
- On ones means a new drawing each frame. On twos means each drawing lasts two frames. Held poses and stepped keys can create deliberate graphic rhythm.
- Linear interpolation has constant slope. Smooth easing changes speed at the ends. Stepped interpolation holds a value until the next key. Bezier handles control slope and can overshoot. Evaluate the actual curves.
- A looping clip needs matching pose and compatible velocity at its boundary. Avoid displaying the same endpoint twice in a loop. Check the transition from the last displayed sample to the first.

Exercise: use the lab's interpolation and arc experiments. Scrub equal increments, record the spacing, then compare linear and smooth motion.

## 2. Principles of animation

1. Squash and stretch communicates flexibility and weight. Preserve perceived volume unless a deliberate style calls for otherwise.
2. Anticipation prepares the viewer for an action through a small preparatory movement or hold.
3. Staging makes the important action readable through silhouette, camera, contrast and composition.
4. Straight ahead animation develops motion sequentially. Pose to pose establishes important poses first and fills the intervals.
5. Follow through lets parts continue after the main mass stops. Overlapping action offsets the timing of connected parts.
6. Slow in and slow out uses spacing to vary speed near poses.
7. Arcs give many organic motions curved trajectories. Mechanical motion may intentionally follow straight paths or hinges.
8. Secondary action supports the main action without competing with it.
9. Timing changes weight, intention and personality.
10. Exaggeration strengthens the essential idea within the chosen style.
11. Solid drawing or solid posing maintains form, balance, perspective and weight.
12. Appeal comes from clear, engaging design and readable choices.

Use these as tools. A held pose can be stronger than constant movement. Review the silhouette without textures.

## 3. Planning a shot

Define the action, emotional intent, duration and viewing distance. Gather reference and study the order of events. Thumbnail the staging and key silhouettes. Block the main poses with stepped keys. Add breakdowns for arcs, balance and contact. Refine timing in the graph editor, add overlap and secondary motion, then review at full speed and frame by frame.

For a jump, identify anticipation, takeoff, flight, landing and recovery. The center of mass must move plausibly. Feet should remain planted during contact unless sliding is intentional. For a walk, identify contact, down, passing and up poses on each side. Check root travel against stride length and playback speed.

## 4. Representations

| Method | Suitable uses | Main concern |
| --- | --- | --- |
| Drawn 2D | Expressive acting, stylized effects | Volume and consistent proportions |
| Cutout or puppet | Reusable characters, limited animation | Joint seams and restricted silhouettes |
| 3D transforms | Rigid props, cameras, mechanical parts | Pivot placement and coordinate space |
| Skeletal skinning | Characters and deforming creatures | Weight distribution and joint deformation |
| Shape keys or blend shapes | Faces, squash, corrective poses | Consistent vertex correspondence |
| Stop motion | Physical models and tactile textures | Stable lighting and incremental poses |
| Simulation | Cloth, hair, particles and fluids | Stability, caching and art direction |
| Procedural motion | Waves, aim offsets, reactive motion | Frame-rate independence and state ownership |
| Motion capture | Recorded human motion | Retargeting, cleanup and contacts |

These methods can be combined. Simulations often need caching and manual correction. Motion capture transfers motion between skeletons only when their coordinate systems and proportions are reconciled.

## 5. Transforms and rigs

An object has position, orientation and scale. A child inherits transforms from its parent. Local space is relative to a parent or joint, while world space is relative to the scene. Transform order matters. A pivot determines the center of rotation.

Euler angles are intuitive but can encounter gimbal lock. Quaternions represent orientation without that singularity. Use consistent quaternion signs and appropriate interpolation for the intended rotation. A shortest-path interpolation cannot express extra full turns without additional information.

Forward kinematics (FK) rotates joints down a chain. Inverse kinematics (IK) solves joint angles from a target and a preferred bend direction. Targets outside the chain's reach need clamping or another strategy. Pole targets help control elbow and knee direction. Constraints and control rigs expose convenient handles while deform bones drive the mesh.

Skinning assigns each vertex weights for influencing bones. Normalize weights, inspect joint bends, and test extreme poses. Linear blend skinning can lose volume at twists. Corrective shapes and alternative deformation methods may help, subject to the destination engine's support.

## 6. Blender workflow

1. Work on a separate study file. Set the frame rate and frame range before timing the clip.
2. Create an armature in Edit Mode. Set bone heads, tails, parenting and roll. Bind the mesh and inspect vertex groups and weights in Pose Mode.
3. Insert keys on the properties actually needed. Use the Dope Sheet for timing and the Graph Editor for interpolation and tangents.
4. Store reusable clips as Actions. Use the Nonlinear Animation editor to arrange and blend strips. Check whether an active Action also contributes.
5. Use constraints or drivers for controls. Bake evaluated motion onto export bones when the destination cannot evaluate the rig's constraints.
6. Use motion paths to inspect arcs and compare poses from several views. Preview loops across the boundary.
7. Export a copy to FBX using the destination's current requirements. Check axes, units, root transform, selected objects, animation takes and sampling. Keep the editable source.
8. Reimport or inspect in the destination. Verify scale, rest pose, weights, clip length and motion. Export settings vary with asset type.

The Blender manual explains [keyframes](https://docs.blender.org/manual/en/latest/animation/keyframes/introduction.html), [armatures](https://docs.blender.org/manual/en/latest/animation/armatures/index.html), [shape keys](https://docs.blender.org/manual/en/latest/animation/shape_keys/index.html), and [the NLA editor](https://docs.blender.org/manual/en/latest/editors/nla/index.html).

## 7. Roblox playback

- Use the Animation Editor for compatible rigs and publish an animation with the appropriate experience permissions. Rig hierarchy and joint names must match the intended target.
- An Animator loads Animation assets into AnimationTracks. Playback, looping, priority, speed and fade settings affect the result. Inspect competing tracks when a pose disappears.
- Animation graphs support state machines and blending where available. Check current editor availability and parameter behavior before choosing a runtime design.
- Use event markers for presentation cues such as footsteps. Server-authoritative gameplay must validate actions independently of client animation callbacks.
- For procedural offsets, understand the current joint type and evaluation order. R15 rigs may use AnimationConstraint joints. Consult current documentation before modifying joints. Roblox's procedural guide also describes fixed simulation requirements.
- Replication depends on where the Animator was created and which character it belongs to. Verify player and NPC playback with multiple clients. Do not assume local playback replicates.
- Separate root motion and gameplay movement deliberately. An animation can depict a step while the movement system controls displacement. Check foot sliding and latency.
- Profile skinned meshes, active tracks, effects and script work on target devices. Reduce distant detail and update frequency based on measured cost.

Official guides include [using animations](https://create.roblox.com/docs/animation/using), [the editor](https://create.roblox.com/docs/animation/editor), [the graph editor](https://create.roblox.com/docs/animation/graph-editor), [IK](https://create.roblox.com/docs/animation/inverse-kinematics), [procedural animation](https://create.roblox.com/docs/animation/procedural-animation), [events](https://create.roblox.com/docs/animation/events), [rigging](https://create.roblox.com/docs/art/modeling/rigging), and [export settings](https://create.roblox.com/docs/art/modeling/export-requirements).

## 8. Procedural motion and systems

Use elapsed time for periodic motion, for example `A sin(2πft + phase)`. Amplitude controls displacement, frequency controls cycles per second, and phase shifts the cycle. A traveling wave adds a position-dependent phase delay. Use multiple frequencies carefully to avoid mechanical repetition.

For smoothing toward a target, an exponential blend factor `1 - exp(-k dt)` gives a consistent decay rate across variable frame intervals for a fixed target. Clamp or handle long time steps. Physical simulations may require fixed steps and stability limits.

State machines define states and transitions. Blend spaces combine clips using parameters such as speed or direction. Synchronize gait phases before blending. Additive animation applies offsets relative to a defined reference pose. Avoid applying the same offset cumulatively each frame.

## 9. Camera, effects and presentation

Camera framing, focal length, depth, screen direction and cuts affect readability. Animate the camera only when its movement serves the shot. Use anticipation and contrast to guide attention. For effects, design the onset, peak and decay. Match the effect to the event's scale and duration.

Motion blur can communicate speed but obscures silhouettes. Screen shake and rapid flashes can discomfort viewers. Offer reduced-motion options where appropriate. Inspect the action with effects disabled and at the actual display size.

## 10. Review and delivery

- Check the first and last poses, arcs, contacts, intersections and silhouette.
- Scrub at slow speed and watch at intended speed. Inspect curves for unwanted overshoot.
- Check loops for position and velocity continuity.
- Test multiple viewing angles and distances. Compare against the intended reference.
- Verify exported clip names, duration, rig compatibility and permissions.
- In a game, test transitions, interruptions, respawns and network replication. Measure frame time on target devices.
- Preserve source files and record the export settings and version used.

## 11. Practice sequence

1. Make a bouncing ball with different apparent weights. Explain the spacing at the apex and impact.
2. Animate a swinging pendulum. Plot its arc and compare linear and eased timing.
3. Block a character reaching for an object. Compare FK and IK and check hand contact.
4. Build a walk and run cycle. Check planted feet and phase alignment.
5. Animate a fishing cast with anticipation, release and follow-through. Place a presentation marker at release.
6. Animate a fish swim cycle. Offset the tail phase and compare rigid and flexible species.
7. Create a short facial expression using shape keys or facial joints.
8. Export a compatible study rig and verify playback in a separate test environment.
9. Build a procedural variation and compare it at different frame rates.
10. Review the sequence with reduced motion, distant viewing and interrupted playback.

Record observations and errors after each exercise. The lab demonstrates mathematical models only. Real rig deformation, asset import and network behavior require separate tests.

## 12. Acting and facial animation

Start with the character's intention. Identify what changes their attention and when they decide to act. Draw a few readable poses before adding small movements. Eye direction often leads a head turn, and the torso can follow. Vary the delay according to the action.

For dialogue, listen for stressed syllables, pauses and breaths. Mark important sounds on the timeline. Group sounds into useful mouth shapes called visemes. Close the lips for sounds such as M, B and P, and check the timing against the audio. A blink can bridge a change in thought. Keep the expression coherent through the cheeks, brows, eyes and mouth.

Blend shapes store changes from a reference mesh. Joint-based faces move bones or controls. Both approaches need a neutral pose and tests for combinations of controls. Inspect asymmetry, extreme poses, intersections and the result at normal playback speed.

## 13. Two-dimensional production

Draw or construct a consistent model sheet with front, side and three-quarter views. In frame-by-frame work, draw key poses first, then breakdowns and in-betweens. Use onion skinning to compare nearby drawings. In cutout animation, establish pivots and a hierarchy, and prepare replacement parts for poses the rig cannot describe cleanly.

For a sprite sheet, keep a consistent canvas and pivot across frames. Record frame duration, padding and any trimmed offsets. Check edges for texture bleeding and verify the sequence in the target renderer. A loop can use variable frame durations to emphasize contact or anticipation.

Exercise: draw six poses of a float bobbing. Hold the highest pose briefly and shorten the spacing near the bottom. Compare a uniform sequence with the timed version.

## 14. Mechanics and simulation

For a rigid object, the center of mass follows its translational motion while orientation changes around it. Momentum and impulses explain why a collision changes velocity quickly. Friction changes sliding and spin. A stylized animation can exaggerate these effects while keeping contact readable.

For a spring with displacement x, a basic force is `-k x`. Damping adds a force opposing velocity, often written `-c v`. An explicit numerical integrator can become unstable when the time step is too large for the stiffness. Test different steps and compare the result with the intended damping.

For cloth and hair, inspect collision thickness, attachment points, penetration and caching. For particles, tune emission rate, lifetime, velocity and size over life. Simulations often need an initial settling period. Bake a cache when reproducibility matters and keep the simulation settings with the source.

## 15. Motion curves and composition

For a normalized time t from 0 to 1, smoothstep is `t²(3 - 2t)`. Its slope is zero at both ends. A linear curve has slope one. For a cubic Bezier curve, the control points determine the path and endpoint tangents. In a graph editor, time handles and value handles together determine the interpolation.

A pendulum can use `angle = amplitude × sin(2πft)`. A point on a rigid rod follows a circular arc around the pivot. A traveling wave can use `sin(2πft - kx)` where k controls phase change with distance. In a hierarchy, local joint rotations accumulate, so verify the resulting world-space motion.

For a transition between two poses, interpolate positions and use an appropriate rotation interpolation. For a crossfade, check contact phase and root displacement. A weighted blend of two poses can still put a foot through the floor.

## 16. Runtime behavior

Separate animation state from gameplay state. A gameplay event can request a visual transition while the authoritative system decides whether an action is valid. Handle interruptions, cancellation, death, respawn and missing assets. Stop and release tracks and disconnect event listeners when their owner is removed.

For an in-place walk, estimate stride frequency from movement speed and stride length. Adjust playback gradually. For a moving platform, measure motion relative to the platform before diagnosing foot sliding. For a turn in place, keep the feet readable and match the rotation to the visual step.

For interface motion, preserve input responsiveness, focus and legibility. Avoid blocking essential input behind decorative transitions. Respect reduced-motion settings where available. Check that rapid repeated input cannot leave a panel half open.

## 17. Production exercises and acceptance checks

| Exercise | Inspect | Pass condition |
| --- | --- | --- |
| Ball bounce | Height, contact and spacing | Contact stays on the floor and the arc reads at speed |
| Pendulum | Pivot and arc | The rod retains its length and reverses smoothly |
| Walk | Feet and center of mass | Stance feet remain planted relative to the ground |
| Fish | Spine deformation | Head stays readable and the tail follows the body |
| Dialogue | Visemes and audio | Lip closures align with prominent sounds |
| Camera move | Screen direction and parallax | The subject stays readable throughout |
| UI transition | Focus and interruption | Repeated input leaves the interface usable |
| Export | Rest pose and clip boundaries | Destination playback matches the source within the chosen tolerance |

The standalone Blender study can be rebuilt with `build_study.py` using Blender 5.3 in background mode. Reopen the saved file with `verify_study.py` to check the sampled loop seam, skin weights and motion. The browser lab has separate mathematical and browser interaction checks in `test_motion_math.cjs` and `test_browser.cjs`. The browser check requires Node 22 and Edge.

## 18. Further study

For traditional principles and acting, read *The Illusion of Life* by Frank Thomas and Ollie Johnston and *The Animator's Survival Kit* by Richard Williams. Compare the examples with your own thumbnails and timing charts. For Blender controls, consult the [animation manual](https://docs.blender.org/manual/en/latest/animation/index.html) and [Graph Editor manual](https://docs.blender.org/manual/en/latest/editors/graph_editor/index.html). For engine-specific behavior, use the current Roblox guides linked above and verify in a separate test place.

## 19. Drift Isles implementation notes

The current source contains several distinct kinds of motion.

| Source | Study topic |
| --- | --- |
| [FishVisualRigUtil](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau) | Loads swim and flop tracks, adjusts speed and weight, and applies procedural turn curvature to spine bones |
| [FishShadowVisualController](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishShadowVisualController.luau) | Drives fish presentation along world-space paths and supplies swim speed cues |
| [WaterSwimController](../../../src/StarterPlayer/StarterPlayerScripts/World/WaterSwimController.luau) | Selects swim and idle tracks and combines character orientation with movement constraints |
| [OceanWaveVisualController](../../../src/StarterPlayer/StarterPlayerScripts/World/OceanWaveVisualController.luau) | Uses runtime ocean motion for environmental presentation |

These observations come from source inspection. They do not establish that imported assets or live playback work.

For a fish study, separate root travel, spine deformation, turn curvature and surface effects. Inspect local bone axes before applying a rotation. Compare the resulting world-space deformation across multiple frames. A parent rotation influences its descendants.

Roblox's [Animator reference](https://create.roblox.com/docs/reference/engine/classes/Animator) describes replication requirements and evaluation throttling. Its [Bone reference](https://create.roblox.com/docs/reference/engine/classes/Bone) describes the animated transform and rest-space properties. When layering offsets on an evaluated pose, check whether the Animator evaluated this frame. Repeated multiplication into an unchanged transform can accumulate. Verify behavior with the actual rig and playback configuration.

For humanoids, consult [AnimationConstraint](https://create.roblox.com/docs/reference/engine/classes/AnimationConstraint) when inspecting newer R15 joints. Existing rigs can still have Motor6Ds. Check joint types before writing procedural code. The [AnimationTrack reference](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack) describes priorities and weight blending.

Suggested verification for future authorized game tests includes a stationary loop, a turn, a swim-to-flop transition, interruption and a second client observing playback. Check local visual effects separately from replicated gameplay state.

## 20. Curve design in depth

A cubic Bezier segment uses four control points. For parameter u, its value is
`(1-u)³ P0 + 3(1-u)²u P1 + 3(1-u)u² P2 + u³ P3`.
The derivative at the start points along P1 minus P0. The derivative at the end points along P3 minus P2. In a timing graph, the horizontal coordinate represents time. To evaluate at a given time, solve for u using that coordinate, then evaluate the vertical coordinate. The lab's timing experiment uses bisection for a monotonic time curve.

For adjacent segments, matching values gives positional continuity. Matching slopes gives velocity continuity when the time coordinates are regular. An impact can deliberately break velocity continuity. Automatic handles can introduce overshoot, so inspect the curve and the resulting pose.

Use quaternion interpolation for orientations where appropriate. Before shortest-path interpolation, check the dot product of the quaternion endpoints and negate one representation when needed. A full spin requires additional keys or an unwrapped angular representation. Test rotations around the intended axis.

## 21. Simulation and numerical stability

The lab compares the exact solution of a damped spring with explicit and semi-implicit Euler integration. The model uses mass m, stiffness k and damping c. Acceleration is `(-k*x - c*v) / m`.

Explicit Euler updates position with the old velocity and then updates velocity. Semi-implicit Euler updates velocity first and uses the new velocity for position. For an undamped spring, explicit Euler adds energy over time. Semi-implicit Euler is stable for the ideal linear oscillator when `0 < dt*sqrt(k/m) < 2`. Damping and other forces change the stability analysis.

In the lab, increase stiffness and compare the traces. The plotted numerical methods use a fixed 1/30 second step. For production, test the actual integrator, collision handling and time step. A fixed-step accumulator can separate simulation updates from rendering. Interpolate display poses between simulation states and set a policy for unusually long frames.

## 22. Retargeting and baking

Retargeting transfers motion between skeletons. Map corresponding joints and compare their rest orientations, hierarchy, proportions and scale. A simple local rotation transfer computes the source's rotation relative to its rest pose and applies it in the target's corresponding joint space. Differing joint axes require a basis conversion. Different limb lengths change end-effector positions even when rotations match.

For a planted hand or foot, define a target in the relevant world or platform space. Solve the chain with IK, adjust the root or pelvis when necessary, and blend corrections over the contact interval. Check reach limits and pole direction. Inspect the transition into and out of contact.

The [retarget and bake study](../../../assets/blender/animation_study/retarget_bake_study.blend) uses two chains of different lengths with aligned rest axes. Copy Rotation constraints drive the target in local space. A visual bake records the evaluated target pose and removes the constraints. The [builder](../../../assets/blender/animation_study/retarget_bake_study.py) compares every sampled target bone matrix before and after baking. The measured maximum position error was below 0.000001 Blender units in Blender 5.3.1.

This study covers aligned local axes and rotation transfer. Production rigs may require explicit axis conversion, root motion scaling, contact correction and retargeting of different hierarchies. Verify those separately.

## 23. Sprite timing and exposure

An exposure is the time a drawing remains visible. The lab's sprite experiment assigns positive durations to six drawings, advances through the cumulative durations and wraps at the total duration. For example, durations of 1, 2 and 1 units display the first drawing during [0,1), the second during [1,3) and the third during [3,4).

The [float sprite preview](../../../assets/animation_study/float_sprite_preview.html) plays eight authored drawings over 850 ms. The [editable SVG sheet](../../../assets/animation_study/float_sprite.svg) and [frame metadata](../../../assets/animation_study/float_sprite.json) describe the artwork, rectangular bounds, pivot and exposure durations. A [transparent PNG sheet](../../../assets/blender/animation_study/float_sprite.png) is available for raster import.

The [builder](../../../assets/animation_study/build_sprite_study.py) regenerates the SVG, metadata and preview. The browser test can rasterize the sheet when the `SPRITE_PNG` environment variable contains the desired output path.

When packing a sprite sheet, preserve each frame's source size and trim offset. Keep the pivot consistent across frames. Include padding or extruded border pixels for filtered textures. Test the last-to-first transition and variable exposures in the target renderer.

## 24. Skinning and twist

Linear blend skinning combines transformed vertex positions according to bone weights. When two bones rotate around the same axis in opposite directions relative to the midpoint, their weighted positions can move toward the axis. For equal weights and a relative angle of 170 degrees, the cross-section radius is multiplied by cos(85°).

The [Blender twist study](../../../assets/blender/animation_study/skinning_twist_study.blend) compares linear skinning with the armature modifier's Preserve Volume option. At frame 25, the measured middle radius was 0.043578 for linear skinning and 0.500000 for Preserve Volume, from a rest radius of 0.5. The [builder](../../../assets/blender/animation_study/skinning_twist_study.py) checks these values on evaluated meshes.

Preserve Volume uses a quaternion-based approach. Test bends and twists on the actual mesh. Weight placement, joint centers and the destination renderer can change the result. Corrective shapes can address remaining artifacts.

The lab's skinning experiment illustrates rotation-only blending. It does not implement a complete dual-quaternion skinning system with translation.

## 25. Paths and speed

A spline parameter generally does not measure distance. Equal parameter steps can produce different travel distances. To approximate constant speed, sample the path, accumulate distances, then locate the parameter corresponding to the desired distance. The lab uses a Catmull-Rom spline and a sampled distance table.

For an object following a path, calculate the tangent for orientation and choose a stable up direction. Near a vertical tangent, a fixed up vector can become ambiguous. Parallel transport or an authored orientation track can reduce unwanted roll. Rebuild the distance table when the path changes.

To animate acceleration along a path, ease the distance fraction before converting it to a spline parameter. Inspect both the path and the speed graph.

## 26. Rotation interpolation

The lab's quaternion functions store components as `[x, y, z, w]`. Normalize inputs and use the sign of the dot product to select the shorter arc. Near identical orientations, normalized linear interpolation avoids division by a very small sine.

For rig transfer, a rotation expressed in one joint basis may need conjugation by the basis conversion before application in another. Validate with isolated rotations around each axis before testing a full clip.

## 27. Contact correction

The lab's foot-locking experiment moves a root while comparing a fixed local pose with a two-link IK solution. The fixed pose slides by the root's travel distance. The IK solution keeps the foot at the world target while it remains reachable.

For a moving deck, store the contact point in deck space and transform it into world space each frame. When the target becomes unreachable, adjust the root, shorten the step or release the contact. Blend the correction over contact transitions. Test motion on slopes and moving platforms.

## 28. Clip transitions and events

A crossfade blends poses over time. When a transition is interrupted, capture the current weights and fade from that mixture toward the new target. Starting again from the previous clip's full weight can cause a visible pop. The lab's transition experiment samples this interrupted sequence.

Align related cycle phases before blending. For layered animation, define a joint mask and a reference pose for additive offsets. The order of rotations matters. Check transitions when clips have different durations or a joint has no keys.

For looping event markers, keep an unwrapped playback time and detect every marker crossed during a step. The lab uses the interval (previous, current] for forward playback and [current, previous) for reverse playback. This handles loop boundaries and large steps. Decide separately whether a cue should fire when starting, seeking or replaying a clip. Gameplay authority remains with the game state.

## 29. Motion matching

Motion matching searches a database of sampled poses for a close match to a desired trajectory and current pose. Features can include future root positions, headings, foot positions and velocities. Normalize features by meaningful scales, weight their importance and exclude incompatible states or contacts.

The lab searches a small synthetic database using weighted squared feature distances and a clip-switch penalty. It demonstrates the search cost. Production systems also need continuity constraints, pose blending, contact handling and a policy for low-quality matches. Measure search cost as the database grows.

## 30. Production verification

For each clip, record its source, rig version, frame rate, duration, loop policy, root-motion convention and event markers. Test the source and imported result at matching times. Compare pose, root path and contacts. Record tolerances and known differences.

The Blender retarget and skinning studies use synthetic rigs. The sprite study uses authored vector drawings. The browser lab uses simplified mathematical models. These checks do not verify Roblox import, animation ownership, replication or mobile performance. Those require an authorized test in the destination environment.

## 31. Character acting and a fishing cast

Open the [fishing cast study](../../../assets/blender/animation_study/fishing_cast_study.blend) and [pose contact sheet](../../../assets/blender/animation_study/fishing_cast_poses.png). The timeline markers identify the main beats at 24 fps.

| Frames | Beat | What to inspect |
| --- | --- | --- |
| 1 | Ready | Hand and folded net establish the starting pose |
| 9–16 | Anticipation and windup | Torso turns away and the arm draws back |
| 19–22 | Acceleration and release | The forward swing reaches the release marker |
| 27 | Follow-through | The arm continues while the net opens in flight |
| 35–49 | Recovery | The character settles and the net rests on the deck |

The [builder](../../../assets/blender/animation_study/fishing_cast_study.py) uses parented pivots and authored rotations. The pelvis shifts over fixed boots while a two-link solve positions the leg segments. The net follows the wrist through frame 22. After release, it follows a simplified ballistic path with capped launch speed and expands. The action is a one-shot because the net remains on the deck.

The [saved-file check](../../../assets/blender/animation_study/verify_cast.py) measured zero hand-position error at the sampled held frames and a maximum leg endpoint error of 0.00000013 units. It also verified the final net size and landing height. The scene uses planted boots and an idealized net. It does not simulate cloth, rope tension or water.

For a polish pass, inspect the silhouette from several views, refine the wrist and fingers, and check the velocity across release. Compare a fast release with a slower anticipation. Review at full speed and scrub the transition around frame 22.

## 32. Keyframe reduction

Animation compression can remove redundant keys or quantize stored values. The lab reduces a sampled position and rotation track by testing interpolation against the source samples. It recursively retains the sample with the largest normalized error whenever a tolerance is exceeded. Required keys survive the reduction.

At tight tolerances, noise can require every key. In the synthetic study, position tolerance 0.02 and rotation tolerance 0.04 radians retain 29 of 61 keys. Tolerances of 0.052 and 0.105 retain 9. The tests check both errors at every source sample.

These bounds apply to sampled local transforms. Evaluate world-space end effectors, contacts and intermediate times after compression. Preserve event times and loop boundaries. Actual storage savings depend on the encoding and metadata.

## 33. Motion capture cleanup

Calibrate the capture space and skeleton, check missing markers, and identify occlusions or swaps. Align the take to the intended time base. Retarget to the destination rig, then inspect contacts and root travel.

A causal low-pass filter uses past samples and introduces lag. A centered offline average uses samples on both sides of a frame and can soften impacts. The lab compares both on a synthetic signal with known noise. Check the start and end of a take, where filter windows differ.

For rotations, maintain quaternion sign continuity and use rotation-aware filtering. Review the filtered pose against the source and reference video. Restore deliberate contacts and check that smoothing has preserved fast gestures. Record any manual corrections.

## 34. Dialogue and facial acting

A phoneme is a speech sound. A viseme is a visible mouth configuration that can represent several sounds. Speech shapes overlap in time as the mouth prepares for the next sound. Close the lips for B, M and P, then inspect the release into the next vowel.

The [dialogue preview](../../../assets/animation_study/dialogue_preview.html) plays the local synthesized line “Bring the net back.” Scrub the audio and change the expression to compare speech with emotional intent. The [cue data](../../../assets/animation_study/dialogue_take.json) records the voice engine's timing. The [shape mapping](../../../assets/animation_study/viseme_shapes.json) is a stylized interpretation.

The [Blender dialogue study](../../../assets/blender/animation_study/dialogue_study.blend) includes packed audio, animated mouth shape keys, a separate smile control, brows, gaze and blinks. The [pose sheet](../../../assets/blender/animation_study/dialogue_poses.png) shows sampled frames. The [saved-file check](../../../assets/blender/animation_study/verify_dialogue.py) verifies the packed sound, shape bounds and blend weights, expression and blink.

The builder anticipates each cue and blends toward its target. This is a starting point for manual review. Listen at normal speed, inspect consonant closures and adjust the timing for the performance. The study uses a simple face and does not reproduce a full facial action system.

For a richer rig, separate jaw motion, lip shaping, cheeks, eyelids and brows. The Facial Action Coding System describes observable facial movements using action units. Test combinations for collisions and excessive deformation. Let gaze and head turns follow the character's attention, and place blinks around meaningful changes in thought.

The [speech builder](../../../assets/animation_study/build_dialogue_study.ps1) uses the installed Windows speech voice and requires PowerShell 7 with System.Speech. Different voices can produce different timings. The [Blender builder](../../../assets/blender/animation_study/dialogue_study.py) reads the resulting cues. Browser and cue checks are in `test_browser.cjs` and `test_dialogue.cjs`.

## 35. FBX round-trip study

The [round-trip script](../../../assets/blender/animation_study/fbx_roundtrip.py) exports the [study fish](../../../assets/blender/animation_study/fish_roundtrip.fbx) from the Blender study, imports it into a fresh scene and compares evaluated vertices at nine frames. It uses a selected armature and mesh, no leaf bones, a baked animation with no simplification, and Y-up export axes.

In Blender 5.3.1, importing with `anim_offset=1` shifted the action range to frames 2–50. Using `anim_offset=0` produced frames 1–49. The maximum sampled symmetric nearest-vertex distance was 0.00000087 Blender units. This measures geometric proximity at the sampled frames.

Check frame rate, coordinate axes, bone hierarchy, rest pose, root motion, clip boundaries and deformation in the destination. The study includes frame 49 as the loop endpoint for comparison. A playback loop may need to omit the duplicated endpoint.

This round trip verifies Blender's FBX exporter and importer for the study rig. Roblox import and playback require a separate destination check.

## 36. Cloth and secondary motion

The [cloth preview](../../../assets/animation_study/cloth_preview.html) simulates a flag with a pinned edge, gravity, wind, distance constraints and a sphere collider. Drag to rotate the view. Change the step rate, iteration count or collision setting, then rebake.

The solver uses position-based corrections for stretch, shear and approximate bending. A fixed time step makes the cache reproducible. More iterations increase work per step. The solver also uses a small collision margin to account for triangles between vertices. It has no self-collision or friction model.

The [comparison script](../../../assets/animation_study/compare_cloth.cjs) measured a 0.061724-unit per-coordinate RMS difference between 120 and 240 steps per second over one second. At 120 steps per second, maximum sampled edge strain was 0.1756 with two iterations and 0.0814 with eight. The 16-iteration run measured 0.0824. These are results for this setup.

The [Blender bake](../../../assets/blender/animation_study/cloth_bake_study.blend) contains 91 shape-key samples at 30 fps. The [frame preview](../../../assets/blender/animation_study/cloth_frame_31.png) shows one pose. The [saved-file verifier](../../../assets/blender/animation_study/verify_cloth_bake.py) compared every vertex at each sample and found a maximum error of 0.00000006 units.

The [cache builder](../../../assets/animation_study/build_cloth_cache.cjs) writes the [simulation cache](../../../assets/blender/animation_study/cloth_cache.json). Run the [Blender builder](../../../assets/blender/animation_study/cloth_bake_study.py) after regenerating it. The many shape keys make this an editable study bake. Evaluate a more compact cache or deformation representation for production.

The [simulation tests](../../../assets/animation_study/test_cloth.cjs) check deterministic playback, pinned vertices and sphere clearance at samples and interpolated midpoints. They cover the study's collider and geometry. Complex garments need additional collision, material and self-contact checks.

## 37. Cinematic staging and editing

The [three-shot sequence](../../../assets/blender/animation_study/cast_cinematic_sequence.mp4) presents the fishing cast in four seconds at 24 fps. The [Blender scene](../../../assets/blender/animation_study/cast_cinematography.blend) has three cameras and timed cuts. The [review sheet](../../../assets/blender/animation_study/cast_cinematic_review.png) shows the frames around each cut.

The establishing shot runs through frame 34. The release shot begins at frame 35 and the landing view begins at frame 55. The edit keeps the cameras on the same side of the action axis to preserve screen direction. Cut on a continuing gesture and check the silhouette on both sides of the cut. A wider final view makes the net's landing easier to read.

The builder doubles the source animation's timing. Its sampled object transforms match the retimed source within 0.00000018 units in this study. The [scene verifier](../../../assets/blender/animation_study/verify_cinematic_scene.py) checks camera cuts and the projected head, hands and boots across the sequence. The [video verifier](../../../assets/blender/animation_study/verify_cinematic_video.py) decodes all 96 frames. The preview is silent and uses simple workbench lighting.

The separate [lens comparison](../../../assets/blender/animation_study/lens_comparison.png) matches approximate subject size with 30 mm and 70 mm lenses at different camera distances. Camera position determines perspective. Focal length determines field of view at a given sensor size. Compare foreground and background relationships as the camera moves. The three-shot edit itself uses orthographic cameras.

## 38. Procedural walking on a moving deck

The [walking preview](../../../assets/animation_study/gait_preview.html) combines a step planner with two-link leg IK. Pause and scrub through a step, change travel speed, and enable the moving deck. The colored dots mark planted targets. The view follows the hip horizontally.

The planner alternates legs by half a cycle. Each foot stays at a fixed deck-space position for 62% of the cycle. Both feet therefore share contact for 24% of the cycle. During swing, smoothstep interpolation advances the foot to its next anchor and a squared sine raises it. The target velocity reaches zero in deck space at both ends of swing.

The [gait model](../../../assets/animation_study/gait.js) solves the knee position from the hip, foot target and two segment lengths. The knee bends forward in the sagittal plane. Targets beyond the leg's reach are clamped and reported. The moving deck transforms the hip and targets together, preserving planted contact relative to the deck.

The [numerical tests](../../../assets/animation_study/test_gait.cjs) sampled 7,688 leg poses across four speeds. They check segment lengths, planted drift, reach, target continuity and an unreachable target. The browser test also opens the preview and exercises scrubbing. This model assumes a rigid planar deck and fixed step timing. A character walking over uneven terrain needs per-foot surface queries, orientation alignment, pelvis adjustment and a policy for unreachable steps.

The [Blender walking rig](../../../assets/blender/animation_study/gait_rig_study.blend) bakes the planner onto connected leg bones beneath an animated deck. The [frame preview](../../../assets/blender/animation_study/gait_rig_frame.png) shows the two colored legs. The [builder](../../../assets/blender/animation_study/gait_rig_study.py) samples four times per 24 fps frame and uses linear interpolation.

The [saved-rig verifier](../../../assets/blender/animation_study/verify_gait_rig.py) checks 385 times, including points halfway between baked keys. The largest sampled target error at those intermediate times was 0.000958 Blender units. The largest planted error was 0.0003 units. It also checks joint continuity, segment lengths and the sole's height at planted integer frames.

The dense bake preserves contacts more closely than a sparse pose bake in this example. For a production rig, compare the cost of additional keys with runtime IK or a constraint rig. Check contacts at the destination's actual playback rate.

## 39. Running and flight

Switch the [gait preview](../../../assets/animation_study/gait_preview.html) to Run. Walking in this model includes periods when both feet touch the deck. Running includes flight intervals when neither foot touches it. Compare the hip height and the timing of each foot's contact.

The running model uses a 0.9-second stride and a 0.288-second contact per foot. Each step lasts 0.45 seconds, leaving 0.162 seconds of flight. In flight, hip height follows `h = h₀ + g × t × (F − t) / 2`, where `t` is time since liftoff and `F` is flight duration. The vertical acceleration is `−g`. During contact a sinusoidal dip joins the flight arcs with matching height and vertical velocity.

The hip represents the body's center of mass approximately. The model does not solve full-body dynamics or ground reaction forces. The animated deck is a coordinate-space demonstration. The ballistic calculation describes the stationary-deck case.

The [running rig](../../../assets/blender/animation_study/run_rig_study.blend) and [sample frame](../../../assets/blender/animation_study/run_rig_frame.png) show the connected leg bake. The [builder](../../../assets/blender/animation_study/gait_rig_study.py) accepts `-- run` after the script path. The [running tests](../../../assets/animation_study/test_run.cjs) checked 3,601 poses, flight acceleration and velocity continuity. The [saved-rig checks](../../../assets/blender/animation_study/verify_gait_rig.py) measured a maximum sampled planted error of 0.00019 Blender units.

## 40. Additive layers and joint masks

The [layer preview](../../../assets/animation_study/layer_preview.html) combines a moving base pose with aim and casting offsets. Adjust the weight, select a joint mask and reverse the multiplication order to compare the results.

The [pose model](../../../assets/animation_study/pose_layers.js) stores local rotations as unit quaternions. For each joint it computes `delta = inverse(reference) × layer`. It interpolates from the identity to that delta using the joint's masked weight, then composes `base × weightedDelta`. With this convention the delta acts in the joint's local coordinates. Reversing the product changes the frame in which the offset acts.

The reference pose defines what counts as zero offset. The example gives the right arm a nonidentity reference rotation. A base equal to the reference reconstructs the layer at full weight. A zero mask preserves the base rotation. Parent rotations still move a masked-out child in world space.

For multiple layers, choose and document their order. Quaternion products generally do not commute. Normalize rotations, handle equivalent quaternion signs and inspect the resulting world-space pose. This example blends rotations only. Translation, scale and root-motion policies need separate treatment.

The [numerical checks](../../../assets/animation_study/test_layers.cjs) verify reference reconstruction, masking, weight, sign equivalence and rotation order across 5,400 sampled joint poses. The browser test also exercises the layer preview.

## 41. Interface motion and accessibility

The [interface preview](../../../assets/animation_study/ui_preview.html) opens and closes an inventory disclosure. Reverse it during motion and compare the spring with the tween. The tween restarts its smoothstep curve from the current position. Its velocity resets at the interruption. The critically damped spring carries both position and velocity into the new target.

The [motion channel](../../../assets/animation_study/ui_motion.js) evaluates motion from elapsed time. For the spring, displacement from the target is `(d + (v + ωd)t) × exp(−ωt)`. Here `d` and `v` are the starting displacement and velocity. The channel snaps to the target within small position and velocity tolerances. The display clamps opacity to the valid range.

The preview follows the browser's reduced-motion preference by default. Its preference selector also permits manual testing. Reduced motion snaps the panel to its requested state. Closing returns focus to the toggle if focus is inside the panel, makes the panel inert immediately and hides it after the visual transition. Escape closes the disclosure.

The [numerical tests](../../../assets/animation_study/test_ui_motion.cjs) check the spring derivative, frame-rate independence, 1,000 interruptions, settling and reduced motion. The browser test checks focus return and the closed state. For a game interface, preserve immediate input and focus behavior even when decorative motion is disabled. Test the platform's accessibility settings and actual input devices separately.

## 42. Animated splash effects

The [splash preview](../../../assets/animation_study/splash_preview.html) combines an initial burst, trailing droplets, a short-lived crown and expanding surface rings. Pause and scrub to inspect the sequence. Change strength or seed to compare shapes.

The [effect model](../../../assets/animation_study/splash.js) assigns each drop a birth time, velocity, drag, lifetime and size. It evaluates position analytically from age under gravity and linear drag. A search finds the water-plane crossing when it occurs within the lifetime. Selected impacts produce short ripples. The crown uses an expanding ring with a varying rim height and a fading envelope.

The [checks](../../../assets/animation_study/test_splash.cjs) cover 1,124 sampled times and 382 water hits. They compare drag motion with numerical integration and check repeatability, ground clearance and crown continuity. The browser test exercises seed changes and scrubbing.

This is an art-directed particle and surface approximation. It has no fluid interaction, refraction or collision with other objects. In production, tune the burst silhouette first, then the tail and ripples. Measure transparency overdraw and particle cost at the intended viewing distance.

## 43. Shutter, motion blur and exposure

The [shutter preview](../../../assets/animation_study/exposure_preview.html) compares a sharp wheel with an exposure sampled over time. Adjust frame rate, shutter angle and sample count. Rolling shutter offsets the exposure center by image row. Holding on twos changes the pose cadence.

For frame rate `f` and shutter angle `θ`, the exposure duration is `θ / (360 × f)` seconds. At 24 fps, a 180° shutter exposes for about 20.83 ms. A 360° shutter spans about 41.67 ms. A zero-angle exposure samples one instant. Longer exposure usually increases blur for moving features.

The [renderer](../../../assets/animation_study/exposure.js) samples the midpoint of each temporal interval and averages contributions in linear light before encoding to sRGB. One sample cannot resolve motion within the shutter interval. Too few samples can produce distinct repeated edges. The rolling example scans over one frame period from top to bottom, so different rows see different poses.

Compare shutter blur with holding on twos. A held pose changes when the drawing or pose updates. Exposure describes how light is integrated during the frame. A real rolling sensor may have a different readout time and direction.

The [checks](../../../assets/animation_study/test_exposure.cjs) verify shutter timing, row offsets, color encoding and deterministic raster output. This preview renders a simple wheel without depth of field or scene lighting. In production, evaluate blur at final output size and inspect fast silhouettes and thin details.

## 44. Rigid-body rotation

The [spin preview](../../../assets/animation_study/spin_preview.html) compares a torque-free box with a box rotating at constant body angular velocity. Select the intermediate-axis preset to see how a small perturbation can change the orientation dramatically. Yellow lines indicate world angular momentum.

For a uniform box of unit mass, the principal moments are `Iₓ = (y² + z²) / 12` and the corresponding cyclic expressions. In body coordinates, torque-free rotation obeys `I dω/dt = (Iω) × ω`. Here `I` is the diagonal inertia matrix and `×` denotes the vector cross product. The orientation evolves with `dq/dt = q ⊗ (ω, 0) / 2` in the quaternion convention used here.

The [simulation](../../../assets/animation_study/rigid_spin.js) integrates these equations with fourth-order Runge–Kutta and normalizes the orientation after each step. World angular momentum and rotational kinetic energy should remain constant. Holding body angular velocity fixed generally violates world momentum conservation for an asymmetric object.

The [numerical tests](../../../assets/animation_study/test_rigid_spin.cjs) check principal-axis motion, convergence and conservation over six seconds. The measured maximum energy drift was `3.28 × 10⁻¹⁰` and world momentum drift was `1.41 × 10⁻⁹` for the default spin. The browser test checks the preset controls.

This model assumes a rigid box with no external torque or collisions. For a thrown prop, also account for translation, contact impulses, friction and the changing contact point. Check conservation only over intervals where the relevant external forces and torques are absent.

## 45. Authored 2D drawings and breakdowns

The [2D fish preview](../../../assets/animation_study/fish_drawings_preview.html) uses eight authored vector poses over a 16-frame cycle. Pause and scrub to compare the drawings. Onion skinning shows the previous and next authored poses as colored outlines.

On twos, each drawing holds for two frames. The on-ones comparison interpolates centerline controls between authored poses. The extremes-only comparison interpolates between the two furthest tail positions. Notice how the authored breakdowns carry the bend from the head toward the tail.

The [drawing model](../../../assets/animation_study/fish_drawings.js) stores centerline poses and constructs a curved outline using local tangents and widths. The tail follows the final tangent. This keeps the projected body volume fairly consistent while the silhouette changes.

The [checks](../../../assets/animation_study/test_fish_drawings.cjs) cover 48 frame and mode combinations, loop wrapping, exposure holds and silhouette area. The measured maximum-to-minimum outline area ratio was 1.037. The browser test exercises mode changes and scrubbing.

In a hand-drawn workflow, use the same registration marks and compare adjacent drawings at normal speed. Adjust contours and details by eye. This vector study uses procedural contours and does not reproduce the line variation of hand-drawn artwork.

## 46. Roblox animation graphs

The [Graph Editor guide](https://create.roblox.com/docs/animation/graph-editor.md), [state machine guide](https://create.roblox.com/docs/animation/graph-editor-state-machine.md) and [expression guide](https://create.roblox.com/docs/animation/expressions.md) describe the graph workflow. These pages were reviewed on 17 December 2026. Check the current docs and Studio version when implementing it.

The Animation Editor authors individual clips. The Graph Editor connects clips, blends, additive layers and state machines into a graph. A published graph can be loaded through an Animator like a clip. Its AnimationTrack accepts named values through `SetParameter`. `GetParameterDefaults` returns the graph's default values and returns an empty dictionary for an ordinary clip. `SetParameter` can be called before loading finishes. See the [AnimationTrack reference](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack.md).

### State and blend example

The documented example connects an idle and run blend to a Locomotion state. A Boolean `Grounded` drives a transition to Fall when false and to LandIdle when true. The falling and landing clips use OnceAndHold. LandIdle returns to Locomotion shortly before its clip ends. A numeric speed parameter drives the blend position through an expression. Guard the denominator if normalizing by a speed that can be zero.

When multiple expressions are true, the highest transition priority wins. Equal priorities can select a transition at random. Give competing transitions distinct priorities when the outcome must be predictable. Set durations and curves explicitly. The guide documents Linear and CubicV2 for transitions.

### Runtime and replication

The [Animator reference](https://create.roblox.com/docs/reference/engine/classes/Animator.md) states that the Animator must be in Workspace before loading. Each `LoadAnimation` call creates a new track. Keep the track or look up an existing one with `GetTrackByAnimationId` when appropriate.

In Automatic authority mode, the owning client drives a player graph and the server drives NPC graphs. Parameters replicate to other peers. In Server authority mode, the server drives graph simulation and the owning client can predict playback. The graph guide describes generated Animate scripts for these cases. Its live debugger attaches during a playtest and displays active nodes, weights and parameters.

Marker events propagate through the graph with their source weights. Events with zero weight are silenced. Observe presentation markers with `GetMarkerReachedSignal` and keep gameplay validation on the server. A client marker cannot establish that a fishing catch is valid.

The documented hard limits include 256 nodes, 16 nested evaluation levels, 32 inputs per 2D blend, 64 states per machine and 8 outgoing transitions per state. The 16-parameter limit is soft. Prefer short numeric or Boolean parameters and derive other values with expressions when useful. A synchronized blendspace can share playback time when its clips loop at speed 1 without reversal or trimming.

### Drift Isles study proposal

For a future humanoid casting graph, consider locomotion with a speed blend and a separate cast state driven by a validated action state. Define entry, interruption and recovery transitions before authoring clips. Use a release marker for visual timing and let the server determine catch eligibility. This is a design proposal. No graph has been created or published.

The current [fish visual utility](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau) still loads swim and flop tracks and adjusts their weights. The [water swim controller](../../../src/StarterPlayer/StarterPlayerScripts/World/WaterSwimController.luau) also loads tracks. Evaluate their rig compatibility, phase behavior and replication before considering a graph migration. No Studio playback or asset publication was performed for this review.

## 47. Sound and picture synchronization

The [cast edit with sound](../../../assets/blender/animation_study/cast_cinematic_sound.mp4) adds a stereo sound pass to the three-shot sequence. Listen for the windup cloth, rope swish, release snap and soft deck impact. Compare it with the [silent edit](../../../assets/blender/animation_study/cast_cinematic_sequence.mp4).

At 24 fps, frame 43 begins at 1.750 seconds and frame 67 begins at 2.750 seconds. The [scene timing check](../../../assets/blender/animation_study/verify_cast_sound_timing.py) verifies the net meets the wrist at release and reaches the deck at frame 67. Use the visible contact and release as anchors, then adjust the onset and tail of each sound for the intended impression.

The [sound builder](../../../assets/animation_study/build_cast_foley.py) synthesizes filtered noise, a low impact tone and short rope contacts. It pans the effects slightly and mixes them with a stereo ambient bed. The [WAV](../../../assets/animation_study/cast_foley.wav) contains four seconds of 48 kHz stereo PCM. The MP4 retains the original video and carries AAC audio.

The [verification script](../../../assets/animation_study/verify_cast_foley.py) compared all 96 decoded video frames and checked audio timing and level. The decoded AAC correlated at 0.9995 with the PCM reference, with a peak of 0.806. The sound is synthesized for study. Listen on the intended playback devices and adjust balance, spatial placement and timbre before using it in a production mix.

## 48. Shot review and worked diagnosis

Use the [review sheet](../../../assets/blender/animation_study/cast_cinematic_review.png), [film](../../../assets/blender/animation_study/cast_cinematic_sound.mp4) and [editable scene](../../../assets/blender/animation_study/cast_cinematography.blend) together. The sheet shows the cut boundaries. The scene provides the timing and geometry needed to investigate a suspected contact error.

| Shot | Frames | Duration | Review focus |
| --- | --- | --- | --- |
| Establish | 1–34 | 1.42 s | Read the character's preparation and direction of action. |
| Release | 35–54 | 0.83 s | Follow the hand through release at frame 43. |
| Landing | 55–96 | 1.75 s | Follow the expanding net to deck contact at frame 67 and the recovery. |

The review sheet makes the change in framing clear at frames 34–35. The closer view emphasizes the arms. At frames 54–55 the net remains visible as the view widens. At frame 43 the small net overlaps the hand, making the release hard to distinguish in the still. For a clearer release, inspect the full-speed film, then consider separating the silhouettes or moving the camera slightly. The existing framing check covers head, hands and boots. It does not establish artistic readability.

### Worked questions

1. **Why does the release occur at frame 43?** The source release is frame 22. Doubling the key times around frame 1 gives `1 + 2 × (22 − 1) = 43`. At 24 fps its time is `(43 − 1) / 24 = 1.75 s`.
2. **What happens if the net slides at contact?** Inspect its world position relative to the deck after frame 67. The saved scene holds the landed position. If the deck moves, measure relative to deck space and preserve the contact anchor there.
3. **Why can a blended pose miss the hand target?** Interpolating joint rotations changes the end effector nonlinearly. Check the world-space hand position through the blend and solve IK against the target during contact.
4. **Why can a marker disappear?** A graph can silence a marker whose source weight reaches zero. Inspect the active nodes and weights. Keep catch validation independent of the client marker.
5. **What does a passing export check establish?** The FBX round trip measured sampled geometry in Blender. It leaves Roblox import, permissions, replication and device performance unverified.
6. **What would change for a cast into water?** Reauthor the trajectory and contact plane, then time the splash and sound to the first water crossing. Recheck framing and continuity. The current shot lands on a deck.

The numerical checks for the browser studies, saved Blender scenes and synchronized film were rerun successfully. They cover their stated samples and invariants. They do not measure viewer comprehension, final sound quality or live Roblox behavior. Review those separately before production use.

## 49. Stop-motion capture and correction

In physical stop motion, an animator moves a puppet or object between exposures. Set the camera and lights securely, lock focus, exposure and white balance, and check for flicker. Use a stable surface and tie-downs where needed. Capture a clean plate for removing support rigs in compositing. Keep the original captures and record the frame number and exposure duration.

Use live view and onion skinning to compare the next pose with the previous capture. Check balance, contact and silhouette before exposing. On twos, one captured pose occupies two playback frames. A held pose can last longer. Review at the delivery frame rate and preserve the original image sequence for corrections.

The [capture comparison](../../../assets/blender/animation_study/stop_motion_capture_comparison.mp4) simulates a capture pass using 17 poses from the first shot of the cast. The left side adds small camera shifts and exposure changes. The right side registers each plate using three colored marks and estimates exposure from a gray patch. The comparison plays each capture for two frames at 24 fps.

The [capture plates and manifest](../../../assets/blender/animation_study/stop_motion_capture/) preserve raw and corrected images, source frame numbers, shifts and exposure estimates. The [builder](../../../assets/animation_study/build_stop_motion_capture.py) creates the simulated defects and correction. The [verifier](../../../assets/animation_study/verify_stop_motion_capture.py) measured mean RGB error of 2.936 before correction and 0.268 after correction on the 0–255 scale. It also decoded all 34 playback frames.

The simulation corrects integer translation and a single exposure gain. A real camera can rotate, change perspective, defocus or introduce spatial lighting variation. Those defects may require more extensive registration or a reshoot. Puppet movement must remain separate from camera movement during alignment.

The [Dragonframe tutorial index](https://www.dragonframe.com/tutorials/) lists capture, timeline, X-sheet, guide-layer and camera-control lessons. The [OpenToonz manual](https://opentoonz.readthedocs.io/en/latest/) also covers scanned drawings, cleanup, exposure sheets and onion skinning for 2D workflows. These references were checked on 17 December 2026. The study used synthetic capture defects and did not involve a physical camera or puppet.

## 50. Multiplane compositing

The [underwater shot](../../../assets/blender/animation_study/multiplane_underwater.mp4) combines a distant background, a swimming fish and foreground plants. The [review sheet](../../../assets/blender/animation_study/multiplane_review.png) samples the camera move. The [plates](../../../assets/blender/animation_study/multiplane/) preserve the background, foreground, fish reference and scene settings.

Each plane has a depth. For a camera moving sideways by `x`, a point at depth `d` shifts by `−f × x / d` at the reference camera distance, where `f` is focal length in pixels. Near planes move farther across the image than distant ones. Moving the camera forward also scales the planes by different amounts. The fish has its own animation in the middle plane.

The [builder](../../../assets/animation_study/build_multiplane.py) draws overscan around each plate and composites them back to front. The [projection and compositing code](../../../assets/animation_study/multiplane_math.py) maps output pixels into each plate and blends alpha in linear light before encoding to sRGB. Keep enough overscan to cover the camera move. Check transparent edges for fringes and inspect occlusion as the subject crosses foreground elements.

The [verifier](../../../assets/animation_study/verify_multiplane.py) checks projection round trips, plate coverage, linear alpha blending and all 96 decoded frames. The near plane's sideways shift was three times the far plane's shift. The sampled encoded frame had a mean RGB error of 1.303 on the 0–255 scale.

This camera model uses parallel flat planes with no rotation. It cannot reveal the sides of an object as a 3D camera could. For large moves, paint additional views, split layers or use 3D geometry.

## 51. Drift Isles fish animation inspection

The [fish visual helper](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau) loads swim and optional flop tracks, scales swim speed and adds turn curvature in `PreSimulation`. The [shadow controller](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishShadowVisualController.luau) supplies horizontal speed and yaw rate from its path and heading updates. It also moves the root separately. The helper uses a shared connection for active turn handles and disconnects it when the set becomes empty.

### Evidence from disk and Studio

The disk [FishConfig](../../../src/ReplicatedStorage/Shared/FishConfig.luau) contains placeholder values for both animation IDs. The helper accepts numeric asset IDs and can register local `KeyframeSequence` objects in Studio. Outside Studio, that fallback returns nil. With the current disk values, the helper has no configured published clip to load.

The open Studio file in Edit mode contains `ReplicatedStorage.Assets.Animations.Swim_Loop` and `Flop_Loop`. The sequences contain 31 and 25 keyframes respectively, span 1.0 and 0.8 seconds, and have looping enabled. Their pose trees name `FishRig_Sardine` and the four spine bones. The swim keys show mostly local Z rotation. The maximum absolute keyed Z angles were about 3.98° for the head, 10.00° for the mid, 18.90° for the tail and 29.40° for the fin.

An Edit-mode hierarchy inspection found all four named bones in 35 models with meshes under the fish and shadow folders. Sample Sardine, Flounder and flat shadow rigs had the chain `Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin`. Their sampled rest orientations mapped local bone Z approximately to mesh negative Y. This supports checking the local axes before applying yaw or remapping a flatfish wave. It does not verify clip binding or skin deformation during playback.

### Conditional risk

The helper multiplies each turn offset into the current bone transform. The [Animator reference](https://create.roblox.com/docs/reference/engine/classes/Animator.md) describes evaluation throttling, which can reuse the previous pose. The [procedural animation guide](https://create.roblox.com/docs/animation/procedural-animation.md) advises skipping additive writes when evaluation is throttled. The helper has no explicit throttling check. If the Animator does not refresh a bone, repeated writes can accumulate. This is a source-level risk that needs a playback test.

For the Oval profile at a clamped 18° bend, the mid-bone offset is 3.96°. Sixty writes onto an unchanged previous result would sum to 237.6° before angle wrapping. A fresh base each frame would receive only 3.96°. The [source audit](../../../assets/animation_study/audit_fish_runtime.py) computes these values and checks the configured IDs. It does not simulate the engine.

For a future validation, observe the bone transform with an active clip, a throttled evaluation, no loaded clip and a transition to flop. Check whether each keyed bone receives a fresh base. The flatfish branch also replaces local X and Y rotation with a remapped Z component and turn yaw, so inspect it separately. Check multiplication order in the intended coordinate space. The helper post-multiplies a local offset, while the procedural guide illustrates pre-multiplication for character joints.

No scripts or Studio instances were changed during this inspection. Live playback, published asset permissions, clip binding across species and device performance remain unverified.

## 52. Testing procedural offsets against a fresh pose

The [offset simulation](../../../assets/animation_study/fish_offset_study.js) compares three ways to compose a local rotation. It uses unit quaternions and measures the shortest angular distance from the intended pose. The baseline is a synthetic keyed rotation or an explicitly supplied identity rotation for an unkeyed bone. The simulation runs at 60 samples and can refresh the keyed pose every frame or every fourth frame.

Repeatedly multiplying into the last output accumulates the offset when the base is not refreshed. Skipping writes on throttled frames prevents that accumulation for a constant offset when the keyed base is refreshed on the other frames. If the bone has no active track and the throttling flag stays false, that check alone cannot establish a fresh base. These are modeled conditions, and the engine's behavior needs observation.

Composing from a separately owned baseline produces the intended local rotation in each modeled case. This requires a trustworthy baseline in the same coordinate space and a clear owner for the bone. If the Animator owns the bone, capture its fresh result at an appropriate stage and avoid treating the previous procedural result as a new baseline. When skipping writes, a changing target can lag until the next refresh.

Run `node assets/animation_study/test_fish_offsets.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_fish_offsets.cjs) cover fresh evaluation, intermittent evaluation, absent and unkeyed tracks, and a varying offset. The model does not test Roblox scheduling, actual track binding, skinning, or the flatfish remapping branch. Production changes require a Studio playback check.

In the 60-sample test with a constant 3.96° offset and a keyed refresh every fourth sample, the maximum errors were 11.880° for repeated multiplication and 0° for both skipping and owned composition. With a varying offset, skipping reached 1.416° because the previous result was held. Owned composition had 0° error in this model because it used the known baseline at each sample.

## 53. Root motion warping

Root motion is displacement and rotation carried by an animation's root. Warping adjusts that trajectory to meet a location or orientation, such as the landing point of a step. The [interactive study](../../../assets/animation_study/root_warp_preview.html) shows an original path, a corrected path and a planted contact. Move the target and change the start of the correction to see how the leg can run out of reach.

The [model](../../../assets/animation_study/root_warp.js) adds the difference between the target and original endpoint to the path. A quintic easing curve spreads the correction across the chosen interval with zero first and second derivatives at both ends. The heading correction takes the shortest angular route. A shorter interval demands faster correction, which can make the motion look abrupt even when the endpoints match.

The contact solver transforms a fixed world point into the moving root's local coordinates and solves a two-link leg. When the point is outside the leg's reach, the solver reports that limit. Production work may require moving the pelvis, changing the step, adjusting the target or rejecting the warp. Check joint limits, collisions, ground shape and the contact interval. In a networked game, decide which system owns actual movement and validate gameplay destinations on the server.

Run `node assets/animation_study/test_root_warp.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_root_warp.cjs) check endpoint alignment, correction continuity, angle wrapping and reachable and unreachable contacts. The example is planar and does not implement engine root motion, collision handling or full-body IK.

## 54. Joint limits and swing–twist decomposition

A joint can bend away from its rest axis and rotate around that axis. Swing–twist decomposition separates these motions. The [interactive study](../../../assets/animation_study/joint_limits_preview.html) shows a stripe on the bone to make axial rotation visible. Adjust the swing and twist limits to compare the requested and constrained orientations.

The [implementation](../../../assets/animation_study/joint_limits.js) projects the quaternion's vector part onto the unit twist axis and normalizes the resulting twist quaternion. Multiplying the original rotation by the inverse twist gives the swing. The product of swing and twist reconstructs the original rotation. For local joint limits, first express the pose relative to the rest orientation, apply the limits in that coordinate system, then restore the rest orientation.

The decomposition becomes ambiguous at a 180° swing perpendicular to the twist axis. The example retains a supplied previous twist at that singularity and defaults to identity. Near the singularity, small changes can cause large changes in the extracted twist. Track continuity and inspect the resulting pose. The example uses a circular swing cone and a single twist interval. Anatomical joints often need direction-dependent limits and a consistent choice at the ±180° boundary.

Run `node assets/animation_study/test_joint_limits.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_joint_limits.cjs) check reconstruction and limits over 1,000 rotations, a singular pose, rest-space conversion and invalid axes. The browser test also exercises the preview and its singularity warning. No production rig constraints were changed.

## 55. Dynamic balance and capture points

For a stationary pose on level ground, the vertical projection of the center of mass should lie within the support polygon formed by the contact areas. The distance to its nearest edge gives a simple balance margin. A moving body can pass outside that polygon and recover by stepping. Look at velocity and the next contact when judging a walk, stumble or landing.

The [interactive study](../../../assets/animation_study/balance_preview.html) compares holding the original support with stepping toward a predicted capture point. Its linear inverted pendulum model holds center-of-mass height `h` constant. With gravity `g`, horizontal position `x` and velocity `v`, the capture point is `x + v / sqrt(g / h)`. In this model, placing the center of pressure at that point makes velocity decay toward zero. A point inside the support area can be used for capture without stepping if the pressure can be controlled as assumed.

The [model](../../../assets/animation_study/balance.js) also constructs a convex support polygon from foot corners and computes its signed margin. A positive margin places the projected point inside a counterclockwise polygon. The preview shows a one-dimensional step with an instantaneous support change. Real steps take time and need reachable placement, sufficient friction and force, and a body that can change height. The model does not solve those constraints.

Run `node assets/animation_study/test_balance.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_balance.cjs) check support margins, capture-point evolution, velocity decay after capture and the conserved energy of the fixed-pressure model. The browser check switches the step on and off. For animation review, mark the contact intervals and compare the body's velocity with the direction of the next step.

## 56. Three-dimensional IK and pole targets in Blender

Open the [Blender study](../../../assets/blender/animation_study/ik_pole_study.blend) and scrub frames 1–49. The target moves the end of a two-bone chain. The pole travels around the chain and influences the direction of the bend. The rig contains an armature and two empty controls. Enable armature visibility and inspect the lower bone's IK constraint.

The [builder](../../../assets/blender/animation_study/ik_pole_study.py) sets the chain length to two and disables stretching. It searches the pole angle for alignment between the projected pole direction and the projected knee direction. In this rig, 12.75° gave alignment above 0.99999. The appropriate offset depends on the bone rest orientation and roll. Moving the pole to the opposite side reversed the bend direction in the test.

When the target approaches full extension, the knee's displacement from the hip-to-target axis becomes small. A pole close to that axis also gives a poorly defined bend plane. Keep the pole away from the axis and review near-straight poses for flips. An unreachable target leaves an end-point error when stretching is disabled. The builder measured about 0.46 Blender units of error for its beyond-reach target.

The [verification script](../../../assets/blender/animation_study/verify_ik_pole.py) loaded the saved scene in Blender 5.3.1 and checked all 49 frames. The maximum target error was approximately 0.0000142 Blender units. Run it with Blender in background mode and the study file as the input, followed by `--python assets/blender/animation_study/verify_ik_pole.py`. This checks the end point for the sampled animation. It does not establish anatomical limits, mesh deformation or the behavior of a different rig.

## 57. Skin weights on an IK limb

Open the [skinned IK study](../../../assets/blender/animation_study/ik_skin_study.blend) and scrub frames 1–49. The visible tube blends the upper and lower bone weights around the joint. The hidden `Limb - rigid weights` object uses a hard weight change. Hide the smooth object and unhide the rigid object in the Outliner to compare them at the same pose. The two meshes occupy the same space.

The [builder](../../../assets/blender/animation_study/ik_skin_study.py) assigns weights that sum to one at each vertex. The smooth version uses a smoothstep transition across the joint. The rigid version assigns each ring entirely to one bone. Both use the same armature and IK motion.

The [verifier](../../../assets/blender/animation_study/verify_ik_skin.py) measured the absolute fractional length change of longitudinal mesh edges across all 49 frames. The largest change was about 0.270 for smooth weights and 1.633 for rigid weights. These values describe the most stretched or compressed sampled edge. They do not measure volume, self-intersection or overall visual quality.

Run the verifier in Blender background mode with the saved study as the input and `--python assets/blender/animation_study/verify_ik_skin.py`. For production skinning, inspect the silhouette and inner crease at extreme bends, test neighboring joints, and check the exported mesh in the destination engine. The study uses a simple tube and Blender's linear armature deformation.

## 58. Animation level of detail

The [interactive study](../../../assets/animation_study/lod_preview.html) compares a 60 Hz fish tail with distance-based sampling. Move the depth slider and switch interpolation off to see the difference between holding a pose and blending between samples. The displayed error measures vertical tip displacement in pixels under a simple perspective projection.

The [model](../../../assets/animation_study/animation_lod.js) selects 60, 30, 15 or 5 Hz. A hysteresis band reduces repeated changes near a distance threshold. Each player caches sampled poses and can reuse a look-ahead sample. The study uses a known periodic clip. A live procedural pose may require prediction or an intentional delay to interpolate between known samples.

The test simulates 300 fish over 240 frames. With its fixed camera and horizontal culling rule, 207 fish remain visible. Full-rate playback for those fish required 49,680 clip samples. Distance-based interpolation required 17,578, with a mean vertical tip error of 0.317 pixels and a maximum of 3.207 pixels. Holding samples produced a mean error of 1.093 pixels and a maximum of 6.978 pixels. These are sample counts and projected errors, not measured engine frame times.

Run `node assets/animation_study/test_animation_lod.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_animation_lod.cjs) check cache reuse, rate selection, hysteresis and error. The [browser harness](../../../assets/animation_study/test_browser.cjs) also exercises the preview. Profile actual animation evaluation, skinning and rendering on target devices. Preserve authoritative gameplay events and elapsed clip time when visual updates are reduced. Recheck visibility and transition behavior with moving cameras and characters.

## 59. Practice assessment and skill review

Use the [practice assessment](../../../assets/animation_study/assessment.html) to review 32 questions across eight areas. Select an area for a shorter round or take the full set. Each answer includes an explanation. The results suggest a practical task and guide sections for each area. Retry missed questions after reviewing the material. Answers reset when the page closes.

For each practical task, save the source, a playback or frame sequence, and a short review. Use the following criteria to assess the result.

| Criterion | Evidence to review |
| --- | --- |
| Intent | A viewer can describe the action and its purpose from the shot. |
| Timing | Key beats and spacing support the intended weight or emphasis. |
| Mechanics | Contacts, arcs and changes in momentum are plausible for the style. |
| Craft | Silhouettes, deformation or drawing continuity hold at difficult poses. |
| Delivery | Playback works at the intended frame rate and in the destination when applicable. |

Record each criterion as unreviewed, needs revision or demonstrated. Note the frame that supports the rating. Revise the weakest criterion and review again. Revisit the questions later without reading the explanations first. A correct quiz answer alone cannot establish practical skill.

The [assessment bank](../../../assets/animation_study/assessment.js) and [scoring tests](../../../assets/animation_study/test_assessment.cjs) cover the question structure and results. Run `node assets/animation_study/test_assessment.cjs` from the workspace root. The browser harness also checks a completed round and a retry. This assessment samples the guide and does not certify mastery of animation.

## 60. Ensemble blocking and staging

When several characters move through a shot, plan their paths, timing and screen positions together. The [ensemble exercise](../../../assets/animation_study/ensemble_preview.html) shows six characters crossing from above and from the audience's viewpoint. Change the opposing group's delay, side paths and camera angle. Check both physical separation and whether the audience can read each action.

The [path model](../../../assets/animation_study/ensemble.js) eases each character between endpoints and optionally adds a lateral curve. It samples pairwise distances over time using a circular footprint with a diameter of 0.45 units. The direct crossing reaches zero separation. With the default delay and side paths, the minimum sampled separation is about 0.502 units. The sampling can miss a closer approach between samples.

For a shot, sketch the overhead paths, mark the main action and plan when secondary actions draw attention. Review the camera view at key overlaps. Adjust timing, spacing or camera position, then check the motion at playback speed. The preview uses a simple projected view and does not simulate bodies, collision response or a full camera lens.

Run `node assets/animation_study/test_ensemble.cjs` from the workspace root. The tests check endpoint placement and sampled separation for both arrangements. The browser harness checks the controls and collision readout.

## 61. Observing fish bones during Studio playback

The earlier source inspection left live clip binding unverified. In an already-running Play session of `NET FISHING GAME DEV.rbxl`, a read-only client inspection found playing tracks on sampled shadow models. One model's track time advanced across a loop. Over 30 `PreSimulation` samples, its mid and fin bone transforms varied, while the head remained at identity. The maximum sampled mid and fin angles were about 9.99° and 25.53° respectively.

A second pass sampled eight shadow models for 45 `PreSimulation` frames. Mid-bone angles reached roughly 8.81°–10.00° and fin angles 27.79°–29.39°. No sampled Animator reported evaluation throttling. The observed pivot yaw rates were zero, so this pass did not exercise turn offsets. The sampled tracks had a runtime-generated-looking identifier. The disk configuration still contains placeholder IDs and the helper has a Studio-only registration fallback. Published asset playback remains unverified.

The captured viewport was dark and did not show the fish clearly. The transform readings establish sampled bone movement, with visual quality and mesh deformation still requiring a clear view. No game scripts or instances were edited. The existing Play session was left running because it was already active when inspection began.

## 62. Retargeting across different rest axes

The [Blender comparison](../../../assets/blender/animation_study/retarget_basis_study.blend) contains a source chain and two longer target chains. The targets have a different rest direction and bone roll. `Direct copy` receives the source's local quaternions unchanged. `Converted` receives rotations expressed in each target bone's rest basis. Scrub frames 1–49 and compare their orientations.

For aligned armature coordinate systems, let `Rs` and `Rt` be the source and target bone rest orientations, and `q` the source local rotation. The source rotation expressed in armature space is `Rs · q · inverse(Rs)`. The target local rotation is `inverse(Rt) · Rs · q · inverse(Rs) · Rt`. Keep quaternion signs compatible between keys to avoid unwanted interpolation changes.

The [builder](../../../assets/blender/animation_study/retarget_basis_study.py) keys the converted rotations. The [verifier](../../../assets/blender/animation_study/verify_retarget_basis.py) loads the saved scene and compares each bone's pose rotation relative to its rest orientation over 49 frames. The maximum angular difference was approximately 0.00000049 radians for conversion and 0.758 radians for direct copying.

This example transfers rotation through a common armature space between corresponding two-bone chains. Different anatomical rest poses may need an additional alignment per joint. Different hierarchies, root translation, limb lengths and planted contacts require separate decisions. Inspect the target's end-effector paths and deformation after retargeting.

## 63. Preserving foot contact after retargeting

The [contact retarget study](../../../assets/blender/animation_study/retarget_contact_study.blend) compares a source leg, a longer leg with copied rotations and a longer leg with an IK target. All three hips follow the same translated path. The source foot stays at a fixed point. The copied rotations reproduce the source's local rotations closely, but the longer leg places the foot elsewhere.

The [builder](../../../assets/blender/animation_study/retarget_contact_study.py) samples the source's evaluated joint rotations. For the contact version, a two-bone IK constraint aims at the fixed foot point with stretching disabled. The rest knee is slightly bent to provide a bend direction. Check the pole and keep the target within reach when adapting this approach.

The [verifier](../../../assets/blender/animation_study/verify_retarget_contact.py) checked 49 frames. The maximum foot-position errors were about 0.000059 Blender units for the source, 0.391 for rotation transfer and 0.000188 for contact IK. The copied local rotations differed from the source by at most 0.00000035 radians.

For a production retarget, mark the planted interval, choose the contact point in the support surface's space and blend the correction into neighboring frames. If the target is unreachable, adjust the pelvis, step or timing. This study holds one point for the entire clip and does not check foot orientation, ground penetration or transitions into swing.

## 64. Heel strike, flat contact and toe-off

The [foot roll exercise](../../../assets/animation_study/foot_roll_preview.html) compares an ankle path with a foot that pivots around its contact point. During heel strike, the heel stays fixed as the toes lower. During toe-off, the toe stays fixed as the heel rises. A flat foot keeps both sole points on the surface.

The [model](../../../assets/animation_study/foot_roll.js) computes the ankle position by subtracting the rotated local contact point from its world anchor. In swing, it blends toward the next heel strike and adds lift. It checks the two sole points against the floor. The transition curves have zero endpoint velocity in this example.

Run `node assets/animation_study/test_foot_roll.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_foot_roll.cjs) check 2,001 samples for contact and floor clearance, plus continuity at phase boundaries and the loop seam. The browser harness checks the phase controls.

This is a planar rigid foot on level ground. A full gait also needs leg reach, body motion, toe articulation and surface orientation. For a moving platform, transform the contact anchor with the platform throughout the planted interval.

## 65. A complete fish leap shot

Watch the [three-second shot](../../../assets/blender/animation_study/fish_leap_0001-0072.mp4), then compare the [six-pose review sheet](../../../assets/blender/animation_study/fish_leap_review.png). The [Blender scene](../../../assets/blender/animation_study/fish_leap_study.blend) has markers for anticipation, takeoff, apex, contact and settle. Scrub frames 1–72 at 24 fps.

The body dips before rising, follows a parabolic path during the leap and slows below the surface after contact. Its pitch follows the flight direction. The tail has a delayed oscillation. Droplets and expanding rings begin at the landing. Compare the body and tail at the apex, then examine frames 47–60 for the contact cue.

The [builder](../../../assets/blender/animation_study/fish_leap_study.py) creates the scene. The [render script](../../../assets/blender/animation_study/render_fish_leap.py) exports H.264 video through Blender. The [review script](../../../assets/blender/animation_study/review_fish_leap.py) checks the takeoff, apex and contact heights and renders the six poses. The video contains 72 frames at 640 × 360.

This stylized shot uses a flat water surface and authored droplets. It has no fluid simulation or sound. For practice, change the anticipation duration or tail delay, render again and compare the perceived weight and rhythm.

## 66. Sound for the fish leap

Watch the [sound version](../../../assets/blender/animation_study/fish_leap_sound_0001-0072.mp4) alongside the silent shot. The [stereo WAV](../../../assets/blender/animation_study/fish_leap_foley.wav) contains a quiet water bed, an airy flight cue and a layered impact with short bubble sounds. The impact begins at frame 47, or 1.9167 seconds from the start of the 24 fps shot.

The [foley builder](../../../assets/blender/animation_study/fish_leap_foley.py) synthesizes the cues at 48 kHz and combines the WAV with the silent picture in Blender's sequencer. Run it in Blender 5.3 background mode with `--python assets/blender/animation_study/fish_leap_foley.py` after rendering the silent shot.

The [verifier](../../../assets/blender/animation_study/verify_fish_leap_foley.py) decoded the output audio and measured zero sample lag and 0.9983 correlation with the source WAV. It also compared the decoded apex frame with the source image, measuring a mean absolute pixel difference of 0.003 on the normalized scale. These checks establish sampled picture and sound alignment. Listen on the intended speakers to judge loudness and the character of the splash.

## 67. Quantizing animation rotations

Key reduction removes samples. Quantization reduces the precision of values that remain. The [rotation codec](../../../assets/animation_study/rotation_codec.js) stores the index of a quaternion's largest component in two bits, then quantizes the other three components. The omitted component is reconstructed from the unit-length constraint. The encoder chooses the equivalent quaternion sign that makes the omitted component positive.

At 12 bits per stored component, each rotation uses 38 bits before byte padding and metadata. The decoder normalizes reconstructed rotations. When blending decoded keys, use a sign-aware interpolation method. A quaternion and its negation represent the same orientation.

Run `node assets/animation_study/test_rotation_codec.cjs` for round-trip tests and `node assets/animation_study/codec_study.cjs` for the three-joint example. In the example, 180 frames of raw 32-bit quaternion components occupied 8,640 bytes. The 12-bit stream occupied 2,565 bytes. Its maximum sampled tip error was about 0.000686 units, compared with 0.01086 at 8 bits. The result depends on the motion and chain lengths.

The stream assumes the decoder already knows the sample count and bit width. Production formats also need timing, joint mapping and version metadata. Check errors at contacts and between keys, including long chains where small angular errors can move the end effector substantially. These measurements exclude translation, scale and engine-specific compression.

## 68. Blender NLA blending

Open the [NLA study](../../../assets/blender/animation_study/nla_blend_study.blend) and select a named control in the Outliner. Switch an editor to the Nonlinear Animation view to inspect its base and layer strips. Scrub frames 1–49. The three columns use Replace, Add and Combine. The upper row uses quaternion rotations and the lower row uses Euler rotations. The [frame 25 image](../../../assets/blender/animation_study/nla_blend_frame.png) shows the comparison.

The layer begins at frame 13, runs at 1.5 times its action duration and has an influence of 0.5. The [builder](../../../assets/blender/animation_study/nla_blend_study.py) keys the strip's influence explicitly. Enabling animated influence without keys left the evaluated influence at zero in an initial test.

At frame 25 the Euler X values were 0.6 radians for Replace and 0.8 for Add and Combine. For the quaternion example, Combine matched the base rotation composed with a half-strength layer to within 0.000001 radians. The normalized Add result differed from Combine by about 0.316 radians. Quaternion components on the Add property also had a non-unit length in this test. Inspect the evaluated orientation when choosing a blend mode.

The [verifier](../../../assets/blender/animation_study/verify_nla_blend.py) checks the saved scene, strip timing and sampled rotations. Run it in Blender background mode with the study file as input and `--python assets/blender/animation_study/verify_nla_blend.py`. Check for an active Action when a strip appears to have no effect. The active Action can contribute to the final pose.

## 69. Pose-driven corrective shape keys

The [corrective shape study](../../../assets/blender/animation_study/corrective_shape_study.blend) compares two bent tubes. The orange tube uses linear skinning alone. The green tube has a corrective shape key before the armature modifier. Scrub frames 1–49 and inspect frame 25 in the [comparison image](../../../assets/blender/animation_study/corrective_shape_frame.png).

The [builder](../../../assets/blender/animation_study/corrective_shape_study.py) expands the tube's transverse coordinates near the joint in rest space. A driver reads the lower bone's local Z rotation and changes the key value as the joint bends. The correction is designed for this tube and bend axis. In an anatomical rig, sculpt and inspect corrections across multiple poses and combinations.

The [verifier](../../../assets/blender/animation_study/verify_corrective_shape.py) measured the center ring's transverse radius across 49 frames. At the 120° bend, the uncorrected radius was 0.125 units and the corrected radius was 0.25, matching the rest radius. The maximum sampled corrected radius error was about 0.00000352 units. This measures one cross-section, not overall volume or intersection quality.

Run the verifier in Blender background mode with the study file as input and `--python assets/blender/animation_study/verify_corrective_shape.py`. For export, check whether the destination supports shape keys and drivers. A Blender driver may need to be baked or recreated in the destination runtime.

## 70. Two-dimensional cutout rigs

The [cutout exercise](../../../assets/animation_study/cutout_preview.html) uses a shoulder, elbow and wrist hierarchy. Scrub the wave and compare the pinned elbow with an offset pivot. The hand switches between fist and open drawings. The arm also changes its drawing order relative to the torso.

The [rig model](../../../assets/animation_study/cutout_rig.js) composes 2D transforms from parent to child. A child inherits its parent's position and rotation. Place pivots at the intended joint centers, overlap the artwork at seams and check the silhouette at extreme angles. Rotating around an offset pivot moves the attachment point as well.

Replacement drawings can handle a hand pose or a view change that a rigid part cannot show. Plan the swap at a readable beat and check the wrist registration. Change layer order when a limb moves in front of or behind the body. A large change in depth may need an additional drawing to avoid a visible pop.

Run `node assets/animation_study/test_cutout.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_cutout.cjs) check transform composition, attachment continuity and drawing selection across the cycle. The browser harness checks the controls. The exercise uses flat artwork and does not generate production puppet files.

## 71. Rigid-body impacts and rebound

The [physics setup](../../../assets/blender/animation_study/rigid_impact_setup.blend) drops two spheres onto a floor. The orange sphere has restitution 0.2 and the green sphere 0.8. The floor has restitution 1. The [baked study](../../../assets/blender/animation_study/rigid_impact_study.blend) records sampled positions for reliable scrubbing. Compare the first rebounds in the [frame 26 image](../../../assets/blender/animation_study/rigid_impact_frame.png).

For an ideal vertical drop with no drag, the rebound height above contact is `e² × h`, where `e` is the effective coefficient of restitution and `h` is the drop height above contact. The square comes from converting speed back into height under gravity. A bounce at half the impact speed rises to one quarter of the original height.

The [builder](../../../assets/blender/animation_study/rigid_impact_study.py) evaluates Blender's rigid-body simulation, samples the positions and keys them into a separate scene. The [verifier](../../../assets/blender/animation_study/verify_rigid_impact.py) found first rebound center heights of 0.339 and 1.453 units. The corresponding height-based estimates of effective restitution were 0.226 and 0.829. Frame sampling and solver contact handling affect these estimates.

Run the verifier in Blender background mode with the baked study as input and `--python assets/blender/animation_study/verify_rigid_impact.py`. For a thrown or rolling object, also inspect horizontal velocity, friction and angular momentum. The vertical drop isolates rebound and does not test sliding or spin.

## 72. Frame-rate conversion and temporal aliasing

The [frame-rate exercise](../../../assets/animation_study/frame_rates_preview.html) compares holding source frames, shortest-arc interpolation and interpolation using an unwrapped rotation. Change the source and output rates, wheel speed and spoke count. Mark one spoke to distinguish individual rotation from the repeated pattern.

The [sampling model](../../../assets/animation_study/frame_rates.js) maps output frame numbers to source frame indices and fractions using rational rates. At 24 to 30 fps, holding frames begins with source indices 0, 0, 1, 2, 3, 4. At 24 to 60 fps, alternating source frames occupy three and two output frames. Uneven holds can produce visible judder.

Identical spokes repeat several times per revolution. A wheel turning at 2 revolutions per second with 12 identical spokes produces a 24 Hz pattern. At 24 fps the pattern can appear stationary. At 30 fps its nearest aliased frequency is −6 Hz, equivalent to −0.5 revolutions per second for that pattern. A unique marker changes the visual evidence.

Shortest-arc interpolation can choose the wrong direction when the true rotation between samples exceeds 180°. Unwrapped angles retain the turn count when the source provides it. Image interpolation may estimate motion from pixels, with uncertainty around occlusion and newly visible areas. Check the intended delivery cadence and shutter exposure as well as the frame count.

Run `node assets/animation_study/test_frame_rates.cjs` from the workspace root. The [tests](../../../assets/animation_study/test_frame_rates.cjs) cover cadence, fractional rates, angular wrapping and the wheel example. The browser harness checks the preview controls.

## 73. Study path and evidence journal

Open the [learning path](../../../assets/animation_study/learning_path.html) for twelve modules covering this guide. Each module includes a practical task, a related exercise and three review checkpoints. Follow the sections in the order listed for that module.

Record the artifact, observation or measurement that supports each checkpoint. Mark it demonstrated only after doing the exercise. Use revise when the evidence reveals a problem, then repeat the exercise and record the change. The journal records self-assessment and does not independently verify skill.

The page attempts to save progress in browser storage. Export the journal as JSON for a portable backup and import it to restore progress. Some browsers restrict storage for local files, so keep an export when needed. No journal data is sent to a server.

Run `node assets/animation_study/test_learning_path.cjs` from the workspace root to check section coverage, journal validation and round trips.

## 74. Network prediction and animation cues

The [prediction preview](../../../assets/animation_study/prediction_preview.html) shows a fishing cast with a windup, release and recovery. Scrub the wall tick with the first cast rejected, then allow it. Increase the delay and try canceling during the windup. The client can show a pose before the server has accepted the action.

The [model](../../../assets/animation_study/cast_prediction.js) advances a fixed tick at a time. The server processes inputs after a simulated uplink delay. A snapshot returns after the downlink delay. On receipt, the client restores the authoritative state and replays inputs newer than the snapshot. With the same initial state, inputs and validation decisions, the simulation produces the same state.

Each cue has an action sequence and a name. A local ledger prevents replay from creating a second entry for the same cue. Pending visuals can be corrected when the server rejects an action. An irreversible sound can wait for confirmation and be played once per cue ID. The preview displays cue status and confirmed IDs, and does not play audio.

For Drift Isles, the server should validate cast ownership, cooldown, location and resources before accepting gameplay effects. Treat an animation marker as a visual timing hint. A client marker must never grant a catch or currency. A predicted release can be blended back to idle after rejection. Choose how to handle late confirmation, missed cues and cancellation for each effect.

The teaching model uses constant symmetric delay, complete snapshots and a shared tick timeline. Real transports need bounded history, sequence validation, packet ordering and loss handling, clock estimation and a policy for resynchronization. Remote players commonly use buffered interpolation. Roblox replication and animation ownership need separate testing in Studio and under network conditions.

Run `node assets/animation_study/test_cast_prediction.cjs` from the workspace root. The tests compare final client and server states across delays, rejection and cancellation, and check cue deduplication. The browser harness exercises the preview controls.

## 75. Kinetic typography and reading time

The [typography preview](../../../assets/animation_study/kinetic_type_preview.html) reveals a title by word or grapheme cluster. Change the stagger and total duration. Scrub the timeline to see when the final unit becomes fully visible and when the exit begins. Try reduced motion to keep the title stationary during its display time.

The [timing model](../../../assets/animation_study/kinetic_type.js) assigns each unit a delayed entrance and a shared exit. It limits the stagger to fit the available duration. The fully visible hold is the interval between the last entrance and the start of the exit. A 200 words per minute estimate provides a starting point for review. Actual reading time depends on language, audience and context.

Typography also depends on font metrics, line breaks, tracking and shaping. Separating graphemes into elements can disrupt ligatures and connected scripts. Review the actual font and language at the delivery size. Keep essential information available without motion and avoid rapid flashing.

For practice, make a short title for a fishing scene. Compare a word reveal with a stationary title. Ask a viewer to read it at normal speed and record whether they finish before the exit. Adjust the hold and check the layout at a narrower width.

Run `node assets/animation_study/test_kinetic_type.cjs` from the workspace root to check timing bounds, grapheme segmentation and reduced motion.

## 76. Swimming waves in three dimensions

Compare the [swimming loop](../../../assets/blender/animation_study/swim_wave_0001-0024.mp4), [frame](../../../assets/blender/animation_study/swim_wave_frame.png) and [Blender scene](../../../assets/blender/animation_study/swim_wave_study.blend). The three fish share a body shape so the changing wave profiles are easier to compare. The video plays at half the scene's default frame rate for inspection.

An eel-like profile allows substantial bending along the body. A carangiform profile concentrates more motion toward the rear. A thunniform profile keeps the anterior comparatively stiff and concentrates motion near the tail. Real species vary in anatomy, fin use and swimming speed.

The [builder](../../../assets/blender/animation_study/swim_wave_study.py) defines a traveling wave in the local tangent angle. Its phase moves from head toward tail. Integrating unit tangents keeps the sampled centerline segment lengths fixed. Twelve poses are interpolated over a 24-frame loop using shape keys. The head stays anchored for comparison. The scene does not simulate fluid forces or predict swimming speed.

For practice, scrub the loop and follow a point on the back toward the tail. Compare how much the front bends in each profile. Change the wave amplitude or phase in a copy of the builder, rebuild and inspect the transition across the loop. For a game fish, compare the result with the actual rig's bone axes and check the silhouette from the gameplay camera.

Run Blender 5.3 in background mode with the scene and `--python assets/blender/animation_study/verify_swim_wave.py`. The [verifier](../../../assets/blender/animation_study/verify_swim_wave.py) checks centerline length, evaluated mesh poses and loop closure. Maximum sampled vertex error against the analytic pose was 0.026 scene units. Use `render_swim_wave.py` with the scene to regenerate the video.

## 77. Exposure sheets and onion skinning

The [exposure sheet](../../../assets/animation_study/exposure_sheet.html) assigns eight fish drawings to film frames. A key establishes a major pose, a breakdown describes the path between keys, and an inbetween fills the remaining spacing. The sheet controls how long each drawing is held.

At 24 fps, eight drawings on ones take 8 frames, or one third of a second. On twos they take 16 frames, or two thirds of a second. On threes they take one second. On fours they take one and one third seconds. To preserve shot duration while changing exposure, revise the holds or add drawings.

Use adjacent drawing onion skins to compare different poses across a hold. Adjacent frame mode can show the same drawing on a held frame. The blue and orange outlines indicate earlier and later drawings. Change individual frame assignments or insert and delete frames to experiment with timing.

Export the sheet as CSV for frame and drawing assignments. Export animated SVG for a discrete drawing playback in a compatible viewer. The page holds edits in the current session, so export before closing it.

Enable drawing handles to reshape a pose. Drag a point or edit its local coordinates. Each change updates every exposure of that drawing. Export an editable project to preserve the drawings, frame assignments and frame rate. Import the project to continue editing later.

For practice, hold the highest pose longer and shorten the departure. Compare the result at playback speed, then check the spacing using the onion skins. Export both versions and compare the frame counts and timing.

Run `node assets/animation_study/test_exposure_sheet.cjs` from the workspace root to check holds, blank frames, neighbors and exports.

## 78. Facial blendshapes and corrective combinations

The [face preview](../../../assets/animation_study/face_blend_preview.html) compares independent landmark offsets with an authored correction for a jaw-and-smile combination. Try the neutral, smile, open jaw and combined presets. Adjust one side at a time to inspect asymmetry.

In a linear blend, each control adds its weighted displacement to the neutral shape. Multiple controls can be active at once, so their weights need not sum to one. The combined pose adds a correction scaled by the product of jaw and smile weights. It vanishes when either control is zero.

The [model](../../../assets/animation_study/face_blend.js) uses a stylized 2D face. Its left and right labels refer to the image. The correction is an artistic choice for this drawing. A production rig needs sculpted targets, consistent mesh topology and checks across intermediate combinations.

Facial action coding describes observable movements. A smile, blink or raised brow can appear in different emotional contexts. Review the face with the body pose and dialogue. For speech, check lip closure and teeth clearance across neighboring sounds.

For practice, pose a half-open jaw with a one-sided smile. Compare both versions, then inspect the full expression. Record which landmark changes and whether the correction improves the silhouette from the intended camera.

Run `node assets/animation_study/test_face_blend.cjs` from the workspace root. The tests check additive blending, symmetry, corrective behavior and sampled control combinations.

## 79. Speed ramps and event retiming

The [speed ramp preview](../../../assets/animation_study/time_remap_preview.html) maps a four-second cast to an output duration. Edit the relative speeds or select a preset. The graph shows source time against output time. A flat segment holds the source pose.

The [model](../../../assets/animation_study/time_remap.js) linearly interpolates speed between knots and integrates it over output time. The integral is normalized so the final output time reaches the end of the source. Actual speed also depends on the source and output durations. Scaling every knot by the same positive factor leaves the mapping unchanged.

The release occurs at source time 1.75 seconds and impact at 2.75 seconds. Invert the time mapping to locate these events in the output. During a hold, the inverse returns the earliest matching time. The first output frame is numbered one and starts at zero seconds.

For practice, slow the windup and speed the release. Compare the remapped cue times with the original times. Move sound onsets to the new event times. Review sustained sounds separately for pitch and duration changes. Reverse playback requires a different event policy and is outside this model.

Run `node assets/animation_study/test_time_remap.cjs` from the workspace root. The tests check monotonicity, inverse mapping, holds and frame numbering across sampled speed curves.

## 80. Production handoffs and source review

An animated shot crosses several kinds of work. The order and ownership vary by studio and medium. The following map draws on the [Walt Disney Animation Studios process overview](https://disneyanimation.com/process/), reviewed on 17 December 2026.

| Work | Decision or handoff |
| --- | --- |
| [Story](https://disneyanimation.com/process/story/) and [visual development](https://disneyanimation.com/process/visual-development/) | Establish the story beat, framing, design and visual language. Review thumbnails and the timed board sequence. |
| [Rigging](https://disneyanimation.com/process/rigging/) | Provide controls and deformation that support the required poses. Test difficult silhouettes before shot work. |
| [Layout](https://disneyanimation.com/process/layout/) | Stage characters, props and cameras in a shot. Check screen direction, composition and the cut. |
| [Animation](https://disneyanimation.com/process/animation/) | Develop the performance through timing, weight, anticipation and follow-through. Review the shot at playback speed. |
| [Technical animation](https://disneyanimation.com/process/technical-animation/) and [simulation](https://disneyanimation.com/process/simulation/) | Build or adjust secondary motion such as cloth and hair. Check the result against the approved character motion. |
| [Effects](https://disneyanimation.com/process/effects-animation/) and [lighting](https://disneyanimation.com/process/lighting/) | Develop environmental motion and the light treatment. Check that the focal action remains readable. |
| [Editorial and sound](https://disneyanimation.com/process/editorial--sound/) and [post production](https://disneyanimation.com/process/post-production/) | Refine pacing, sound, color and final delivery. Editorial can participate from the beginning. |

For a small game team, one person may own several of these tasks. A real-time asset also needs runtime checks for rig compatibility, performance and gameplay authority. A film render alone cannot establish those properties.

### Worked review of the fishing cast

Use the [cast edit with sound](../../../assets/blender/animation_study/cast_cinematic_sound.mp4) and the [sound anchor verifier](../../../assets/blender/animation_study/verify_cast_sound_timing.py). The scene check places release on frame 43 and contact on frame 67. At 24 fps, with frame 1 at time zero, these are 1.750 s and 2.750 s.

1. In a board pass, draw the windup, release and landing silhouettes. Mark the intended screen direction.
2. In layout, check that the net and wrist meet at release and that the landing is visible in the final view.
3. In animation, review the weight shift and the net trajectory at normal speed. Record the release and contact frames.
4. In effects and sound, place the splash and sound onsets against those anchors. If the shot is retimed, update the anchors and review the sound again.
5. In editorial, watch the cut with and without sound. Record any continuity problem and the revision that resolves it.

### Technical references

- The [Blender 5.3 keyframe introduction](https://docs.blender.org/manual/en/latest/animation/keyframes/introduction.html) explains property values, F-curves, interpolation and extrapolation. The [NLA introduction](https://docs.blender.org/manual/en/latest/editors/nla/introduction.html) describes actions, strips and track order.
- The [Blender shape-key introduction](https://docs.blender.org/manual/en/latest/animation/shape_keys/introduction.html) distinguishes relative offsets and absolute evaluation time. Check the reference key when diagnosing an unexpected blend.
- The [OpenToonz Xsheet guide](https://opentoonz.readthedocs.io/en/latest/working_in_xsheet.html) describes columns as layers and rows as frames. The exposure-sheet exercise here models one drawing layer.
- The [Roblox animation events guide](https://create.roblox.com/docs/animation/events.md) and [AnimationTrack reference](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack.md) describe marker detection. Use markers for presentation cues and validate gameplay on the server.

These references were opened during the review. The worked cast exercise and the suggested game handoffs are study applications of the source material.

## 81. Animation history and material traditions

Animation has developed across different places, materials and exhibition settings. A technique carries visual possibilities and production constraints. Techniques can coexist and be combined in a single shot.

### Archive examples

- [Japanese Animated Film Classics](https://animation.filmarchives.jp/en/) presents early Japanese animation from the National Film Center collection. Its [technique index](https://animation.filmarchives.jp/en/categories/techniques) distinguishes cutout, patterned paper cutout, silhouette, cel and puppet stop motion.
- The archive’s [Noburo Ofuji collection](https://animation.filmarchives.jp/en/oofuji.html) describes his work with patterned paper called chiyogami, followed by silhouette and colored cellophane animation. Material and light can become part of the design.
- The archive’s [film FAQ](https://animation.filmarchives.jp/en/aboutworks.html) explains that the earliest release attribution has changed with research. It identifies *The Dull Sword* from June 1917 as the oldest film viewable there at the time of its July 2017 account. Surviving footage and first release are separate questions.
- The National Film Board of Canada describes Norman McLaren’s [*Neighbours*](https://www.nfb.ca/film/neighbours_voisins/) as using frame-by-frame animation principles with live actors. This approach is commonly called pixilation. Pose changes between exposures can create movement that ordinary continuous filming would not capture.
- The NFB describes Evelyn Lambart and Norman McLaren’s [*Begone Dull Care*](https://www.nfb.ca/film/begone_dull_care/) as painted directly on film. Color and shape can change rhythmically without depicting a character.

These examples come from the archives’ descriptions. They cover particular collections and do not establish a complete history of animation worldwide.

### Compare the methods

| Method | What changes between frames | Review concern |
| --- | --- | --- |
| Drawn animation | New drawings or revised contours | Registration, volume and spacing |
| Cutout | Positions or angles of separate pieces | Pivot alignment and layer order |
| Puppet stop motion | Physical puppet and set positions | Stability, lighting and accidental movement |
| Pixilation | Poses of a live performer or object | Registration and safe physical movement |
| Direct on film | Marks on the film surface | Frame rhythm, texture and exposure |
| Digital animation | Drawings, rig controls, geometry or generated values | Interpolation, rig limits and render consistency |

The same method can support naturalistic, graphic or abstract motion. The choice of timing, silhouette and framing shapes the result. Digital tools can also imitate or combine material techniques.

### Practice

Plan a two-second wave in three forms. Draw separate poses, plan a hinged cutout and sketch a sequence of abstract shapes. Give each version the same beat times. Record which changes in shape are easy to make and which require a new drawing or a different setup.

For an archive comparison, inspect the available film or stills and note the source, viewing conditions and visible evidence. Separate observations from guesses about how a shot was made. Review one moment of motion frame by frame and then at normal speed.

The archive pages and NFB film descriptions were checked on 17 December 2026. Playback availability may vary by region.

## 82. Observing fish animation in Studio

A Play Solo observation on 17 December 2026 found animated fish shadows and a fish hero under `Workspace.FishShadows`. Six sampled `Spine_Mid` bones changed local transforms during eight samples spaced about 0.1 seconds apart. Their maximum observed angular changes between samples ranged from 0.074 to 0.096 radians.

Six sampled Animators each reported one playing track at weight 1.00. Track speeds ranged from 0.54 to 0.91. Each Animator reported `EvaluationThrottled = false` when inspected after sampling. This observation shows changing local bone transforms during that session.

The viewport capture showed the spawn area, with the sampled fish outside the visible view. The check did not establish visual smoothness, contact quality, the source of each transform change or behavior under throttled evaluation. The console reported memory-only Studio persistence. Play mode was stopped and the place was not saved.

### Repeat the observation

1. Start Play Solo and find a visible fish near the camera. Record its rig and active track.
2. Sample local bone transforms over several frames. Record the time interval, track speed and weight. Inspect the Animator’s evaluation state at the same time.
3. Compare the visible silhouette with the measurements. Check a turn, a transition to flop and a return to swimming separately.
4. For suspected accumulation, compare a fresh base pose with the resulting transform across frames where evaluation is throttled or no track is active. Record the conditions and the actual values.
5. Stop Play Solo after the check. Keep the place unsaved unless a save is explicitly requested.

The [fish visual helper](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau) can register a Studio fallback sequence when its configured animation ID is invalid. Inspect the loaded track and source path before drawing conclusions about published assets.

### Capture follow-up on 18 December 2026

Focused Play Solo captures showed a dark 3D viewport with the HUD still visible. The baseline capture was also dark before the isolated preview was added. A client inspection reported a custom camera at the character and found no visible, nearly full-viewport PlayerGui object with an opaque background. The cause remains undetermined.

Six frames from the last recording were decoded locally and inspected. They showed the same dark view. A control video with visible fish produced distinct frames using the same review tool. This rules out a uniformly dark result from that extraction procedure for the control.

The temporary preview was removed, Play Solo was stopped and the place was left unsaved. Visible fish smoothness remains unverified. Repeat the visual check when the Studio viewport renders the world normally.

The [local contact-sheet tool](../../../assets/blender/animation_study/review_capture_frames.py) accepts a video path and output PNG path after `--` in Blender background mode. It samples six positions across the clip. Use denser playback review for a smoothness judgment.

## 83. Alpha and linear-light compositing

The [compositing preview](../../../assets/animation_study/alpha_composite_preview.html) filters a small splash texture in three ways. Change the transparent texel color, background and opacity. Inspect the same pixel in each panel.

Straight RGBA stores color and opacity separately. Premultiplied RGBA stores each color channel multiplied by alpha. For source-over, the premultiplied output color is `Cs + (1 − As) × Cb` and output alpha is `As + (1 − As) × Ab`. The source and background must use the same working color space.

Filtering straight RGB independently from alpha can pull hidden colors into an edge. Premultiplying before filtering prevents fully transparent texels from contributing color. For a linear-light result, decode sRGB RGB values before premultiplication, filtering and compositing. Encode the final RGB for display. Alpha remains a coverage or opacity value.

For example, half-opacity white over black gives 0.5 in linear light. Encoding that value to sRGB gives approximately 0.735. Blending the encoded values directly gives 0.5, which appears darker on an sRGB display.

The [model](../../../assets/animation_study/alpha_composite.js) uses bilinear filtering and source-over on an opaque background. It illustrates standard sRGB transfer functions within the 0–1 range. Production color pipelines may include HDR values, different primaries, display transforms and artistic blend modes.

### Delivery checks

1. Identify the image’s color space and whether its RGB is associated with alpha.
2. Confirm how the compositor interprets the input. Avoid premultiplying twice. When converting associated color through a nonlinear transform, unassociate safely where alpha is nonzero, transform the color, then reassociate in the destination space.
3. Test edges over both light and dark backgrounds. Inspect the moving sequence for fringes and inconsistent exposure.
4. Check the delivered file in the destination application. The [OpenEXR technical introduction](https://openexr.com/en/latest/TechnicalIntroduction.html) describes its convention of premultiplied color. Verify the actual file and application settings.

For practice, set the hidden texel color to magenta. Compare the straight and premultiplied panels at the splash edge. Then set a bright background and compare encoded and linear blending.

The source-over equations are described in [W3C Compositing and Blending Level 1](https://www.w3.org/TR/compositing-1/). The sRGB transfer functions are documented in [CSS Color Level 4](https://www.w3.org/TR/css-color-4/). These references were opened on 18 December 2026.

Run `node assets/animation_study/test_alpha_composite.cjs` from the workspace root to check transfer functions, filtering and source-over behavior.

## 84. Schooling and crowd motion

The [schooling preview](../../../assets/animation_study/schooling_preview.html) combines local steering with a repeating tail motion. Toggle separation, alignment and cohesion independently. Drag the obstacle and watch how the group responds.

Craig Reynolds’s [boids overview](https://www.red3d.com/cwr/boids/) describes separation from nearby agents, alignment with their velocities and cohesion toward their positions. His [steering behaviors paper](https://www.red3d.com/cwr/steer/) distinguishes steering from locomotion and higher-level goals. The references were checked on 18 December 2026.

The [study model](../../../assets/animation_study/schooling.js) updates each fish from the same previous state at a fixed step. It limits acceleration and speed. Fish use a wrapped world, so neighbors across an edge can still interact. The obstacle adds repulsion and does not enforce a hard collision boundary.

The spatial grid searches nearby cells and then checks actual distances. Compare its candidate count with all-pairs search. A dense cluster can still require many comparisons. The polarization readout measures the length of the mean unit heading, from zero for cancellation to one for fully aligned headings. It does not measure spacing or collision safety.

For practice, reset the same seed and disable one behavior at a time. Compare group shape, heading and spacing. Then move the obstacle through the group. For production crowds, also review individual gait or swim phase, navigation goals, collision handling, camera readability and update cost.

Run `node assets/animation_study/test_schooling.cjs` from the workspace root. The test compares grid and all-pairs results across 180 ticks and checks wrapping and speed limits. The browser harness exercises the preview controls.

## 85. Working with recorded motion capture

The [walk preview](../../../assets/animation_study/cmu_walk_preview.html) displays a recorded walk alongside a filtered version. Choose a view, scrub frames and adjust the filter radius. Turn off Follow root to see travel through world space. Foot trails use the current view and, when enabled, the current root position as their reference.

The [CMU Graphics Lab Motion Capture Database](https://mocap.cs.cmu.edu/) makes its data free for use. The [subject 07 index](https://mocap.cs.cmu.edu/search.php?subjectnumber=7) identifies trial 01 as a walk at 120 Hz. The original [ASF skeleton](https://mocap.cs.cmu.edu/subjects/07/07.asf) and [AMC motion](https://mocap.cs.cmu.edu/subjects/07/07_01.amc) are stored in `assets/animation_study/cmu_07/`. The source references were checked on 18 December 2026. Review the database’s usage information before distributing material.

### Read the data

ASF describes the hierarchy, bone directions, lengths, joint axes and degrees of freedom. AMC supplies the changing channel values. This trial has 316 samples, with 315 intervals spanning 2.625 seconds at 120 Hz. The reader supports this file’s root and joint conventions. Other ASF variants can require different handling.

Forward kinematics combines each joint’s rotation with its parent’s rotation. The reader converts joint angles through the joint’s axis basis before applying the parent transform. A bone’s endpoint is its start plus its rotated direction multiplied by its length. The preview uses the source coordinate units and does not establish a scale in meters.

The [reader](../../../assets/animation_study/asf_motion.js) uses Euler angles in degrees and the source’s XYZ axis convention. The [builder](../../../assets/animation_study/build_cmu_walk.cjs) generates the browser data from the original files. Run `node assets/animation_study/build_cmu_walk.cjs` after changing the source files. The generated data lets the preview run locally without a server.

### Examine the filter

The filter unwraps angular channels across the degree boundary and averages neighboring samples. A radius of four uses up to nine samples. At clip boundaries the window is shorter. Centered filtering uses future samples and is suitable for this offline exercise. A live filter needs a different timing choice.

At radius four, the maximum difference between the recorded and filtered left or right foot endpoint is approximately 0.407 source units across this trial. This compares endpoints at corresponding samples. It does not establish which samples have planted feet or whether either version is free of sliding. Filtering Euler channels independently can also alter poses in ways that a rotation-aware method would avoid.

### Practice

1. Set the radius to zero and compare both views. Increase it gradually and observe the feet during apparent contact.
2. Use the side view to identify a likely stance interval. Turn off Follow root and inspect the foot trail in world space. Record the frames and your evidence.
3. Compare the filtered and recorded endpoints through that interval. Check the pelvis and knee as well as the foot. A smaller visual jitter can come with changed contact.
4. For a Blender exercise, import or retarget the source using a compatible importer. Preserve the original action, match coordinate axes and scale, and inspect a contact interval on the target rig. Verify the export in the destination application.

Run `node assets/animation_study/test_asf_motion.cjs` from the workspace root. It checks source hashes, hierarchy, rotation matrices, bone lengths, angular wrapping and the reported endpoint difference.

## 86. Recorded motion in Blender

Open [the Blender walk study](../../../assets/blender/animation_study/cmu_walk_study.blend). The two armatures contain the recorded walk and the radius-four filtered walk. Scrub frames 1–316 and compare the feet near the ground. The scene runs at 120 fps to preserve the source sample spacing. The armatures are offset horizontally for viewing.

### Coordinate conversion

The study maps the source’s Y-up coordinates into Blender’s Z-up coordinates. A display scale of 0.05 is used for both rigs. This scale has no claimed physical calibration. Each Blender bone has a rest orientation along its local Y axis.

For a joint with rest orientation `B`, source global rotation `R` and parent global rotation `P`, all expressed in Blender coordinates, the pose rotation is `B⁻¹ P⁻¹ R B`. This converts the desired rotation into the bone’s local basis. Root translation is also converted into its local basis. Quaternion signs are made continuous before keyframing. Linear interpolation is used between source samples.

The [reference builder](../../../assets/blender/animation_study/build_cmu_reference.cjs) exports the study reader’s global rotations. The [Blender builder](../../../assets/blender/animation_study/cmu_walk_study.py) creates the armatures and actions. This is a coordinate conversion onto a matching skeleton. A different character can also require proportion adjustments, joint mapping and contact correction.

### Inspect and verify

1. Select the recorded armature and enter Pose Mode. Inspect a thigh and foot in the Dope Sheet or Graph Editor. Compare the filtered armature at the same frame.
2. Switch to a side view and inspect a likely stance interval. Compare the foot against the grid while scrubbing. Check the pelvis and knee when a foot moves unexpectedly.
3. Change playback speed or frame rate only with the intended duration in mind. Keeping the same frame numbers at 24 fps would lengthen this clip by a factor of five. Resample at the intended times when preparing a 24 fps version.
4. Keep the source action when experimenting with contact correction. Compare the corrected foot and pelvis trajectories with the recorded action.

To rebuild from the workspace root, run `node assets/blender/animation_study/build_cmu_reference.cjs`, then run Blender in background mode with `--factory-startup --python-exit-code 1 --python assets/blender/animation_study/cmu_walk_study.py`. The builder writes the study file in the same folder. To verify the saved file, open it in background mode with `--factory-startup` and run `--python-exit-code 1 --python assets/blender/animation_study/verify_cmu_walk.py`.

Blender 5.3.1 verification on 18 December 2026 checked both actions at all 316 frames. The largest measured head or tail difference from the study reader’s reconstruction was approximately 0.00000054 Blender units. This checks the conversion and saved animation against that reader. It does not independently establish capture accuracy or foot contact.

## 87. Baked liquid animation in Blender

The [liquid dam study](../../../assets/blender/animation_study/liquid_dam_study/liquid_dam_study.blend) contains a 36-frame Mantaflow liquid bake. A block of water collapses into a closed domain. Scrub frames 1–36 to see the wave move and reflect from the boundary. The [frame 1](../../../assets/blender/animation_study/liquid_dam_study/review_01.png), [frame 12](../../../assets/blender/animation_study/liquid_dam_study/review_12.png), [frame 22](../../../assets/blender/animation_study/liquid_dam_study/review_22.png) and [frame 36](../../../assets/blender/animation_study/liquid_dam_study/review_36.png) renders show the cached surface.

### Simulation and surface

The liquid domain defines the simulation bounds. The geometry flow supplies the initial volume. Mantaflow’s liquid solver uses particles and a velocity grid to advance the flow. The surface mesh is generated from the liquid data. A Geometry Nodes modifier smooths shading after the simulation modifier. It leaves the mesh positions unchanged.

The domain resolution is 40 along its longest dimension. This low resolution makes the bake quick enough for study. Thin sheets and small droplets are sensitive to resolution, particle settings and meshing. Closed boundaries reflect the wave. The floor and material provide a visual reference. The domain itself supplies the boundary for this example.

### Cache and playback

Keep the `cache` folder beside the blend file. The modular bake stores simulation data and surface meshes separately. The file uses the relative cache path `//cache`. If the file is moved, move the cache with it and verify playback at several frames.

The initial flow object is hidden in the viewport after baking. Unhide it before rebaking. Free the existing mesh and data caches in Blender before changing simulation settings. For a separate experiment, rebuild into a new empty directory so the original bake remains available.

### Practice

1. Scrub the first, middle and last frames. Identify the leading wave and the reflected sheet. Inspect the domain and flow settings.
2. Build a second study at a higher resolution in a new output directory. Compare the same times and record bake duration, cache size and visible changes. More resolution increases memory and disk cost.
3. Compare the smooth shading modifier with its viewport visibility disabled. The silhouette should remain the same. Inspect the surface from the side to see the difference.
4. For a fishing splash, plan the impact time, camera distance and silhouette first. Compare this simulation with the [stylized splash exercise](../../../assets/animation_study/splash_preview.html). Choose a method based on the shot and runtime constraints.

The [builder](../../../assets/blender/animation_study/build_liquid_dam_study.py) accepts `-- --output <new-directory> --resolution 64` after Blender’s script arguments. It refuses to overwrite an existing bake. The [verifier](../../../assets/blender/animation_study/verify_liquid_dam_study.py) opens the saved file and checks the baked data and evaluated meshes at all 36 frames. The [render script](../../../assets/blender/animation_study/render_liquid_dam_study.py) generates the four review images.

Blender 5.3.1 completed both data and mesh bakes on 18 December 2026. The reopened file passed the cache and mesh checks. These checks establish playback and changing geometry. They do not establish physical accuracy or conservation of liquid volume.

### Resolution comparison

The [resolution-56 study](../../../assets/blender/animation_study/liquid_dam_study_56/liquid_dam_study.blend) uses the same setup with a finer grid. Compare [frame 22 at resolution 40](../../../assets/blender/animation_study/liquid_dam_study/review_22.png) with [frame 22 at resolution 56](../../../assets/blender/animation_study/liquid_dam_study_56/review_22.png). The finer bake shows more variation along the reflected sheet.

| Measurement | Resolution 40 | Resolution 56 |
| --- | ---: | ---: |
| Data bake | 3.14 s | 9.09 s |
| Mesh bake | 2.29 s | 4.21 s |
| Cache bytes | 30,261,777 | 73,129,105 |
| Surface vertices at frame 22 | 11,838 | 24,228 |

These are single-run timings on this machine. The vertex counts describe the generated surface. They do not measure liquid mass or establish that the finer result is physically accurate. Each blend requires its own adjacent cache folder.

## 88. Applied animation diagnostic

The [applied diagnostic](../../../assets/animation_study/diagnostic.html) contains 36 questions across 12 study areas. Choose one area for a short round or work through all areas. Numeric questions specify the expected unit. The page explains each answer and lists related guide sections.

For example, a clip keyed at frames 1 and 25 at 24 fps spans 24 intervals. Its elapsed time is one second. A sequence displaying 24 frames also lasts one second at 24 fps, with its last sample one interval before the end of the displayed sequence. Keep sample span and display duration distinct when setting up a loop.

For a second example, a 180° shutter at 24 fps exposes for half a frame interval. The exposure time is 1/48 second. A moving object travels farther during a longer exposure at the same speed, which affects its blur.

After a round, review missed sections and retry the missed questions. Export the results as JSON if you want to keep them. The diagnostic does not save the session automatically. Use the [evidence journal](../../../assets/animation_study/learning_path.html) to record a practical exercise and its review.

Run `node assets/animation_study/test_diagnostic.cjs` from the workspace root to check the question bank, grading and guide references. The browser harness also exercises a round and retry.

## 89. Fishing line, tension and contact

The [rope preview](../../../assets/animation_study/rope_preview.html) compares a reference solver with a configurable one. Both ropes use the same length, moving anchors, gravity, wind and buoy. Change substeps and iterations to see how convergence affects stretch. Turn off buoy collision to examine the changed path.

### Distance constraints

The [solver](../../../assets/animation_study/rope.js) represents the line as particles connected by distance constraints. The two endpoints follow prescribed paths. Interior particles respond to gravity and wind. Each substep predicts positions, then iteratively corrects segment lengths and projects particles outside the buoy and above the floor.

The extended position-based dynamics method uses compliance to allow some stretch. Here each segment has compliance equal to its rest length divided by axial rigidity. The solver scales compliance by the inverse square of the substep duration. The displayed tension estimate uses the tensile part of the accumulated constraint multiplier divided by the substep duration squared.

The estimate depends on solver convergence. The model omits bending and friction. Collision checks cover particles, so a segment can still cross the buoy between particles. A line with endpoints farther apart than its rest length must stretch or violate another constraint.

### Compare and inspect

With the default physical settings, the reference uses four substeps and 12 iterations. Its peak segment stretch over the six-second study was about 1.21%. One substep and two iterations reached about 35.68%. These values include the initial settling period.

The [Blender study](../../../assets/blender/animation_study/rope_study.blend) contains both sampled rope animations. Scrub frames 1–181 at 30 fps. The source solver runs at 60 samples per second before the Blender builder takes every second sample. The mesh uses animated shape keys with linear interpolation between samples.

For practice, find a frame where the rope touches the buoy. Compare the line’s shape and stretch with the low-iteration result. Increase iterations while keeping the physical settings fixed. Then change axial rigidity and compare the result again. Check the moving endpoint and inspect whether the rope crosses the buoy between sampled points.

Run `node assets/animation_study/test_rope.cjs` from the workspace root to check determinism, anchors, particle collisions and stretch. The [Blender verifier](../../../assets/blender/animation_study/verify_rope_study.py) checks the saved mesh centers against all 181 samples of each rope. The largest measured center error was about 0.00000072 Blender units.

The [cache builder](../../../assets/blender/animation_study/build_rope_cache.cjs) generates the Blender input. The [Blender builder](../../../assets/blender/animation_study/rope_study.py) writes a new study file and refuses to overwrite an existing one. Keep the original file if you want to compare revisions.

## 90. Directional blend spaces and gait phase

The [directional blend preview](../../../assets/animation_study/blend_space_preview.html) combines idle, forward walk, forward run, backward and sideways clips. Drag in the velocity plot or adjust the sliders. The two figures compare aligned gait phases with independent clip clocks.

### Blend weights

The [model](../../../assets/animation_study/blend_space.js) divides the velocity space into triangles. Within a triangle, barycentric weights sum to one and reconstruct the requested velocity. Outside the clip hull, the model projects the request onto the nearest hull edge. The displayed evaluated velocity shows the projection.

The model blends local hip and knee rotations with normalized, hemisphere-aligned quaternions. The resulting leg is evaluated through forward kinematics. Blended rotations preserve segment length. They can still move a foot during an intended contact.

### Phase and stride

The aligned clips share a cycle phase. Their left-foot contact begins at phase zero and the right foot begins half a cycle later. The independent clips use their own periods and offsets. The stance disagreement readout measures the mean of `c × (1 − c)` across the feet, where `c` is the sum of weights for clips that mark that foot as planted. Zero means the contributing clips agree on contact status.

Retiming changes the speed at which a foot travels backward relative to the root. Match stride to shared rate scales each clip’s stride by one divided by the product of its native period and the shared frequency. The model also offers phase preservation when velocity changes. Preserving phase avoids resetting the cycle, while changing weights can still change the pose.

For velocity `(0.4, 1.0)` m/s, the mean world-space foot speed during samples with stance confidence above 0.999 was about 0.180 m/s without stride matching and 0.079 m/s with it. The test samples five seconds at 120 Hz. Residual motion remains because rotation blending and differing contact durations do not enforce a world-space foot lock.

### Practice

1. Select pure forward walk and scrub through a stance. Inspect the foot speed and then move into the triangle between walk and run.
2. Compare the aligned and independent contact readouts. Change direction toward a strafe and inspect the weights.
3. Toggle stride matching at a blended velocity. Compare foot speeds during high-confidence stance. Check the pose for reach and ground penetration.
4. Change velocity while paused with phase preservation enabled and disabled. For production motion, also consider acceleration, contact correction and transitions between different gait types.

Run `node assets/animation_study/test_blend_space.cjs` from the workspace root to check weight reconstruction, joint lengths, phase and selected contact measurements. The browser harness exercises the controls.

## 91. Contact locking after directional blending

The [contact preview](../../../assets/animation_study/blend_contact_preview.html) compares the blended gait with a two-bone IK correction. Enable the moving deck and switch the lock space between Support and World. The views follow the root in deck coordinates.

### Lock and release

The [contact solver](../../../assets/animation_study/blend_contact.js) captures an ankle anchor when weighted stance confidence reaches 0.8. It releases the lock when confidence falls to 0.55. The separate thresholds reduce repeated switching near a boundary. The correction weight ramps over the selected blend time using a smooth curve.

For a support-space lock, the solver stores the anchor in the deck’s coordinates. Each update transforms it back into world space. A world-space lock keeps the original world point and can slide relative to a moving deck.

The IK solve preserves the two leg lengths and uses the blended knee as a bend hint. If the target exceeds reach, the solver clamps the endpoint and reports the residual. A production system may need to adjust the pelvis, step timing or contact target. This exercise locks the ankle position and leaves foot orientation and toe roll unspecified.

### Review the measurements

At velocity `(0.4, 1.0)` m/s on the moving deck, the test found 679 consecutive fully weighted and reachable support-lock sample pairs. The mean corrected speed relative to the deck was below `0.000001 m/s`. The world-lock version had 648 qualifying pairs and averaged about 0.696 m/s. It also had 31 fully weighted samples with unreachable targets.

The raw pose averaged about 0.708 m/s over the support-lock sample pairs. These pairs follow the lock state and can include late contact or early release behavior. The measurement does not establish whether the foot looks natural throughout the transition.

For practice, scrub across a lock and release. Shorten and lengthen the blend time while watching the ankle and knee. Try a faster velocity and inspect unreachable targets. Compare the same pose on a stationary deck and a moving one. Check the transition silhouette and the foot’s orientation before using the result in a shot.

Run `node assets/animation_study/test_blend_contact.cjs` from the workspace root. The checks cover coordinate conversion, reach, lock hysteresis, leg lengths and support-relative speed.

## 92. Heel and toe pivots on a moving support

The [sole contact preview](../../../assets/animation_study/sole_contact_preview.html) compares an ankle-only lock with a heel-and-toe pivot lock. Both use the same blended gait and pitch curve. Scrub a heel strike, flat contact, toe-off and swing. Switch between deck and world views to inspect the moving support.

### Pivot geometry

The [model](../../../assets/animation_study/sole_contact.js) defines heel and toe points in ankle-local coordinates. At contact entry it captures a flat ankle location in deck coordinates. The heel and toe anchors follow from that location.

For a selected sole point, the pivot solution sets the ankle to the anchor minus the rotated local sole offset. The foot can then rotate around the planted point. During flat contact both sole points lie on the deck. During toe-off the heel rises as the toe remains anchored.

The ankle-only comparison holds the flat ankle location as the foot rotates. This moves the sole points and can push one below the deck. The pivot version also checks heel and toe clearance. Both versions solve the two leg segments toward their ankle targets and blend correction influence at contact entry and release.

### Inspect the result

For velocity `(0.4, 1.0)` m/s, the test found a mean pivot error of about 2.07 cm with ankle-only locking. The pivot solution’s mean error was below `0.000001` m over fully weighted, reachable stance samples. The ankle-only sole reached about 9.06 cm below the deck in those samples.

These measurements use a rigid foot with two sole points and a prescribed pitch curve. The deck translates and yaws. The model does not articulate the toes, solve foot yaw or test the entire sole surface. Unreachable targets and partially blended locks can still produce contact error.

For practice, step through toe-off with the moving deck enabled. Compare the lowest sole height and pivot error in both panels. Change the direction of travel and inspect the side projection alongside the 3D error readout. For a production rig, check the shoe mesh, ankle range and toe articulation.

Run `node assets/animation_study/test_sole_contact.cjs` from the workspace root to check pitch continuity, leg lengths, clearance and pivot error. The browser harness exercises the view and timeline controls.

## 93. Acting choices in a net handoff

The [acting preview](../../../assets/animation_study/acting_choices_preview.html) compares an eager offer with a reluctant one. Both performers hand the net to the receiver at two seconds. The receiver, stage and transfer point remain the same.

### Plan the performance

| Beat | Eager offer | Reluctant offer |
| --- | --- | --- |
| Notice | Eyes turn toward the receiver and the torso starts forward | Gaze drops away and the torso draws back |
| Decide | The hand advances with the body | The body hesitates before committing |
| Transfer | The arm reaches the shared grip point | The arm reaches the same point after a quicker advance |
| Recover | The body remains forward briefly | The head and torso withdraw sooner |

The [pose model](../../../assets/animation_study/acting_choices.js) uses authored poses with smooth, shape-preserving interpolation. The legs keep fixed foot targets. A two-link arm solve keeps the hand on its planned path. The net stops at the transfer point as the receiver takes it.

### Review the shot

Watch the [rendered comparison](../../../assets/blender/animation_study/acting_choices_playback0001-0085.mp4), then open the [editable Blender study](../../../assets/blender/animation_study/acting_choices_study.blend) and scrub frames 1–85 at 24 fps. Frame 49 is the transfer. The [frame 14](../../../assets/blender/animation_study/acting_review_14.png), [frame 32](../../../assets/blender/animation_study/acting_review_32.png) and [frame 49](../../../assets/blender/animation_study/acting_review_49.png) renders show selected beats.

In the browser, toggle the gaze arrows and key-pose ghosts. Watch at normal speed, then scrub the decision and transfer. Notice which information remains readable from posture alone. The intended emotions are author choices. A viewer review can test how clearly they read.

For practice, write a third intention for the same handoff. Draw its anticipation, decision and recovery poses. Keep the transfer time fixed, then vary the timing in a second pass. Ask a viewer to describe the action before sharing the intended emotion.

The [Blender builder](../../../assets/blender/animation_study/acting_choices_study.py) uses data from the [cache builder](../../../assets/blender/animation_study/build_acting_cache.cjs). The [saved-file verifier](../../../assets/blender/animation_study/verify_acting_choices.py) checked head, hand and net positions at all 85 frames of both performances. The [model tests](../../../assets/animation_study/test_acting_choices.cjs) also check limb lengths and transfer continuity.

The [playback renderer](../../../assets/blender/animation_study/render_acting_playback.py) exports H.264. The resulting video was checked in Blender and reported 85 frames at 24 fps, at 1000 × 420 pixels.

## 94. Editing animation curves and tangents

The [curve editor](../../../assets/animation_study/curve_editor_preview.html) lets you drag keys and Bézier handles. Compare the edited curve with the grey clamped reference. Switch between Bézier, linear and constant interpolation. Scrub the marker to compare height and velocity.

### Read the curve

The horizontal axis is time and the vertical axis is the animated value. A curve’s slope in value per second is its velocity. A horizontal tangent gives zero instantaneous velocity when the time derivative is nonzero. A linear segment has constant velocity. Constant interpolation holds a value until the next key.

A cubic Bézier segment uses two keys and two handles. The model solves for the curve parameter at the requested time, then evaluates the value. Its velocity is the value derivative divided by the time derivative. The editor keeps handle times ordered within each segment.

The overshoot preset reaches approximately 1.552 m between keys at 1.25 m. The clamped preset holds the plateau at 1.25 m. The readout finds extrema from the Bézier derivative. A steep handle can create an unintended peak even when the keys share the same value.

### Blender practice

Open the [curve comparison scene](../../../assets/blender/animation_study/curve_editor_study.blend). Select a marker and switch an area to the Graph Editor. Inspect its location Z curve. Compare the free handles, clamped shape, linear and constant examples. The [review render](../../../assets/blender/animation_study/curve_editor_review.png) shows the markers at frame 21.

1. Select the free-handle curve and inspect the plateau between the middle keys.
2. Adjust a handle’s height. Watch the peak and compare the resulting speed before and after the plateau.
3. Try Blender’s Auto Clamped handle type. Inspect the result after moving a key. The study’s clamped shape uses explicitly calculated handles.
4. Scrub the full action and review the intended motion at playback speed. Check contacts and constraints after changing the curve.

The [saved-file verifier](../../../assets/blender/animation_study/verify_curve_editor.py) compared all four F-curves with 433 reference times per curve. Constant-interpolation samples exactly on a discontinuity are excluded because of frame rounding. The largest measured difference was below `0.000001` m.

Run `node assets/animation_study/test_curve_editor.cjs` from the workspace root to check extrema, interpolation and velocity. The [reference builder](../../../assets/blender/animation_study/build_curve_reference.cjs) and [Blender builder](../../../assets/blender/animation_study/curve_editor_study.py) reproduce the examples.

## 95. Euler rotation, gimbal lock and quaternion paths

The [rotation preview](../../../assets/animation_study/rotation_gimbal_preview.html) compares interpolated Euler components with quaternion slerp. Choose an order and move the middle angle toward 90° or −90°. The orange and purple lines show the first and last Euler control axes.

### Understand the axes

An Euler order specifies the sequence of axis rotations. The [model](../../../assets/animation_study/euler_quaternion.js) stores angles in XYZ component order and applies them in the selected sequence. Changing the order can change the resulting orientation.

At a middle angle of ±90°, the first and last control axes align or oppose each other. Two angle changes can then cancel in orientation space. The Lock example changes those two angles together. Near the singularity, the same compensation can leave a small orientation difference.

### Compare interpolation paths

In the Angle wrap example, the last axis moves from 170° to −170°. Direct component interpolation travels through 0°. Shortest-path slerp travels about 20° across the boundary.

In the Full turn example, the endpoints describe the same orientation. Slerp can remain there while the Euler components describe a complete revolution. Preserve winding information or add intermediate orientation keys when a full turn is intended.

For practice, compare all six orders at a fixed set of angles. Then choose Lock and change the middle angle away from 90°. Watch the axis alignment and path difference. In Blender, inspect the object’s rotation mode before editing rotation channels.

Run `node assets/animation_study/test_euler_quaternion.cjs` for the numerical checks. The [Blender cross-check](../../../assets/blender/animation_study/verify_euler_quaternion.py) compared 504 cases against `mathutils.Euler` across all six orders. The largest orientation difference was approximately `0.000000294` radians. The [reference builder](../../../assets/blender/animation_study/build_euler_reference.cjs) generates those cases.

## 96. Checking a skinned animation in glTF

The [GLB fish](../../../assets/blender/animation_study/fish_roundtrip.glb) contains a mesh, a skin and an animation. The [round-trip script](../../../assets/blender/animation_study/gltf_roundtrip.py) exports the fish from the [source scene](../../../assets/blender/animation_study/animation_study.blend), opens a clean in-memory scene and imports the GLB. The source scene stays unchanged.

glTF stores joint indices and weights on mesh vertices. Animation samplers store time in seconds. Exporters may split vertices at normal or UV boundaries. A vertex count change alone does not establish a deformation error.

The [measured report](../../../assets/blender/animation_study/fish_gltf_report.json) compares evaluated world-space vertex positions in both directions at every integer frame from 1 through 49 at 24 fps. The largest distance was approximately `0.00000104` m. The source had 136 vertices and the imported mesh had 496. The check measures position agreement and does not validate shading, topology, or another application’s playback.

For practice, scrub the source and imported animation at the same time. Inspect the silhouette, joint bends and loop boundary. Check materials and normals separately. Test the destination importer and runtime before adopting the export for a game. Roblox asset ingestion has its own requirements.

To reproduce the check with Blender 5.3, open the source scene and run the script from Blender’s Python environment. The script writes the GLB and report beside itself.

## 97. Drawing and exposing a flipbook

Open the [flipbook editor](../../../assets/animation_study/flipbook_preview.html) in a browser. Draw directly on the canvas. Each of the 12 timeline slots can contain a key drawing or hold the preceding drawing. Playback uses the selected frame rate.

1. Draw a simple fish at the left of the canvas on frame 1.
2. Choose frame 5 and duplicate the cel. Draw the next pose on a blank cel at frame 9. Use the previous drawing as an onion skin to judge spacing.
3. Add breakdowns between the main poses. Compare 6, 12 and 24 fps. A hold preserves the preceding drawing until the next key.
4. Save the project as JSON and reopen it to check the timeline. Export a PNG sprite sheet for a 3-column, 4-row layout. Tiles are 640 × 360 pixels and include a white background.

The sheet contains each displayed frame, including holds. Record the intended fps alongside it when importing into another tool. The editor uses vector strokes and exports raster tiles. It does not generate in-betweens automatically.

Run `node assets/animation_study/test_flipbook.cjs` for the exposure model checks. The optional Edge integration test exercises drawing, timeline selection, duplication and undo.

## 98. Orientation along a 3D path

The [path orientation lab](../../../assets/animation_study/path_orientation_preview.html) compares a fixed world-up frame with a transported frame and a loop-corrected frame. The teal axis points along the path tangent. Orange and purple show the other two frame axes.

Projecting world up onto the plane perpendicular to the tangent gives an up axis. The projection becomes undefined when the tangent is parallel to world up. Near that direction, small tangent changes can produce large roll changes. Try the vertical circle and scrub through the vertical tangent.

Parallel transport rotates the previous frame by the smallest rotation that aligns consecutive tangents. Opposite tangents have no unique smallest rotation axis. The study uses the previous up axis for that special case. Dense sampling helps avoid large changes between adjacent tangents.

On a closed spatial path, transport can return with a different roll. The loop-corrected method measures the signed end-to-start angle around the tangent and spreads that correction over the sampled arc length. This produces a matching frame at the seam while introducing gradual roll along the path.

Choose the spatial knot, select raw transport and compare its loop difference with closed transport. Orbit the camera to inspect the axes. For a camera or character shot, consider an authored bank track when the desired roll has its own timing.

Run `node assets/animation_study/test_path_orientation.cjs` to check orthonormal frames, transport, loop closure and convergence at a finer sampling rate. The [model](../../../assets/animation_study/path_orientation.js) uses discrete samples of analytic paths. The preview advances by sample index, so its travel speed varies with path parameter.

## 99. Reading live fish animation tracks in Studio

In a Play Solo session of `NET FISHING GAME DEV.rbxl`, a read-only client inspection found 30 Animators and 120 Bones under `Workspace.FishShadows`. A sample of six Animators with playing tracks was observed over 45 `PreSimulation` waits. Some sampled models were hero representations of shadows, so the six observations do not establish six independent fish.

All six reported track weight 1 and a one-second clip. Speeds ranged from about 0.43 to 1.52. The largest sampled absolute rotation per bone was approximately 0° at `Spine_Head`, 9.8–10.0° at `Spine_Mid`, 18.8–18.9° at `Spine_Tail`, and 28.6–29.4° at `Tail_Fin`. Each sampled Animator reported `EvaluationThrottled = false` at the end of the observation.

The measurement compared each bone's local `Transform` against its initial value and identity. It did not isolate clip motion from any procedural offsets. A bone's local angle also excludes motion inherited from its ancestors. The viewport capture was dark, so the visible deformation and playback quality remain unverified.

### Repeat the inspection

1. In Play Solo, inspect the client copy of `Workspace.FishShadows`. Find an `Animator` under an `AnimationController` and locate the bones under the enclosing model.
2. Read the playing tracks, their time positions, weights, speeds and lengths. Sample each bone's local transform over several simulation frames. Record the maximum angle and the change from the initial pose.
3. Inspect the mesh from a clear side view. Compare the head, midsection and tail motion. Check a turn and a loop boundary separately.
4. Record evaluation throttling during sampling if investigating frame-to-frame drift. A single final reading cannot establish the state for the whole interval.

The session was stopped and the place was not saved. The observed track identifier was a runtime-style value. Published asset playback and visual quality require separate verification. See the official [Use animations](https://create.roblox.com/docs/animation/using) guide for the Animator and AnimationController playback workflow.

## 100. Projecting live fish bones in Studio

A second Play Solo observation used a temporary client GUI to project the animated bone positions into the fish mesh's local X–Z plane. The diagram displayed the head, midsection, tail and fin joints. It used `Bone.TransformedWorldCFrame` to include inherited animation, then converted the positions with the mesh's `CFrame:PointToObjectSpace`.

For one sampled Bluegill, 45 render-frame observations gave the following lateral X bounds in studs.

| Joint | Minimum | Maximum |
| --- | ---: | ---: |
| Head | approximately 0 | approximately 0 |
| Mid | approximately 0 | approximately 0 |
| Tail | −0.0802 | 0.0834 |
| Fin | −0.2356 | 0.2388 |

The fin joint traveled farther laterally than the tail joint in this sample. Joint positions describe the skeleton. The mesh's final surface also depends on skin weights and joint rotations. The projection omits vertical movement and cannot establish surface quality.

### Reproduce the observation

1. Start Play Solo and inspect a hero mesh under the client’s `Workspace.FishShadows`.
2. Read the four named bones’ `TransformedWorldCFrame.Position` values over multiple frames. Convert each position into mesh-local space.
3. Plot local Z horizontally and local X vertically. Keep the scale fixed across frames. Compare the joint travel ranges and inspect bone angles separately.
4. For surface review, use a viewport that renders the actual skinned mesh. In this session a temporary ViewportFrame showed its background but did not render even a diagnostic part in the capture. The GUI projection was visible.

The temporary GUI was removed, Play mode stopped, and the place was not saved. The measurement covers one sampled fish and does not establish visual deformation quality.

See the official [Bone reference](https://create.roblox.com/docs/reference/engine/classes/Bone) for the transformed world-space property.

## 101. Reviewing the Bluegill's deformed surface in Blender

The [top-view contact sheet](../../../assets/blender/animation_study/bluegill_surface_review.png) and [oblique contact sheet](../../../assets/blender/animation_study/bluegill_surface_oblique.png) show evaluated mesh poses from the Bluegill in `common_fish_batch.blend`. The upper row samples `Swim_Loop` at frames 1, 8, 16 and 23. The lower row samples `Flop_Loop` at frames 1, 7, 13 and 19. The source runs at 30 fps.

In the top view, the swim samples show lateral changes concentrated toward the tail. The flop samples show a much larger bend. At frame 13 the body curls strongly, and the oblique view makes the overlapping silhouette easier to see. Inspect this pose in motion to judge whether the overlap reads clearly.

The [measurement report](../../../assets/blender/animation_study/bluegill_surface_review.json) compares corresponding evaluated vertices with each clip's first sampled frame. The largest displacement among the selected samples was about 0.722 Blender units for swimming and 2.229 for flopping. These values describe source geometry in Blender units.

### Practice surface review

1. Open the source batch and isolate `Fish_Bluegill` with `FishRig_Bluegill`. Use the rig's NLA tracks to compare the swim and flop actions one at a time.
2. Scrub the full clips from above and at an oblique angle. Look for pinching at the joints, fin intersections and changes in the eye or head silhouette.
3. Compare the last and first displayed frames at playback speed. Check whether the loop carries motion through the boundary.
4. Record any visible problem with its frame and camera angle. Inspect the corresponding weights and keys before editing a separate copy.

The [review builder](../../../assets/blender/animation_study/bluegill_surface_review.py) renders static evaluated snapshots into a separate in-memory scene. The source file remains unchanged. These renders show the Blender source mesh. Equivalence to the Studio runtime asset has not been established.

## 102. Measuring skin deformation across a clip

The [Bluegill deformation audit](../../../assets/blender/animation_study/bluegill_deformation_audit.py) samples every displayed frame of both source actions. For each mesh edge, it divides the posed length by the rest length. A ratio of 1 preserves length, 1.2 means 20% extension, and 0.8 means 20% compression. Absolute strain is the distance of that ratio from 1.

The [audit report](../../../assets/blender/animation_study/bluegill_deformation_audit.json) contains per-frame measurements for the 360-vertex, 984-edge source mesh.

| Clip | Largest absolute strain | Frame | Largest frame-level 95th percentile |
| --- | ---: | ---: | ---: |
| Swim | 13.3% extension | 17 | 3.8% |
| Flop | 51.7% extension | 12 | 28.4% |

The worst edge indices and endpoint weights are in the report. Inspect the flop near frame 12 from several angles. Check whether the stretching is visible at the intended viewing distance, and examine adjacent weights and topology before changing the rig.

The loop step is the largest vertex displacement from the last displayed frame to the first. It measured 0.034 Blender units for the swim and 0.734 for the flop. Interior step medians were 0.059 and 0.669 respectively. These values describe one-frame travel. The report also compares centered second differences at the seam and inside each clip to help identify abrupt changes in velocity.

### Interpret the measurements

1. Compare the same edge in the rest mesh and the posed mesh. Check the rest length and the weights on both endpoints.
2. Scrub the neighboring frames. Inspect the surface for visible stretching, pinching and intersections.
3. Compare the last-to-first transition with interior motion at the intended playback rate. Large travel can be intentional during a fast snap.
4. If testing a correction, work on a separate copy and rerun the audit. Review the full clip visually after any weight change.

Edge strain alone cannot establish whether a deformation looks good. This audit does not detect self-intersections or measure volume preservation. The source blend is unchanged.

## 103. Comparing skinning and motion intensity

The [skinning comparison](../../../assets/blender/animation_study/bluegill_skinning_comparison.json) evaluates linear skinning and Blender's Preserve Volume option across both Bluegill clips. The option changes how bone influences are blended. Its name does not guarantee lower edge strain.

| Clip | Linear maximum strain | Preserve Volume maximum strain |
| --- | ---: | ---: |
| Swim | 13.3% | 13.3% |
| Flop | 51.7% | 56.4% |

The [intensity experiment](../../../assets/blender/animation_study/bluegill_flop_intensity.json) varies the flop NLA strip influence. At 70% influence, maximum strain fell to 38.4%. Peak vertex displacement from rest fell from 2.378 to 1.827 Blender units. The pose became less extreme.

Inspect the [oblique comparison](../../../assets/blender/animation_study/bluegill_intensity_oblique.png) and [top comparison](../../../assets/blender/animation_study/bluegill_intensity_review.png). The rows use the same frames at 100% and 70% influence. Compare the snap at frame 12 and the preparation at frame 5.

### Choose a correction

1. Decide how much of the original silhouette and force the shot needs. Review the whole action at speed.
2. Inspect weights near the highest-strain edge and look for intersections. Test changes on a copy.
3. Compare the revised action against the original using the same strain and displacement measurements.
4. Verify the exported deformation in the destination. Blender's skinning options may be interpreted differently by another runtime.

The [comparison script](../../../assets/blender/animation_study/bluegill_skinning_comparison.py) and [intensity script](../../../assets/blender/animation_study/bluegill_flop_intensity.py) modify only the in-memory scene. The [render builder](../../../assets/blender/animation_study/bluegill_surface_review.py) accepts `-- --intensity` for the comparison images. The source batch remains unchanged.

## 104. Testing skin-weight smoothing

The [weight experiment](../../../assets/blender/animation_study/bluegill_weight_smoothing.py) compares temporary weight changes with the original Bluegill. It averages neighboring weights, groups coincident vertices for neighborhood lookup, and keeps vertices with at least 90% head weight unchanged. It evaluates both clips across all displayed frames.

| Candidate | Swim maximum strain | Flop maximum strain |
| --- | ---: | ---: |
| Original | 13.3% | 51.7% |
| One iteration, 25% blend | 12.2% | 49.3% |
| One iteration, 50% blend | 11.2% | 76.0% |
| Three iterations, 50% blend | 9.6% | 56.9% |

The [full results](../../../assets/blender/animation_study/bluegill_weight_smoothing.json) include positional differences and gaps between coincident vertices. The light candidate differed from the original by at most 0.0183 Blender units during the flop. Strong smoothing produced large local strain in some cases.

Compare the original and light candidate in the [oblique render](../../../assets/blender/animation_study/bluegill_smoothing_oblique.png) or [top render](../../../assets/blender/animation_study/bluegill_smoothing_review.png). The [render builder](../../../assets/blender/animation_study/bluegill_surface_review.py) accepts `-- --smooth` to reproduce the comparison.

For practice, inspect the worst edge and its neighbors before editing weights. Compare the entire clip after a change. A lower maximum strain can still alter a silhouette or introduce a different visible problem. These candidates were evaluated in memory. The source batch was not updated.

## 105. Switching a prop between spaces

Open the [space-switch study](../../../assets/blender/animation_study/space_switch_study.blend). The gold net follows a world-space pose, attaches to the teal target at frame 13, transfers to the orange target at frame 25, and releases at frame 37. Scrub the timeline markers. The spheres represent grip targets.

### Preserve the world pose

For the study's full-channel, world-space Child Of constraints, the constrained pose is `target × inverse × base`. At the switch, solve for the inverse with `inverse = target⁻¹ × desired × base⁻¹`. The desired matrix is the prop's evaluated world transform just before the switch. At release, the study keys that world pose into the unparented base.

The study keys constraint influences as constant values. The base stays fixed until release. Other constraint stacks, partial influences and nonuniform scales can require a different solve. Check the evaluated result after switching.

The [saved-file verifier](../../../assets/blender/animation_study/verify_space_switch.py) checks the [recorded results](../../../assets/blender/animation_study/space_switch_verification.json). At 0.001 frame before each boundary, the largest position difference to the boundary was about 0.00013 Blender units. The prop's relative transform stayed within 0.00000041 of its reference matrix while following either target. The identity-inverse comparison would move the prop about 1.4 and 2.6 units at the two attachments.

### Practice a handoff

1. Move the receiving target's path and choose a new transfer frame in a copy of the scene.
2. Evaluate the prop in its old space at that frame. Preserve its world matrix while solving the new inverse.
3. Step across the switch and inspect position and orientation. Check the relative grip throughout each following interval.
4. Release into world space and inspect the next frames. Add a new world-space motion arc if the prop should continue moving.

The [scene builder](../../../assets/blender/animation_study/space_switch_study.py) creates the example. The [transfer still](../../../assets/blender/animation_study/space_switch_transfer.png) shows frame 25. The release in this study holds the prop in place.

## 106. Preserving velocity through a transition

The [transition lab](../../../assets/animation_study/inertial_transition_preview.html) compares a hard switch, a crossfade and an inertial offset on a moving net. All three switch at one second. Scrub near the switch and inspect the speed graph.

A position-matched handoff can still change velocity abruptly. Inertialization stores the difference between the outgoing and incoming pose and velocity at the switch. It adds a decaying correction to the incoming motion.

For one scalar component, let `d` be the initial position difference, `v` the initial velocity difference and `w` a positive decay rate. At elapsed time `t`, the lab uses the critically damped offset `(d + (v + w*d)*t) * exp(-w*t)`. Its initial value is `d` and its initial derivative is `v`. The correction approaches zero over time.

The lab applies this to two position components and a planar yaw angle. It chooses the short angular difference at the switch and keeps a continuous angle branch afterward. A full 3D implementation needs an appropriate rotation-space representation and angular velocity convention.

### Compare the transitions

1. Pause just before one second, then advance across the switch. The hard switch jumps to the incoming pose.
2. Compare the crossfade and inertial offset. The crossfade evaluates both paths during its blend interval. The inertial correction uses the outgoing state at the switch.
3. Increase the decay rate. The correction settles faster and can create a higher speed peak.
4. Inspect contact constraints separately. A smooth transition can still move a planted hand or foot away from its target.

Run `node assets/animation_study/test_inertial_transition.cjs` to check initial continuity, analytic velocities and decay. The [model](../../../assets/animation_study/inertial_transition.js) uses analytic paths for the comparison.

## 107. Matching angular velocity in 3D

The [3D transition lab](../../../assets/animation_study/rotation_inertia_preview.html) compares a hard switch, a naive correction and a correction that matches world-space angular velocity. The colored axes show orientation. The gold line shows a scaled angular velocity vector.

Rotations compose in order. The lab uses active quaternions and applies a correction on the left of the incoming orientation. Write this as `q = Exp(r) × q_target`, where `r` is a rotation vector in radians. Its direction gives the axis and its length gives the angle.

At the switch, compute `r = Log(q_old × inverse(q_target))`. The output angular velocity is `J(r) × r_dot + R(r) × omega_target`. Here `R` rotates a vector by the correction and `J` is the SO(3) left Jacobian. The initial derivative is therefore `inverse(J(r)) × (omega_old - R(r) × omega_target)`.

The lab decays the rotation vector and its derivative with the critically damped formula from Section 106. Subtracting the two angular velocities directly as rotation-vector derivatives can introduce a velocity jump when the correction is large.

### Practice the comparison

1. Scrub across zero and compare the orientation axes. Read the angular velocity jump for each method.
2. Increase the decay rate and inspect the speed graph. Faster correction can create a large angular speed peak.
3. Change the view angle. Compare the world-space velocity vector with the rotating object axes.
4. For a rig, test parent and child coordinate conventions separately. This example uses one orientation and world-space angular velocity.

The [model](../../../assets/animation_study/rotation_inertia.js) selects the shortest initial rotation-vector branch. Near 180°, the choice of axis can be ambiguous. The [numerical tests](../../../assets/animation_study/test_rotation_inertia.cjs) check derivatives and continuity. A [Blender mathutils cross-check](../../../assets/blender/animation_study/verify_rotation_inertia.py) compared 54 cases, with maximum angular velocity error below 0.0007 rad/s.

## 108. Auditing the study materials

Run `node assets/animation_study/test_guide_links.cjs` to check local links. Run the `test_*.cjs` files in `assets/animation_study` for model and browser checks. The browser test uses a local Edge installation.

Run `node assets/animation_study/audit_blender.cjs` to reopen the saved scenes and run their verifiers. Set `BLENDER_PATH` to the Blender 5.3 executable if it is installed elsewhere. The runner lists each scene and check. Some checks also read cached motion, audio or simulation data.

The [native cinematic check](../../../assets/blender/animation_study/verify_cinematic_native.py) reads the rendered movie in Blender's sequencer. It checks the 96-frame duration and 24 fps metadata, then decodes seven selected frames around the cuts and within the shots. The [report](../../../assets/blender/animation_study/cinematic_native_report.json) records their differences.

These checks establish specific properties of the examples. They do not establish artistic mastery, complete coverage of animation, or playback quality on every device. The separate cinematic video verifier uses the Python packages `av` and `PIL` to decode all frames.

## 109. Editing motion with spacetime constraints

The [contact editing lab](../../../assets/animation_study/spacetime_edit_preview.html) adjusts a sampled foot path over a planted interval. Compare the original, a short local blend and a correction solved across the clip. Enable the moving support to make the planted target move in world space.

For each sampled coordinate, let `delta[i]` be the correction to the original path. The study minimizes `lambda × sum(delta²) + sum(second_difference(delta)²)`. The second difference at a sample is `delta[i-1] - 2*delta[i] + delta[i+1]`. The first term discourages large edits. The second discourages abrupt changes in the correction.

The endpoints have zero correction. During contact, the correction is fixed to the target position minus the original position. The remaining values are solved together as a linear least-squares problem. The positive penalty makes the free-variable system well defined.

### Explore the tradeoff

1. Scrub across the contact boundaries. Compare the foot path and leg pose in each panel.
2. Change the correction penalty. A larger penalty discourages edits away from the required contact.
3. Enable the moving support. Observe how a planted foot travels with the support in world space.
4. Toggle Prevent ground penetration. The constrained solve keeps the foot at or above the ground throughout the clip. Compare the peak penetration and number of additional active constraints.

The [solver](../../../assets/animation_study/spacetime_edit.js) edits Cartesian foot positions. Its ground constraint uses an active-set quadratic solve. A sample that reaches the lower bound can join the active set. The solver releases a bound when its gradient indicates that moving away would reduce the objective. A full character solve also needs joint limits, reachability and other contacts.

The [tests](../../../assets/animation_study/test_spacetime_edit.cjs) check exact contact, endpoint preservation, free-variable stationarity and the objective against feasible local edits. They also check ground bounds and the gradient conditions for active and free samples. The ground solve can increase the objective because it restricts the available corrections.

### Transfer the paths to a Blender rig

Open the [moving-support leg study](../../../assets/blender/animation_study/spacetime_leg_moving.blend) or [fixed-support study](../../../assets/blender/animation_study/spacetime_leg_fixed.blend). The three rigs show the original path, the unconstrained smooth correction and the ground-constrained correction. The [review still](../../../assets/blender/animation_study/spacetime_leg_review.png) shows frame 49.

The [builder](../../../assets/blender/animation_study/spacetime_leg_study.py) solves a two-link leg at each sample and keys the bones. The [verifier](../../../assets/blender/animation_study/verify_spacetime_leg.py) checks the evaluated endpoint and bone lengths. The [moving-support report](../../../assets/blender/animation_study/spacetime_leg_moving_report.json) and [fixed-support report](../../../assets/blender/animation_study/spacetime_leg_fixed_report.json) record the results.

Both studies matched sampled foot positions within 0.0000003 Blender units. The ground-constrained endpoint dipped roughly 0.00002 units below ground at tested half frames. Interpolated bone rotations can move an endpoint between constrained samples. The visible spheres mark joints and have their own radius, so the bound applies to the endpoint position.

### Solve IK at subframes

The [live IK study](../../../assets/blender/animation_study/spacetime_live_ik_moving.blend) replaces the ground leg's baked rotations with an IK constraint. Its target follows the sampled ground-constrained path with linear interpolation. The hip retains its keyed translation.

The [subframe verifier](../../../assets/blender/animation_study/verify_spacetime_live_ik.py) checked 481 times in each [moving](../../../assets/blender/animation_study/spacetime_live_ik_moving_report.json) and [fixed](../../../assets/blender/animation_study/spacetime_live_ik_fixed_report.json) study. Maximum target error was below 0.00000034 units. The lowest sampled endpoint was about 0.00000024 units below ground, within numerical precision for this example.

The [builder](../../../assets/blender/animation_study/spacetime_live_ik.py) seeds a planar bend before solving. Check knee direction and target reach when adapting it to a 3D rig. The linear target interpolation preserves the ground bound between keys. The IK result still needs evaluation on the intended rig and runtime.

## 110. Searching a motion database

The [motion matching lab](../../../assets/animation_study/motion_matching_preview.html) searches 360 frames from six synthetic locomotion clips. Adjust the requested forward speed, sideways speed and turn rate. Step through selections and inspect the cost breakdown.

Each frame stores future root positions and headings at 0.2, 0.5 and 1 second, plus local foot positions, velocities and contact flags. The query combines the requested trajectory with the current pose. Each continuous feature difference is divided by its database standard deviation, with a floor of 0.05. The search averages squared differences within each feature group and applies the group weights. Contact mismatches add a separate cost.

The switch penalty discourages changing clips. The continuity weight penalizes distance from the next frame of the current clip, using circular distance for these looping clips. Large penalties can delay a useful change. Small penalties can cause frequent switches. A production system also needs a transition method, event handling, clip eligibility rules and validation against actual captured or authored motion.

### Investigate selection

1. Request a straight walk, then increase speed toward a run. Compare trajectory and pose costs.
2. Request a turn or sideways movement. Watch for the gap between the requested and selected paths.
3. Increase the switch penalty and change the request again. Observe how the current clip influences selection.
4. Set the trajectory weight to zero, then restore it. Explain why matching the current pose alone can ignore the desired movement.

The [search model](../../../assets/animation_study/motion_matching.js) uses an exhaustive scan. The [tests](../../../assets/animation_study/test_motion_matching.cjs) check self-matches, trajectory integration, foot derivatives, contact costs, loop continuity and minimum-cost selection. Run `node assets/animation_study/test_motion_matching.cjs`.

The feet are analytic teaching shapes. Their contact flags describe the synthetic cycle and do not enforce world-space foot locking. The preview displays the selected frame directly and does not blend transitions.

## 111. Transitioning a motion match with contact

The [transition lab](../../../assets/animation_study/match_transition_preview.html) compares a hard cut, inertial correction and a contact-aware correction for a synthetic walk-to-run change. Scrub the first 0.28 seconds to inspect the planted foot. Enable the moving support to see the anchor travel with it.

Inertial correction matches the outgoing position and velocity at the switch, then decays toward the incoming motion. A foot can still drift during that correction. The contact-aware version holds the first foot at its support anchor, then smoothly releases it over 0.14 seconds.

The leg has two fixed-length segments. When the pelvis moves too far from the planted target, the study adjusts it toward the foot using a smooth reach threshold. The second leg is solved from the adjusted pelvis. A real character can have competing contacts, joint limits and balance requirements that need a broader solve.

### Inspect the correction

1. Pause during the planted interval and compare anchor distances.
2. Increase the decay rate and watch how the unconstrained correction changes.
3. Observe the pelvis shift as the planted leg approaches its reach limit.
4. Step through release and inspect the transition back to the incoming target.

The [model](../../../assets/animation_study/match_transition.js) uses a single planted foot and a prescribed release schedule. The [tests](../../../assets/animation_study/test_match_transition.cjs) check position and velocity continuity, leg lengths and anchor error for fixed and moving supports. Run `node assets/animation_study/test_match_transition.cjs`. The synthetic foot lift in Section 110 uses squared positive sine to keep its velocity continuous at the ground boundary.

## 112. Solving two simultaneous foot contacts

The [double-support lab](../../../assets/animation_study/double_support_preview.html) shows how two planted feet restrict pelvis position. Adjust foot separation and motion phase. The colored circles are cross-sections of the reachable pelvis volumes. This example gives the legs different maximum reaches.

For a fixed pelvis orientation, each hip has a fixed offset from the pelvis. Subtract that offset from the ankle target to obtain the center of a reach sphere. The sphere radius is the sum of the leg segment lengths. The pelvis must lie inside both spheres to reach both targets.

The solver finds the closest feasible pelvis position to the desired position. If the desired point is already inside both spheres, it stays there. Otherwise, the solver tests the projection onto each sphere. When both boundaries are active, their intersection is a circle. The closest point on that circle gives the solution. Tangent and contained spheres have special cases.

### Explore conflicting contacts

1. Compare the simultaneous projection with the two sequential orders. A sequential correction can disturb the first constraint.
2. Increase foot separation until the reach spheres no longer intersect.
3. Enable equal stretch. The lab expands each radius by half the gap between the spheres. This is the minimum equal increase in maximum reach that makes the two balls intersect.
4. Disable stretch and consider which contact could release or move. A production system needs an explicit policy for conflicting constraints.

The [solver](../../../assets/animation_study/double_support.js) uses fixed hip offsets and Euclidean distance. The [tests](../../../assets/animation_study/test_double_support.cjs) check 1,200 seeded problems, symmetry, feasibility and the projection optimality condition against sampled feasible points. They also check both leg endpoints with two-link IK. Run `node assets/animation_study/test_double_support.cjs`.

This model omits minimum reach, joint angle limits, pelvis rotation and balance. Equal stretch is a diagnostic relaxation. A rig must implement any permitted change in segment length explicitly.

## 113. Knee-limited double support

The [knee-limit lab](../../../assets/animation_study/knee_limited_support_preview.html) adds a minimum and maximum knee flexion to the two-foot problem. Lower the desired pelvis height to see why a maximum-reach check alone can allow an excessive bend.

For segment lengths (a) and (b), knee flexion `theta` gives hip-to-ankle distance `sqrt(a² + b² + 2ab cos(theta))`. Zero flexion means a straight leg. Maximum flexion determines minimum distance. Minimum flexion determines maximum distance.

Each leg now permits a spherical shell of pelvis positions. The solver tests the desired position, projections onto each boundary sphere and the nearest points on intersections of pairs of boundary spheres. It selects the closest valid candidate. The inner boundaries make the feasible region nonconvex.

### Examine the limits

1. Lower the pelvis and compare the reach-only and knee-limited angles.
2. Increase maximum flexion. The inner circles shrink as deeper bends become available.
3. Increase foot separation until the two shells have no common point.
4. Check the reported angles and consider which contact or joint limit would need to change.

The [solver](../../../assets/animation_study/knee_limited_support.js) assumes fixed hip offsets and unrestricted bending direction. The [tests](../../../assets/animation_study/test_knee_limited_support.cjs) check angle conversion, degenerate cases, feasibility and distance against sampled alternatives across 1,000 seeded problems. Run `node assets/animation_study/test_knee_limited_support.cjs`. Hip limits, knee direction, collisions and balance still require additional constraints.

## 114. Evaluating knee limits on a Blender rig

Open the [baked comparison](../../../assets/blender/animation_study/knee_support_study.blend) and scrub frames 1–61. The left rig uses maximum reach only. The right rig uses both knee flexion bounds. Each pair of segments represents one leg, with the feet held at fixed targets.

The [keyed-frame report](../../../assets/blender/animation_study/knee_support_report.json) measured a maximum 28.57° violation in the reach-only rig. The limited rig stayed within 0.00006° of its bounds at the sampled keys. Both rigs reached the targets within 0.0000005 units at those keys.

### Inspect interpolation

The baked rigs showed up to 0.00192 units of endpoint drift across 481 samples. Interpolating rotations between valid poses can move the feet. Open the [live IK comparison](../../../assets/blender/animation_study/knee_support_live.blend) to inspect a version with fixed ankle targets and more frequent pelvis samples.

The [live report](../../../assets/blender/animation_study/knee_support_live_report.json) measured up to 0.000092 units of endpoint error and 0.00493° of knee-limit violation in the limited rig across those samples. Blender's iterative IK has a residual, and interpolated pelvis positions can cross a limit. These measurements cover the sampled times.

The [export](../../../assets/animation_study/export_knee_support.cjs) produces the solver cache. The [rig builder](../../../assets/blender/animation_study/knee_support_study.py), [live conversion](../../../assets/blender/animation_study/knee_support_live.py) and [verifier](../../../assets/blender/animation_study/verify_knee_support.py) reproduce and inspect the scenes. The live comparison uses independent hip translations and fixed pelvis orientation.

## 115. Revising a 2D acting performance

Open the [fish and lure performance](../../../assets/animation_study/fish_lure_performance.html) and the [pose sheet](../../../assets/animation_study/fish_lure_pose_sheet.svg). The fish cruises, notices a lure, considers it, coils and turns away. The shot uses 13 authored drawings over 48 frames at 24 fps.

The two versions share their drawings. The first distributes exposure lengths nearly evenly. The revision gives recognition and anticipation more time and reduces the turn breakdown to one frame. The turn drawing narrows the silhouette to suggest foreshortening.

### Review the acting

1. Play both versions at normal speed. Describe when the fish seems to notice the lure.
2. Step through the recognition and coil drawings. Enable Previous drawing to compare silhouettes.
3. Scrub the turn. Check whether the brief breakdown makes the change of direction readable.
4. Use the exposure controls to create a third timing pass. Each adjustment transfers a frame to or from the neighboring drawing while preserving the 48-frame duration.
5. Compare the three versions at normal speed. Use Undo and Redo to revisit changes, then record the intended effect in Revision notes. Export the timing and notes as JSON to keep or share the pass.

The editor validates imported timing files and restores locally saved work when browser storage is available. Export a copy when working across browsers or devices.

Export animated SVG to deliver a standalone, looping performance. The [revised example](../../../assets/animation_study/fish_lure_revised.svg) plays the 48-frame shot in two seconds. The file includes the timing and revision note as metadata. Open it in a browser with SVG animation support.

The SVG export uses discrete visibility changes for the drawings. A video editor may require a separate raster or video conversion. The browser checks sample all 48 frame midpoints to verify the visible drawing.

### Deliver a video

The [revised MP4](../../../assets/blender/animation_study/fish_lure_revised.mp4) contains the 48-frame performance at 24 fps and 640 × 360. The [timing sidecar](../../../assets/blender/animation_study/fish_lure_revised_timing.json) records its exposure schedule. This delivery is silent.

The [render script](../../../assets/animation_study/render_fish_lure_video.cjs) captures the authored drawings in Edge and uses [Blender's sequencer](../../../assets/blender/animation_study/encode_fish_lure.py) to encode H.264. Run `node assets/animation_study/render_fish_lure_video.cjs` with Edge and Blender installed. Set `EDGE_PATH` and `BLENDER_PATH` to override their executable paths. Pass an exported timing JSON file to create a custom video. The script protects existing outputs unless you pass `--force`.

The [video verifier](../../../assets/blender/animation_study/verify_fish_lure_video.py) decodes every frame. The [report](../../../assets/blender/animation_study/fish_lure_revised_video_report.json) confirms duration, frame rate and changes at drawing boundaries. The [decoded review frame](../../../assets/blender/animation_study/fish_lure_revised_review.png) shows the fish near the lure. Inspect the full video for acting and pacing.

### Add a sound pass

Compare the silent version with the [sound video](../../../assets/blender/animation_study/fish_lure_revised_sound.mp4). The sound pass adds quiet water ambience, a tonal cue at recognition, a swish at the turn and dart, and a settling bubble. The [cue sheet](../../../assets/blender/animation_study/fish_lure_revised_cues.json) records the drawing, frame and time for each event.

Frame 1 starts at time zero. A drawing starting at frame `f` begins at `(f − 1) / 24` seconds. Changing the exposure schedule moves the cues with their drawings when the [sound builder](../../../assets/blender/animation_study/fish_lure_sound.py) runs again. This builder currently reads the revised timing and video.

The [sound verifier](../../../assets/blender/animation_study/verify_fish_lure_sound.py) measured zero samples of audio lag and a 0.999 overall correlation after AAC encoding. The [report](../../../assets/blender/animation_study/fish_lure_revised_sound_report.json) includes individual cue correlations and sampled picture differences.

Listen at normal speed. Try muting the sound, then listen again with your eyes closed. Consider whether the recognition tone suggests a thought or implies a physical impact. Adjust the cue's level or timbre to change that impression.

Use the [synchronization review](../../../assets/animation_study/fish_lure_sound_review.html) to compare the picture with the separate WAV. Try the early and late presets, then seek to each cue. Positive delay moves sound later. The cue table shows the shifted onset time. Volume and mute controls let you compare the same picture without sound.

The [sync model](../../../assets/animation_study/cue_sync.js) maps video time to audio time. Run `node assets/animation_study/test_cue_sync.cjs` to check frame conversion and delay signs.

The [pose and exposure model](../../../assets/animation_study/fish_lure_performance.js) generates the sheet. Run `node assets/animation_study/build_fish_lure_sheet.cjs` to rebuild it and `node assets/animation_study/test_fish_lure_performance.cjs` to check the schedules. The tests verify frame coverage and sheet consistency. Viewer interpretation still needs a viewing review.

## 116. Reviewing flatfish procedural rotation

The current [FishVisualRigUtil](../../../src/StarterPlayer/StarterPlayerScripts/NetCasting/FishVisualRigUtil.luau) has a separate flatfish branch in its `PreSimulation` callback. It reads the current bone transform's Z Euler angle, scales it by 0.72 into X, and writes the turn bend into Z. The other swimming branch multiplies a local Z rotation into the current transform.

The [Bone.Transform reference](https://create.roblox.com/docs/reference/engine/classes/Bone.md) describes the animated offset relative to the bone's CFrame. The [RunService reference](https://create.roblox.com/docs/reference/engine/classes/RunService.md) places animation evaluation after `PreAnimation` and before `PreSimulation`. The [Animator reference](https://create.roblox.com/docs/reference/engine/classes/Animator.md) describes `EvaluationThrottled` as a signal that the previous pose was reused.

### Test the feedback path

The [offset model](../../../assets/animation_study/fish_offset_study.js) now includes the flatfish remap. It composes XYZ rotations in the order documented by [CFrame](https://create.roblox.com/docs/reference/engine/datatypes/CFrame.md). The model compares repeated remapping, skipping throttled writes and remapping from an independently known baseline.

With a synthetic 12° bend and a keyed refresh every fourth sample, repeated remapping reached about 18.91° of orientation error. Skipping held frames removed that error for this constant bend. With a changing bend, skipping reached about 4.29° of error. An unkeyed bone can also retain a previous procedural result when the throttling flag is false.

Run `node assets/animation_study/test_fish_offsets.cjs` to check the model. The source inspection and simulation identify a possible feedback path. They do not establish that the current fish visibly exhibits it. Observe the actual flatfish in Studio with keyed, unkeyed and throttled evaluation before choosing a production change.

## 117. Observing flatfish across Studio frame phases

In a Play Solo client session, the [read-only probe](../../../assets/animation_study/flatfish_studio_probe.txt) sampled `Spine_Tail` on two flatfish for 60 frames each. It read transforms at `PreAnimation`, `PreSimulation` and `PostSimulation`. The [recorded results](../../../assets/animation_study/flatfish_studio_observation.json) show maximum pre-simulation to post-simulation differences of about 23.26° and 23.25°. Maximum absolute post-simulation X angles were about 13.59° and 13.58°.

Both sampled animators reported zero throttled frames. This run therefore cannot establish behavior during throttling. The probe also cannot isolate the order of individual callbacks or other transform writers. The measurements show a change across the sampled phases, not a confirmed feedback defect.

### Repeat the observation

1. In Studio Play Solo, select the client DataModel and run the probe as a command.
2. Compare the three phase readings across several flatfish. The probe waits up to 12 seconds for a matching rig.
3. Repeat while fish turn and while the scene is under a different rendering load. Record whether throttling actually occurs.
4. Stop Play Solo. Check the visible fish at normal speed before considering a source change.

The session ended in Edit mode. No place save or source change was made.

## 118. Testing the flatfish remap against live poses

The [formula probe](../../../assets/animation_study/flatfish_formula_probe.txt) compares the sampled post-simulation X angle with 0.72 times the pre-simulation Z angle. It also compares each previous post-simulation transform with the next pre-simulation transform.

In one Play Solo client run, one flatfish supplied 90 samples. The [report](../../../assets/animation_study/flatfish_studio_formula_observation.json) recorded a maximum formula error of approximately 0.000001°. None of the 89 consecutive pairs matched within 0.1°. The animator reported no throttled frames.

This supports the remap formula for the sampled rig. The pose changed between the two sampled points across frames. The probe cannot identify which writer changed it or establish behavior under throttling. The result does not demonstrate a visible defect.

### Repeat the comparison

Run the probe in the client during Play Solo. It waits up to 15 seconds for a matching flatfish, then samples 90 frames. Compare formula error, consecutive matches and throttled counts. Repeat on several rigs and observe the animation at normal speed. Stop Play Solo after the review.

## 119. Squash and stretch with volume and contact

Open the [Blender comparison](../../../assets/blender/animation_study/squash_stretch_study.blend) and play frames 1–121 at 60 fps. The blue ball stays rigid. The orange ball changes height alone. The green ball widens as it flattens and narrows as it stretches. All three follow the same path for the bottom of the ball.

For a vertical scale factor `s > 0`, equal lateral factors of `1 / sqrt(s)` preserve volume because their product with `s` is one. At a vertical factor of 0.58, each lateral factor is about 1.31. The ball's center also moves to keep its bottom on the ground during compression.

### Study the contact

1. Compare [contact](../../../assets/blender/animation_study/squash_stretch_contact.png) with [flight](../../../assets/blender/animation_study/squash_stretch_flight.png).
2. Scrub frames 1–16. Watch how the silhouette and spacing change as the ball leaves the ground.
3. Change the compression strength in a copy of the [builder](../../../assets/blender/animation_study/squash_stretch_study.py). Compare the result at normal speed.
4. Run the [verifier](../../../assets/blender/animation_study/verify_squash_stretch.py) on the saved scene to measure the keyed frames.

The [report](../../../assets/blender/animation_study/squash_stretch_report.json) measured volume ratios of 0.58–1.28 for height-only scaling and approximately 1 for compensated scaling. All three balls reached the ground without penetrating it at the sampled frames. The motion is stylized and the check covers keyed frames.

On a rigged fish, apply the principle locally and inspect the silhouette and attachments. Scaling a whole mesh can distort eyes and fins. Preserve the intended contact point when deforming a prop in a hand.

## 120. Smear poses and fast movement

Open the [fast motion lab](../../../assets/animation_study/fast_motion_preview.html). A lure crosses a curved path in half a second. Compare a sharp pose, a sampled shutter exposure, a tapered smear and distinct repeated poses.

Shutter exposure describes the time interval represented by a frame. At 24 fps, a shutter fraction of 0.5 spans about 20.8 milliseconds. The lab averages 16 samples over that interval. At the ends it clips the interval to the shot. The preview uses canvas color space and does not simulate changing illumination.

A smear is an authored shape that can extend along the path. Its length and taper can be adjusted independently of the shutter. Multiple poses preserve distinct silhouettes and can suggest speed through repetition.

### Compare the treatments

1. Set the frame rate to 12 fps and scrub the middle of the pass.
2. Set the shutter fraction to zero, then increase it. Observe how exposure changes the sampled image.
3. Change the smear span. Look for a span that communicates direction while retaining the lure's shape.
4. Switch to 60 fps and compare. Consider which treatment would read clearly at the game's actual display size.

Run `node assets/animation_study/test_fast_motion.cjs` to check path sampling and exposure bounds. The graphic treatments are illustrative. Review the result at playback speed before selecting a treatment for a shot.

## 121. Camera angle and cast visibility

Open the [cast visibility review](../../../assets/animation_study/cast_visibility_review.html). It compares three camera views at windup, release and follow-through. Red marks the casting hand and green marks the net. The gray figure shows where other body parts can cover the action.

The [Blender study](../../../assets/blender/animation_study/cast_visibility_study.py) renders each target alone and in the full scene. Its visible fraction divides the target's visible pixels by its isolated pixels within the frame. The [report](../../../assets/blender/animation_study/cast_visibility_report.json) records counts for each view.

At frame 22, the original view showed about 95% of the hand's isolated pixels. The side view showed about 99%. At frame 16, the front view showed about 34%, compared with about 74% in the original view. Camera choice changes how clearly the hand separates from the body.

### Review the action

1. Compare the three views at frame 16. Trace the arm's silhouette against the torso.
2. Compare frame 22 with frame 27. Look for the net's separation from the figure after release.
3. Play the [cast scene](../../../assets/blender/animation_study/fishing_cast_study.blend) at 24 fps. Judge whether the release reads at normal speed.
4. Rebuild the masks by running the Blender study script on the cast scene, then run `node assets/animation_study/build_cast_visibility_review.cjs`.

The measurements use 480 × 300 raster images without antialiasing. Clipped areas are excluded from the denominator. A high visible fraction alone cannot establish a clear pose, readable intention or good composition.

## 122. Four-legged creature locomotion

Open the [quadruped lab](../../../assets/animation_study/quadruped_preview.html). Compare walk, trot, pace and gallop. Each gait assigns a phase and a stance duration to each foot. A planted target stays fixed in world space as the body moves past it.

In the study's walk, the four feet land at different phases. The trot pairs diagonal feet. The pace pairs feet on the same side. The gallop example uses an uneven sequence. Real animals use variations that change with speed and anatomy.

### Inspect support and reach

1. Scrub one cycle of the walk. Follow the filled foot markers and the polygon joining valid contacts.
2. Switch to trot and pace. Compare the order of contact and the intervals of flight.
3. Increase speed or cycle duration. Watch for red targets beyond the two-link leg's reach.
4. Compare the body projection with the support polygon. Dynamic balance also depends on velocity and forces, which this model does not solve.

The [model](../../../assets/animation_study/quadruped.js) uses sagittal two-link IK and fixed lateral foot positions. The [tests](../../../assets/animation_study/test_quadruped.cjs) check segment lengths, planted targets, default reach and flight samples. Run them with `node assets/animation_study/test_quadruped.cjs`.

For a creature shot, add spine motion, lateral weight transfer and anatomically appropriate joint limits. Inspect the silhouette from the intended camera and check contacts again after changing the body motion.

## 123. Preserving velocity across a swim loop

The [original swim scene](../../../assets/blender/animation_study/swim_wave_study.blend) uses linear interpolation between 12 authored shapes. The pose at frame 25 matches frame 1. Playback displays frames 1–24 so the endpoint is not shown twice.

Matching positions at the boundary gives pose continuity. Matching the incoming and outgoing velocities also helps the motion flow through the boundary. Linear segments can meet at the same position while changing velocity abruptly.

The [cubic comparison](../../../assets/blender/animation_study/swim_wave_cubic.blend) uses periodic slopes for the shape-key weights. The [builder](../../../assets/blender/animation_study/build_swim_cubic.py) sets matching endpoint slopes and allows small negative weights for the cubic interpolation.

### Inspect the seam

1. Play the original and cubic scenes in a loop. Compare the [original review](../../../assets/blender/animation_study/swim_wave_0001-0024.mp4) with the [cubic review](../../../assets/blender/animation_study/swim_wave_cubic_review0001-0024.mp4).
2. Scrub around frames 23–25 and 1–3. Inspect the tail's direction and spacing.
3. Run the [measurement script](../../../assets/blender/animation_study/measure_swim_seam.py) on each scene with `-- linear` or `-- cubic` after the script argument.
4. Compare the [linear report](../../../assets/blender/animation_study/swim_seam_linear.json) with the [cubic report](../../../assets/blender/animation_study/swim_seam_cubic.json).

For the eel-like fish, the measured RMS velocity jump fell from about 0.0414 to 0.000473 scene units per frame. Both versions matched the endpoint pose. The maximum sampled error against the analytic shape fell from about 0.0191 to 0.00141 units.

The measurements use local mesh vertices and a 0.02-frame difference at the seam. The analytic comparison samples quarter frames. The [video verifier](../../../assets/blender/animation_study/verify_swim_review.py) decoded all 24 review frames and recorded picture differences in the [video report](../../../assets/blender/animation_study/swim_cubic_video_report.json). Picture differences alone do not establish perceived smoothness.

## 124. Dual-quaternion skinning with translation

Open the [skinning lab](../../../assets/animation_study/dual_quaternion_preview.html). Rotate and translate the second bone, then vary its influence. The dashed circle shows the rest cross-section. Linear blending can shrink the circle as the bones rotate apart. Rigid dual-quaternion blending preserves its radius.

A rigid transform can be represented by a unit rotation quaternion and a dual part encoding translation. The [implementation](../../../assets/animation_study/dual_quaternion_skin.js) aligns quaternion signs, blends both parts and normalizes the result. The dual part is also made orthogonal to the real part before transforming points.

### Compare with Blender

The [reference builder](../../../assets/blender/animation_study/dual_quaternion_reference.py) evaluates two bones with different rotations and translations using Blender's linear and Preserve Volume modifiers. The [reference data](../../../assets/blender/animation_study/dual_quaternion_reference.json) contains the evaluated vertices.

Run `node assets/animation_study/test_dual_quaternion.cjs` to compare the implementations. The tested dual-quaternion result differed from Blender by at most about 0.00000016 scene units.

Try equal weights at 140°, then reduce the angle. Move the translation slider and observe the centers. The study covers rigid transforms. Scale, shear and rotations near the hemisphere boundary need separate handling. Check the destination engine's supported skinning method before exporting a rig.

## 125. Editing dialogue timing against a waveform

Open the [dialogue timing editor](../../../assets/animation_study/dialogue_alignment_preview.html). It displays the recorded waveform, speech cue markers and the interpolated mouth shape. Select a cue and adjust its time in milliseconds. Neighboring cues limit how far it can move.

### Review and export a timing pass

1. Play the audio and listen for the beginning of each word.
2. Select a cue near a lip closure. Seek to it and compare the mouth shape with the sound.
3. Move the cue earlier or later in small steps. Replay the phrase to judge the transition.
4. Export the take JSON. Use Reset timing to return to the original cues.

The [waveform builder](../../../assets/animation_study/build_dialogue_waveform.cjs) reads the mono PCM recording in 10 ms bins. Peak amplitude can help locate changes in energy. It cannot identify a phoneme or establish the correct closure time.

To build a Blender scene from the exported take, run the [dialogue builder](../../../assets/blender/animation_study/dialogue_study.py) in Blender background mode with `--` followed by the JSON file path. The custom output is `dialogue_alignment_custom.blend` in the Blender study folder. It uses the study's original audio.

The [example take](../../../assets/animation_study/dialogue_alignment_example.json) shifts one cue by 12 ms. The [Blender verifier](../../../assets/blender/animation_study/verify_dialogue_alignment.py) confirmed the closed mouth pose at its revised time and checked the packed audio. Run the [model tests](../../../assets/animation_study/test_dialogue_alignment.cjs) with `node assets/animation_study/test_dialogue_alignment.cjs`.

## 126. Camera shake and reduced motion

Open the [camera shake lab](../../../assets/animation_study/camera_shake_preview.html). Scrub the two impacts, then play the scene if comfortable. The camera offset uses smooth noise sampled by elapsed time. An impact envelope rises and decays after each event.

The [model](../../../assets/animation_study/camera_shake.js) combines impact strengths, limits the envelope and squares it to control the shake amplitude. Separate noise channels drive horizontal motion, vertical motion and roll. Sampling the same time gives the same offset at different frame rates.

### Review the controls

1. Reduce the amount and compare the impact's visual emphasis.
2. Change the noise knot rate. Observe how quickly the direction changes.
3. Enable Reduced motion. The camera stays fixed while impact labels remain visible.
4. Check the result with the platform's reduced-motion preference enabled.

The preview respects the browser's reduced-motion preference and starts paused. It has no flashes. The model does not establish a comfort threshold. Review camera motion at the intended display size and provide a way to disable it.

Run `node assets/animation_study/test_camera_shake.cjs` to check bounds, time sampling and noise continuity.

## 127. Extracting and reapplying root motion

Open the [root motion demonstration](../../../assets/blender/animation_study/walk_root_demo.blend). The teal skeleton walks in place. The amber skeleton receives the extracted planar trajectory as a parent transform. Scrub frames 1–316 to compare them. The [review still](../../../assets/blender/animation_study/walk_root_review.png) shows frame 120.

The [extraction script](../../../assets/blender/animation_study/extract_root_motion.py) takes the root's horizontal position and heading in armature space. It removes that planar transform from the root pose. The remaining pose retains vertical motion and tilt. The [trajectory](../../../assets/blender/animation_study/walk_root_track.json) records position and unwrapped yaw at each sample.

For a root transform `M` and original pose `P`, the in-place pose is `inverse(M) × P`. Reapplying `M` recovers `P`. The order matters when the character turns.

### Verify the reconstruction

1. Open the [in-place scene](../../../assets/blender/animation_study/walk_in_place.blend) and inspect the root bone's motion.
2. Compare it with the [recorded walk](../../../assets/blender/animation_study/cmu_walk_study.blend).
3. Run the [demo builder](../../../assets/blender/animation_study/build_root_motion_demo.py) on the in-place scene.
4. Run the [verifier](../../../assets/blender/animation_study/verify_root_motion.py) on the demo with `-- demo` after the script argument.

The [report](../../../assets/blender/animation_study/walk_root_demo_report.json) compared all 316 sampled frames with the original. The maximum bone matrix element error was about 0.00000048. The extracted planar path measured 3.181 scene units, with a net displacement of 3.173 units. The check covers the recorded samples. Runtime movement, collision and foot locking need separate handling when a game consumes the trajectory.

## 128. Applying root motion against a wall

Open the [runtime lab](../../../assets/animation_study/root_motion_runtime_preview.html). It uses the [recorded root track](../../../assets/blender/animation_study/walk_root_track.json) from the previous study. The teal path shows the authored motion. The amber path shows the gameplay root after collision clipping.

Each update computes the local delta between successive root transforms. The simulation composes that delta with the current gameplay transform. When the root reaches the wall, its normal displacement is clipped and its lateral displacement is retained.

### Compare movement authority

1. Scrub to the wall and compare the two paths.
2. Disable collision to see the reconstructed root follow the authored track.
3. Move the wall and compare update rates. Observe how much displacement the wall removes.
4. Consider how the character's feet would behave if the walking pose continued while movement was blocked.

The [runtime model](../../../assets/animation_study/root_motion_runtime.js) uses a circular root and one infinite collision plane. It does not solve foot locking or general collision geometry. A game needs a response for blocked motion, such as a stop transition and contact correction.

Run `node assets/animation_study/test_root_motion_runtime.cjs` to check reconstruction and wall clearance at five update rates.

## 129. Locking feet after root motion is blocked

Open the [foot-lock lab](../../../assets/animation_study/walk_foot_lock_preview.html). It uses the [recorded ankle, toe, knee and hip samples](../../../assets/blender/animation_study/walk_feet_samples.json) from the root-motion study. The wall changes the gameplay root while the source walk continues.

The model identifies candidate contacts when a toe stays below 0.025 scene units for at least five samples. At each contact's start, it records the toe's horizontal position. The solver adjusts the ankle toward that anchor and preserves the two leg lengths where possible.

### Compare the correction

1. Set the wall distance to 0.5 and scrub the first 80 frames.
2. Toggle Foot lock. Watch the toe relative to its white anchor.
3. Disable the wall and compare the maximum drift.
4. Inspect the reach error when the ankle target lies beyond the leg's reach.

The [report](../../../assets/blender/animation_study/walk_foot_contact_report.json) measured a maximum horizontal drift of about 0.060 units in the free walk and 0.402 units with the wall at 0.5. These values describe the detected candidate windows. The [model](../../../assets/animation_study/walk_foot_contacts.js) uses toe height as a proxy for contact. It does not establish actual ground contact.

Run `node assets/animation_study/test_walk_foot_contacts.cjs` to check segment lengths, correction error and the blocked comparison. The study preserves the source foot orientation and omits joint limits and blending at contact boundaries. A production pass needs those checks and a stop or recovery transition.

## 130. Releasing a foot lock within knee limits

In the [foot-lock lab](../../../assets/animation_study/walk_foot_lock_preview.html), enable 12-frame release and Knee limits. The release fades the final ankle correction into the following swing. The solver limits knee flexion to 5°–150°.

The [model](../../../assets/animation_study/walk_foot_contacts.js) uses a smoothstep fade. A straight leg has zero flexion in this convention. The solver converts the flexion bounds into minimum and maximum hip-to-ankle distances, then clamps the target distance to that range.

### Inspect the tradeoff

1. Set the wall distance to 0.5. Compare the release jump with the fade disabled and enabled.
2. Enable the knee limits. Scrub the first contact and inspect the reach error.
3. Compare the locked drift with the hard-lock result. A knee limit can leave a small residual at the anchor.

The [report](../../../assets/blender/animation_study/walk_foot_contact_report.json) measured the largest correction change at release as 0.4023 units for the hard lock and 0.0068 units with the fade and limits. The latter also produced up to 0.00035 units of horizontal locked drift in this sample.

These measurements describe the correction change between adjacent samples. The study does not solve a full-body pose or blend the onset of a new contact. Review knee direction, foot orientation and the transition into the next action in a production rig.

## 131. Baking the foot correction onto a Blender rig

Open the [baked walk](../../../assets/blender/animation_study/walk_foot_lock_baked.blend). The recorded rig now carries the blocked root and the corrected leg rotations. The [review still](../../../assets/blender/animation_study/walk_foot_lock_review.png) shows frame 60.

The [exporter](../../../assets/animation_study/export_walk_ik_bake.cjs) records the sampled root correction and leg targets. The [Blender builder](../../../assets/blender/animation_study/bake_walk_foot_lock.py) converts the desired bone poses into local rotations and keys them on the rig. It preserves the source foot orientation during correction.

### Rebuild and inspect

1. Run `node assets/animation_study/export_walk_ik_bake.cjs` after generating the root and foot samples.
2. Run the Blender builder on `cmu_walk_study.blend` in background mode.
3. Run the [verifier](../../../assets/blender/animation_study/verify_walk_foot_bake.py) on the saved scene.
4. Scrub the contact and release around frames 60–90. Inspect the knee direction and foot orientation.

The [report](../../../assets/blender/animation_study/walk_foot_bake_report.json) checked 316 root samples and 632 leg samples. Maximum toe error against the solver was about 0.00000065 units. Keyed knee flexion ranged from about 8° to 81°.

Quarter-frame inspection initially found a near-straight knee between keys. The revised solver keeps the bend direction consistent and uses an 8°–147° internal range to leave room for interpolation within the requested 5°–150° range. The [subframe verifier](../../../assets/blender/animation_study/verify_walk_subframes.py) sampled 1,890 intermediate leg poses. The [report](../../../assets/blender/animation_study/walk_foot_subframe_report.json) measured a minimum of about 5.85° with no sampled violations.

These checks cover sampled times. They do not prove continuous-time limits or full-body balance. Review the visible pose before using the result in a shot.

## 132. Roblox track blending and markers

The [Studio probe](../../../assets/animation_study/roblox_track_probe.txt) creates a temporary two-part rig and two local clips. Their arm poses rotate by +60° and −60°. Each clip has markers named `Beat` with different parameter strings.

In one Play Solo client run, the first track reported `early`, `late`, then `early` as playback sped up and wrapped. The stopped track's weight reached zero. Two equal-weight tracks at the same priority produced an arm angle near 0°. Fading the second track out left the first arm pose near +60°.

### Repeat the observation

1. Open Play Solo in Studio and run the probe in the client DataModel.
2. Inspect the returned angles, marker parameters, weights and stop events.
3. Stop Play Solo. The probe destroys its temporary rig and tracks.

The [recorded result](../../../assets/animation_study/roblox_track_observation.json) includes the sampled values. The probe uses temporary IDs from [AnimationClipProvider](https://create.roblox.com/docs/reference/engine/classes/AnimationClipProvider.md). These IDs work for local Studio testing. The run did not test replication or published assets.

The [animation events guide](https://create.roblox.com/docs/animation/events.md) explains marker parameters. The [AnimationTrack reference](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack.md) describes playback, weight and stop signals. Check the actual track priorities and competing tracks when a pose differs from the intended one. Keep gameplay outcomes server-authoritative when a visual marker signals a cosmetic cue.

## 133. Stopping, fading and seeking a track

The [lifecycle probe](../../../assets/animation_study/roblox_lifecycle_probe.txt) measures a temporary Studio track during an explicit stop, a paused seek and a natural finish. The [recorded observations](../../../assets/animation_study/roblox_lifecycle_observation.json) include elapsed time, track position, weight and joint angle.

In the stop test, `Stopped` fired immediately after `Stop(0.4)`. The track still had weight near 1. About 0.17 seconds later, its weight was approximately 0.57. `Ended` fired after the fade, with weight 0.

In the natural-finish test at speed 2, `Stopped` arrived near 0.50 seconds and `Ended` near 0.82 seconds. In the seek test, jumping to 0.6 seconds while paused produced no early marker in the recorded run. Resuming crossed the late marker.

### Inspect interruption behavior

1. Run the probe in the client during Studio Play Solo.
2. Compare the stop signal with the weight and joint angle during the fade.
3. Inspect the paused seek and the marker recorded after resuming.
4. Stop Play Solo after the test.

Use [Ended](https://create.roblox.com/docs/reference/engine/classes/AnimationTrack.md) when cleanup needs the track's influence to finish. A stopped track can still affect the pose during its fade. Event callback snapshots can reflect the current evaluation phase, so inspect the sampled state as well. The timings come from one local run and can vary with scheduling.
