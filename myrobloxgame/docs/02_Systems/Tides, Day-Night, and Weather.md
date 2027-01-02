---
title: Tides, Day-Night, and Weather
status: active
area: systems
updated: 2026-12-28
---

# Tides, Day-Night, and Weather

## 1. Overview & Atmosphere Goals
A server-authoritative world rhythm drives lighting, calm tides, and weather modifiers across **Sunny Island**, **Lantern Harbor**, and all **4 outer sea zones** (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`)—staying gentle and cozy near shore while delivering dramatic `Squall` storms in deep outer waters and composing cleanly with [[World Events]].

See [[Concept_Summary]], [[Roadmap]], [[Fish Spawner System]], [[World Events]], [[Sunny Island]], [[Lantern Harbor]], and [[RemoteEvent Contracts]].

---

## 2. Day/Night Cycle (`DAY_LENGTH_SECONDS = 900`)
- **Server Clock Anchor (Zero 60Hz Replication):** The server tracks a canonical clock anchor (`clockTime` at `serverTime`) and broadcasts `WorldStateChanged` on player join, phase changes, or debug overrides. Clients advance and interpolate `Lighting.ClockTime`, `Lighting.Brightness`, `Ambient`, `OutdoorAmbient`, and `Lighting.Atmosphere` smoothly each frame using `workspace:GetServerTimeNow()`.
- **4 Lighting Phases (15 Real-World Minutes per Full Day):**
  | Phase | `ClockTime` Window | Atmosphere & Feel |
  |---|---|---|
  | `Dawn` | `05:30 – 07:30` | Warm peach/gold horizon, rising morning mist |
  | `Day` | `07:30 – 17:30` | Bright clear coastal sun (`Brightness = 3.0`) |
  | `Dusk` | `17:30 – 19:30` | Amber sunset glow, lanterns warm up |
  | `Night` | `19:30 – 05:30` | Cozy moonlit blue sky (`Brightness = 1.15`, readable water & shadows) |
- **Lantern & Lighthouse Glow:** Clients smoothly scale existing `SunnyIsland` and `LanternHarbor` dock, `LanternArch`, stall, and `HarborLighthouse` `PointLight`s from `0.25x` daytime standby → `0.85x` at `Dawn`/`Dusk` → `1.35x` at `Night` (with `HarborLighthouse.BeaconCore.PointLight` pulsing gently around `1.5x` at night).

---

## 3. Tides (`Low`, `Mid`, `High` — `TIDE_CYCLE_SECONDS = 450`)
- **Gentle 7.5-Minute Cycle:** Cycles smoothly through `Low → Mid → High → Mid` (2 tide cycles per in-game day).
- **Buoyancy & Dock Safety Rule:** The authoritative water raycast and boat buoyancy plane **remains fixed at `Y = 0`** (`BoatConfig.WATER_SURFACE_Y = 0`) so boats, `BoatSpawnMarker`s, docks, and `FishSpawnerService` probes never clip or desync. Tides express visually via subtle client water tint/transparency shifts and gentle shoreline shimmer/foam cues.
- **Subtle Fishing Modifiers:**
  - `Low`: `+10%` `Moss` mutation weight (exposed tidepool/kelp edge feel)
  - `Mid`: Neutral baseline (`+0%`)
  - `High`: `+0.08x` catch luck nudge (respects equipped net rarity caps)

---

## 4. Weather (`Clear`, `Breezy`, `LightRain` [Sunshower], `Rain`, `Squall` + Stackable `Fog/Mist`)

Presentation rules: Storm Surge uses the Squall lighting and cloud preset while active, even over Clear or Sunshower. Its visual override does not alter the underlying weather, Mist, or catch modifier calculation. Ordinary Squall crossfades from sheltered vertical rain into slanted offshore rain; ribbons spawn near the view and travel in world space. Underwater and Reduced Motion suppress storm flashes. Visual review: from a fixed Sunny Island pier camera compare Clear, Sunshower, Rain, regular Squall and Storm Surge; then sail across the shelter boundary with Mist on/off. Check the pier, fish shadows, underwater transition, and fallback graphics. These visual checks are not implied by a successful Argon build.
The server rolls a weighted base weather state (`Clear 36%`, `Breezy 24%`, `LightRain 16%`, `Rain 14%`, `Squall 10%`) automatically (`240–420s` normal duration; `180–270s` for `Squall`) and independently rolls the stackable **`hasMist`** Fog/Mist layer (`Dawn 35%`, `Day 18%`, `Dusk 35%`, `Night 25%`) so mist combines naturally with any base weather (see [[Frolicgame Roblox Weather System Reference]]):

| Weather | Roll Weight | Client Visuals | Server Fishing Modifiers |
|---|---|---|---|
| `Clear` | `36%` | Crisp sky, light clouds, faint distant high-altitude sky wisps | Neutral baseline |
| `Breezy` | `24%` | Stylized sweeping/looping wind `Trail` ribbons (region-harmonized) + wind-driven `GlobalWind` sway & drifting wisps | `+0.04x` catch luck |
| `LightRain` *(Sunshower)* | `16%` | Bright sunlit sky & fluffy pastel clouds, sparse thin vertical `VelocityParallel` rain streaks + warm region-tinted rising sparkles (day/dawn/dusk) | `+0.06x` catch luck, `+50%` `Bubble` mutation weight |
| `Rain` *(Overcast)* | `14%` | Cool slate-blue overcast lighting & gentle desaturation, steady vertical rain streaks, thicker cloud cover, moderate swells (`Amp = 1.15`) | `+0.08x` catch luck, `+40%` `Bubble` weight, `+75%` `Storm` weight |
| `Squall` *(Thunderstorm)* | `10%` | Sheltered cozy overcast rain (`Rate = 130`, warm lanterns `1.25x`) in Sunny/Harbor; heavy wind-slanted diagonal rain, dark teal-gray storm clouds & haze (`BrightnessMult = 0.56`), multi-fork sky lightning (`4.5–9.5s`), outer-sea Gerstner swells (`Amp = 2.20`), & 4-point boat wave coupling in outer waters | `+0.14x` catch luck, `+250%` `Storm` mutation weight (`3.50x`), `+35%` `Bubble` weight (`1.35x`) |
| `Fog/Mist` *(`hasMist`, stackable)* | `18–35%` by time phase | Stacks cleanly over any base weather (`Misty`, `Misty Breeze`, `Misty Sunshower`, `Misty Rain`, `Misty Squall`): adds `+0.13` `Atmosphere.Density`, `+2.1` `Haze`, `+0.35` `Glare`, and a luminous region-tinted horizon mist veil (moonlit at night) | Stacks `+0.05x` catch luck and `+35%` `Gold` mutation weight |

### 4a. Unique Per-Region Atmosphere Coloring (`ZoneMapConfig.ZONES[id].Atmosphere`)
`WorldEnvironmentController` samples the player's active region (`ZoneMapConfig.GetAtmosphereProfileAtPosition`) and smoothly crossfades (`~2.5s` exponential damping) `Atmosphere` (`Color`, `Decay`, `Density`, `Haze`, `Glare`, `Offset`), `Lighting`, subtle `ColorCorrectionEffect` tint/saturation, `Terrain.Clouds`, and wind-ribbon/sparkle colors across all 6 Horizon regions—while attenuating cleanly at `Night` and preserving fish shadow & rarity legibility:

| Region | Atmospheric Identity | Horizon & Mist Palette |
|---|---|---|
| `SunnyIsland` | Sunlit Golden-Turquoise Cove | Warm sunlit cream-sky horizon, crisp coastal blue decay, golden wind ribbons & sparkles |
| `LanternHarbor` | Warm Honey-Amber Maritime Inlet | Soft apricot-amber haze & glare harmonizing with harbor lanterns and lighthouse beacon |
| `Driftshore` | Crisp Seafoam Salt-Air | Refreshing mint-turquoise mist, coastal teal decay, pale seafoam wind ribbons |
| `Bluewide` | Vast Cobalt Open Sea | High-visibility horizon azure, deep cobalt decay, crisp silver-white wind ribbons |
| `DeepReef` *(Deep Rift)* | Cool Indigo-Jade Rift Haze | Elevated cool teal-indigo haze & depth, ocean-indigo decay, cool aqua-indigo ribbons |
| `SunkenReach` | Abyssal Violet-Slate Twilight | Moody twilight lavender-slate horizon, deep plum-indigo decay, pale violet-cyan ribbons |

---

## 4b. Hybrid Ocean Wave System (`OceanWaveMath` + `OceanWaveVisualController`)

A deterministic, client-rendered **Hybrid Ocean Wave** architecture keeps sheltered island coves calm at `Y = 0` while driving weather- and surge-reactive `EditableMesh` Gerstner waves and 4-point boat hull sampling in outer seas—with **zero server-to-client wave replication**, zero changes to `PlayerProfile_v1` or `ReplicatedStorage/Remotes/World`, and `BoatConfig.WATER_SURFACE_Y = 0` preserved for gameplay authority.

### Fixed-Frequency 4-Wave Gerstner Spectrum (`g = 32.0`)
Wavelengths (`L`) and angular frequencies (`omega = sqrt(g * 2π / L)`) are permanently locked across all weather/event states (zero phase snapping/rewinding), with `tMod = workspace:GetServerTimeNow() % wave.Period` preventing long-uptime float drift. Per-wave steepness is clamped `q <= 0.85` and total steepness `sum(k * A * q) <= 0.90` so crests never self-intersect. Analytical normals use right-handed `normalize(Binormal × Tangent)` (`+Y` up).

| Wave | Role | `L` (studs) | `Dir (X, Z)` | `Weight` | `SteepRatio` | `Period` |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Primary Swell | `120.0` | `(0.866, 0.500)` | `0.48` | `0.30` | `4.854s` |
| 2 | Cross Swell | `72.0` | `(0.422, 0.906)` | `0.28` | `0.25` | `3.760s` |
| 3 | Wind Chop 1 | `38.0` | `(-0.500, 0.866)` | `0.16` | `0.20` | `2.732s` |
| 4 | Wind Chop 2 | `20.0` | `(0.940, -0.342)` | `0.08` | `0.15` | `1.982s` |

### Weather & M4 Ocean Surge Wave Profiles (`~3.5s` Smooth Transition)
When an M4 Ocean Surge (`[[World Events]]`) is in `Warning` (`35%` blend) or `Active` (`100%` blend), `OceanWaveMath.ResolveTargetProfile` uses a **non-downgrading envelope** (`math.max(weather, surge)` for Amplitude, Steepness, and UV Scroll Speed) so surges never calm down a rougher weather state while still blending their bioluminescent `EmissiveStrength` and `EmissiveTint` (`MoteColorStart`), returning `EmissiveStrength` cleanly to `0` on `Idle`.

| Source | ID | `Amplitude` (studs) | `Steepness` | `UvScrollSpeed` | `EmissiveStrength` (Warn / Active) |
| --- | --- | --- | --- | --- | --- |
| Weather | `Misty` | `0.18` | `0.15` | `0.03` | `0 / 0` |
| Weather | `Clear` | `0.25` | `0.20` | `0.05` | `0 / 0` |
| Weather | `Breezy` | `0.55` | `0.42` | `0.11` | `0 / 0` |
| Weather | `LightRain` *(Sunshower)* | `0.75` | `0.52` | `0.15` | `0 / 0` |
| Weather | `Rain` | `1.15` | `0.64` | `0.19` | `0 / 0` |
| Weather | `Squall` | `2.20` | `0.85` | `0.28` | `0 / 0` |
| M4 Surge | `GlowtideSurge` | `0.90` | `0.55` | `0.14` | `0.35 / 1.00` |
| M4 Surge | `NightDrift` | `0.65` | `0.46` | `0.12` | `0.20 / 0.55` |
| M4 Surge | `DeepFrenzy` | `1.25` | `0.65` | `0.18` | `0.25 / 0.70` |
| M4 Surge | `StormSurge` | `3.00` | `0.92` | `0.36` | `0.25 / 0.65` |

### Spatial Smoothstep Attenuation & Circular Shelters
- **Outer Ramp (`GetSmoothOuterFactor`):** C1 cubic smoothstep ($3t^2 - 2t^3$) from `Z >= -560` (`0`) to `Z <= -650` (`1`), yielding `baseScale = 0.08 + 0.92 * smoothOuter`.
- **Circular Shelters (Frozen Data — `StreamingEnabled`-Safe):**
  - **`SunnyIsland`:** Center `(0, -25)`, `InnerRadius = 120`, `OuterRadius = 190`, `DepressCove = true`.
  - **`LanternHarbor`:** Center `(0, -495)`, `InnerRadius = 105`, `OuterRadius = 160`, `DepressCove = true`.
  - **`DriftIsland`:** Center `(0, -1120)`, `InnerRadius = 88`, `OuterRadius = 140`, `DepressCove = false` *(calm shoreline waves flush at `Y = 0`)*.
  - **`RiftRingIsland`:** Center `(-520, -2700)`, `InnerRadius = 118`, `OuterRadius = 180`, `DepressCove = false` *(sheltered atoll lagoon & raft flush at `Y = 0`)*.
  - **`SunkenIsland`:** Center `(1450, -3550)`, `InnerRadius = 110`, `OuterRadius = 170`, `DepressCove = false` *(sheltered west cliff & raft flush at `Y = 0`)*.
  - Inside any shelter's `InnerRadius` (`shelterFactor = 1`), `spatialScale` drops to **`0.04`**. Only `DepressCove = true` shelters (`SunnyIsland` & `LanternHarbor`) apply the **`-0.35 * shelterFactor`** visual `EditableMesh` depression so even peak `StormSurge` crests (`+0.12`) stay cleanly at `Y <= -0.23` under `SunnyCoveWater` and `LanternHarborWater` (`topY = 0`), while the 3 outer islands stay flush at `Y = 0`.
- **Outer Backdrop & Underwater Environment Stack:** `SeaFloorShelves` (`-12 / -20 / -30 / -45 / -65`) and `SeaFloorTiles` (`-90`) sit beneath 3 translucent `OceanDepthHazeLayers` (`Y = -15.5 / -35.0 / -68.0`, hidden locally via `LocalTransparencyModifier = 1` when the camera dives below `Y = 0`). When submerged, `WorldEnvironmentController.SetCameraUnderwaterState` composably blends per-zone volumetric `Atmosphere` (`Density 0.54–0.84`, `Haze 2.6–6.6`, tinted color/decay) and suppresses above-water rain/breeze emitters, while `OceanWaveVisualController` drives crisp foreground `DepthOfField`, light `Blur` (`1.4–4.8`), gentle `Bloom` lift, drifting zone-tinted plankton motes, and daytime shallow sun-shaft `Beam`s (paired with `WaterSwimController` swim bubbles). All 12 `OceanWaterTiles` are suppressed locally while the `EditableMesh` is active and restored cleanly on Low/Fallback.

### Mobile 3-Tier LOD, Fallback & 4-Point Boat Coupling
- **LOD Selection (`TouchEnabled` + Rolling 2s `dt` Frame-Time Monitor):**
  - **High:** `40×40` `EditableMesh` (`1,600` verts / `3,042` tris) @ `60 Hz`, `280`-stud half-extent + camera-snapped visual-only horizon skirt.
  - **Medium:** `24×24` `EditableMesh` (`576` verts / `1,058` tris) @ `30 Hz` (alternate frames), `180`-stud half-extent + horizon skirt (default starting tier on touch devices).
  - **Low / Fallback** (or `CreateEditableMesh() == nil`): Static flat visual plane at `Y = -0.20` with dual-scrolling `Texture` offsets (`OffsetStudsU/V`), locally restoring `TerrainBlockout.Water` (`Transparency = 0.20`) and outer `"Water"` slabs for seamless continuity.
- **4-Point Boat Wave Coupling (`BoatDriveController` on `RunService.PreSimulation`):** Samples `Bow`, `Stern`, `Starboard`, and `Port` hull probes via `OceanWaveMath.SampleHeight`, applying boat-tier (`0.36x–1.00x`) and `EngineUpgradeLevel` (`max(0.55, 1 - 0.05 * lv)`) scaled pitch (`±5.0°`) / roll (`±7.5°`) to `AntiFlipStabilizer.CFrame` (`PrimaryAxisOnly` free yaw preserved) and attenuated average heave to `WaterBuoyancy` (`AlignPosition`) in outer waters (`outerWaveFactor > 0.1`), smoothly damping back to exact `BoatConfig.WATER_SURFACE_Y + FloatHeight` near docks, when `targetSpeed <= 8`, or during Set-Course autopilot slowdown.
- **Live-Publishing Requirements (`EditableMesh` & PBR):**
  - Requires a **13+ ID-verified creator account** and **`Studio > Game Settings > Security > Allow Mesh / Image APIs`** enabled for live servers (otherwise clients cleanly degrade to Low/Fallback with zero errors).
  - `Lighting.LightingStyle = Enum.LightingStyle.Realistic` (`PrioritizeLightingQuality = true`, `EnvironmentDiffuseScale = 1`, `EnvironmentSpecularScale = 1`).
  - Owned PBR maps (`ColorMap`, `NormalMap`, `RoughnessMap`, grayscale `EmissiveMask`) are created strictly via `AssetService:CreateSurfaceAppearanceAsync(...)` (never writing restricted texture properties directly on `Instance.new("SurfaceAppearance")` at runtime).

### Studio Debug Commands (`RunService:IsStudio()`)
- `/time dawn|day|dusk|night` — Jump server clock anchor to the selected phase.
- `/weather clear|breezy|wind|sunshower|lightrain|rain|misty|squall|storm` — Force server base weather (`misty` sets `Clear` + `hasMist = true`).
- `/mist on|off` *(or `/fog on|off`)* — Toggle the stackable Fog/Mist layer over any active base weather.
- `/tide low|mid|high` — Force server tide phase.

---

## 5. Minimal HUD Indicator (`WorldStatusHUD`)
- **Top-Left Frosted Pill (`WorldStatusPill`):** Positioned at `UDim2.fromOffset(232, 16)` (`216 × 36`, cleanly `10px` to the right of `LicensePill` with zero overlap against `LicensePopover` or the top-right pills).
- Displays a time-phase colored indicator dot and compact summary text: `"Day • Clear • High Tide"`.
- Clicking `WorldStatusPill` toggles a compact `WorldStatusPopover` (`232, 58`) showing current Time, Weather, Tide, and active fishing modifiers (closes on click or `Esc`).

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/WorldEnvironmentConfig` & `OceanWaveMath`: Frozen config for `DAY_LENGTH_SECONDS`, `TIDE_CYCLE_SECONDS`, time phases, lighting presets, tide/weather modifiers, `World` remote names, plus the deterministic 4-wave Gerstner spectrum, weather/surge wave profiles, and circular shelter attenuation.
2. `ServerScriptService/World/WorldEnvironmentService` + `NetCastingServer`: Server world clock/tide/weather loop, `RequestWorldState` (`2.0s` debounce), `WorldStateChanged` broadcasts, Studio debug commands (`/time`, `/weather`, `/tide`), and modifier getters.
3. `ServerScriptService/NetCasting/FishSpawnerService` + `NetCastingService`: Apply active Tide + Weather luck & mutation weight nudges cleanly during catch rolls.
4. `StarterPlayerScripts/World/WorldEnvironmentController`, `OceanWaveVisualController`, `WorldStatusUiController`, and `WorldClient.client` + `Boats/BoatDriveController`: Smooth 60fps `Lighting`/lantern/lighthouse interpolation, camera-snapped `EditableMesh` ocean waves with 3-tier mobile LOD & Low/Fallback continuity, underwater camera tint/blur, distance-culled rain ripples, 4-point boat wave coupling (`PreSimulation`), and `WorldStatusHUD` pill + popover.
