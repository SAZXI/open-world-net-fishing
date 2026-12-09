---
tags: [reference, animation, fish, blender, roblox]
status: active
related:
  - "[[Common Fish Blender Batch Spec]]"
  - "[[Fish_Roster]]"
---

# Fish Animation & Locomotion Reference (65-Species Roster)

Reference guide for animating and steering all 65 fish species across a shared **4-bone horizontal spine rig** (`Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin`) using two shared rotation-only clips (`Swim_Loop` and `Flop_Loop`) plus lightweight Roblox client motion.

---

## 1. Blender Animation & Rigging Rules

### Traveling-Wave Swimming (`Swim_Loop`, 30f @ 30 FPS)
- **Horizontal Plane Only:** Keep `Swim_Loop` strictly in the horizontal yaw plane (`pitch = 0°`, `roll = 0°`) so runtime banking roll (`BulkMoveTo` / `PreSimulation`) never fights baked curves.
- **Progressive Amplitude & Phase Lag:** Keep `Spine_Head` yaw very small (`~2.6°–4.2°`) so eyes and snout stay steady, increasing amplitude progressively through `Spine_Mid` and `Spine_Tail` into `Tail_Fin` (`~24.5°–27.5°`), with cumulative phase lag (`0° → ~-60° → ~-125° → ~-190°`) so a continuous S-wave travels from head to tail.
- **Seamless Loop Tangents:** Use `BEZIER` interpolation with analytic periodic tangents across exact frames `1..30` (frame 30 at `348°` wrapping cleanly into frame 1 at `0°`, zero duplicate frame 31) and `bake_anim_simplify_factor = 0.0`.

### Expressive Flopping (`Flop_Loop`, 24f @ 30 FPS)
- **Grounded in C-Start Escape Biomechanics:**
  1. **Short Anticipation Coil:** Compress wind-up into fewer frames than the main snap so the fish feels taut and explosive.
  2. **Asymmetric Multi-Axis Snap & Rebound:** Combine a strong lateral C-whip (`yaw`) with dorsal-ventral arch (`pitch`) and side-to-side body tilt (`roll`) so landed/netted fish slap asymmetrically rather than swimming through air.
  3. **Overlapping Tail Follow-Through:** Offset `Spine_Tail` and `Tail_Fin` keys behind `Spine_Mid` so the tail whips through after torso reversal.
- **Rotation-Only Curves & Identity Rest Pose:** Roblox `CurveAnimation` validation forbids `Bone` translation tracks. Bake rotation tracks only, drive vertical hop/bounce arcs on the root `MeshPart` in Luau, and verify `CFrame.identity` on all pose bones before `.fbx` export.

### Topology & `bpy` Skinning Rules
- **3 Edge Loops Per Joint:** Place at least 3 evenly spaced transverse edge loops around every bone seam (`Head/Mid`, `Mid/Tail`, `Tail/Fin`) so Linear Blend Skinning never pinches.
- **Strict Normalization:** Keep `Auto Normalize` on, limit to max 4 weights per vertex, run `Normalize All` + `Clean (0.001)`, and lock `Head` weights (`1.0`) around oversized eyes and snouts on blunt/round fish so facial features never warp.

---

## 2. Roblox Studio Runtime Playback & Mobile Budgets

- **Dynamic Speed & Size Scaling (`AnimationTrack:AdjustSpeed`):** Scale `Swim_Loop` playback speed to instantaneous swim velocity (preventing ice-skating across idle, cruise, and burst states) and scale inversely across the 5 size tiers (`Small 0.80x` → `Colossal 1.85x`) so huge catches beat with commanding weight.
- **Priority Crossfading (`AdjustWeight`):** Keep `Swim_Loop` on `Movement` priority and `Flop_Loop` on `Action` priority; crossfade smoothly (`fadeTime ~0.18–0.22s`) when hauled fish clear `Y = 0`.
- **Zero Bone-Fighting:**
  - Batch root transforms (`CFrame.lookAt` + `MODEL_FORWARD_OFFSET`, climb pitch, turn banking) via `workspace:BulkMoveTo` in `RenderStepped`.
  - If applying additive procedural spine curvature, mutate `Bone.Transform` **only** inside `RunService.PreSimulation` (after `Animator` updates in `PreAnimation`).
- **Mobile LOD & Water Readability:**
  - Cap active skinned `Animator` hero rigs on screen (`<= 1,000–1,500` tris each; e.g., `MAX_VISIBLE_HERO_SWIMMERS = 6` + Showcase + active Haul) and enable `Workspace.ClientAnimatorThrottling`.
  - Distance-cull `ParticleEmitter`s (each active emitter costs 1 draw call).
  - Because `Terrain.WaterTransparency` turns opaque on low graphics settings, pair underwater shadows with lightweight `Y = 0` surface wake ripples so hotspots and Trophy paths stay readable on all devices.

---

## 3. Biomechanical Locomotion Modes Across 65 Species

| Locomotion Mode | Real-World Kinematics | Game Species Examples | Rig & Runtime Tuning |
| :--- | :--- | :--- | :--- |
| **Anguilliform** | Uniform-amplitude wave travels along the full slender body | *Kelp Eel*, *Moray Eel*, *Electric Eel*, *Storm Eel*, *Oarfish* | Broad overlapping weights across all 4 bones; larger `Head`/`Mid` undulation and sinuous pathing |
| **Subcarangiform** | Wave amplitude grows sharply across the rear half of the body | *Minnow*, *Trout*, *Salmon*, *Cod*, *Perch*, *Carp*, *Pike* | Classic traveling wave peaking at `Tail`/`TailFin` + intermittent burst-and-coast glides |
| **Carangiform** | Stiffer anterior torso; propulsion concentrated in rear third | *Sardine*, *Herring*, *Mackerel*, *Snapper*, *Bluegill*, *Sunfish* | Stiffer `Head`/`Mid` weights, brisker `AdjustSpeed` cadence, tight schooling cohesion |
| **Thunniform** | High-speed cruising with crescent tail; motion focused at peduncle | *Tuna*, *Bluefin Tuna*, *Swordfish*, *Marlin*, *Sailfish*, *Mako*, *Great White* | Minimal `Head`/`Mid` flex, crisp peduncle/tail strokes, wide turning radii |
| **Ostraciiform & MPF** | Rigid trunk with rapid tail flutter, or fin/wing undulation | *Pufferfish*, *Mola Mola*, *Anglerfish*, *Stingray*, *Manta Ray*, *Flounder* | *Puffer/Mola*: rigid torso + rapid `TailFin` flutter; *Rays/Flatfish*: calm hover glide & gentle pitch wave |

### Behavior, Schooling & Predator Telegraphs
- **Burst-and-Coast Pacing:** Alternate short accelerated `AdjustSpeed` bursts with relaxed low-speed glides to avoid robotic metronomic movement.
- **Schooling & Hotspots:** Orient boids primarily along their own velocity vector (preventing side-slip), oscillate cohesion gently so schools breathe organically, and use circular **milling** formations for *Feeding Frenzy* / *Shimmering School* hotspots.
- **Resisting Predators & Roaming Trophies:** Telegraph predators and Roaming Trophy shadows (`1.45x` scale) via straighter stalking paths, ambush pauses followed by C-start bursts, and periodic `0.9s` surface wake ripples. In **Challenge mode**, use a telegraphed burst-and-rest cycle with bonus rolls and `+0.25x` luck; in **Easy/Auto mode**, keep zero penalty.

## Takeaways for Our Game
- Reuse our 2 shared animation IDs across all rarity batches while tuning per-archetype `BaseAnimSpeed`, `TurnRate`, `CruiseSpeed`, and `BurstSpeed` in `FishConfig.luau`.
- Keep `MAX_VISIBLE_HERO_SWIMMERS` capped and `BulkMoveTo` batched so adding Uncommon–Super Rare meshes never hurts mobile frame times.
