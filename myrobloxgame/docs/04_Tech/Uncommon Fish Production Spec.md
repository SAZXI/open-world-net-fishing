---
title: Uncommon Fish Production Spec
status: active
area: systems
updated: 2026-12-14
---

# Uncommon Fish Production Spec (10-Species Batch 2)

End-to-end production specification for all **10 Uncommon fish species** (`RarityRank = 2`) covering game systems, economy & Showcase math, biomechanical swimming kinematics, stylized 3D archetypes & 5-role palettes, and shared 4-bone rig/animation wiring.

See [[Fish_Roster]], [[Rarity_Tiers]], [[Fish Spawner System]], [[Economy and Showcase System]], [[Common Fish Blender Batch Spec]], [[Fish Animation and Locomotion Reference]], and [[Cute Stylized Fantasy Fish Design Reference]].

> [!IMPORTANT]
> **Binary Asset Boundary & Lore Guardrails:** All `.blend`, `.fbx`, `.png`, and manifest files live strictly outside Obsidian under `assets/blender/uncommon_fish/`—never inside `myrobloxgame/`. Keep all canonical `FishConfig` IDs, `ZoneId`s, `PlayerProfile_v1`, and `RemoteEvent` contracts unchanged (canonical setting is the **Drift Isles** / *Nori's List*, never retired pitch lore).

---

## 1. Roster Identity, Zones, Nets & Progression Hooks

### Canonical Uncommon Roster (`FishConfig.Order` Indices `11–20`)
All values verified directly against `src/ReplicatedStorage/Shared/FishConfig.luau`:

| Order | Id | Display Name | Zones | `SizeClass` | Base Value (C) | Weight (kg) | `SpawnWeight` | Flavor |
| :---: | :--- | :--- | :--- | :---: | ---: | :---: | :---: | :--- |
| 11 | `Mullet` | Mullet | `SunnyIsland`, `LanternHarbor` | `M` | `1,100` | `1.0–2.6` | `9` | Known for joyful leaps across calm cove water at golden hour. |
| 12 | `Butterfish` | Butterfish | `SunnyIsland`, `LanternHarbor` | `M` | `1,150` | `0.8–2.2` | `9` | Smooth, gleaming scales that catch the soft glow of dock lanterns. |
| 13 | `Bass` | Bass | `SunnyIsland` | `M` | `1,200` | `1.4–3.8` | `8` | A proud cove hunter that lurks in the deeper shadows past the pier. |
| 14 | `Trout` | Trout | `SunnyIsland` | `M` | `1,250` | `1.3–3.5` | `8` | Sleek and speckled, preferring the clearest currents off Sunny Island. |
| 15 | `Catfish` | Catfish | `SunnyIsland` | `L` | `1,350` | `2.2–5.6` | `6` | Whiskered and mellow, resting peacefully along the sandy floor. |
| 16 | `SunCarp` | Sun Carp | `SunnyIsland` | `L` | `1,400` | `1.8–4.6` | `6` | Its scales shine brighter on sunny days. |
| 17 | `Mackerel` | Mackerel | `LanternHarbor` | `M` | `1,200` | `1.4–3.8` | `8` | Fast blue-green stripes built for cruising the breezy harbor channel. |
| 18 | `Garfish` | Garfish | `LanternHarbor` | `M` | `1,250` | `1.2–3.4` | `8` | Long and needle-quick, gliding just beneath the harbor ripples. |
| 19 | `Snapper` | Snapper | `LanternHarbor` | `L` | `1,300` | `2.0–5.0` | `7` | A rosy-finned harbor prize loved by quay cooks and collectors alike. |
| 20 | `LanternFish` | Lantern Fish | `LanternHarbor` | `M` | `1,300` | `1.5–4.0` | `6` | Follows the harbor lights home at night. |

- **`FishConfig.LegacyIdMigrations` (Uncommon mappings preserved for `PlayerProfile_v1` compatibility):**
  - `LanternBream -> LanternFish`
  - `AmberFlounder -> SunCarp`
  - `TidepoolSnapper -> Snapper`
  - `CoralMackerel -> Mackerel`

### Starter Zone Pool, Net Gate & Progression Integration
- **Starter-Zone Exclusivity:** `SunnyIsland` (`SunnyCoveWater`) and `LanternHarbor` (`LanternHarborWater`) remain strictly `Common` (`Rank 1`) and `Uncommon` (`Rank 2`); `Unusual+` (`Rank >= 3`) species are excluded from starter waters.
- **Net Gate (`NetConfig`):** Unlocked by the **Rope Net** (`Rope`, `RarityCapRank = 2`, Capacity `8`), and catchable by all higher main-ladder and inherited special side nets.
- **`AutoSellWeave` Enchant Interaction:** Unmutated `Common` and `Uncommon` catches are eligible for automatic `AutoSellWeave` liquidation while keeping mutated or trophy specimens safely in inventory.
- **Quest, Story & Fish Book Hooks:**
  - `Bass` → Island NPC quest `Sunny_Bass2` & Season 1 episode trigger `S1_E03`.
  - `Mackerel` → Season 1 episode trigger `S1_E04`.
  - `LanternFish` → Harbor NPC quest `Harbor_LanternFish1` & Season 1 episode trigger `S1_E05` (plus Dusk/Night `Lantern` & `Star` mutation boosts).
  - **Fish Book Starter Milestones:** Completing Uncommon entries drives the `SunnyIsland`, `LanternHarbor`, and `AllStarter` discovery milestones in [[Fish Book]].

---

## 2. Economy, Size Tiers, `1 in X` Odds & Showcase Output

### Value Scaling & Unified Luck
- **Tier Baseline (`+5x` scale stacked on `10x` economy baseline):** Uncommon mean `BaseValue = 1,250 C` (`2.5x` Common mean `500 C`), spanning `1,100 C` (`Mullet`) to `1,400 C` (`SunCarp`).
- **Catch Value Formula (`FishConfig.ComputeEstimatedValue`):**
  - `withinTierWeightMult = 0.90 + 0.20 * ((weight - tierMin) / (tierMax - tierMin))`
  - `estimatedValue = max(1, round(BaseValue * withinTierWeightMult * SizeTier.ValueMult * totalMutationMult))`
- **Unified Luck Scaling (`luckDelta = max(0, effectiveLuck - 1.0)`):**
  - **Rarity Weight:** Uncommon (`RarityRank = 2`) scales by `effectiveLuck ^ ((2 - 1) * 0.45) = effectiveLuck ^ 0.45`.
  - **Size Tier Tilt:** Higher Luck suppresses `Small` (`0.85x` value, divided by `1 + 0.35 * luckDelta`) and boosts `Big` (`1.35x` value, `1 + 0.45 * luckDelta`), `Huge` (`2.00x` value, `1 + 0.85 * luckDelta`), and `Colossal` (`3.50x` value, `min(5.0, 1 + 1.40 * luckDelta)`).
  - **Roaming Trophy Floor:** Roaming Trophy shadows exclude `Small` and `Normal`, guaranteeing `Big+` rolls in the top `35%` weight range.

### `1 in X` Odds & Showcase Pool Income (`EconomyConstants` / `FishConfig.ComputeCatchOdds`)
- **Base Rarity Denominator:** `RARITY_ODDS_DENOM.Uncommon = 5`.
- **Showcase Per-Second Formula:**
  - `baseCPS = clamp(floor(sqrt(oddsDenom) + 0.5), 1, 25000)`
  - 40-minute storage cap: `cap = max(500, rate * 2400)` (`Lv. 5` Showcase Pool applies `1.5x` rate multiplier).

| Example Uncommon Catch | `oddsDenom` (`1 in X`) | Lv. 0 Rate (`Coins/sec`) | Lv. 0 Cap (40m) | Lv. 5 Rate (`1.5x`) | Lv. 5 Cap (40m) |
| :--- | :---: | ---: | ---: | ---: | ---: |
| **Normal Unmutated Uncommon** | `1 in 5` | `2 /sec` | `4,800 C` | `3 /sec` | `7,200 C` |
| **Big Gold Uncommon** | `1 in 2,976` | `55 /sec` | `132,000 C` | `83 /sec` | `199,200 C` |

> [!NOTE]
> Always treat `src/ReplicatedStorage/Shared/FishConfig.luau` as the single source of truth whenever rebalancing per-species `[MinWeight, MaxWeight]`, `BaseValue` overrides, or `SpawnWeight` values.

---

## 3. Swimming Kinematics & Behavior by Species

### Biomechanical BCF Scaling Laws (Ground Truth for Rig & Runtime Tuning)
- **Velocity–Frequency Relation (Bainbridge / Wardle):** $U = \frac{3}{4} L f - \frac{4}{3} L$ (tail-beat frequency $f$ drives cruise speed $U$ proportionally to body length $L$).
- **Traveling Midline Wave:** $Y(x, t) = A(x)\,\sin(kx - \omega t)$ with progressive amplitude envelope $A(x)$ growing smoothly from steady anterior head recoil to peak caudal sweep.
- **Amplitude & Strouhal Scaling:** Peak tail amplitude scales with body length ($A \propto L$, dimensionless $a/L$ tapering from `0.24` on small nimble species down to `0.13` on larger cruisers); maximum tail-beat frequency scales inversely with length ($f_{\max} \propto L^{-0.51}$); efficient propulsion stays inside Strouhal number $\mathrm{St} = fA/U \in [0.2, 0.4]$.
- **Acceleration & Pacing:** Burst/escape starts trigger a ~`+34%` tail amplitude jump; burst-and-coast glides save energy and break robotic motion; schooling species (`Mullet`, `Mackerel`, `Butterfish`) draft in neighboring wakes with gentle cohesion oscillation.

### 10-Species Kinematics & Roblox Spawner Translation

| Species | Biological Counterpart | Locomotion Mode | Quantitative Kinematic Baseline | Roblox Spawner & Runtime Translation (`FishConfig` / `FishShadowVisualController`) |
| :--- | :--- | :--- | :--- | :--- |
| **`Trout`** | Rainbow / Brook Trout | Subcarangiform | Steady `1.5–3.0 BL/s` cruise, rhythmic rear-half wave, agile stream darts | Medium cruise (`2.4–2.8 studs/s`), `8–13` stud legs, brief `1.8–2.8s` glides, brisk turn response |
| **`Bass`** | Largemouth / Coastal Bass | Subcarangiform (ambush) | Calm hover → explosive C-start strike (`+34%` amp), stiffer shoulders | Slower patrol (`1.8–2.2 studs/s`), longer `2.8–4.5s` ambush pauses near pier edges, sudden burst leg |
| **`Catfish`** | Channel / Coastal Catfish | Subcarangiform–Anguilliform benthic | Broad slow sinuous wave (`0.8–1.5 BL/s`), heavy low-frequency sweep | Slowest benthic cruiser (`1.5–1.9 studs/s`), wide `7–12` stud low turns, long `3.0–5.0s` rests |
| **`Mullet`** | Striped Coastal Mullet | Carangiform cruiser | Brisk steady `2.2–3.5 BL/s` schooling glides + occasional surface breach | Brisk cruiser (`2.6–3.2 studs/s`), long `10–15` stud legs, short `1.2–2.2s` pauses, frequent surface wake ripples |
| **`Butterfish`** | Atlantic Butterfish | Carangiform (compressed) | Stiff tall oval torso, rapid fluttering caudal peduncle, tight school cohesion | Smooth steady `2.1–2.6 studs/s`, tight circular cove/harbor loops, `1.5–2.5s` hover pauses |
| **`SunCarp`** | Golden Koi / Carp | Subcarangiform cruiser | Majestic low-frequency tail sweep (`1.0–1.8 BL/s`), stately turning radius | Calm heavyweight cruise (`1.8–2.2 studs/s`), `9–14` stud gentle arcs, `2.5–4.0s` unhurried drifts |
| **`Mackerel`** | Atlantic / Pacific Mackerel | Carangiform–Thunniform | Continuous high-cadence `3.0–5.0 BL/s` stiff-body cruising, rarely stops | Fastest harbor cruiser (`3.0–3.8 studs/s`), long `12–18` stud channel legs, minimal `0.8–1.5s` pauses, crisp wake cues |
| **`Snapper`** | Mangrove / Coastal Snapper | Carangiform | Deep firm torso, deliberate rear-third propulsion, cautious hover near structures | Deliberate `1.9–2.4 studs/s`, `8–12` stud harbor-wall legs, `2.4–3.8s` watchful pauses |
| **`LanternFish`** | Myctophid / Harbor Lanternfish | Subcarangiform (nocturnal) | Gentle drifting glide (`1.2–2.0 BL/s`), soft rhythmic tail beat near harbor lights | Calm nocturnal drift (`1.7–2.2 studs/s`), `7–11` stud smooth paths, `2.2–3.6s` glowing hover pauses |
| **`Garfish`** | Coastal Needlefish / Garfish | Anguilliform–Subcarangiform | Slender undulating ribbon wave (`2.5–4.2 BL/s`), darting straight-line skims | Agile spear darter (`2.9–3.6 studs/s`), straight `11–17` stud surface skims, `1.2–2.2s` still-stick pauses, sharp surface ripples |

---

## 4. Stylized 3D Design, 5-Role Palettes & Export Contract

### Proportions, Hygiene & Export Rules
- **Moderated `2.5-to-3-Head` Stylized Proportions:** Keep silhouettes expressive and charming without turning fish into over-bulky barrels or bug-eyed spheres (matching our refined Common fish standard in [[Common Fish Blender Batch Spec]]).
- **Geometry & Hygiene:** Closed watertight manifold 14-ring lofted body (`≥ 3` transverse edge loops per spine joint), longitudinally segmented beveled solid-thickness fins (`add_segmented_medial_fin`, zero single-sided planes, zero coplanar overlapping faces), tucked glossy eyes with subtle off-white catchlights, hero target **`500–750` tris** (hard cap `< 900` tris), shadow proxies **`110–150` tris** (hard cap `< 180` tris).
- **Scale & Coordinate Contract:** `1 BU = 1 stud`, Blender **`-Y` nose (front)** / `+Y` tail / `+Z` dorsal → FBX export with `axis_forward='-Z', axis_up='Y'` so Studio imports **nose directly at `-Z`**, tail at `+Z`, up at `+Y` (`MODEL_FORWARD_OFFSET = CFrame.identity`).

### 5 Blender Archetype Templates & 5 Shadow Proxies
1. **Fusiform Cruisers** → `Mackerel`, `Mullet` *(paired with **`Shadow_Oval`**)* and `Trout` *(paired with **`Shadow_Slender`** in live `FishConfig`)*
2. **Deep / Compressed** → `Bass`, `Snapper`, `Butterfish` *(explicitly **no pelvic fins** for accurate oval-disk anatomy)*, `SunCarp` *(paired with **`Shadow_Disky`**)*
3. **Benthic Whiskered** → `Catfish` *(flat sandy belly, wide flattened head, 2–3 pairs of stylized downward mouth barbels; paired with **`Shadow_Bottom`**)*
4. **Elongated Spear** → `Garfish` *(elongated needle-beak snout, rear-set dorsal & anal fins opposite each other; paired with new **`Shadow_Spear`** proxy)*
5. **Nocturnal Bioluminescent** → `LanternFish` *(rounded blunt snout, larger glossy night eyes, subtle ventral photophore accents & glowing lure/flank dots; paired with **`Shadow_Slender`**)*

### Complete 5-Role Cozy Fantasy Palette Table

| Species | Archetype | Shadow Proxy | Target Length (studs) | Dorsal Anchor | Mid Flank | Light Belly | Fin Tone | Focal / Glow Accent |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`Mullet`** | Fusiform Cruiser | `Shadow_Oval` | `3.2` | `#2F586E` | `#A8C4D4` | `#F0F6FA` | `#7494A6` | `#E6C46A` (golden iris ring) |
| **`Butterfish`** | Deep / Compressed | `Shadow_Disky` | `2.8` | `#4A6B8C` | `#CEDEEB` | `#FAF8EE` | `#9AB5CC` | `#F5D678` (warm butter-gold sheen) |
| **`Bass`** | Deep / Compressed | `Shadow_Disky` | `3.8` | `#2C4D2A` | `#6E9454` | `#EDEAD0` | `#537340` | `#1E331D` (bold dark lateral blotches) |
| **`Trout`** | Fusiform Cruiser | `Shadow_Slender` *(live `FishConfig`)* | `3.6` | `#345E4C` | `#8FB8A4` | `#F2EDE0` | `#7C9C86` | `#E87684` (rosy lateral stripe & speckles) |
| **`Catfish`** | Benthic Whiskered | `Shadow_Bottom` | `4.4` | `#3E4A59` | `#7A8A99` | `#DCE2E6` | `#586675` | `#C99D68` (warm whisker barbels) |
| **`SunCarp`** | Deep / Compressed | `Shadow_Disky` | `4.3` | `#B85324` | `#F2A238` | `#FCE8A8` | `#E36F2D` | `#FFE066` (sunlit dorsal crest glint) |
| **`Mackerel`** | Fusiform Cruiser | `Shadow_Oval` | `3.7` | `#1C4B75` | `#7DB8CC` | `#F0F7FC` | `#4E7E99` | `#143252` (crisp wavy tiger-back stripes) |
| **`Garfish`** | Elongated Spear | `Shadow_Spear` | `4.5` | `#1F5E66` | `#8CC9C4` | `#EFFAF9` | `#5DA19E` | `#4EF0D8` (aqua-mint beak & tail glint) |
| **`Snapper`** | Deep / Compressed | `Shadow_Disky` | `4.1` | `#A6383E` | `#E37868` | `#FCE3D4` | `#CC474B` | `#F5C25B` (warm golden eye & fin rim) |
| **`LanternFish`** | Nocturnal Biolum. | `Shadow_Slender` | `3.1` | `#1F2B52` | `#46629E` | `#BBD0F2` | `#354C82` | `#7BF5FF` (clamped cyan photophore dots) |

### Color Encoding & Mutation Survival
- Write vertex colors to `mesh.color_attributes["Col"]` (`BYTE_COLOR`, `CORNER`) strictly via **`.color_srgb`** alongside a shared `512×256` flat-swatch PNG atlas (`Closest` interpolation, `MAT_UncommonFishPalette`, embedded in `.fbx`).
- Keep Studio templates strictly at **`MeshPart.Color = Color3.new(1, 1, 1)`** and **`Material = Enum.Material.SmoothPlastic`** so Roblox does not darken textures.
- Keep `LanternFish` emissive accents clamped cleanly (optional subtle `SurfaceAppearance` or small focal swatch) so all 10 mutations and dual-mutation blends (`Highlight` + sparkle particles) remain unmistakable even under dark `Shadow` or vivid `Rainbow`.

---

## 5. Shared 4-Bone Rig, Animation Tuning & Studio Runtime Guardrails

### Shared 4-Bone Spine Rig (`FishRig_<Id>`)
- **Exact Bone Chain:** `Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin` (`CFrame.identity` rest pose at frame `0`, `add_leaf_bones = False`, `use_armature_deform_only = True`, rotation-only curves, `bake_anim_simplify_factor = 0.0`).
- **Topology & Skinning Hygiene:**
  - `≥ 3` evenly spaced transverse edge loops straddling every bone joint seam (`Head/Mid`, `Mid/Tail`, `Tail/Fin`).
  - Unified C0-continuous longitudinal spine weights shared identically across torso and all segmented fins (`Auto Normalize`, `Limit Total = 4`, `Normalize All`, `Clean (0.001)`).
  - Strict **`Spine_Head = 1.0`** weight lock on eyes, off-white catchlights, `Garfish` elongated beak, and `Catfish` mouth barbels so delicate head landmarks never warp.

### Archetype Animation Envelopes (`Swim_Loop` 30f / `Flop_Loop` 24f)

| Archetype | Species | `Swim_Loop` (30f = `1.0s`, Yaw Only) Amps (`Head / Mid / Tail / Fin`) | `Swim_Loop` Phase Lag | `Flop_Loop` (24f = `0.8s`, Rotation-Only C-Start) |
| :--- | :--- | :--- | :--- | :--- |
| **Fusiform Cruiser** | `Trout`, `Mackerel`, `Mullet` | `3.4° / 9.2° / 17.5° / 26.5°` *(Mackerel `0.90x` stiffer)* | `0° / -60° / -125° / -190°` | Short coil (`f1–5`) → explosive asymmetric whip (`yaw ±15°→±50°`, `pitch ±13°..±20°`, `roll ±40°→±4°`) + trailing tail lag (`+1.6f` / `+2.8f`) |
| **Deep / Compressed** | `Bass`, `Snapper`, `Butterfish`, `SunCarp` | `2.8° / 7.6° / 15.8° / 25.0°` | `0° / -58° / -122° / -188°` | Tighter torso curl, strong lateral flank roll + crisp caudal follow-through |
| **Benthic Whiskered** | `Catfish` | `3.2° / 9.5° / 18.2° / 26.8°` | `0° / -60° / -125° / -190°` | Heavy slower-feeling C-bend arch + wide tail slap |
| **Elongated Spear** | `Garfish` | `3.8° / 11.2° / 19.8° / 27.5°` | `0° / -62° / -128° / -194°` | High-flex sinusoidal ribbon whip while keeping `Spine_Head` beak rigid |
| **Nocturnal Biolum.** | `LanternFish` | `3.6° / 10.0° / 18.5° / 27.0°` | `0° / -60° / -125° / -190°` | Snappy compact C-start struggle with luminous flank flash |

### Studio Runtime Pipeline & Non-Negotiable Guardrails
- **Dynamic Speed & Size Scaling (`FishVisualRigUtil.ComputeSwimSpeed`):** Smoothly drives `AnimationTrack:AdjustSpeed` from the `0.42` idle/hover floor up through cruise (`1.00`) and burst/dart (`1.95+`), scaled by species `BaseAnimSpeed` and inversely by size tier (`Small 1.14x` → `Colossal 0.74x`) and Trophy (`0.80x`).
- **Priority Crossfading (`AdjustWeight`):** `Swim_Loop` on `Movement`, `Flop_Loop` on `Action`; smooth `0.15–0.22s` crossfades when hauled fish clear `Y = 0`.
- **Zero Bone-Fighting (`RunService.PreSimulation`):** All root `MeshPart` transforms batch through `workspace:BulkMoveTo` in `RenderStepped`; additive rotation-only turn curvature (`CFrame.Angles(0, 0, flexRad)`) runs strictly inside `RunService.PreSimulation` on `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (leaving `Spine_Head` locked `0°`, auto-damped to `0` in `Flop` mode).
- **Streaming, Mobile Budgets & Water Rules:**
  - `ModelStreamingMode = Enum.ModelStreamingMode.Atomic` on all Uncommon hero & `Shadow_Spear` templates; `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false`.
  - Respect `MAX_VISIBLE_HERO_SWIMMERS = 6` + Showcase + active Haul cap.
  - Keep `Y = 0` `SmoothPlastic` water planes and `Y = -0.20` `OceanBackdrop` untouched; seat shadows flush at `SHADOW_SURFACE_Y = 0.015` (level `pitch = 0 / roll = 0`, zero detached XZ offset) with hero swimmers seated cleanly beneath (`heroY = -(heroHalfH + shadowHalfH) + bobY`).

---

## 6. Imported Studio Asset Paths & Verified Wiring Status (`2026-12-14`)

Verified read-only in Roblox Studio Edit mode (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, `PlaceId = 0`):
- **Imported Hero Models (`10/10` Verified):** `ReplicatedStorage/Assets/FishModels/Uncommon/` → `Fish_Bass`, `Fish_Butterfish`, `Fish_Catfish`, `Fish_Garfish`, `Fish_LanternFish`, `Fish_Mackerel`, `Fish_Mullet`, `Fish_Snapper`, `Fish_SunCarp`, `Fish_Trout`.
- **Imported Shadow Proxy (`1/1` Verified):** `ReplicatedStorage/Assets/ShadowModels/Shadow_Spear` (`Size = 0.68 × 0.18 × 4.61`).
- **Shared Asset Integrity (`11/11` Pass):** Every model contains a single skinned `MeshPart` (`PrimaryPart = self`), embedded palette `TextureID = rbxassetid://92681502944653`, exact 4-bone chain (`Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin`), `AnimationController` + `Animator`, `ModelStreamingMode = Atomic`, and `-Z` forward / `+Y` up identity rotation (`(0, 0, 0)`).
- **Live Luau Wiring (`10/10` Resolution):** `FishConfig.luau` (`ShadowGroupId` includes `"Spear"`, `ArchetypeBehaviors.Spear`, all 10 entries under `HeroFolder = "Uncommon"` with `Trout → Shadow_Slender` and `Garfish → Shadow_Spear`) and `FishVisualRigUtil.luau` (dynamic `FishModels[HeroFolder]` cloning, `Color = (1, 1, 1)` + `SmoothPlastic` normalization, `Highlight` `FillTransparency = 0.92`, and `TURN_FLEX_PROFILES.Spear` ±22° `PreSimulation` curvature leaving `Spine_Head` rigid) are synced byte-for-byte with Studio and consumed automatically by `FishShadowVisualController`, `ShowcaseVisualController`, and `NetVisualController`.

## Related Docs
- [[Fish_Roster]]
- [[Rarity_Tiers]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Common Fish Blender Batch Spec]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Sprint Board]]
