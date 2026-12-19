---
title: Sunny Island
status: active
area: world
updated: 2026-12-18
---

# Sunny Island

## 1. Overview & Design Goals
`Sunny Island` is the calm starter island in **Horizon** (see [[Story_Bible]]) where players first meet **Barnaby** and Nori, learn net casting, sell catches to the Fishmonger, display favorites in showcase pools, and launch their first boats. See [[Concept_Summary]], [[Net Casting System]], [[Fish Spawner System]], [[Fish_Roster]], [[Economy and Showcase System]], and [[Boats and Travel]].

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

## 4b. 10-Player Plot Wings (`Workspace.SunnyIsland.PlayerPlots`)
Flanking the central hub (`X ∈ [-52, +52]`) across two `26 × 12` wooden coastal bridges (`WestHubBridge` / `EastHubBridge` at `Z ∈ [0, +12]`) sit **10 strictly even-sized player plots** (**5 West, 5 East**), structured with locked `Anchors` and art-swappable `BlockoutShell` containers for the final stylized island pass:

- **Modular Grid:** `52 × 52` build pad (`topY = 3.0`, grounded `botY = -20.0`), `12`-stud inter-plot art buffers (`64`-stud pitch), `12`-stud front coastal promenade (`Z ∈ [0, +12]`, `topY = 2.8`), `6`-stud beach skirt (`Z ∈ [-6, 0]`, `topY = 1.6`), `16`-stud south backing coastal ridge reserve (`Z ∈ [+64, +80]`), and `28`-stud outer cape endcaps (`|X| ∈ [384, 412]`).
- **Plot Coordinates (inner-to-outer, facing `-Z` North, all pads `Z ∈ [+12, +64]`):**
  - **West Wing (`Plot_W1`–`Plot_W5`, `PlotId = 1..5`):** `PlotOrigin` at `X = -102, -166, -230, -294, -358`, `Y = 3.0`, `Z = 38.0` (`X ∈ [-384, -76]`).
  - **East Wing (`Plot_E1`–`Plot_E5`, `PlotId = 6..10`):** `PlotOrigin` at `X = +102, +166, +230, +294, +358`, `Y = 3.0`, `Z = 38.0` (`X ∈ [+76, +384]`), leaving `27–30+` studs of open channel east of `BoatDockPad` / `BoatSpawnMarker`.
- **Standardized Per-Plot Contract (`CollectionService` tag `"PlayerPlot"`):**
  - **`Anchors` (locked):** `PlotOrigin` (`PrimaryPart`), `BuildBounds` (`52 × 28 × 52`), `PlotSpawnAnchor`, `OwnerSignAnchor`, `ShowcaseAnchors` (`Slot1`–`Slot3` launch + `Slot4`–`Slot6` expansion), and `CastingEdgeAnchor`.
  - **`BlockoutShell` (art-swappable):** `GroundPad`, `BoundaryTrim`, `ZoneGuides` (Entry, Showcase, Cabin, Decor Yard), `OwnerSignPost`, and `PersonalPier` (`12 × 18` at `Z ∈ [-18, 0]`, `topY = 2.6`, pilings to `-18.0`, `Y = 1.2` swim step).

---

## 4c. Connected Open-World Sea (`Workspace.OuterWaters`)
Sunny Island connects seamlessly to the `3,600 × 4,400` open-world sea (`Workspace.OuterWaters`), outer zones (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`), Supply Rafts, and low-poly underwater seabed; see [[Island Blockout and Map Spec]] and [[MAP LAYOUT DRAWING]] for the canonical spatial layout and zone polygons.
