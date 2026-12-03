---
title: World Events
status: active
area: systems
updated: 2026-12-03
---

# World Events — Glowtide Surge

Server-wide ocean surge event mechanics built on top of [[Tides, Day-Night, and Weather]], [[Fish Spawner System]], [[Story System]], [[Lore_and_Concept]], and [[RemoteEvent Contracts]]. *(Mechanics-only at launch: companion audio playback and animated cutscenes are deferred).*

---

## 1. Architecture & Modules
- **`ReplicatedStorage/Shared/WorldEventConfig.luau`** — Read-only (`table.freeze`) schedule, mutation/luck multipliers, colors, and countdown formatter.
- **`ServerScriptService/World/WorldEventService.luau`** — Server-authoritative state machine (`Idle` → `Warning` → `Active` → `Idle`), modifier getters (`GetFishingModifiers`, `GetHotspotSurgeModifiers`), late-join sync via `Remotes/World`, passive `StoryService.NotifyWorldEvent(nil, "M4_Glowtide")` hook, and Studio debug commands.
- **`StarterPlayerScripts/World/WorldEnvironmentController.luau` & `WorldStatusUiController.luau`** — Composable ~`3s` bioluminescent lighting/water tint (`Y = 0` untouched, `GlowtideSurgeVFX` with `CanQuery = false`), server-clock `MM:SS` countdown inside `WorldStatusPill` / `WorldStatusPopover`, and non-blocking `WorldEventToast` (`Active = false`).

---

## 2. Glowtide Surge Schedule & Gameplay Multipliers
- **Cadence:** First Warning starts **`420s–540s`** (`7–9 min`) after server startup; subsequent surges repeat **`900s–1200s`** (`15–20 min`) after each active phase ends.
- **Phase Timings:** `Warning = 20s` → `Active = 180s` (`3 min`) → `Idle`.
- **Global Fishing Boosts (all zones while `Active`):**
  - `+0.35` Bonus Luck
  - `1.45x` Mutation Chance Multiplier
  - Mutation Weight Multipliers: `Star = 4.0x`, `Rainbow = 4.5x`, `Lantern = 2.5x`
- **Deep-Trench Boost (`SunkenReach` while `Active`):**
  - Additional `+0.20` Bonus Luck (`+0.55` total)
  - Extra `1.5x` on `Star` (`6.0x` effective) & `Rainbow` (`6.75x` effective)
- **Temporary D2 Hotspot Boost (while `Active`):**
  - Server hotspot cap temporarily increases `2 → 3` (`+1`), spawn interval scales `0.5x` (`37s–55s`), `ShimmeringSchool` spawn weight doubles (`2.0x`), and an immediate surge hotspot check schedules `+2s` after activation. Extra hotspots expire naturally (respecting `soakLocks`) once the surge ends.

---

## 3. Studio Debug Chat Commands (`RunService:IsStudio()`)
- `/event glowtide [seconds]` — Starts `GlowtideSurge` immediately (`180s` default, clamped `15..600s`).
- `/event warn` — Starts the `20s` Warning countdown leading into `GlowtideSurge`.
- `/event clear` — Resets any active or warning event back to `Idle`.
