---
title: Tides, Day-Night, and Weather
status: draft
area: systems
updated: 2026-11-30
---

# Tides, Day-Night, and Weather

## 1. Overview & Cozy Atmosphere Goals
A gentle, server-authoritative world rhythm gives **Sunny Island** and **Lantern Harbor** changing light, calm tides, and cozy starter weather with subtle fishing nudges—never sudden hazards or punishment in early zones.

See [[Concept_Summary]], [[Roadmap]], [[Fish Spawner System]], [[Sunny Island]], [[Lantern Harbor]], and [[RemoteEvent Contracts]].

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

## 4. Simple Cozy Weather (`Clear`, `Breezy`, `LightRain`, `Misty`)
The server rolls a new weather duration (`240–420s`) and weighted weather state (`Clear 45%`, `Breezy 25%`, `LightRain 18%`, `Misty 12%`) automatically:

| Weather | Roll Weight | Client Visuals | Server Fishing Modifiers |
|---|---|---|---|
| `Clear` | `45%` | Crisp sky & standard `Atmosphere` (`Density = 0.30`) | Neutral baseline |
| `Breezy` | `25%` | Subtle drifting wind-leaf/sea-spray particle wisps | `+0.04x` catch luck |
| `LightRain` | `18%` | Soft camera-tracked client rain `ParticleEmitter`, overcast `Atmosphere` | `+0.06x` catch luck, `+50%` `Bubble` mutation weight |
| `Misty` | `12%` | Warm hazy `Atmosphere` (`Density = 0.44`, `Haze = 2.0`), soft ambient glow | `+0.05x` catch luck, `+35%` `Gold` mutation weight |

### Studio Debug Commands (`RunService:IsStudio()`)
- `/time dawn|day|dusk|night` — Jump server clock anchor to the selected phase.
- `/weather clear|breezy|rain|misty` — Force server weather state.
- `/tide low|mid|high` — Force server tide phase.

---

## 5. Minimal HUD Indicator (`WorldStatusHUD`)
- **Top-Left Frosted Pill (`WorldStatusPill`):** Positioned at `UDim2.fromOffset(232, 16)` (`216 × 36`, cleanly `10px` to the right of `LicensePill` with zero overlap against `LicensePopover` or the top-right pills).
- Displays a time-phase colored indicator dot and compact summary text: `"Day • Clear • High Tide"`.
- Clicking `WorldStatusPill` toggles a compact `WorldStatusPopover` (`232, 58`) showing current Time, Weather, Tide, and active fishing modifiers (closes on click or `Esc`).

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/WorldEnvironmentConfig`: Frozen config for `DAY_LENGTH_SECONDS`, `TIDE_CYCLE_SECONDS`, time phases, lighting presets, tide modifiers, weather weights/modifiers, and `World` remote names.
2. `ServerScriptService/World/WorldEnvironmentService` + `NetCastingServer`: Server world clock/tide/weather loop, `RequestWorldState` (`2.0s` debounce), `WorldStateChanged` broadcasts, Studio debug commands (`/time`, `/weather`, `/tide`), and modifier getters.
3. `ServerScriptService/NetCasting/FishSpawnerService` + `NetCastingService`: Apply active Tide + Weather luck & mutation weight nudges cleanly during catch rolls.
4. `StarterPlayerScripts/World/WorldEnvironmentController`, `WorldStatusUiController`, and `WorldClient.client`: Smooth 60fps `Lighting`/lantern/lighthouse interpolation, client rain/breeze particles, subtle cove water tint/shimmer, and `WorldStatusHUD` pill + popover.
