---
title: Unusual Fish Production Spec
status: active
area: tech
updated: 2026-12-14
---

# Unusual Fish Production Spec (9-Species Batch 3)

End-to-end production specification for all **9 Unusual fish species** (`RarityRank = 3`: `Tilapia`, `Crappie`, `Whitefish`, `Grayling`, `Pickerel`, `Shad`, `Flounder`, `Cod`, `Sole`) covering game systems, economy & Showcase math, biomechanical swimming kinematics, stylized 3D archetypes & 5-role palettes, and shared 4-bone rig/animation wiring (including `Flounder` & `Sole` dorsoventral flatfish overrides and `Shadow_Flat`).

See [[Fish_Roster]], [[Rarity_Tiers]], [[Fish Spawner System]], [[Economy and Showcase System]], [[Common Fish Blender Batch Spec]], [[Uncommon Fish Production Spec]], [[Fish Animation and Locomotion Reference]], and [[Cute Stylized Fantasy Fish Design Reference]].

> [!IMPORTANT]
> **Binary Asset Boundary & Lore Guardrails:** All `.blend`, `.fbx`, `.png`, and manifest files live strictly outside Obsidian under `assets/blender/unusual_fish/`—never inside `myrobloxgame/`. Keep all canonical `FishConfig` IDs, `ZoneId`s, `PlayerProfile_v1`, and `RemoteEvent` contracts unchanged (canonical setting is the **Drift Isles** / *Nori's List*).

---

## 1. Roster Identity, Zones, Nets & Progression Hooks

### Canonical Unusual Roster (`FishConfig.Order` Indices `21–29`)
All values verified directly against `src/ReplicatedStorage/Shared/FishConfig.luau` (`Rarity = "Unusual"`, `RarityRank = 3`, mean `BaseValue = 3,000 C`):

| Order | Id | Display Name | Zones | `SizeClass` | Base Value (C) | Weight (kg) | `SpawnWeight` | Flavor |
| :---: | :--- | :--- | :--- | :---: | ---: | :---: | :---: | :--- |
| 21 | `Tilapia` | Tilapia | `Driftshore` | `M` | `2,700` | `0.9–2.6` | `15` | Warm-water coastal cousin cruising the sheltered inlets of Driftshore. |
| 22 | `Crappie` | Crappie | `Driftshore` | `S` | `2,850` | `0.7–2.1` | `15` | Dappled little schooler hovering quietly beneath drifting foam lines. |
| 23 | `Whitefish` | Whitefish | `Driftshore` | `M` | `3,000` | `1.4–3.8` | `14` | Clean, silver-flanked swimmer favoring the crisp outer Driftshore currents. |
| 24 | `Grayling` | Grayling | `Driftshore` | `M` | `3,150` | `1.2–3.4` | `13` | Carries a sailboat dorsal fin that glints sapphire when breaking the surface. |
| 25 | `Pickerel` | Pickerel | `Driftshore` | `M` | `3,300` | `1.8–4.8` | `12` | Patient ambush swimmer tucked along the sunlit sandbar drop-offs. |
| 26 | `Shad` | Shad | `Driftshore` | `M` | `2,750` | `1.8–4.5` | `16` | Silver coastal runners that ride the breezy Driftshore swells. |
| 27 | `Flounder` | Flounder | `Driftshore` | `M` | `2,900` | `2.0–5.2` | `15` | Rests flat along sunlit sandbars until a net drifts overhead. |
| 28 | `Cod` | Cod | `Driftshore` | `L` | `3,100` | `3.2–7.8` | `14` | A hearty cold-current traveler prized by harbor kitchens. |
| 29 | `Sole` | Sole | `Driftshore` | `M` | `3,250` | `2.4–6.0` | `13` | Glides silently across the outer shelf with ribbon-smooth fins. |

> [!NOTE]
> **Tier Boundary Clarification:** `Pike` belongs to the **Fine** tier (`RarityRank = 4`, `Order = 30`, `Bamboo` Net, `7,500 C`, `IsResisting = true`, Season 1 `S1_E09`), not Unusual. All 9 active Unusual species are `Driftshore`-exclusive and non-resisting (`IsResisting = false`).

### Outer Zone Pool, Net Gate & Progression Integration
- **Starter-Zone Exclusion:** `SunnyIsland` (`SunnyCoveWater`) and `LanternHarbor` (`LanternHarborWater`) strictly exclude `Unusual` (`RarityRank = 3`) and higher tiers; all 9 Unusual species spawn exclusively in **`Driftshore`**.
- **Net Gate (`NetConfig`):** Unlocked by the **Reed Net** (`Reed`, `Price = 110,000 C`, `ShopZoneId = "LanternHarbor"` at `HarborGearStallPad`, `RarityCap = "Unusual"`, `RarityCapRank = 3`, `Capacity = 11`, `Reach = 44`, `MaxSoakTime = 14s`, `CatchInterval = 1.8s`, `HaulDuration = 1.2s`, `Luck = 1.3`, `RingDiameter = 8.5`), and catchable by all higher main-ladder (`Bamboo` through `Silver`) and inherited special side nets.
- **`AutoSellWeave` Enchant Protection:** Unlike `Common` and `Uncommon` catches, `Unusual` (`RarityRank >= 3`) catches are exempt from automatic `AutoSellWeave` liquidation so they remain safely in the player's bag.
- **Quest, Task, Story & Fish Book Hooks:**
  - **Story Episodes (`Story System`):**
    - `Whitefish` → Season 1 episode `S1_E06` (*Slow Water*, `Driftshore` / M6 Willowbend sub-zone).
    - `Crappie` → Season 1 episode `S1_E07` (*Rain Day*, `Driftshore` / M6 Willowbend sub-zone).
    - `Sole` → Season 1 episode `S1_E08` (*Open Water*, `Driftshore`).
  - **Island NPC Quests (`Island NPC Quests`):**
    - `OldManBarnaby` Quest #4 (`Sunny_DriftshoreUnusual3` — *Where the Land Fades*): Deliver **3 Unusual Driftshore Fish** → `+37,500 C`, `+160 License XP`.
    - `HarborKeeperMira` Quest #4 (`Harbor_DriftshoreCod3` — *Supplies for the Outer Run*): Deliver **3 Cod** (`Driftshore`) → `+42,500 C`, `+175 License XP`.
  - **Daily & Weekly Tasks (`Daily Tasks`):** Drives Mid-pool `CatchUnusual_3` (Lv. 5+, `11,000 C` + `85 XP`), `DeepZoneCatch_Driftshore_6` (Lv. 7+), `Weekly_CatchUnusual_10` (Lv. 5+, `42,500 C` + `240 XP`), and `Weekly_DeepZone_25` (Lv. 7+).
  - **Fish Book (`Fish Book`):** First-discovery reward of **`4,500 C`** per Unusual species (`EconomyConstants.FISH_BOOK_DISCOVERY_REWARDS.Unusual = 4500`).

---

## 2. Economy, Size Tiers, `1 in X` Odds & Showcase Output

### Value Scaling & Unified Luck
- **Tier Baseline (`+5x` scale stacked on `10x` economy baseline):** Unusual mean `BaseValue = 3,000 C` (`2.4x` Uncommon mean `1,250 C`), spanning `2,700 C` (`Tilapia`) to `3,300 C` (`Pickerel`).
- **Catch Value Formula (`FishConfig.ComputeEstimatedValue`):**
  - `withinTierWeightMult = 0.90 + 0.20 * ((weight - tierMin) / (tierMax - tierMin))`
  - `estimatedValue = max(1, round(BaseValue * withinTierWeightMult * SizeTier.ValueMult * totalMutationMult))`
- **Unified Luck Scaling (`luckDelta = max(0, effectiveLuck - 1.0)`):**
  - **Rarity Weight:** Unusual (`RarityRank = 3`) scales by `effectiveLuck ^ ((3 - 1) * 0.45) = effectiveLuck ^ 0.90`.
  - **Size Tier Tilt:** Higher Luck suppresses `Small` (`0.85x` value, `0.80x` Showcase scale, divided by `1 + 0.35 * luckDelta`) and boosts `Big` (`1.35x` value, `1.22x` scale, `1 + 0.45 * luckDelta`), `Huge` (`2.00x` value, `1.50x` scale, `1 + 0.85 * luckDelta`), and `Colossal` (`3.50x` value, `1.85x` scale, `min(5.0, 1 + 1.40 * luckDelta)`).
  - **Roaming Trophy Floor:** Roaming Trophy shadows exclude `Small` and `Normal`, guaranteeing `Big+` rolls in the top `35%` weight range.

### `1 in X` Odds & Showcase Pool Income (`EconomyConstants` / `FishConfig.ComputeCatchOdds`)
- **Base Rarity Denominator:** `RARITY_ODDS_DENOM.Unusual = 15`.
- **Gold Single-Mutation Denominator (`totalMutWeight = 212`, `Gold.Weight = 22`):** `mutDenom = 1 / (0.14 * 22 / 212) ≈ 68.831`.
- **Showcase Per-Second Formula:**
  - `baseCPS = clamp(floor(sqrt(oddsDenom) + 0.5), 1, 25000)`
  - `rate = max(1, floor(baseCPS * yieldMult + 0.5))`
  - 40-minute storage cap: `cap = max(500, rate * 2400)` (`Lv. 5` Showcase Pool applies `1.5x` rate multiplier).

| Example Unusual Catch | `oddsDenom` (`1 in X`) | Lv. 0 Rate (`Coins/sec`) | Lv. 0 Cap (40m) | Lv. 5 Rate (`1.5x`) | Lv. 5 Cap (40m) |
| :--- | :---: | ---: | ---: | ---: | ---: |
| **Normal Unmutated Unusual** (`Cod`, etc.) | `1 in 15` | `4 /sec` | `9,600 C` | `6 /sec` | `14,400 C` |
| **Big Gold Unusual** (`15 * 68.831 * 8.33`) | `1 in 8,600` | `93 /sec` | `223,200 C` | `140 /sec` | `336,000 C` |

> [!NOTE]
> Always treat `src/ReplicatedStorage/Shared/FishConfig.luau` as the single source of truth whenever rebalancing per-species `[MinWeight, MaxWeight]`, `BaseValue` overrides, or `SpawnWeight` values.

---

## 3. Swimming Kinematics & Behavior by Species

### Biomechanical BCF Scaling Laws (Ground Truth for Rig & Runtime Tuning)
- **Velocity–Frequency Relation (Bainbridge / Wardle):** Wave speed $V = \lambda f > U$, with traveling midline wave $Y(x, t) = A(x)\,\sin(2\pi(x/\lambda - ft))$ and progressive trailing amplitude growth from steady head recoil to peak caudal sweep.
- **Amplitude & Strouhal Scaling:** Peak tail amplitude scales proportionally with body length ($A \propto L$, dimensionless $a/L$ tapering from `0.24` in small nimble swimmers down to `0.13` in larger cruisers); maximum tail-beat frequency scales inversely with length ($f_{\max} \propto L^{-0.51}$); efficient cruising clusters near Strouhal number $\mathrm{St} = fA/U \in [0.22, 0.40]$ (`~0.30` subcarangiform, `~0.34` carangiform).
- **Acceleration, Burst-and-Coast & Schooling:** Burst starts trigger a ~`+34%` tail-beat amplitude jump with phase-locked head yaw; alternating `AdjustSpeed()` bursts with coasting glides eliminates robotic loops, while schooling cruisers (`Shad`, `Crappie`, `Whitefish`) draft in neighboring wakes with gentle cohesion oscillation.

### 9-Species Kinematics & Roblox Spawner Translation

| Species | Biological Counterpart | Locomotion Mode | Quantitative Kinematic Baseline | Roblox Spawner & Runtime Translation (`FishConfig` / `FishShadowVisualController`) |
| :--- | :--- | :--- | :--- | :--- |
| **`Tilapia`** | *Oreochromis niloticus* / *O. mossambica* | Carangiform BCF + labriform pectoral hover | Linear TBF rise to burst-glide near $U_{\text{crit}}$; adult caudal aspect ratio `1.9 ± 0.20` | Calm warm-water hover (`0.42–0.65` cadence) with low-speed inlet cruising (`1.9–2.3 studs/s`), `8–12` stud paths, gentle burst-glide transitions |
| **`Crappie`** | *Pomoxis nigromaculatus* / *P. annularis* | Labriform pectoral hover → carangiform | Open-water centrarchid hoverer; compact deep torso with stiffer mid-body flex | Suspended slow-water hovering (`1.6–2.0 studs/s`), `3.0–4.5s` pauses beneath foam lines, short evasive darts (`S1_E07`) |
| **`Whitefish`** | *Coregonus clupeaformis* / *Prosopium williamsoni* | Subcarangiform BCF | Lake whitefish $U_{\text{crit}}$ `1.3–1.4 BL/s` (`50–55 cm/s`), burst `91–122 cm/s` | Graceful steady cool-current patrol (`2.3–2.7 studs/s`), `10–14` stud smooth sinusoidal legs, `1.8–2.6s` coast glides (`S1_E06`) |
| **`Grayling`** | *Thymallus arcticus* / *T. thymallus* | Subcarangiform BCF | Agile current swimmer (`213–426 cm/s` burst on `20–30 cm` adults), deftly rides eddies | Brisker subcarangiform cruise (`2.7–3.2 studs/s`), agile channel-edge banking, stronger burst legs than `Whitefish` |
| **`Pickerel`** | *Esox niger* (Chain Pickerel) | Esocid ambush fast-start + subcarangiform cruise | Slender esocid (`32–39` precaudal vertebrae); stationary hover → snappy C-start strike | Stationary sandbar-edge ambush pauses (`3.0–4.8s`) followed by snappy straight darts (`3.2–3.8 studs/s` burst) and crisp turns |
| **`Shad`** | *Alosa sapidissima* (Coastal Shad) | Carangiform BCF schooling runner | Continuous high-cadence open-swell cruising (`2.5–4.0 BL/s`), tight polarized schooling | Brisk coastal runner (`2.6–3.2 studs/s`), long `11–16` stud Driftshore swell legs, short `1.0–1.8s` pauses, wake drafting |
| **`Flounder`** | *Pleuronectiformes* (*Platichthys* / *Parophrys*) | Dorsoventral flatfish undulation + benthic bounding | Water-column skim `0.91–0.96 BL/s` (`>1.25 BL/s` burst); benthic rest pauses `0.5–3.6s` | Low steady sandbar skim (`1.5–2.0 studs/s`), `1.5–3.6s` benthic rest pauses, `PreSimulation` dorsoventral pitch wave |
| **`Cod`** | *Gadus morhua* (Atlantic Cod) | Subcarangiform BCF | Stride length `0.5–1.0 BL/beat`, up to `10 BL/s` burst; weighty $L^{-0.51}$ tail-beat cadence | Heavy rhythmic groundfish patrol (`1.9–2.4 studs/s`), slower commanding tail beats, steady `10–15` stud legs |
| **`Sole`** | *Solea solea* (Common / Dover Sole) | Dorsoventral flatfish ribbon-fin glide | Smooth undulating perimeter ribbon wave across sandy shelves (`0.7–1.1 BL/s`), calm stops | Silky shelf glide (`1.6–2.1 studs/s`), smooth curved `8–13` stud arcs, `1.4–3.2s` sandy pauses, `PreSimulation` dorsoventral pitch wave (`S1_E08`) |

---

## 4. Stylized 3D Design, 5-Role Palettes & Export Contract

### Proportions, Hygiene & Export Rules
- **Moderated `2.5-to-3-Head` Stylized Proportions:** Keep silhouettes expressive and readable (`15–20%` softer and rounder than strict realism) without ballooning into oversized spheres or bug-eyed globes, matching our refined Common and Uncommon batches.
- **Geometry & Hygiene:** Closed watertight manifold 14-ring lofted body (`≥ 3` transverse edge loops per spine joint), longitudinally segmented beveled solid-thickness fins (`add_segmented_medial_fin`, zero single-sided planes, zero coplanar overlapping faces), tucked glossy eyes with crisp off-white catchlights, hero target **`480–660` tris** (hard cap `< 900` tris), shadow proxy **`110–145` tris** (hard cap `< 180` tris).
- **Scale & Coordinate Contract:** `1 BU = 1 stud`, Blender **`-Y` nose (front)** / `+Y` tail / `+Z` dorsal → FBX export with `axis_forward='-Z', axis_up='Y'` so Studio imports **nose directly at `-Z`**, tail at `+Z`, dorsal at `+Y` (`MODEL_FORWARD_OFFSET = CFrame.identity`), verified via headless FBX round-trip re-import.

### 4 Blender Archetype Templates & 4 Shadow Proxies (`1 New` + `3 Reused`)
1. **Deep / Compressed Panfish & Cichlid (`Shadow_Disky` — reused):**
   - `Tilapia` *(plump continuous oval profile, single long continuous dorsal fin, rounded terminal snout, vertical flank bars)*
   - `Crappie` *(compact `SizeClass = S` deep compressed disc, concave S-curve forehead dip above upturned mouth, tall mirrored dorsal & anal fins, calico speckles)*
2. **Streamlined & Multi-Fin Cruisers (`Shadow_Oval` — reused):**
   - `Whitefish` *(streamlined silver salmonid, compact dorsal + rear adipose fin, small downward subterminal snout, deeply forked tail)*
   - `Grayling` *(streamlined salmonid crowned by an unmistakable tall 5–6-segment sapphire sailboat dorsal fin + adipose fin + vivid pelvic fins)*
   - `Shad` *(sleek laterally compressed silver coastal runner with deeper keel belly, single crisp dorsal, deeply forked tail, dark shoulder spot behind operculum)*
   - `Cod` *(heavy-shouldered `SizeClass = L` groundfish tapering to narrow peduncle, **three separate dorsal fins**, **two anal fins**, squared/broom-cut tail, single `Spine_Head`-locked chin barbel, pale curved lateral line)*
3. **Elongated Esocid Ambush (`Shadow_Spear` — reused from Uncommon batch):**
   - `Pickerel` *(slender tubular body, duckbill snout, bold dark vertical teardrop bar beneath the eye, interlocking chain-link flank bands, rear-set opposing dorsal & anal fins)*
4. **Asymmetrical Flatfish (`Shadow_Flat` — NEW shadow proxy, shared by both Unusual flatfish):**
   - `Flounder` *(broad rounded-diamond flatfish laid in the horizontal XZ plane with both eyes migrated onto the colored `+Y` ocular upper side, pure pale blind underside, continuous perimeter dorsal/anal fringe, tangerine ocellated spots, and wide notched/V tail)*
   - `Sole` *(graceful elongated tongue-oval flatfish in the horizontal XZ plane, both eyes on the `+Y` ocular upper side, continuous smooth ribbon dorsal/anal fringe wrapping smoothly into a rounded fan tail, warm coastal taupe mottling, and dark-tipped pectoral accent)*

### Complete 5-Role Cozy Fantasy Palette Table

| Species | Archetype | Shadow Proxy | `SizeClass` | Target Length (studs) | Dorsal Anchor | Mid Flank | Light Belly | Fin Tone | Focal / Glow Accent & Low-Poly Markings |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **`Tilapia`** | Deep / Compressed | `Shadow_Disky` | `M` | `3.5` | `#4A5D4E` | `#A8B89A` | `#F4EFE0` | `#D97F62` | `#364238` vertical bars + `#F0B854` golden cheek/iris glint |
| **`Crappie`** | Deep / Compressed | `Shadow_Disky` | `S` | `2.8` | `#2E473B` | `#9CB8AC` | `#F2F7F4` | `#5A7D72` | `#1E2B26` calico blotches + `#E6C25C` gold eye ring |
| **`Whitefish`** | Streamlined Cruiser | `Shadow_Oval` | `M` | `3.8` | `#3D5B78` | `#D0DFEB` | `#F7FAFC` | `#8FA9C2` | `#A3D9E8` ice-aqua lateral sheen + `#243647` crisp iris |
| **`Grayling`** | Streamlined Cruiser | `Shadow_Oval` | `M` | `3.9` | `#3A3E6B` | `#9BA8D4` | `#F2F3FA` | `#5E5494` | `#5EE0D4` aqua sail-dorsal spots + `#F29B7E` rose fin rim |
| **`Pickerel`** | Elongated Ambush | `Shadow_Spear` | `M` | `4.4` | `#3D5428` | `#B8C769` | `#F5F2D6` | `#8FA154` | `#233318` chain-link flank bands + dark vertical eye teardrop |
| **`Shad`** | Streamlined Cruiser | `Shadow_Oval` | `M` | `3.7` | `#2A4D6E` | `#C4D9E8` | `#F5FAFC` | `#7A9DB8` | `#1B3047` dark shoulder spot + `#7FD3F0` silver-aqua sheen |
| **`Flounder`** | Asymmetrical Flatfish | `Shadow_Flat` *(NEW)* | `M` | `3.8` | `#7A6348` | `#C7AD84` | `#F5F0E6` | `#A88B63` | `#E87A3D` tangerine ocellated spots on `+Y` ocular upper side |
| **`Cod`** | Multi-Fin Cruiser | `Shadow_Oval` | `L` | `4.7` | `#5E503F` | `#B59E7A` | `#F5EEDF` | `#8A7356` | `#F7F1E3` pale curved lateral line + `#D4A55D` chin barbel |
| **`Sole`** | Asymmetrical Flatfish | `Shadow_Flat` *(NEW)* | `M` | `3.9` | `#5C4D42` | `#A8957E` | `#F2ECE1` | `#7E6C5A` | `#302721` dark pectoral tip & speckles + `#D9C39E` ribbon edge |

### Color Encoding & Mutation Survival
- Write vertex colors to `mesh.color_attributes["Col"]` (`BYTE_COLOR`, `CORNER`) strictly via **`.color_srgb`** alongside a shared `512×256` flat-swatch PNG atlas (`Closest` interpolation, `MAT_UnusualFishPalette`, embedded in `.fbx` via `embed_textures=True`).
- Keep Studio templates strictly at **`MeshPart.Color = Color3.new(1, 1, 1)`** and **`Material = Enum.Material.SmoothPlastic`** so Roblox never double-darkens textures.
- Represent bold species markings (chain links, calico blotches, sapphire sail spots, ocellated flatfish spots, pale lateral lines) via clean faceted vertex/UV zones rather than coplanar decals so all 10 mutations, dual-mutation blends (`Highlight` + sparkle particles), and Squall lighting remain crisp.

---

## 5. Shared 4-Bone Rig, Animation Tuning & Studio Runtime Guardrails

### Shared 4-Bone Spine Rig (`FishRig_<Id>`)
- **Exact Bone Chain:** `Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin` (`CFrame.identity` rest pose at frame `0`, `add_leaf_bones = False`, `use_armature_deform_only = True`, rotation-only curves, `bake_anim_simplify_factor = 0.0`).
- **Topology & Skinning Hygiene:**
  - `≥ 3` evenly spaced transverse edge loops straddling every bone joint seam (`Head/Mid`, `Mid/Tail`, `Tail/Fin`).
  - Unified C0-continuous longitudinal spine weights shared identically across torso and all segmented fins (`Auto Normalize`, `Limit Total = 4`, `Normalize All`, `Clean (0.001)`). Crucially, `Pickerel`'s rear dorsal/anal fins skin continuously across `Spine_Tail` and `Tail_Fin`, `Grayling`'s tall sail dorsal segments across 5–6 longitudinal spans, and `Cod`'s triple dorsals + twin anals follow the spine seamlessly.
  - Strict **`Spine_Head = 1.0`** weight lock on eyes, off-white catchlights, `Pickerel`'s duckbill snout, `Cod`'s chin barbel, and `Flounder`/`Sole` migrated upper-side ocular eyes.

### Archetype Animation Envelopes (`Swim_Loop` 30f / `Flop_Loop` 24f)

| Archetype | Species | `Swim_Loop` (30f = `1.0s`) Amps (`Head / Mid / Tail / Fin`) | `Swim_Loop` Phase Lag | `Flop_Loop` (24f = `0.8s`, Rotation-Only C-Start) |
| :--- | :--- | :--- | :--- | :--- |
| **Deep / Compressed** | `Tilapia`, `Crappie` | Yaw `2.6° / 7.2° / 15.5° / 24.8°` *(Crappie stiffer mid `6.4°`)* | `0° / -58° / -122° / -188°` | Tighter torso curl, strong lateral flank roll + crisp caudal follow-through |
| **Streamlined / Multi-Fin** | `Whitefish`, `Grayling`, `Shad`, `Cod` | Yaw `3.2° / 8.8° / 17.2° / 26.2°` *(Cod heavier `2.8° / 8.0° / 16.5° / 25.5°`)* | `0° / -60° / -125° / -190°` | Short coil (`f1–5`) → explosive asymmetric whip (`yaw ±15°→±50°`, `pitch ±13°..±20°`, `roll ±40°→±4°`) + trailing tail lag (`+1.6f` / `+2.8f`) |
| **Elongated Ambush** | `Pickerel` | Yaw `2.4° / 9.8° / 18.8° / 27.2°` *(rigid `Spine_Head` snout)* | `0° / -65° / -132° / -198°` | Powerful esocid C-start whip with posterior dorsal/anal fin sync and clamped snout yaw (`±6°`) |
| **Asymmetrical Flatfish** | `Flounder`, `Sole` | Stiffened in-plane perimeter weights + `PreSimulation` **dorsoventral pitch wave** (`±4° / ±11° / ±18°`) | `0° / -62° / -128° / -194°` | Suspend dorsoventral override during `Flop_Loop` to restore full multi-axis flatfish slap and roll rebound |

### Studio Runtime Pipeline & Non-Negotiable Guardrails
- **Flatfish Dorsoventral Pitch Override (`RunService.PreSimulation`):** Because `Flounder` and `Sole` rest horizontally in XZ (`+Y` ocular side up) and real flatfish undulate dorsoventrally perpendicular to their flattened plane, rigs flagged `Flatfish = true` damp local horizontal yaw from `Swim_Loop` inside `RunService.PreSimulation` (after `Animator` evaluates `PreAnimation`) and inject a proportional local pitch wave across `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (`Bone.Transform` remains client-local and non-replicated). Suspending the override in `Flop_Loop` restores normal multi-axis flopping.
- **Dynamic Speed & Size Scaling (`FishVisualRigUtil.ComputeSwimSpeed`):** Drives `AnimationTrack:AdjustSpeed` from the `0.42` idle/hover floor up through cruise (`1.00`) and burst/dart (`1.95+` for `Pickerel`/`Grayling`), scaled by species `BaseAnimSpeed` (`Grayling 1.22`, `Shad 1.15`, `Whitefish 1.05`, `Tilapia 0.98`, `Crappie 0.92`, `Sole 0.92`, `Pickerel 0.90`, `Flounder 0.88`, `Cod 0.86`) and inversely by size tier (`Small 1.14x` → `Colossal 0.74x`) and Trophy (`0.80x`).
- **Priority Crossfading (`AdjustWeight`):** `Swim_Loop` on `Movement`, `Flop_Loop` on `Action`; smooth `0.15–0.22s` crossfades when hauled fish clear `Y = 0`.
- **Zero Bone-Fighting (`RunService.PreSimulation`):** All root `MeshPart` transforms batch through `workspace:BulkMoveTo` in `RenderStepped`; additive rotation-only turn curvature (`CFrame.Angles(0, 0, flexRad)`) runs strictly inside `RunService.PreSimulation` on `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (leaving `Spine_Head` locked `0°`, auto-damped to `0` in `Flop` mode).
- **Streaming, Mobile Budgets & Water Rules:**
  - `ModelStreamingMode = Enum.ModelStreamingMode.Atomic` on all 9 Unusual hero templates (`ReplicatedStorage/Assets/FishModels/Unusual/Fish_<Id>`) and `Shadow_Flat` (`ReplicatedStorage/Assets/ShadowModels/Shadow_Flat`); `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false`.
  - Respect `MAX_VISIBLE_HERO_SWIMMERS = 6` + Showcase + active Haul cap.
  - Keep `Y = 0` `SmoothPlastic` water planes and `Y = -0.20` `OceanBackdrop` untouched; seat shadows flush at `SHADOW_SURFACE_Y = 0.015` (level `pitch = 0 / roll = 0`, zero detached XZ offset) with hero swimmers seated cleanly beneath (`heroY = -(heroHalfH + shadowHalfH) + bobY`).

### External Generator & Asset Paths
- **Generator Script:** `assets/blender/unusual_fish/generate_unusual_fish.py`
- **Palette Texture:** `assets/blender/unusual_fish/textures/unusual_fish_palette.png`
- **Hero FBXs (×9):** `assets/blender/unusual_fish/fbx/hero/Fish_<Id>.fbx` (`Fish_Tilapia`, `Fish_Crappie`, `Fish_Whitefish`, `Fish_Grayling`, `Fish_Pickerel`, `Fish_Shad`, `Fish_Flounder`, `Fish_Cod`, `Fish_Sole`)
- **Shadow Proxy FBX (×1 new):** `assets/blender/unusual_fish/fbx/shadow/Shadow_Flat.fbx` *(reusing `Shadow_Oval`, `Shadow_Disky`, and `Shadow_Spear`)*
- **Master Scene & QA Outputs:** `assets/blender/unusual_fish/unusual_fish_batch.blend`, `unusual_fish_manifest.json`, `renders/unusual_fish_contact_sheet.png`, `renders/unusual_fish_animation_qa.png`

---

## 6. Imported Studio Asset Paths & Verified Wiring Status (`2026-12-14`)

Verified read-only in Roblox Studio Edit mode (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, `PlaceId = 0`):
- **Imported Hero Models (`9/9` Verified):** `ReplicatedStorage/Assets/FishModels/Unusual/` → `Fish_Cod`, `Fish_Crappie`, `Fish_Flounder`, `Fish_Grayling`, `Fish_Pickerel`, `Fish_Shad`, `Fish_Sole`, `Fish_Tilapia`, `Fish_Whitefish`.
- **Imported Shadow Proxy (`1/1` Verified):** `ReplicatedStorage/Assets/ShadowModels/Shadow_Flat` (`Size = 1.88 × 0.18 × 3.85`).
- **Shared Asset Integrity (`10/10` Pass):** Every model contains a single skinned `MeshPart` (`PrimaryPart = self`), embedded shared palette `TextureID = rbxassetid://122626301704957`, exact 4-bone chain (`Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin`), `AnimationController` + `Animator`, `ModelStreamingMode = Atomic`, and `-Z` forward / `+Y` up identity rotation (`(0, 0, 0)`).
- **Live Luau Wiring (`9/9` Resolution):** `FishConfig.luau` (`ShadowGroupId` includes `"Flat"`, `ShadowModelNames.Flat = "Shadow_Flat"`, `ArchetypeBehaviors.Flat`, and all 9 entries under `HeroFolder = "Unusual"`) and `FishVisualRigUtil.luau` (dynamic `FishModels[HeroFolder]` cloning, `Color = (1, 1, 1)` + `SmoothPlastic` normalization, `Highlight` `FillTransparency = 0.92`, and `TURN_FLEX_PROFILES.Flat` ±11° + `FLATFISH_PITCH_SCALE = 0.72` dorsoventral `PreSimulation` pitch remap leaving `Spine_Head` locked) are synced byte-for-byte with Studio and consumed automatically by `FishShadowVisualController`, `ShowcaseVisualController`, and `NetVisualController`.

## Related Docs
- [[Fish_Roster]]
- [[Rarity_Tiers]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Story System]]
- [[Island NPC Quests]]
- [[Daily Tasks]]
- [[Fish Book]]
- [[Common Fish Blender Batch Spec]]
- [[Uncommon Fish Production Spec]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Sprint Board]]
