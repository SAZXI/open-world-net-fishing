---
title: World Events
status: active
area: systems
updated: 2026-12-27
---

# World Events — Ocean Surges (M4)

See [[Fishnett World Event Design Study]] for the graphics review, proposed event transitions and original sound studies.
See [[Fishnett World Event Anticipation Plan]] for the researched Deep Frenzy participation pilot.

> **Presentation:** World Status separates time, weather and tide from event effects. Harbor Signal’s Tide Signal is a temporary announcement with the active event available afterward in World Status. End-to-end live-event presentation still needs verification. See [[Fishnett UI and HUD Design Plan]].

Server-wide ocean surge event rotation built on top of [[Tides, Day-Night, and Weather]], [[Fish Spawner System]], [[Story System]], [[Lore_and_Concept]], and [[RemoteEvent Contracts]]. *(Mechanics-only at launch: companion audio playback and animated climax cutscenes remain deferred).*

---

## 1. Architecture & Modules
- **`ReplicatedStorage/Shared/WorldEventConfig.luau`** — Read-only (`table.freeze`) config holding all 4 Ocean Surge specs (`GlowtideSurge`, `NightDrift`, `DeepFrenzy`, `StormSurge`), weighted rotation order (`ORDER`), outer-zone helper (`IsOuterZone`), colors, and countdown formatter.
- **`ServerScriptService/World/WorldEventService.luau`** — Server-authoritative state machine (`Idle` → `Warning` → `Active` → `Idle`), non-repeating weighted event rotation, expanded `GetFishingModifiers(zoneId)` and `GetHotspotSurgeModifiers()`, late-join sync via `Remotes/World`, passive `StoryService.NotifyWorldEvent(nil, "M4_Glowtide")` strictly on `GlowtideSurge` activation, and Studio `/event` debug commands cleaned up on `PlayerRemoving`.
- **`ServerScriptService/NetCasting/FishSpawnerService.luau` & `NetCastingService.luau`** — Consumes event luck, mutation chance, mutation weights, soak/bite intervals, outer-zone hotspot spawn weights, Challenge timing window forgiveness & Challenge bonus luck, and `StormNet` synergy (`IsEventActive("StormSurge")`).
- **`StarterPlayerScripts/World/WorldEnvironmentController.luau`, `OceanWaveVisualController.luau` & `WorldStatusUiController.luau`** — Composable ~`3s` lighting/water tint (`Y = 0` untouched, `GlowtideSurgeVFX` with `CanQuery = false`), per-event Gerstner wave escalation (`GlowtideSurge 0.90`, `NightDrift 0.65`, `DeepFrenzy 1.25`, `StormSurge 3.00`, non-downgrading envelope) + `SurfaceAppearance` bioluminescent `EmissiveStrength`/`EmissiveTint` (`MoteColorStart`, restoring to `0` on `Idle`, see [[Tides, Day-Night, and Weather]]), per-event mote colors & `StormSurge` outer-sea squall cues, live countdown & event label inside `WorldStatusPill` / `WorldStatusPopover`, and non-blocking `WorldEventToast` (`Active = false`).

---

## 2. Ocean Surge Schedule & Event Lineup
- **Cadence:** First Warning starts **`420s–540s`** (`7–9 min`) after server startup; subsequent surges repeat **`900s–1200s`** (`15–20 min`) after each active phase ends, picking randomly without repeating the previous event.

| Event ID | Display Name | Weight | Warn / Active | Core Fishing & World Modifiers | D2 Hotspot Boosts |
|---|---|---|---|---|---|
| `GlowtideSurge` | **Glowtide Surge** | `30` | `20s` / `180s` | `+0.35` Luck, `1.45x` Mut Chance, `Star 4.0x`, `Rainbow 2.2x`, `Lantern 2.5x`; `SunkenReach` gets `+0.20` extra Luck & `1.5x` `Star` / `1.2x` `Rainbow`; triggers `M4_Glowtide` | Cap `2 → 3`, `0.5x` interval, `2.0x` `ShimmeringSchool` weight (`70`) |
| `NightDrift` | **Night Drift** | `25` | `15s` / `150s` | `+0.20` Luck, `1.25x` Mut Chance, `0.92x` soak interval, `Bubble 2.8x`, `Frost 3.0x`; outer zones (`Driftshore`–`SunkenReach`) get `0.85x` interval & `+0.10` extra Luck | Cap `2 → 3`, `0.75x` interval, `1.25x` Shimmer weight, `1.5x` outer weight |
| `DeepFrenzy` | **Deep Frenzy** | `25` | `15s` / `150s` | `+0.18` Luck, `1.20x` Mut Chance, `0.92x` soak interval, `Coral 2.6x`, `Moss 2.4x`; outer zones get `+0.22` extra Luck (`+0.40` total), `0.90x` interval, `1.4x` `Coral` / `1.3x` `Moss` | Cap `2 → 3`, `0.65x` interval, `2.5x` outer-zone spawn weight |
| `StormSurge` | **Storm Surge** | `20` | `15s` / `150s` | `+0.22` Luck, `1.30x` Mut Chance, `0.95x` soak interval, `Storm 3.8x`, `+20%` Challenge window scale (`1.20x`), `+0.18` Challenge Good/Perfect Luck, `ForceSquallVisuals = true`, activates `StormNet` storm perk | Cap `2 → 3`, `0.70x` interval, `1.2x` Shimmer weight, `1.5x` outer weight |

---

## 3. Studio Debug Chat Commands (`RunService:IsStudio()`)
- `/event glowtide [seconds]` (or `/event surge [seconds]`) — Starts `GlowtideSurge` immediately (`180s` default, clamped `15..600s`).
- `/event nightdrift [seconds]` (or `/event drift [seconds]`) — Starts `NightDrift` immediately (`150s` default).
- `/event deepfrenzy [seconds]` (or `/event frenzy [seconds]`) — Starts `DeepFrenzy` immediately (`150s` default).
- `/event stormsurge [seconds]` (or `/event storm [seconds]`) — Starts `StormSurge` immediately (`150s` default).
- `/event warn [eventId] [seconds]` — Starts the Warning countdown for `glowtide` (default), `nightdrift`, `deepfrenzy`, or `stormsurge`.
- `/event clear` (or `/event stop`) — Resets any active or warning event back to `Idle`.

### Water particles and coastal skies
- **Glowtide Surge:** a broad mint-to-gold plankton crest that travels across neighboring patches, under warm cream cloud light and a sea-glass horizon.
- **Night Drift:** sparse silver-blue pearls that travel slowly along checked water strips; cool indigo haze against a thinner cloud layer. The real time of day still applies.
- **Deep Frenzy:** tight jade-to-coral foam clusters with two quick pulses and a lull with heavier, dark green-gray cloud cover. Actual fishing markers remain separate.
- Particles spawn from individually checked points, stay at the wave surface, and are cleared before a point is moved or disabled. Reduced Motion evens out the pulses and low effects lowers density. Sky changes blend through Terrain Clouds and Atmosphere without event geometry in the sky. Existing Squall remains dominant and Storm Surge is unchanged.
