---
title: Island Blockout and Map Spec
status: active
area: world
updated: 2026-12-04
---

# Island Blockout and Map Spec (Drift Isles — Season 1)

Master south-to-north spatial layout and greybox placement rules synthesized from our concept map sketch ([[MAP LAYOUT DRAWING]]), live Studio blockout geometry, [[Sunny Island]], [[Lantern Harbor]], [[Boats and Travel]], [[Fish Spawner System]], [[Fish_Roster]], [[Story_Bible]], [[Lore_and_Concept]], and [[Hybrid World Art and Asset Pipeline Reference]].

> [!IMPORTANT] Architecture & Visual Guardrails
> - **Water Surface Rule (`Y = 0`):** All castable `"Water"`-tagged zone parts stay strictly at top `Y = 0` using `SmoothPlastic` (**never** `Enum.Material.Water` on `Part`s). The shared `OceanBackdrop` (`Workspace.SunnyIsland.TerrainBlockout.Water` at `Pos=(0, -2.2, -600)`, `Size=(1200, 4, 1800)`) sits at top `Y = -0.2` above `SeaFloor` (`(0, -5.0, -600)`) to prevent Z-fighting while supporting off-shore casting (`Name = "Water"`).
> - **Raycast Exclusion Rule:** All visual emitters, hotspot rings, ambient/surge motes, and fish shadow parts must keep `CanQuery = false` and `CanCollide = false` so casting raycasts hit only water surfaces, docks, hulls, and island terrain.
> - **No-Overlap Rule:** Solid island blockouts must never intersect `"Water"`-tagged fish spawn volumes, Supply Raft `36`-stud shop radii (`MaxBuyDistance = 36`), D2 hotspot/Trophy `probeWaterPoint` margins (`EDGE_MARGIN`), or `BoatConfig.WAYPOINTS` Auto-Sail lanes.
> - **Data & Contract Compatibility:** Canonical internal `ZoneId` keys (`SunnyIsland`, `LanternHarbor`, `Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`), `PlayerProfile_v1`, and all `RemoteEvent` schemas remain unchanged (**Deep Rift** on the map sketch maps cleanly to `ZoneId = "DeepReef"`).

---

## 1. South-to-North Archipelago Flow (`+Z` South → `-Z` North)

```mermaid
flowchart TD
    S2["Season 2+ North Horizon - Z lt -1300 - Open Expansion Water"]
    Sunken["7. Sunkenreach ZoneId SunkenReach Z -1085 to -1235 - Sunken Island East"]
    DeepRift["6. Deep Rift ZoneId DeepReef Z -920 to -1060 - Rift Ring Island West"]
    Blue["5. Bluewide ZoneId Bluewide Z -765 to -895 - Broad Open Sea"]
    Drift["4. Driftshore ZoneId Driftshore Z -615 to -745 - Drift Island West"]
    Harbor["3. Lantern Harbor ZoneId LanternHarbor Z -421 to -622 - Quay, Pier and Lighthouse"]
    Sunny["2. Sunny Island ZoneId SunnyIsland Z +28 to -117 - Starter Cove, Marina, Market, Showcase"]
    Border["1. South World Border Z +180 to +300 - OceanBoundary"]

    S2 --- Sunken
    Sunken --- DeepRift
    DeepRift --- Blue
    Blue --- Drift
    Drift --- Harbor
    Harbor --- Sunny
    Sunny --- Border
```

---

## 2. Zone-by-Zone Layout & Landmarks

| Band | Map Label / Canonical `ZoneId` | Status in Studio | `Z` Span & Core Water (`Y = 0`) | Landmarks, Pads & Flanking Islands | `Set-Course` Waypoint |
|---|---|---|---|---|---|
| **1. South Boundary** | **World Border** | Planned boundary wall / buoy line | Behind Sunny Island (`Z ≈ +180..+300`, matching `OceanBackdrop` `+300` south edge) | Invisible/buoy containment wall behind `GrassCrown` so boats cannot drift off the southern map edge; leaves north (`Z < -1300`) open for updates | — |
| **2. Starter Hub** | **Sunny Island** (`SunnyIsland`) | **Live Blockout** ([[Sunny Island]]) | `SunnyCoveWater` `(0, -1.0, -72)` `140 × 2 × 90` (`MaxShadows = 9`) | `SandyBeach` `(0, -1, 20)`, `GrassCrown` `(0, 2.2, 28)`, `MainDock`, `BoatDockPad` (`Sunny Island Marina`), `SellingNpcPad` (`Fishmonger`), `ShowcaseSlots` 1–3, `RecordBoardPad`, `OldManBarnaby` | `(36, 0, -98)` |
| **3. Inner North Hub** | **Lantern Harbor** (`LanternHarbor`) | **Live Blockout** ([[Lantern Harbor]]) | `LanternHarborWater` `(0, -1.0, -463)` `116 × 2 × 84` (`MaxShadows = 10`) | `HarborPier` & `LanternArch`, `HarborStoneQuay`, `HarborBoatDock`, `HarborFishBuyerPad` (`Fishmonger`), `HarborGearStallPad` (`Pip` & `Harbor Outfitter`), `RecordBoardPad`, `HarborKeeperMira`, `HarborLighthouse` | `(18, 0, -432)` |
| **4. Mid-Tier Coast** | **Driftshore & Drift Island** (`Driftshore`) | Water & Raft **Live**; Island **Planned** | `DriftshoreWater` `(0, -1.0, -680)` `180 × 2 × 130` (`X = -90..+90`, `MaxShadows = 10`) | `DriftshoreSupplyRaft` `(68, 1.6, -680)` on the east side (`Iron`, `BubbleNet`, `MagnetNet`); **Drift Island** landmark planned on the **west flank** (`X ≈ -170..-110, Z ≈ -680`) with outer-water dock/raft anchor clearance | `(0, 0, -680)` |
| **5. Open Ocean** | **Bluewide** (`Bluewide`) | Water & Raft **Live** | `BluewideWater` `(0, -1.0, -830)` `200 × 2 × 130` (`X = -100..+100`, `MaxShadows = 10`) | `BluewideSupplyRaft` `(-76, 1.6, -830)` on the west side (`Steel`, `StormNet`); **island-free broad east open-sea lane** for unobstructed manual sailing and Auto-Sail turns | `(0, 0, -830)` |
| **6. Deep Atoll** | **Deep Rift** & **Rift Ring Island** (`DeepReef`) | Water & Raft **Live**; Island **Planned** | `DeepReefWater` `(0, -1.0, -990)` `220 × 2 × 140` (`X = -110..+110`, `MaxShadows = 9`) | `DeepReefSupplyRaft` `(84, 1.6, -990)` on the east side (`NightNet`, `ChainNet`); circular/atoll **Rift Ring Island** landmark planned on the **west flank** (`X ≈ -210..-130, Z ≈ -990`) keeping the central shipping channel open | `(0, 0, -990)` |
| **7. Far-North Trench** | **Sunkenreach & Sunken Island** (`SunkenReach`) | Water & Raft **Live**; Island **Planned** | `SunkenReachWater` `(0, -1.0, -1160)` `240 × 2 × 150` (`X = -120..+120`, `MaxShadows = 8`) | `SunkenReachSupplyRaft` `(-92, 1.6, -1160)` on the west side (`Silver`, `GoldenNet`); jagged **Sunken Island** trench landmark planned on the **east flank** (`X ≈ +145..+225, Z ≈ -1160`); reserves north (`Z < -1300`) for Season 2+ realms | `(0, 0, -1160)` |

---

## 3. Navigation Spine & Blockout Placement Checklist
- **Sailing & Auto-Sail Corridor:** Keep the central channel (`X ≈ -55..+55`) free of solid obstacles from `SunnyIsland` `(36, 0, -98)` → `LanternHarbor` `(18, 0, -432)` → `Driftshore` `(0, 0, -680)` → `Bluewide` `(0, 0, -830)` → `DeepReef` `(0, 0, -990)` → `SunkenReach` `(0, 0, -1160)` so all 6 `BoatConfig` hulls (`Rowboat` through `LanternGalleon`) clear turns smoothly (`AUTOPILOT_ARRIVAL_RADIUS = 14`).
- **West / East Alternation:** Placing **Drift Island** (west), **Bluewide** open lane (east), **Rift Ring Island** (west), and **Sunken Island** (east) preserves natural S-curve sightseeing while staying clear of the alternating Supply Raft positions (`+68`, `-76`, `+84`, `-92`).
- **Checklist Before Building Outer Greybox Islands:**
  1. Keep minimum `>= 20` studs clear outside each outer zone's `"Water"` part footprint (`X` boundary) and `>= 16` studs clear of `NetShopAnchor` models so D2 hotspot rings (`OUTER_RADIUS = 16`) and Trophy paths never fail `probeWaterPoint`.
  2. Set `Anchored = true`, `CanCollide = true` on island terrain/rock meshes, and keep decorative wave/beacon emitters strictly `CanQuery = false`, `CanCollide = false`.
  3. Expand `OceanBackdrop` / `SeaFloor` further north (`Z < -1300`) only when Season 2+ outer zones (*Ember Shoals*, *Crystal Reach*, *Dredgeport*, *Glowtide Gate*) enter production.
