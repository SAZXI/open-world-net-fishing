---
title: Common Fish Blender Batch Spec
status: active
area: tech
updated: 2026-12-10
---

# Common Fish Blender Batch Spec

Technical asset specification for generating all **10 Common Fish** hero meshes, **4 silhouette-group shadow proxies**, shared palette swatch atlas + vertex colors, and shared **4-bone horizontal spine rig** (`Swim_Loop` and `Flop_Loop`) via headless **Blender 5.3** (`bpy`).

> [!IMPORTANT]
> **Binary Asset Boundary:** All heavy binary assets (`.blend`, `.fbx`, `.png` textures, renders) live strictly outside this Obsidian vault under `assets/blender/common_fish/`. Never copy `.blend`/`.fbx`/texture binaries into `myrobloxgame/`.

## 1. Coordinate, Scale & Pivot Contract

Aligned with `blender-lpm-skill` (`-Y` front, `+Z` up), `assets/blender/starter_island_terrain.py` (`1 BU = 1 stud`), and Roblox Studio client orientation (`FishVisualRigUtil.luau`, `ShowcaseVisualController.luau`, `FishShadowVisualController.luau`, where `CFrame.lookAt` faces `-Z` and tail offsets toward `+Z` with **`MODEL_FORWARD_OFFSET = CFrame.identity`**).

| Property | Blender Authoring Space | Roblox FBX Export (`axis_forward='-Z', axis_up='Y'`) |
|---|---|---|
| **Forward (Nose)** | `-Y` (Blender front) | `-Z` (Roblox forward, zero offset) |
| **Back (Tail)** | `+Y` (Blender back) | `+Z` (tail direction) |
| **Up (Dorsal)** | `+Z` | `+Y` (world up) |
| **Sides** | Symmetric across `X = 0` | Symmetric across `X = 0` |
| **Scale** | `1 Blender unit = 1 stud` (`scale == (1,1,1)`) | Import with `Scale Unit = Stud` (or `--meter-scale` for `0.28 m/stud`) |
| **Origin / Pivot** | `(0, 0, 0)` at center of mass (`Spine_Head`–`Spine_Mid` seam) | Balanced pivot for net catch, hand-hold, and showcase orbit |

## 2. Triangle Budgets & Mesh Hygiene

| Asset Class | Actual / Target Tris | Hard Cap | Rules |
|---|---|---|---|
| **Hero Caught / Showcase Meshes (×10)** | **488 – 544 tris** | `< 900 tris` | Closed watertight manifold 14-ring lofted body (`≥ 3` transverse edge loops per spine joint) + longitudinally segmented beveled solid-thickness fins (`add_segmented_medial_fin`, zero single-sided planes) + tucked glossy stylized eyes with subtle off-white catchlights. Balanced sleek proportions, crisp flat shading. |
| **Shadow Proxies (×4 silhouette groups)** | **112 – 120 tris** | `< 180 tris` | Flattened top-down silhouette (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`), dark swatch, bound to the exact same 4-bone spine so shadows stay species-anonymous while matching body class. |
| **Automated QA Gate** | — | `0` errors | Applied All Transforms (`loc=0, rot=0, scale=1`), triangulated, `0` non-manifold edges, `0` loose vertices, `0` degenerate faces, positive signed volume per closed shell, `≤ 4` normalized bone weights (`0` unnormalized), round-trip FBX verification (`-Z` nose, 4 bones, rotation-only curves). |

## 3. Palette UV & Vertex-Color Mapping

Every mesh receives **both** synchronized color channels:
1. **Shared Palette Swatch Atlas UV:** Procedurally generated `512×256` PNG (`textures/common_fish_palette.png`, 32×32 px flat tiles, exact tile-center UVs, `Closest` interpolation on single material `MAT_CommonFishPalette`, embedded in each `.fbx` via `embed_textures=True` → deduplicated in Studio as single `TextureID = rbxassetid://124796133427181`).
2. **Vertex Color Attribute (`Col`):** `BYTE_COLOR` on `CORNER` domain written strictly via **`.color_srgb`** (avoiding linear double-gamma darkening), with `active_color` and `render_color_index` set. In Studio, all templates keep `MeshPart.Color = Color3.new(1, 1, 1)` and `Material = Enum.Material.SmoothPlastic`.

## 4. The 10 Common Fish — 4 Silhouette Batches

All `Id`s and `SizeClass` values match `src/ReplicatedStorage/Shared/FishConfig.luau` and [[Fish_Roster]]. Each species uses a 5-role cozy fantasy palette (Dark Dorsal Anchor, Mid Flank, Light Belly, Fin Tone, Focal Accent).

### Batch 1 — Oval Swimmers (`Shadow_Oval`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Sardine` | `S` | `2.6` | Sleek compact oval, single perky dorsal, deeply forked tail | `#2E5278` | `#A9C7DE` | `#F2F7FC` | `#7E9EB8` | `#4ED0E8` (aqua gill glint) |
| `Herring` | `M` | `3.5` | Fuller oval cruiser with deeper keel belly, crisp forked tail | `#24596B` | `#BCD6E3` | `#F5FAFC` | `#6F96AB` | `#F2C45A` (gold iris & gill) |

### Batch 2 — Slender Darters (`Shadow_Slender`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Minnow` | `S` | `2.2` | Smallest dart-like fusiform body, rounded nose, soft fork tail | `#4B693B` | `#B5C795` | `#F5F3DF` | `#9AB37E` | `#2F3A26` (lateral stripe) |
| `Anchovy` | `S` | `2.45` | Slender darter, blunt overhanging snout, long anal fin, deep fork | `#2C4366` | `#C2D5E8` | `#F4F8FC` | `#839AB8` | `#7FD3F7` (cyan silver band) |
| `Smelt` | `S` | `2.85` | Sleek minty swimmer with signature small **adipose fin** behind dorsal | `#327573` | `#B6E0DC` | `#F2FCFB` | `#84BDB9` | `#5CE0CE` (turquoise sheen) |

### Batch 3 — Deeper / Arched / Disky (`Shadow_Disky`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Perch` | `M` | `3.6` | Arched back, **split double dorsal** (spiny front + rounded rear), notched tail | `#3B5929` | `#E5C353` | `#FAF0C8` | `#E86A33` | `#283D1C` (vertical bars) |
| `Carp` | `M` | `4.2` | Chunky arched shoulders, long scalloped dorsal, downward **mouth barbels**, fan tail | `#7A4624` | `#D99345` | `#F7E2B8` | `#C7582C` | `#E8B84B` (gold cheek/barbels) |
| `Sunfish` | `S` | `2.6` | Rounded shallow-cove disk panfish, continuous rounded dorsal & anal fins | `#357363` | `#F0B243` | `#FCE07E` | `#E37C34` | `#EB4F2E` (coral ear-flap dot) |
| `Bluegill` | `S` | `2.7` | Compressed diamond-disk panfish, longer swept pointed pectorals, notched tail | `#275473` | `#589DC2` | `#F5BE5B` | `#4483AB` | `#1B2F5E` (navy gill-ear dot) |

### Batch 4 — Bottom / Broad-Pectoral (`Shadow_Bottom`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Goby` | `S` | `2.7` | Flat belly, wide head, perched eyes, **broad splayed fan pectorals**, twin dorsals, **rounded paddle tail** | `#6E563B` | `#C7A982` | `#F2E6CE` | `#A8845B` | `#4A3826` (pebble saddles) |

## 5. Shared 4-Bone Horizontal Spine Rig & Actions

- **Armature:** `FishRig_<Id>` (identical 4-bone naming across all 10 hero fish and 4 shadow proxies; joint spans scale proportionally with body length `L`).
- **Bone Hierarchy (head-to-tail along `+Y` in Blender → `+Z` in Roblox):**
  1. `Spine_Head` *(root, `y: -0.26L → -0.02L`)* — head, eyes, catchlights, barbels, operculum
  2. `Spine_Mid` *(child of `Spine_Head`, `y: -0.02L → +0.20L`)* — mid-trunk, dorsal & pelvic fins
  3. `Spine_Tail` *(child of `Spine_Mid`, `y: +0.20L → +0.38L`)* — caudal peduncle & anal fin
  4. `Tail_Fin` *(child of `Spine_Tail`, `y: +0.38L → +0.55L`)* — caudal fin sweep
- **Unified Continuous Skinning (`bind_spine_weights`):**
  - Every torso vertex and **every fin vertex** (dorsal, rear dorsal, adipose, anal, caudal, pectoral, pelvic, and shadow fins) shares the **exact same C0-continuous longitudinal Gaussian spine weight field** with smooth shoulder/tail ramps (`MaxWeightMismatch <= 0.006`), `Auto Normalize`, `Limit Total = 4`, `Clean (0.001)`, and `Normalize All`. This guarantees fins curve smoothly with the body during `Swim_Loop` and `Flop_Loop` without rigid plank drift or self-clipping.
  - Only rigid facial details (eyes, catchlights, barbels, nose tip, `y <= j0`) stay locked `1.0` to `Spine_Head`.
- **Rotation-Only Actions (30 FPS, 2 shared Blender 5.3 Slotted Actions `Swim_Loop` & `Flop_Loop`, zero stray `.001` clutter, analytic `BEZIER` tangents, `0` non-zero bone translation curves, `CFrame.identity` rest pose on export):**
  - `Swim_Loop` (**exact 30 frames `1..30` / 1.0s seamless BCF glide**, zero duplicate frame `31`): strictly **yaw-only (`Z`)** traveling S-wave tuned per archetype:
    - `Oval` (`Sardine`, `Herring`): `3.4° / 9.2° / 17.5° / 26.5°` @ `0° / -60° / -125° / -190°`
    - `Slender` (`Minnow`, `Anchovy`, `Smelt`): `4.0° / 11.0° / 19.5° / 27.5°` @ `0° / -62° / -128° / -194°`
    - `Disky` (`Perch`, `Carp`, `Sunfish`, `Bluegill`): `2.8° / 7.6° / 15.8° / 25.0°` @ `0° / -58° / -122° / -188°`
    - `Bottom` (`Goby`): `3.0° / 9.0° / 18.0° / 26.8°` @ `0° / -60° / -125° / -190°`
  - `Flop_Loop` (**exact 24 frames `1..24` / 0.8s C-start struggle**, zero duplicate frame `25`): periodic cubic Hermite C-start phases — compressed anticipation coil (`f1–5`) → explosive asymmetric multi-axis snap (`yaw ±15°→±50°`, `pitch ±13°/±20°/±15°/±11°`, `roll ±40°→±4°`) → counter-rebound (`f13–24`) with trailing `Spine_Tail` (`+1.6f`) and `Tail_Fin` (`+2.8f`) whip follow-through.
- **FBX Export Settings:** `add_leaf_bones=False`, `use_armature_deform_only=True`, `bake_anim=True`, `bake_anim_use_nla_strips=True`, `bake_anim_use_all_actions=False`, `bake_anim_simplify_factor=0.0`, pose bones reset to exact `CFrame.identity` at frame `0`, verified by round-trip FBX re-import.

## 6. Studio Asset Paths, Streaming & Runtime Animation Wiring

- **Hero Fish Templates (`10`, `ModelStreamingMode = Atomic`):** `ReplicatedStorage/Assets/FishModels/Common/Fish_<Id>` (`Fish_Anchovy` … `Fish_Sunfish`), `PrimaryPart = MeshPart`, `Color = (1, 1, 1)`, `SmoothPlastic`, `Anchored = true`, `CanCollide/CanQuery/CanTouch/CastShadow = false`, `AnimationController + Animator`.
- **Shadow Proxy Templates (`4`, `ModelStreamingMode = Atomic`):** `ReplicatedStorage/Assets/ShadowModels/Shadow_<Group>` (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`).
- **Shared Studio Fallback Clips (`ReplicatedStorage/Assets/Animations`):** Clean `Swim_Loop` (`Priority = Movement`, `Loop = true`) and `Flop_Loop` (`Priority = Action`, `Loop = true`) `KeyframeSequence`s.
- **Shared Animation Constants (`FishConfig.Animations`):**
  - `SwimLoop`: `rbxassetid://PASTE_SWIM_LOOP_ID` *(in Studio, `FishVisualRigUtil` automatically falls back via `RunService:IsStudio()` + `KeyframeSequenceProvider:RegisterKeyframeSequence(...)` until numeric published IDs are pasted for live servers)*
  - `FlopLoop`: `rbxassetid://PASTE_FLOP_LOOP_ID` *(same Studio fallback)*
- **Runtime Wiring (`FishVisualRigUtil`, `FishShadowVisualController`, `ShowcaseVisualController`, `NetVisualController`):**
  - `MODEL_FORWARD_OFFSET = CFrame.identity` (`-Z` forward, `+Y` up directly). Move skinned `MeshPart` (`PrimaryPart`) via `CFrame` / `workspace:BulkMoveTo` in `RenderStepped`.
  - **Idle/Hover Cadence (`FishVisualRigUtil.ComputeSwimSpeed`):** Smooth speed curve from `0.42` idle/hover floor → `1.00` cruise → `1.95+` burst/dart, multiplied by species `BaseAnimSpeed` and inverse size-tier/size-class/trophy weight (`Small` faster, `Colossal`/Trophy heavier), smoothed exponentially via `SetSwimSpeed(handle, speed, dt)`.
  - **Procedural Turn Curvature (`RunService.PreSimulation`):** Centralized, leak-free `PreSimulation` loop applies rotation-only horizontal yaw (`CFrame.Angles(0, 0, flexRad)`) to `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` per archetype stiffness (`Slender ±22°`, `Oval ±18°`, `Bottom ±16°`, `Disky ±13°`). `Spine_Head` is never mutated (eyes/snouts stay locked), and turn flex auto-damps to `0` in `Flop` mode.
  - **Surface Shadow & Underwater Hero Alignment (`FishShadowVisualController`):** Shadows sit flush on `Y = 0` (`SHADOW_SURFACE_Y = 0.015`, level `pitch = 0 / roll = 0`, exact same XZ as the fish, `0.36` shadow-only / `0.50` hero-active transparency), while nearby 3D hero swimmers (`MAX_VISIBLE_HERO_SWIMMERS = 6`) glide cleanly inside the `Y = 0` water plane directly beneath the shadow (`heroY = -(heroHalfH + shadowHalfH) + bobY`).
  - Scale rigged clones uniformly via `Model:ScaleTo(...)` and render mutations via `Highlight` (`DepthMode.Occluded`) + sparkle particles without mutating `MeshPart.TextureID`. Unmodeled rarities (`Uncommon`–`SuperRare`) fall back automatically to procedural visuals.

## 7. External Generator & Asset Paths

- **Generator Script:** `assets/blender/common_fish/generate_common_fish.py`
- **Palette Texture:** `assets/blender/common_fish/textures/common_fish_palette.png`
- **Hero FBXs (×10):** `assets/blender/common_fish/fbx/hero/Fish_<Id>.fbx`
- **Shadow Proxy FBXs (×4):** `assets/blender/common_fish/fbx/shadow/Shadow_<Group>.fbx`
- **Master Scene & QA Outputs:** `assets/blender/common_fish/common_fish_batch.blend`, `common_fish_manifest.json`, `renders/common_fish_contact_sheet.png`, `renders/common_fish_animation_qa.png`

```powershell
py ".agents\skills\blender-lpm-skill\scripts\bl.py" --script "assets\blender\common_fish\generate_common_fish.py"
```

## Related Docs
- [[Fish_Roster]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Hybrid World Art and Asset Pipeline Reference]]
- [[Sprint Board]]
