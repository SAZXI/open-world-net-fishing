---
title: Island Blockout and Map Spec
status: active
area: world
updated: 2026-12-27
---

# Island Blockout and Map Spec

> **Baseline:** Use the authored `NET FISHING GAME DEV.rbxl` for current geometry. Repository-root `Fishnett.rbxl` is a source-only build and does not recreate the map. Keep redesign studies and historical layouts separate from the saved place. See [[Current Build and Next Steps]].

The current gameplay layout is the matching Studio place plus the configuration under `src/`, not any earlier diagram or proposal. Use [[Horizon Map Redesign Brief]] for the visual pilot.

## World and routes

- Six fishing regions, five islands and five configured shops/docks. Bluewide is open water; its net stock is represented at Driftshore's shop. Retired supply rafts are not part of the pilot.
- Current disk configuration spans X −1950 to 4050 and Z −6780 to 420: **6,000 × 7,200 studs**. North is negative Z. Older 3,600 × 4,400 and 4,000 × 4,800 frames are historical.
- Sunny Island → Lantern Harbor is the suggested first trip, not a gate. Driftshore, Bluewide, Deep Rift and Sunken Reach give players routes onward. Keep the current waypoints, route clearances and land exclusions. Boat upgrades should make trips easier rather than block destinations.
- Deep Rift is a design name; retain the gameplay ID `DeepReef`. Check the installed coast before applying any old ring or inlet outline.
- Keep gameplay water at **Y = 0**. Water visuals, the cast/swim boundary, and the physical seabed are separate concerns. Do not copy historical tile counts into a build; inventory the actual place.

| Region | Role and visual anchor | Seabed reference Y |
| --- | --- | ---: |
| [[Sunny Island]] | Bright starter cove, clear Market-to-pier route | −12 |
| [[Lantern Harbor]] | Lighthouse, sheltered inlet and walkable quay | −20 |
| Driftshore | Rocky shelves, pockets of sand and a clear landing | −30 |
| Bluewide | Open sailing branch, no island or dock | −45 |
| Deep Rift (`DeepReef`) | Cooler haze and one weathered stone landmark | −65 |
| Sunken Reach | Weathered spire, pillar shop and sheltered landing | −90 |

Depth values are zone references, not mandatory floor elevations. Check local hull clearance, swim exits and fishing queries against installed geometry.

## Gameplay sources

- [ZoneMapConfig](../../../src/ReplicatedStorage/Shared/ZoneMapConfig.luau): bounds, zones, depth profiles and land exclusions.
- [IslandTravelLayout](../../../src/ReplicatedStorage/Shared/IslandTravelLayout.luau): shop and dock markers, waypoints and obstacles.
- [OceanWaterQuery](../../../src/ReplicatedStorage/Shared/OceanWaterQuery.luau): gameplay water surface and blockage checks.
- [[Horizon Map Reference Index]]: supporting studies and historical drawings.
