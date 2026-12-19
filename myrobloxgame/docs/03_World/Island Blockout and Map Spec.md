---
title: Island Blockout and Map Spec
status: active
area: world
updated: 2026-12-18
---

# Island Blockout and Map Spec (Horizon — Season 1)

Master spatial layout and greybox placement rules aligned with our finalized [[MAP LAYOUT DRAWING]] open-world sea map (southwest starter progression core + L-shaped wrapping `Bluewide` sea + west `Rift Ring Island` + east `Sunken Island`), live Studio blockout geometry, [[Sunny Island]], [[Lantern Harbor]], [[Boats and Travel]], [[Tides, Day-Night, and Weather]], [[Fish Spawner System]], [[Fish_Roster]], [[Story_Bible]], and [[Lore_and_Concept]].

> [!IMPORTANT] Architecture & Visual Guardrails
> - **Water Surface Rule (`Y = 0` & `<= 2048`-Stud Tiling):** All castable `"Water"`-tagged ocean tiles sit strictly flat at `topY = 0` using `SmoothPlastic` (**never** `Enum.Material.Water` on `Part`s, `CanQuery = true`, `CanCollide = false`), tiled into 14 flush parts (`<= 1800` studs per axis: 2 sheltered coves at `Transparency = 0.42` + 12 `OceanWaterTiles`) with **0 coplanar overlaps** and **100.00% coverage** of `X ∈ [-1100, +2500]`, `Z ∈ [-4320, +80]`. Below `Y = 0`, a continuous sculpted **`Workspace.Terrain`** seabed (`Sand`, `Limestone`, `Rock`, `Slate`, `Basalt`, and `Mud` crust strictly `< -6.2` in water, paired with local cove/rift detail `SunnyCoveDetailMesh`, `LanternHarborDetailMesh`, and `RiftFloor`) forms natural rolling dunes, winding swim channels, and asymmetric shelf-to-channel continental drop-offs from **`-12`** (`SunnyIsland`) down to **`-90`** (`SunkenReach`), dressed with `118` organically spaced low-poly reef pockets and hero landmarks (`2,640` total underwater `BasePart`s, down from `16,135`), and backed by safety `SeaFloorTiles` (`topY = -106.0`). `OceanWaveVisualController.luau` and `WorldEnvironmentController.luau` blend per-zone underwater `Atmosphere` (with a Dusk/Night readability floor), restrained blur (`0.5–2.8`), subtle shallow sun shafts, and sparse plankton motes, while `WaterSwimController.luau` provides live-wave surface buoyancy, underwater diving (`Ctrl`/`C` or downward camera pitch), neutral underwater hover, and clean water-exit jumps.
> - **Decoupled 2D Irregular Polygon Zones (`ZoneMapConfig.luau`):** Curved, organic zone shapes matching [[MAP LAYOUT DRAWING]] are decoupled from the flat physical water grid via shared frozen 2D polygons (`Seams S1–S5`) and island land-exclusion cutouts (`LAND_CUTOUTS`). `NetCastingService`, `FishSpawnerService`, and `BoatService` resolve zones and world bounds through `ZoneMapConfig` rather than rectangular part `ZoneId` attributes.
> - **Visual-Only Guide Rule:** `Workspace.OuterWaters.WorldBorderMarkers` (straight perimeter) and `Workspace.OuterWaters.ZoneBorderGuides` (color-coded `Y = 0.08` curves tracing `S1`–`S5`) are strictly `Anchored = true`, `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false` so net casts and boat hulls are never blocked.
> - **Data & Contract Compatibility:** Canonical internal `ZoneId` keys (`SunnyIsland`, `LanternHarbor`, `Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`), `ShopZoneId` mappings, `PlayerProfile_v1`, and all `RemoteEvent` schemas remain unchanged (**Deep Rift** maps to `ZoneId = "DeepReef"`).

---

## 1. Open-World Archipelago Map Flow (`+Z` South → `-Z` North, `-X` West → `+X` East)

```mermaid
flowchart TD
    S2["Season 2+ North Horizon - Z lt -4320 - Open Expansion Water"]
    Sunken["6. Sunkenreach - ZoneId SunkenReach - Far-North Wavy Band + Lower-East Sunken Island"]
    Deep["5. Deep Rift - ZoneId DeepReef - Upper Wavy Band + West Rift Ring Island"]
    BlueN["4b. Bluewide North Arm - ZoneId Bluewide - Sweeps Over Driftshore Dome to West Border"]
    BlueE["4a. Bluewide East Sea - ZoneId Bluewide - Wide East Flank Down to South Border"]
    Drift["3. Driftshore - ZoneId Driftshore - Sweeping West Dome Around Drift Island"]
    Harbor["2. Lantern Harbor - ZoneId LanternHarbor - Organic Coastal Band Hugging Sunny Dome"]
    Sunny["1. Sunny Island - ZoneId SunnyIsland - Wide Southern Dome Hugging Z = +80"]
    Border["World Border - Straight Perimeter X -1100 to +2500, Z -4320 to +80"]

    S2 --- Sunken
    Sunken --- Deep
    Deep --- BlueN
    BlueN --- BlueE
    BlueN --- Drift
    Drift --- Harbor
    Drift --- BlueE
    Harbor --- Sunny
    Harbor --- BlueE
    Sunny --- BlueE
    Sunny --- Border
    BlueE --- Border
```

---

## 2. Massive Open-World Sea (`3,600 × 4,400`) & 2D Polygon Zone Partition (`ZoneMapConfig.luau`)

Playable ocean box: **`X ∈ [-1100, +2500]` (`3,600` studs) × `Z ∈ [-4320, +80]` (`4,400` studs)** (`15,840,000` sq studs). Six irregular, curved zone polygons share exact interior seam polylines (**`S1`–`S5`**) for an exact 100%-coverage, 0-gap, 0-overlap partition, while `14` flush `"Water"`-tagged tiles (`<= 1800` studs each, `topY = 0`) provide a seamless physical raycast surface (mobile-safe total **`MaxShadows = 82`**).

| Band | Label / Canonical `ZoneId` | Polygon Shape & Shared Seams (`ZoneMapConfig`) | `MaxShadows` & Spawn Bias | Landmarks, Scaled Grounded Islands & Supply Rafts | `Set-Course` Waypoint |
| --- | --- | --- | :---: | --- | --- |
| **0. Straight Perimeter** | **World Border** | `X ∈ [-1100, +2500]`, `Z ∈ [-4320, +80]` (`WorldBorderMarkers` `<= 1802` studs/seg + 4 beacons) | — | Straight visual-only border + `ZoneBorderGuides` (`Y = 0.08` seam curves `S1`–`S5`); `SunnyIsland` hugs `Z = +80` directly with zero dead strip behind it. | — |
| **1. Starter Core (SW)** | **Sunny Island** (`SunnyIsland`) | Low wide dome (`S1`: `(-560, 80)` → `(0, -245)` → `(520, 80)`) hugging South Border `Z = +80` | `14` (`72%` bay bias across `X ∈ [-385, +385]`) | Untouched hub (`SunnyCoveWater`, `SandyBeach`, `GrassCrown`, `MainDock`, `BoatDockPad`, `SellingNpcPad`, `ShowcaseSlots` 1–3, `RecordBoardPad`, `OldManBarnaby`) + **10 even `52 × 52` Player Plots** (`Plot_W1`–`Plot_W5`, `Plot_E1`–`Plot_E5` across `|X| ∈ [76, 384]`, `LAND_CUTOUTS` `SunnyIslandWestPlots` & `SunnyIslandEastPlots`). | `(36, 0, -98)` |
| **2. Inner Hub** | **Lantern Harbor** (`LanternHarbor`) | Organic coastal band hugging outside of `S1` from `(-1100, -440)` over `(0, -720)` down-right along `S2` to `(960, 80)` | `14` (`70%` cove bias) | Untouched `LanternHarborWater`, `HarborPier`, `LanternArch`, `HarborStoneQuay`, `WestBreakwater`, `EastRockyHeadland`, `HarborHillCrown`, `HarborBoatDock`, `HarborFishBuyerPad`, `HarborGearStallPad`, `RecordBoardPad`, `HarborKeeperMira`, `HarborLighthouse`. | `(18, 0, -432)` |
| **3. Sweeping West Dome** | **Driftshore & Drift Island** (`Driftshore`) | West dome between `S2` (up to `(760, -340)`) and `S3` (`(-1100, -1480)` → `(-120, -1720)` → `(800, -740)` → `(760, -340)`) | `13` (`60%` player-near ring) | **`DriftIsland`** scaled `~130 × 115` (`botY <= -4.5`) at `(0, 0, -1120)` (cutout `R = 82`); **`DriftshoreSupplyRaft`** at `(98, 1.6, -1110)` (`Iron`, `BubbleNet`, `MagnetNet`). | `(180, 0, -1120)` |
| **4. Massive Curved Wrap Sea** | **Bluewide** (`Bluewide`) | Curved east sea (`X` up to `+2500` from `Z = +80`) sweeping north over `S3` to `(-1100, -1480)` below wavy `S4` (`Z ≈ -2200`) | `15` (`60%` player-near ring) | Wide eastern & northern sea lanes (`1,540–1,700` studs wide east, `560–660` studs tall north of Driftshore); **`BluewideSupplyRaft`** at `(1560, 1.6, -1100)` (`Steel`, `StormNet`). | `(1620, 0, -1240)` |
| **5. Deep Atoll Band** | **Deep Rift & Rift Ring Island** (`DeepReef`) | Full-width wavy upper band (~`24.1%` height) between `S4` (`Z ≈ -2200`) and `S5` (`Z ≈ -3260`) | `13` (`60%` player-near ring) | **`RiftRingIsland`** scaled `~180 × 180` (`botY <= -4.5` on all 7 segments/ledges) at `(-520, 0, -2700)` (cutout `R = 112`); **`DeepReefSupplyRaft`** at `(-390, 1.6, -2700)` (`NightNet`, `ChainNet`). | `(-260, 0, -2700)` |
| **6. Far-North Trench** | **Sunkenreach & Sunken Island** (`SunkenReach`) | Full-width far-north wavy band (~`24.1%` height) from `S5` (`Z ≈ -3260`) to North Border `Z = -4320` | `13` (`60%` player-near ring) | **`SunkenIsland`** scaled `~170 × 150` (`botY <= -4.5`) on lower-east at `(+1450, 0, -3550)` (cutout `R = 104`); **`SunkenReachSupplyRaft`** at `(1320, 1.6, -3550)` (`Silver`, `GoldenNet`). Leaves `Z < -4320` open north for future updates. | `(1180, 0, -3550)` |

---

## 3. Navigation, Obstacle Routing & Wave Shelter Rules
- **Multi-Island Set-Course Routing (`BoatDriveController.luau`):** `buildAutopilotRoute` evaluates padded hull-clearance AABBs around all island landmasses (`SunnyWestPlots`, `SunnyEastPlots`, `LanternHarbor`, scaled `DriftIsland`, scaled `RiftRingIsland`, scaled `SunkenIsland`, including adjacent Supply Rafts) and inserts clean east/west bypass legs automatically across the `3,600 × 4,400` sea.
- **Outer Island Calm-Shore Shelters (`OceanWaveMath.DEFAULT_SHELTERS`):** `SunnyWestPlots` (`(-230, 10)`, `R = 165/230`), `SunnyEastPlots` (`(+230, 10)`, `R = 165/230`), `DriftIsland` (`(0, -1120)`, `R = 88/140`), `RiftRingIsland` (`(-520, -2700)`, `R = 118/180`), and `SunkenIsland` (`(+1450, -3550)`, `R = 110/170`) damp outer wave energy smoothly to the `0.04` shore floor with `DepressCove = false` (staying flush at `Y = 0`), while `SunnyIsland` (`(0, -25)`, `R = 120/190`) and `LanternHarbor` (`(0, -495)`, `R = 105/160`) retain `DepressCove = true` (`-0.35` studs under their visible cove water slabs).
- **Seamless Open-Sea Wave Suppression (`WorldEnvironmentController.luau` + `OceanWaveVisualController.luau`):** When High/Medium `EditableMesh` waves are active, all 12 `OceanWaterTiles` are locally hidden (`Transparency = 1`) while `SunnyCoveWater` and `LanternHarborWater` stay visible; Low/Fallback mode restores all 12 `OceanWaterTiles` cleanly (`Transparency = 0.32`) while keeping legacy `TerrainBlockout.Water` transparent (`1`) for zero `1200 × 1800` seam.
- **Grounded Islands, Pilings & Edit-Mode Verification:** Every island base, seawall, quay, spire, and dock piling extends past its local seafloor (`SunnyIsland` `botY = -14.0` on `-12.0` sand; `LanternHarbor` `botY = -22.0` on `-20.0` basin; `DriftIsland` `botY = -34.0` on `-30.0` shelf; `RiftRingIsland` `botY = -70.0` on `-65.0` shelf; `SunkenIsland` `botY = -95.0` on `-90.0` abyssal floor) with `Anchored = true` and exact original walkable `topY` preserved. All Studio tiles (`OceanWaterTiles`, `SeaFloorShelves`, `SeaFloorTiles`, `OceanDepthHazeLayers`, `WorldBorderMarkers`, `ZoneBorderGuides`) stay strictly `<= 2048` studs per axis with `0` coplanar water overlaps and `100.00%` polygon coverage.
- **Whole-Ocean Low-Poly Underwater Scenery (`Workspace.OuterWaters.UnderwaterScenery`):** Noise-driven natural biome ecosystems (`287` organic clusters + handcrafted hero coves & outer landmarks = `2,392` sculpted `WedgePart`/poly parts, `18` soft `PointLight`s, `7` thermal bubble vents) conformed directly onto `SeaFloorLowPoly` surface normals with wide undulating sandy clearings between reef pockets. Paired with client-side daytime seabed caustic shimmer, ambient colorful reef-fish mini-schools (`Y <= -6`), pulsing bioluminescent jellyfish, daytime sun-shafts, drifting plankton, and swim bubbles. All scenery parts remain `Anchored = true`, `CanQuery = false`, `CastShadow = false`, and `topY <= -6.31` so boats and `Y = 0` fish shadows stay unobstructed.
