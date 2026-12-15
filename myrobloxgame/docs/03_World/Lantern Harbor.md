---
title: Lantern Harbor
status: active
area: world
updated: 2026-12-15
---

# Lantern Harbor — Blockout & Hub Spec

## Overview & Travel Pacing
Lantern Harbor is the second island destination in the **Drift Isles** (see [[Story_Bible]]), positioned north (`-Z`) across open water from Sunny Island. It serves as an atmospheric coastal harbor hub where players meet **Mira** (the harbor keeper who tells the Glowtide legend) and **Pip**, and sail to catch Lantern Harbor's exclusive species (`Anchovy`, `Herring`, `Smelt`, `Mackerel`, `Snapper`, `Lantern Fish`, `Garfish`) alongside shared starter catches (see [[Fish_Roster]]).

- **Distance & Sail Time:** From Sunny Island's `MainDock` north tip (`Z = -70`) to Lantern Harbor's south harbor water (`Z ≈ -421`) and `HarborPier` (`Z ≈ -495`), the open-water crossing is ~350–445 studs:
  - **Rowboat (`22` studs/s):** ~16–20 seconds
  - **Dinghy (`34` studs/s):** ~10–13 seconds
- **Open-Ocean Backdrop:** Sunny Island's shared `OceanBackdrop` (`Name = "Water"`, top `Y = -0.2`, size `1200 × 4 × 1800` centered at `(0, -2.2, -600)`) bridges Sunny Cove (`Y = 0`) seamlessly across Lantern Harbor (`Y = 0`) and out through all 4 outer zones (`Z = -680` to `-1160`) with zero Z-fighting.

## Spatial Layout

```mermaid
flowchart TD
    Sunny["Sunny Island MainDock (Z = -70)"] -->|350-445 studs North -Z| Water["LanternHarborWater (Z = -421 to -505)"]
    Water --> Pier["HarborPier & LanternArch"]
    Water --> BoatDock["HarborBoatDock (East Slip, +Z Spawn)"]
    Pier --> Quay["HarborStoneQuay"]
    Quay --> Market["HarborMarketRow (Reserved Shop Pads)"]
    Quay --> Crown["HarborHillCrown"]
    Crown --> Lighthouse["HarborLighthouse Beacon (Visible from Sunny Island)"]
    West["WestBreakwater"] --- Water
    East["EastRockyHeadland"] --- Water
```

## Workspace Hierarchy & Blockout Dimensions

All harbor geometry lives under `Workspace.LanternHarbor` (all structural parts `Anchored = true`).

| Folder / Part | Role | Shape / Orientation | Size `(X, Y, Z)` | Center Position `(X, Y, Z)` | Key Properties / Attributes |
| --- | --- | --- | --- | --- | --- |
| `LanternHarborWater` | Castable harbor water zone | `Block` | `(116, 2, 84)` | `(0, -1, -463)` | Top at `Y = 0` (harbor basin floor at `Y = -20`), `Anchored = true`, `CanCollide = false`, `CanQuery = true`, `Material = SmoothPlastic`, `Color = RGB(40, 166, 218)`, `Transparency = 0.42`; CollectionService tag `"Water"`; Attributes: `ZoneId = "LanternHarbor"`, `MaxShadows = 10`, `RespawnDelay = 3` |
| `HarborStoneQuay` | Main stone waterfront promenade | `Block` | `(110, 26, 56)` | `(0, -9, -533)` | Top at `Y = 4`, grounded `botY = -22` past harbor basin floor (`CanCollide = true`) |
| `HarborHillCrown` | Elevated grassy headland behind quay | `Cylinder`, `Orientation = (0, 0, 90)` | `(4, 88, 88)` | `(0, 6, -578)` | Top at `Y = 8`, grass green (`CanCollide = true`) |
| `WestBreakwater` | Western stone seawall sheltering the cove | `Block` | `(18, 26, 92)` | `(-68, -9, -478)` | Top at `Y = 4`, grounded `botY = -22` framing `LanternHarborWater` |
| `EastRockyHeadland` | Eastern rocky point & lighthouse bluff | `Block` | `(24, 28, 96)` | `(70, -8, -486)` | Top at `Y = 6`, grounded `botY = -22`, supports `HarborLighthouse` |
| `HarborPier` | Wooden pier jutting into harbor water | `Block` | `(14, 1.5, 44)` | `(0, 2.75, -483)` | Top at `Y = 3.5`, wood plank ramp connecting down from `HarborStoneQuay` (`Y = 4`) |
| `LanternArch` | Glowing wooden & iron lantern gateway on `HarborPier` | `Model` (2 posts + crossbeam + warm lantern parts) | `~ (16, 12, 3)` | `(0, 9.5, -468)` | Warm `Neon` lantern bulbs + `PointLight` (`Brightness = 2.5`, `Range = 40`, warm amber `255, 195, 110`) |
| `HarborLighthouse` | Tall glowing coastal beacon visible from Sunny Island | `Model` (tapered tower + lantern room + beacon ring) | `~ (16, 56, 16)` | `(70, 34, -502)` | Tower reaches `Y ≈ 62`; warm glowing `Neon` beacon (`PointLight` + distant visual silhouette clear from Sunny Island's `MainDock`) |

> **No-overlap rule:** `LanternHarborWater` spans `X = ±58`, `Z = -505 to -421`, so it only touches (never intersects) `WestBreakwater` (`X = -77 to -59`), `EastRockyHeadland` (`X = 58 to 82`), and `HarborStoneQuay` (`Z = -561 to -505`). Overlap is intended only for `HarborPier`, `LanternArch`, and `HarborBoatDock`, which sit over the water. This keeps shadows from spawning under solid blockout.

### Water Zone Fish Pool (`ZoneId = "LanternHarbor"`)
`FishSpawnerService` automatically populates any part tagged `"Water"` using `FishConfig` (canonical pool in [[Fish_Roster]]). Setting `ZoneId = "LanternHarbor"` spawns:
- **Common:** `Anchovy`, `Herring`, `Smelt` (harbor-exclusive), plus shared `Carp`, `Bluegill`
- **Uncommon:** `Mackerel`, `Snapper`, `Lantern Fish`, `Garfish` (harbor-exclusive), plus shared `Mullet`, `Butterfish`

## Secondary Boat Dock (`HarborBoatDock`)

Placed on the sheltered east side of the harbor water (`X ≈ 42`, `Z ≈ -452`) so boats arriving from Sunny Island have an open slip without crowding `HarborPier`:

- **`HarborBoatDock` Folder (`Workspace.LanternHarbor.HarborBoatDock`):**
  - **`BoatDockPad`**: Wooden slip deck (`Size = (16, 1.5, 16)`, top `Y = 2.75`, connected to `HarborStoneQuay` / `EastRockyHeadland` via a walkway ramp).
  - **`BoatDockSign`**: Styled dock signpost matching Sunny Island's dock sign, containing a `ProximityPrompt` (`Name = "BoatDockPrompt"`, `ActionText = "Boat Dock"`, `ObjectText = "Lantern Harbor Dock"`, `MaxActivationDistance = 10` (same as Sunny Island's dock sign)).
  - **`BoatSpawnMarker`**: `Anchored = true`, `CanCollide = false`, `Transparency = 1` marker floating just off the slip in open water (`(32, 0.2, -434)`), oriented so spawned boats face **`+Z`** (back toward Sunny Island).

### Multi-Dock Support (`BoatService`)
`BoatService` scans registered docks (`SunnyIsland` `BoatDockPad` and `LanternHarbor` `HarborBoatDock`), validates dock proximity (`<= 16` studs) and hull-aware spawn clearance (`GetPartBoundsInBox`), supports Set-Course Auto-Sail waypoints, and enables instant **Fast Travel** between Sunny Island Marina and Lantern Harbor Dock ([[Boats and Travel]]).

### Playtest Access Finding (2026-12-13)
- During the 45-minute fresh-profile run, a swimming player at `Y = 0` could not climb directly onto `PierDeck` (top at `Y = 4`) and had to swim to the lower `BoatPier` / `BoardwalkToQuay` route (top at `Y = 3`). This is an observed world-access friction point, not yet a verified geometry defect or fix. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]] and [[Sprint Board]].

## Reserved Shop Pads (`HarborMarketRow`) & Record Board

Two storefront pads along `HarborStoneQuay` (`Y = 4`, facing `+Z` toward the pier), **Mira** (`QuestNpcs.HarborKeeperMira` at `(-11.8, 6.9, -511.9)`), and the Harbor **Career Record Board** anchor Lantern Harbor's services:
- `Workspace.LanternHarbor.ReservedPads.HarborFishBuyerPad` (`(-28, 4.25, -530)`) — **Fishmonger** (Harbor Fish Buyer stall, `IsHarborBuyer = true`)
- `Workspace.LanternHarbor.ReservedPads.HarborGearStallPad` (`(28, 4.25, -530)`) — **Pip** (Nets, Upgrades, Enchants, Bait & Outfitter Cosmetics)
- `Workspace.LanternHarbor.ReservedPads.RecordBoardPad` (`(12.0, 4.0, -511.5)`, `BoardBacking` at `(12.0, 7.0, -511.5)` facing `+Z`) — Live Server Crowns & Career Record Board (`RecordBoardPrompt`)
