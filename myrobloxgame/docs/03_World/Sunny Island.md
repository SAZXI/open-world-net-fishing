---
title: Sunny Island
status: active
area: world
updated: 2026-12-15
---

# Sunny Island

## 1. Overview & Design Goals
`Sunny Island` is the calm starter island in the **Drift Isles** (see [[Story_Bible]]) where players first meet **Barnaby** and Nori, learn net casting, sell catches to the Fishmonger, display favorites in showcase pools, and launch their first boats. See [[Concept_Summary]], [[Net Casting System]], [[Fish Spawner System]], [[Fish_Roster]], [[Economy and Showcase System]], and [[Boats and Travel]].

- **Immediate Clarity:** Players spawn overlooking the sandy beach, main wooden fishing pier, and calm turquoise cove so the first cast takes less than 5 seconds.
- **Compact Hub Loop:** Main pier, Fish Market stall, 3 Showcase Pools, and Boat Dock sit within a 5–10 second walk of `SpawnLocation`.

---

## 2. Spatial Layout (`-Z` North = Cove / Sea, `+Z` South = Island Interior)

```mermaid
flowchart TD
    Cove["SunnyCoveWater (-Z)<br/>Tagged 'Water' (MaxShadows = 9)"]
    Ocean["OceanBackdrop (600x600 Sea)"]
    Pier["MainDock<br/>T-Pier + Lantern Post"]
    Showcase["ShowcaseSlots (West Promenade)<br/>3 Pool Pads (Slots 1, 2, 3)"]
    Market["SellingNpcPad (East Shore)<br/>Market Stall + Anchor"]
    BoatDock["BoatDockPad (East Pier)<br/>+ BoatSpawnMarker"]
    Spawn["SpawnLocation (Center)<br/>Facing -Z Toward Pier & Cove"]
    Island["SandyBeach & GrassCrown (+Z)"]

    Cove --- Ocean
    Pier --- Cove
    Market --- Pier
    Showcase --- Pier
    BoatDock --- Cove
    BoatDock --- Market
    Spawn --- Pier
    Island --- Spawn
    Island --- Market
    Island --- Showcase
```

---

## 3. Workspace Hierarchy & Blockout Dimensions (`Workspace.SunnyIsland`)
Water level in the cove sits at **`Y = 0`**, while the surrounding ocean backdrop sits slightly lower at **`Y = -0.2`** to avoid Z-fighting. Default `Baseplate` is removed during blockout.

| Object / Folder | Class | Verified Position | Verified Size (studs) | Notes | Tags & Attributes |
|---|---|---|---|---|---|
| `TerrainBlockout.Water` | `Part` | `(0, -2.2, -600)` | `1200 × 4 × 1800` | Sea backdrop (top `Y = -0.2`, `CanCollide = false`, `CanQuery = true`) | `Name = "Water"` (allows off-shore casting without spawning shadows) |
| `TerrainBlockout.SunnyCoveWater` | `Part` | `(0, -1, -72)` | `140 × 2 × 90` | Calm starter cove (top `Y = 0`, `Transparency = 0.42`, cove seafloor at `Y = -12`, `CanCollide = false`, `CanQuery = true`) | Tag: `"Water"`; `ZoneId = "SunnyIsland"` (legacy attr; runtime zone & depth resolve via `ZoneMapConfig`) |
| `TerrainBlockout.SandyBeach` | `Part` (Cylinder) | `(0, -6, 20)` | `16 × 104 × 104` (`Orientation = (0, 0, 90)`) | Walkable shore ring (`top Y = 2.0`, grounded `botY = -14.0` past `-12` shelf) | Collidable shore geometry |
| `TerrainBlockout.GrassCrown` | `Part` (Cylinder) | `(0, 2.25, 28)` | `2.5 × 74 × 74` (`Orientation = (0, 0, 90)`) | Island crown (`top Y = 3.5`) | Walkable upland geometry |
| `SpawnLocation` | `SpawnLocation` | `(0, 3.6, 18)` | `10 × 0.5 × 10` | Facing `-Z` toward `MainDock` & cove | Player spawn |
| `MainDock` | `Model` | Pier `(0, 2.5, -41)` + T-tip `(0, 2.5, -64)` | Pier `12 × 1 × 34` + Tip `24 × 1 × 12` | Deck top `Y = 3.0`, pilings, bollards, starter lantern post | Approach ramp from `SandyBeach` |
| `QuestNpcs.OldManBarnaby` | `Model` | `(-10.2, 5.0, -21.9)` | NPC blockout rig | **Barnaby** (Sunny Island angler & quest giver) | Tag: `"QuestNpc"`, `QuestNpcId = "OldManBarnaby"` |

---

## 4. Reserved Feature Pads (`Workspace.SunnyIsland.ReservedPads`)

| Pad / Anchor | Position | Notes & Tags | Purpose |
|---|---|---|---|
| `SellingNpcPad` | `(18, 2.2, -12)` | Contains `SellingNpcAnchor` `(18, 2.6, -13.5)`, `FishmongerNPC` (**Fishmonger**, `(18, 5.6, -13.8)`), `MarketCounter`, `NetRackProp` | Selling catches, Net Shop, Per-Net Upgrades, Enchant Slots, Showcase Pools, & Bait/Chum |
| `ShowcaseSlots` (`Slot1`–`Slot3`) | `(-16, 3.2, -14)`, `(-26, 3.2, -14)`, `(-36, 3.2, -14)` | `PoolWater` (`6.4 × 0.2 × 6.4`) + `PoolFrame` (`PrimaryPart`), `ShowcaseSlotPrompt` (`SlotIndex = 1\|2\|3`) | 3 passive-income showcase pool basins |
| `BoatDockPad` | `(36, 1.8, -34)` | Tag: `"BoatDock"`, `DockId = "SunnyIsland"`, `BoatPier` (`10 × 0.8 × 24`), `BoatDockSign`, `BoatSpawnMarker` at `(46, 0.2, -40)` facing `-Z` | Marina dock supporting all 6 active boats & Fast-Travel between docks |
| `RecordBoardPad` | `(-11.0, 3.5, -4.0)` | Anchored on `GrassCrown` (`BoardBacking` at `(-11.0, 6.5, -4.0)`, facing `+Z`), `RecordBoardAnchor`, `SurfaceGui`, `RecordBoardPrompt` | Live Server Crowns, Top-5 standings, and personal Career Records inspect board |

---

## 4b. Connected Open-World Sea (`Workspace.OuterWaters`)
A unified **`3,600 × 4,400`** seamless ocean surface (`X ∈ [-1100, +2500]`, `Z ∈ [-4320, +80]`) built from `12` flush `<= 1800`-stud `"Water"`-tagged `OceanWaterTiles` (`topY = 0`, `SmoothPlastic`, `CanCollide = false`, `CanQuery = true`, `0` coplanar overlap with `SunnyCoveWater` or `LanternHarborWater`), backed by `3 × 3` tiled `OceanDeepBackdropTiles` (`topY = -3.50`) and `SeaFloorTiles` (`topY = -4.00`) plus visual-only `WorldBorderMarkers` and `ZoneBorderGuides`. Zone membership, fish shadow spawning (`MaxShadows = 82` total), hotspots, and trophies resolve via `ZoneMapConfig.luau` 2D irregular polygons ([[Island Blockout and Map Spec]], [[MAP LAYOUT DRAWING]]), paired with 3 scaled, grounded greybox islands (`botY <= -4.5`) and 4 Floating Supply Rafts (`NetShopAnchor`, `MaxBuyDistance = 36`, `RequiresLineOfSight = false`):

| Outer Zone (`ZoneId`) | Polygon Region (`ZoneMapConfig`) | `MaxShadows` | Paired Scaled Island & Supply Raft |
|---|---|---|---|
| `Driftshore` | Sweeping west dome between `S2` & `S3` | `13` | `DriftIsland` `(0, 0, -1120)` (`~130×115`); Raft: `DriftshoreSupplyRaft` `(98, 1.6, -1110)` (`Iron`, `BubbleNet`, `MagnetNet`) |
| `Bluewide` | Curved east flank (`+X` to `+2500`) + north bridge over `Driftshore` (`S3` to `S4`) | `15` | Open curved sea; Raft: `BluewideSupplyRaft` `(1560, 1.6, -1100)` (`Steel`, `StormNet`) |
| `DeepReef` | Full-width wavy upper band (`S4` to `S5`, `Z ≈ -2200..-3260`) | `13` | `RiftRingIsland` `(-520, 0, -2700)` (`~180×180`); Raft: `DeepReefSupplyRaft` `(-390, 1.6, -2700)` (`NightNet`, `ChainNet`) |
| `SunkenReach` | Full-width far-north wavy band (`S5` to `Z = -4320`) | `13` | `SunkenIsland` `(+1450, 0, -3550)` (`~170×150`); Raft: `SunkenReachSupplyRaft` `(1320, 1.6, -3550)` (`Silver`, `GoldenNet`) |

---

## 5. Retiring Temporary `DevTestWater`
`Workspace.SunnyIsland` replaces the temporary `DevTestWater` setup:
- `FishSpawnerService` automatically discovers `SunnyCoveWater` via its `"Water"` tag (`ZoneId = "SunnyIsland"`).
- `NetCastingService` and `NetAimPreview` recognize both `SunnyCoveWater` (`"Water"` tag) and `OceanBackdrop` (`Name = "Water"`).
- `DevTestWater.luau` and `DEV_SPAWN_TEST_WATER` have been retired.
