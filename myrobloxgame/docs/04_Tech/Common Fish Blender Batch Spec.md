---
title: Common Fish Blender Batch Spec
status: active
area: tech
updated: 2026-12-09
---

# Common Fish Blender Batch Spec

Technical asset specification for generating all **10 Common Fish** hero meshes, **4 silhouette-group shadow proxies**, shared palette swatch atlas + vertex colors, and shared **4-bone horizontal spine rig** (`Swim_Loop` and `Flop_Loop`) via headless **Blender 5.3** (`bpy`).

> [!IMPORTANT]
> **Binary Asset Boundary:** All heavy binary assets (`.blend`, `.fbx`, `.png` textures, renders) live strictly outside this Obsidian vault under `assets/blender/common_fish/`. Never copy `.blend`/`.fbx`/texture binaries into `myrobloxgame/`.

## 1. Coordinate, Scale & Pivot Contract

Aligned with `assets/blender/starter_island_terrain.py` (`1 BU = 1 stud`) and Roblox Studio client orientation (`ShowcaseVisualController.luau` and `FishShadowVisualController.luau`, where `CFrame.lookAt` faces `-Z` and tail offsets toward `+Z`).

| Property | Blender Authoring Space | Roblox FBX Export (`axis_forward='-Z', axis_up='Y'`) |
|---|---|---|
| **Forward (Nose)** | `+Y` | `-Z` (Roblox forward) |
| **Back (Tail)** | `-Y` | `+Z` (tail direction) |
| **Up (Dorsal)** | `+Z` | `+Y` (world up) |
| **Right** | `+X` | `+X` (pure `-90° X`, det = `+1`, zero mirroring) |
| **Scale** | `1 Blender unit = 1 stud` (`scale == (1,1,1)`) | Import with `Scale Unit = Stud` (or run script with `--meter-scale` for `0.28 m/stud` Meter import) |
| **Origin / Pivot** | `(0, 0, 0)` at center of mass (`Spine_Head`–`Spine_Mid` seam) | Balanced pivot for net catch, hand-hold, and showcase orbit |

## 2. Triangle Budgets & Mesh Hygiene

| Asset Class | Target Tris | Hard Cap | Rules |
|---|---|---|---|
| **Hero Caught / Showcase Meshes (×10)** | **340 – 620 tris** | `< 900 tris` | Closed watertight manifold lofted body + solid-thickness low-poly fins (no zero-thickness single-sided planes) + raised stylized low-poly eyes. Crisp flat shading matching starter island terrain. |
| **Shadow Proxies (×4 silhouette groups)** | **90 – 140 tris** | `< 180 tris` | Flattened top-down silhouette (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`), single dark swatch, bound to the same 4-bone spine so shadows stay species-anonymous while hinting at body class. |
| **Automated QA Gate** | — | `0` errors | Applied All Transforms (`loc=0, rot=0, scale=1`), triangulated, `0` non-manifold edges, `0` degenerate faces, mathematically verified positive signed volume (outward normals) per closed shell. |

## 3. Palette UV & Vertex-Color Mapping

Because Roblox Studio's `MeshPart` renderer ignores raw FBX vertex colors unless backed by a texture, every mesh receives **both**:
1. **Shared Palette Swatch Atlas UV:** A procedurally generated `512×256` PNG (`textures/common_fish_palette.png`, 32×32 px flat tiles with inset UV sampling to avoid mip bleed), linked to single material `MAT_CommonFishPalette` and embedded in each `.fbx` (`embed_textures=True`).
2. **Vertex Color Attribute (`Col`):** `BYTE_COLOR` on `CORNER` domain mirroring the exact same swatch colors for Blender viewport/shading inspection and downstream tools.

## 4. The 10 Common Fish — 4 Silhouette Batches

All `Id`s and `SizeClass` values match `src/ReplicatedStorage/Shared/FishConfig.luau` and [[Fish_Roster]].

### Batch 1 — Oval Swimmers (`Shadow_Oval`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Sardine` | `S` | `2.6` | Sleek compact oval, single small dorsal, deeply forked tail | `#3B6285` | `#B8CBD9` | `#EEF4F8` | `#8EA7B8` | `#233A52` (lateral glint) |
| `Herring` | `M` | `3.5` | Fuller oval cruiser with deeper keel belly, crisp forked tail | `#2E667A` | `#C7D8E2` | `#F2F7FA` | `#7F9FB0` | `#E0B85C` (eye ring) |

### Batch 2 — Slender Darters (`Shadow_Slender`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Minnow` | `S` | `2.2` | Smallest dart-like fusiform body, rounded nose, soft fork tail | `#5E7348` | `#B8C29E` | `#EAEAD8` | `#9CA686` | `#3A4032` (lateral stripe) |
| `Anchovy` | `S` | `2.4` | Ultra-slender needle-darter, blunt overhanging snout, deep fork | `#354C6E` | `#CBD7E3` | `#EDF2F7` | `#8E9EB3` | `#9ABFE0` (silver band) |
| `Smelt` | `S` | `2.8` | Sleek elongated body with signature small **adipose fin** behind dorsal | `#4E8C88` | `#C8E0DF` | `#F0F8F8` | `#A4C7C9` | `#74B5B0` (cool sheen) |

### Batch 3 — Deeper / Arched / Disky (`Shadow_Disky`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Perch` | `M` | `3.6` | Arched back, **split double dorsal** (spiny front + soft rear), notched tail | `#4F6B36` | `#D9B64E` | `#F2E5B6` | `#DF6D3B` | `#324422` (vertical bars) |
| `Carp` | `M` | `4.2` | Heavy arched shoulders, plump belly, long continuous dorsal, tiny mouth barbels | `#7C5332` | `#C88D48` | `#ECD3A2` | `#B35834` | `#54361F` (scale ridge) |
| `Sunfish` | `S` | `2.6` | Rounded shallow-cove disk panfish, continuous rounded dorsal & anal fins | `#4B7F6E` | `#E6A83E` | `#F7CE5B` | `#D97C36` | `#E85B2E` (ear-flap spot) |
| `Bluegill` | `S` | `2.7` | Compressed diamond-disk panfish, longer pointed pectorals, notched tail | `#356480` | `#6298B5` | `#F0BA58` | `#5286A6` | `#1E3566` (navy gill flap) |

### Batch 4 — Bottom / Broad-Pectoral (`Shadow_Bottom`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Goby` | `S` | `2.7` | Flat belly, wide head, perched eyes, **broad splayed pectorals**, twin dorsals, **rounded paddle tail** | `#7E684C` | `#B89D76` | `#E5D7BC` | `#9E7F5A` | `#54422E` (pebble saddles) |

## 5. Shared 4-Bone Horizontal Spine Rig & Actions

- **Armature:** `FishRig` (identical bone naming across all 10 hero fish and 4 shadow proxies; joint spans scale proportionally with body length `L`).
- **Bone Hierarchy (head-to-tail along `-Y` in Blender → `+Z` in Roblox):**
  1. `Spine_Head` *(root, `y: +0.26L → +0.02L`)* — head, eyes, operculum, pectoral fin roots
  2. `Spine_Mid` *(child of `Spine_Head`, `y: +0.02L → -0.20L`)* — mid-trunk, dorsal & pelvic fins
  3. `Spine_Tail` *(child of `Spine_Mid`, `y: -0.20L → -0.38L`)* — caudal peduncle & anal fin
  4. `Tail_Fin` *(child of `Spine_Tail`, `y: -0.38L → -0.54L`)* — caudal fin sweep
- **Skinning Rules:** Deterministic smooth longitudinal weights normalized to `1.0` (max 4 influences per vertex); fin vertices lock cleanly to their parent spine segment to avoid fin shearing.
- **Rotation-Only Actions (30 FPS, 2 shared Slotted Actions `Swim_Loop` & `Flop_Loop`, zero stray `.001`/`Action_Group_*` clutter, smooth `BEZIER` tangents, zero location/scale curves, `CFrame.identity` rest pose on export):**
  - `Swim_Loop` (**exact 30 frames `1..30` / 1.0s seamless BCF glide**, zero extra duplicate frame `31`): strictly **yaw-only (`Z`)** traveling S-wave with analytic cubic Hermite-Bezier handles (`1, 3, ..., 29, 30`) and per-archetype BCF (subcarangiform / carangiform) envelopes:
    - `Oval` (`Sardine`, `Herring`): `4.0° / 10.0° / 18.0° / 27.0°` @ `0° / -60° / -125° / -190°`
    - `Slender` (`Minnow`, `Anchovy`, `Smelt`): `4.5° / 11.5° / 20.0° / 29.0°` @ `0° / -62° / -128° / -194°`
    - `Disky` (`Perch`, `Carp`, `Sunfish`, `Bluegill`): `3.2° / 8.0° / 16.5° / 26.0°` @ `0° / -58° / -122° / -188°`
    - `Bottom` (`Goby`): `3.0° / 9.5° / 18.5° / 27.5°` @ `0° / -60° / -125° / -190°`
  - `Flop_Loop` (**exact 24 frames `1..24` / 0.8s energetic caught wriggle**, zero extra duplicate frame `25`): **3-axis asymmetric double-snap** struggle with analytic cubic Hermite-Bezier handles (`1, 3, ..., 23, 24`) combining tight-phase C-curve lateral yaw (`±14° → ±26° → ±38° → ±48°`), dorsal/ventral body arch pitch (`X: ±12° / ±18° / ±14° / ±10°`), and heavy flank-to-flank body roll (`Y: ±36°` head → `±16°` mid → `±8°` tail).
- **FBX Export Settings:** `add_leaf_bones=False`, `use_armature_deform_only=True`, `bake_anim=True`, `bake_anim_use_nla_strips=True`, `bake_anim_use_all_actions=False`, `bake_anim_simplify_factor=0.0`, active action cleared and all pose bones reset to identity transform at frame `0` prior to export.

## 6. Studio Asset Paths & Shared Animation IDs

- **Hero Fish Templates:** `ReplicatedStorage/Assets/FishModels/Common/Fish_<Id>` (`Fish_Anchovy`, `Fish_Bluegill`, `Fish_Carp`, `Fish_Goby`, `Fish_Herring`, `Fish_Minnow`, `Fish_Perch`, `Fish_Sardine`, `Fish_Smelt`, `Fish_Sunfish`)
- **Shadow Proxy Templates:** `ReplicatedStorage/Assets/ShadowModels/Shadow_<Group>` (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`)
- **Shared Animation Constants (`FishConfig.Animations`):**
  - `Swim_Loop`: `rbxassetid://PASTE_SWIM_LOOP_ID` *(guarded by `FishConfig.IsValidAnimationId` until numeric ID is pasted)*
  - `Flop_Loop`: `rbxassetid://PASTE_FLOP_LOOP_ID` *(guarded by `FishConfig.IsValidAnimationId` until numeric ID is pasted)*
- **Runtime Wiring Notes (`FishVisualRigUtil`, `ShowcaseVisualController`, `NetVisualController`, `FishShadowVisualController`):**
  - Move the skinned `MeshPart` (`PrimaryPart`) directly via `CFrame` / `workspace:BulkMoveTo` (exact identity rotation `-Z` forward, `+Y` up; avoids Studio's `+90° X` FBX `Model.WorldPivot` offset and prevents bone-fighting).
  - Scale rigged clones uniformly via `Model:ScaleTo(...)` so nested `Bone` offsets stay aligned.
  - Ensure `Animator` under `AnimationController` after parenting to the workspace, and render mutations with `Highlight` (`DepthMode.Occluded`) + sparkle particles without mutating `MeshPart.TextureID`.
  - Unmodeled species (`Uncommon`–`SuperRare`) fall back automatically to procedural showcase, haul, and shadow visuals.

## 7. External Generator & Asset Paths

- **Generator Script:** `assets/blender/common_fish/generate_common_fish.py`
- **Palette Texture:** `assets/blender/common_fish/textures/common_fish_palette.png`
- **Hero FBXs (×10):** `assets/blender/common_fish/fbx/hero/Fish_<Id>.fbx`
- **Shadow Proxy FBXs (×4):** `assets/blender/common_fish/fbx/shadow/Shadow_<Group>.fbx`
- **Master Scene & QA Outputs:** `assets/blender/common_fish/common_fish_batch.blend`, `common_fish_manifest.json`, `renders/common_fish_contact_sheet.png`

```powershell
& "C:\Program Files (x86)\Steam\steamapps\common\Blender\blender.exe" --background --python "c:\Users\Felix\Desktop\ROBLOX GAME DEV\assets\blender\common_fish\generate_common_fish.py"
```

## Related Docs
- [[Fish_Roster]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Hybrid World Art and Asset Pipeline Reference]]
- [[Sprint Board]]
