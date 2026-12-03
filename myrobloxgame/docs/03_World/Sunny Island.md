---
title: Sunny Island
status: active
area: world
updated: 2026-12-03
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
| `TerrainBlockout.SunnyCoveWater` | `Part` | `(0, -1, -72)` | `140 × 2 × 90` | Calm starter cove (top `Y = 0`, `CanCollide = false`, `CanQuery = true`) | Tag: `"Water"`; `ZoneId = "SunnyIsland"`, `MaxShadows = 9`, `RespawnDelay = 3` |
| `TerrainBlockout.SandyBeach` | `Part` (Cylinder) | `(0, -1, 20)` | `6 × 104 × 104` (`Orientation = (0, 0, 90)`) | Walkable shore ring (`top Y = 2.0`) | Collidable shore geometry |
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

## 4b. Connected Outer Waters (`Workspace.OuterWaters`)
Four `CanCollide = false`, `CanQuery = true` water volumes north of [[Lantern Harbor]] feed mid/endgame fish spawns, each paired with an anchored Floating Supply Raft (`NetShopAnchor`, `MaxBuyDistance = 36`, `NetShopPrompt` `MaxActivationDistance = 30`):

| Water Part | Position | Size (studs) | Tags, Attributes & Paired Supply Raft |
|---|---|---|---|
| `DriftshoreWater` | `(0, -1, -680)` | `180 × 2 × 130` | Tag: `"Water"`, `ZoneId = "Driftshore"`, `MaxShadows = 10` • Raft: `DriftshoreSupplyRaft` (`Iron`, `BubbleNet`, `MagnetNet`) |
| `BluewideWater` | `(0, -1, -830)` | `200 × 2 × 130` | Tag: `"Water"`, `ZoneId = "Bluewide"`, `MaxShadows = 10` • Raft: `BluewideSupplyRaft` (`Steel`, `StormNet`) |
| `DeepReefWater` | `(0, -1, -990)` | `220 × 2 × 140` | Tag: `"Water"`, `ZoneId = "DeepReef"`, `MaxShadows = 9` • Raft: `DeepReefSupplyRaft` (`NightNet`, `ChainNet`) |
| `SunkenReachWater` | `(0, -1, -1160)` | `240 × 2 × 150` | Tag: `"Water"`, `ZoneId = "SunkenReach"`, `MaxShadows = 8` • Raft: `SunkenReachSupplyRaft` (`Silver`, `GoldenNet`) |

---

## 5. Retiring Temporary `DevTestWater`
`Workspace.SunnyIsland` replaces the temporary `DevTestWater` setup:
- `FishSpawnerService` automatically discovers `SunnyCoveWater` via its `"Water"` tag (`ZoneId = "SunnyIsland"`).
- `NetCastingService` and `NetAimPreview` recognize both `SunnyCoveWater` (`"Water"` tag) and `OceanBackdrop` (`Name = "Water"`).
- `DevTestWater.luau` and `DEV_SPAWN_TEST_WATER` have been retired.
