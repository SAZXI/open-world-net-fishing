---
title: Boats and Travel
status: active
area: systems
updated: 2026-12-19
---

# Boats and Travel

For marina appearance and clear boat approaches, see [[Sunny Island Environment Reference]].

World-art and dock production guidance lives in [[Roblox Low Poly Production Pipeline Reference]].

## 1. Overview & Launch Scope
Players unlock, spawn, upgrade, and sail boats from either registered dock — Sunny Island's east marina (`BoatDockPad`, `DockId = "SunnyIsland"`) or Lantern Harbor's dock (`HarborBoatDock`, `DockId = "LanternHarbor"`) — to explore open waters and fish directly from the boat when slowed or anchored. See [[Concept_Summary]], [[Upgrades]], [[Sunny Island]], [[Lantern Harbor]], [[Net Casting System]], [[Economy and Showcase System]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

- **Active Boats:** 6 drivable boats — **Rowboat**, **Dinghy**, **Coastal Sailboat**, **Fishing Skiff**, **Trawler**, and **Galleon** (`LanternGalleon`) — built for Sunny Cove through outer `Driftshore`, `Bluewide`, `DeepReef`, and `SunkenReach` waters (upgradeable per-boat via `Engine`, `CargoHold`, and `Cabin` in [[Upgrades]]).
- **Fishing Integration & Safe Despawn:** Casting from a boat uses `NetCastingService`'s existing `Humanoid.SeatPart` origin and enforces `MAX_BOAT_SPEED <= 6 studs/s` (`BOAT_MOVING_TOO_FAST`). Despawning or fast-traveling while crew are aboard cleanly clears seat welds and invokes `NetCastingService.CancelPlayerCast(..., "BoatDespawned" / "FastTravel")` so no passenger stays stuck mid-haul or Challenge window.

---

## 2. Shared `BoatConfig` (`ReplicatedStorage/Shared/BoatConfig`)

| BoatId           | Display Name     | Price (Coins) | Top Speed (studs/s) | Reverse Speed | Turn Rate (rad/s) | Seat Count                      | Visual Style                                                        |
| ---------------- | ---------------- | ------------- | ------------------- | ------------- | ----------------- | ------------------------------- | ------------------------------------------------------------------- |
| `Rowboat`        | Rowboat          | `18,000`      | `22`                | `10`          | `1.8`             | `2` *(1 Driver + 1 Passenger)*  | Warm oak hull, cross-benches, side oar accents                      |
| `Dinghy`         | Dinghy           | `95,000`      | `34`                | `14`          | `2.3`             | `3` *(1 Driver + 2 Passengers)* | Cream & navy hull, bow windshield, compact outboard motor           |
| `Sailboat`       | Coastal Sailboat | `550,000`     | `44`                | `16`          | `2.5`             | `4` *(1 Driver + 3 Passengers)* | Crisp white hull, coastal teal trim, mast & sunlit sail             |
| `FishingSkiff`   | Fishing Skiff    | `2,500,000`   | `54`                | `20`          | `2.7`             | `4` *(1 Driver + 3 Passengers)* | Deep seafoam hull, wide teak deck, helm console & twin outboards    |
| `Trawler`        | Trawler          | `12,000,000`  | `60`                | `22`          | `2.6`             | `5` *(1 Driver + 4 Passengers)* | Rust-red hull, slate trim, pilothouse cabin & twin aft gantries     |
| `LanternGalleon` | Galleon          | `45,000,000`  | `72`                | `26`          | `2.8`             | `6` *(1 Driver + 5 Passengers)* | Mahogany & gold galleon with twin sails & glowing twin bow lanterns |

Each entry also defines read-only `FloatHeight` (target hull center Y above `Y = 0` water), `HullLength`, `HullWidth`, `Description`, and optional `PassivePerk` for the Boat Dock UI.

### Signature Boat Perks
Applied automatically whenever fishing from the boat (`NetCastingService` / `FishSpawnerService`) and shown on `BoatDockModal` cards:
- **`Sailboat`:** `+0.06x` luck while boat-fishing (`SailboatLuck`)
- **`FishingSkiff`:** `-8%` bite interval while boat-fishing (`SkiffBiteSpeed`)
- **`Trawler`:** `+3` haul capacity while boat-fishing (`TrawlerHaul`)
- **`LanternGalleon`:** `+0.12x` luck at Dusk/Night & `+35%` `Lantern` mutation weight while boat-fishing (`GalleonLanternBeacon`)

### Co-op Crew Aura (Same Boat Only — D3)
- Seated allies (`DriverSeat` or `PassengerSeat`) actively fishing together on the **same `ActiveBoats` vessel** grant **`+12%` bonus luck** and **`-6%` catch interval** per unique active boatmate (capped at **`+36%` luck** and **`-18%` interval**), stacking strictly on the same boat with Shared Net Casting synergy in [[Net Casting System]] (zero co-op bonus on foot, on docks, or between separate boats).

---

## 3. Boat Dock Interaction (`Workspace.SunnyIsland.ReservedPads.BoatDockPad`)
- **World Anchor:** A wooden Boat Dock Signpost (`BoatDockSign`) on `BoatPier` carrying a `ProximityPrompt`:
  - `Name = "BoatDockPrompt"`, `ActionText = "Boat Dock"`, `ObjectText = "Sunny Island Marina"`, `HoldDuration = 0`, `MaxActivationDistance = 10`.
- **Minimal Boat Dock Modal (`BoatDockModal`):** Sleek dark frosted card matching `EconomyUiController` (auto-closes on `Esc` or walking `> 16` studs away). Displays all active boats with speed/turn/seat stats, contextual actions (`Buy • <Price> C`, `Equip`, `Spawn Boat`, `Despawn Active Boat`), and a **Fast Travel** dock footer action to jump between registered docks.
- **Spawn & Ownership Rules:**
  - Boats spawn at `BoatSpawnMarker` (`(46, 0.2, -40)` facing `-Z` at Sunny Island; `(32, 0.2, -434)` facing `+Z` at Lantern Harbor), using hull-aware forward/lateral offsets and `GetPartBoundsInBox` solid-overlap checks so all 6 active boat sizes clear piers, pilings, beaches, and parked boats cleanly.
  - Each player may have at most **1** active boat in `Workspace.ActiveBoats` (spawning a new boat cleanly despawns their previous boat).
  - Leaving the game (`PlayerRemoving`) automatically despawns the player's active boat.

---

## 3b. Multi-Dock Support (Lantern Harbor)
- **Dock registry:** `BoatService` registers both docks: `Workspace.SunnyIsland.ReservedPads.BoatDockPad` (`DockId = "SunnyIsland"`, spawn `(46, 0.2, -40)`, faces `-Z`) and `Workspace.LanternHarbor.HarborBoatDock` (`DockId = "LanternHarbor"`, spawn `(32, 0.2, -434)`, faces `+Z`, see [[Lantern Harbor]]). Each dock has a `BoatDockSign` with a `BoatDockPrompt` (`MaxActivationDistance = 10`).
- **Hull-Aware Spawn Clearance (`computeSpawnCFrame`):** Offsets large hulls (`Sailboat`, `FishingSkiff`, `Trawler`, `LanternGalleon`) forward along the marker heading and checks candidate positions with `GetPartBoundsInBox` + inter-boat spacing so spawned boats never clip piers, pilings, or beaches.
- **Server:** Buy, equip, spawn, and despawn requests resolve the dock nearest the player (`<= 16` studs) and spawn at that dock's `BoatSpawnMarker`. A player's single active boat still despawns when they spawn another at either dock.
- **Client:** `BoatUiController` / `BoatsClient` remember which dock's prompt opened `BoatDockModal` and auto-close when the player is `> 16` studs from that dock (not always Sunny Island's).
- **Ownership:** Boats are owned globally (`ownedBoats`, `equippedBoatId`), so both docks show the same inventory.

---

## 4. Simple, Non-Flipping Boat Physics
- **Server-Spawned Boat Assembly:** Centered `Hull` (`PrimaryPart`), `VehicleSeat` (driver), passenger `Seat`(s), and `Massless = true` decorative trim so center of mass remains low and centered.
- **Constraint Buoyancy & Anti-Flip:**
  - **`AlignPosition`** (`PerAxis` force on `Y` only): Holds the hull smoothly at `Y = 0 + FloatHeight` while leaving horizontal `X`/`Z` sailing unconstrained.
  - **`AlignOrientation`** (`PrimaryAxisOnly = true`, local `+Y` aligned to world `+Y`): Locks pitch and roll to `0°` so boats cannot capsize or flip, while leaving yaw (`Y` rotation) completely free.
  - **`LinearVelocity`** (`Plane` mode on XZ) and **`AngularVelocity`** (world `Y` axis): Drive forward/reverse thrust and steering.
- **Client-Steered Responsiveness:** When the owner sits in `VehicleSeat`, the server grants `Hull:SetNetworkOwner(owner)` so steering feels instant. Client `BoatDriveController` smoothly lerps `LinearVelocity` and `AngularVelocity` from `VehicleSeat.ThrottleFloat` and `VehicleSeat.SteerFloat`. When vacated, network ownership reverts to the server and velocities reset to zero so parked boats stay stationary for fishing.
- **Server-Side Movement & Ocean World-Bound Validation (`BoatService.monitorBoatMovement`):**
  - Samples active boats every `0.5s` on `RunService.Heartbeat`, checking horizontal displacement speed against `EffectiveTopSpeed * 1.8 + 14 studs/s`, vertical displacement speed against `36 studs/s`, and finite ocean world bounds sourced directly from `ZoneMapConfig` (`X ∈ [-1100, +2500]`, `Z ∈ [-4320, +80]`, `Y ∈ [-20, 30]` — matching the straight `3,600 × 4,400` playable ocean border outlined by visual-only `WorldBorderMarkers` inside the `4,400 × 5,200` `OceanDeepBackdropTiles`).
  - On any speed or out-of-bounds violation, pivots the boat back to its last safe `CFrame`, zeroes `AssemblyLinearVelocity` and `AssemblyAngularVelocity`, temporarily reclaims server network ownership (`SetNetworkOwner(nil)`), and restores ownership to the seated driver after `0.5s`.
  - **Play Solo Verification (2026-12-11):** Verified on a spawned `Rowboat` with zero false positives during full-throttle `W` driving (`44.0` studs in `2.0s`), exact `0.0`-stud safe-pivot rollback + ownership reclaim/restore on horizontal teleport (`+120` studs) and out-of-bounds `X = 560` crossing, and correction on sustained client-side vertical fly-hack (`Y = 50`).

---

## 4b. Set-Course Auto-Sail & Fast-Travel Docks
- **Canonical Sea Waypoints (`BoatConfig.WAYPOINTS`):**

| Waypoint ID | Display Name | Zone Label | Target Coordinates `(X, Y, Z)` |
|---|---|---|---|
| `SunnyIsland` | Sunny Island | Starter Cove | `(36, 0, -98)` |
| `LanternHarbor` | Lantern Harbor | Harbor Cove | `(18, 0, -432)` |
| `Driftshore` | Driftshore | Unusual–Fine | `(180, 0, -1120)` |
| `Bluewide` | Bluewide | Fine–Rare | `(1620, 0, -1240)` |
| `DeepReef` | Deep Reef | 2x Rare Reef | `(-260, 0, -2700)` |
| `SunkenReach` | Sunken Reach | Super Rare | `(1180, 0, -3550)` |

- **Set-Course Auto-Sail (`BoatDriveController` & `BoatUiController`):**
  - Displays a compact **Set Course** waypoint panel on `BoatHUD` only while seated in the active boat's `DriverSeat`.
  - Steers smoothly toward the selected waypoint, using automatic east/west open-water bypass legs around padded island obstacle boxes (`LanternHarbor`, `DriftIsland`, `RiftRingIsland`, `SunkenIsland`, including adjacent Supply Rafts) whenever a straight course would intersect terrain.
  - Decelerates smoothly within `55` studs and dead-stops on arrival inside `14` studs (`<= 6 studs/s`) so `NetCastingService` boat-fishing checks pass immediately upon arrival.
  - Cancels immediately on any manual `W/A/S/D` steering/throttle input, exiting the seat, or clicking **Cancel Course**.
  - **Playtest issue (2026-12-13):** From Driftshore, Set Course → Lantern Harbor drove the Dinghy into `DriftshoreSupplyRaft` near `(68, 2, -680)` and left it stuck until manually reversed clear. See `P2_Prog_28m_DinghyStuck` in [[Phase 2 Fresh-Profile 45-Minute Progression Report]]. *(2026-12-14 Edit-mode `3,600 × 4,400` polygon sea upgrade moved & scaled `DriftIsland` to `(0, 0, -1120)` with `DriftshoreSupplyRaft` at `(98, 1.6, -1110)` and updated `BoatDriveController` bypass boxes across all 4 islands; runtime Play Solo re-verification still pending.)*
- **Fast-Travel Docks (`FastTravelDock`):**
  - Inside `BoatDockModal` (accessible when within `<= 16` studs of `Sunny Island Marina` or `Lantern Harbor Dock`), a **Fast Travel** footer button sends `FastTravelDock { dockId }` to `BoatService`.
  - The server enforces a `1.5s` debounce, alive character status, `<= 16` stud dock proximity, and distinct destination dock, cancels any active net cast/soak/haul/auto-cast cleanly via `NetCastingService.CancelPlayerCast`, unseats & destroys active `SeatWeld`s before despawning any active boat, and teleports (`PivotTo`) them safely to the destination dock's arrival pad.
- **Nearest Sell & Gear Shop Teleports (`TeleportNearestShop`):**
  - Two side-by-side frosted HUD pills (`ShopTeleportCluster`: **Sell** & **Gear**) sit directly beneath `CoinPill` inside `BoatHUD`, displaying live nearest-island distances and firing `TeleportNearestShop { shopType = "Sell" | "Gear" }`.
  - Only **island** shops in `BoatConfig.SHOP_TELEPORT_TARGETS` are eligible (`SunnyIslandMarket` for both Sell & Gear; `LanternHarborFishBuyer` for Sell; `LanternHarborGearStall` for Gear); all 4 outer-sea Supply Rafts (`Workspace.OuterWaters` / `IsSupplyRaft == true`) are strictly excluded.
  - Enforces a `3.0s` server-authoritative cooldown (`ON_COOLDOWN`) and `<= 12` stud `ALREADY_AT_SHOP` check (no cooldown consumed), cancels active casts/auto-cast, unseats & despawns any active boat, and raycasts onto solid walkable ground facing the shop counter.

---

## 5. Persistence Wiring (`PlayerInventoryService` & `DataStorePersistenceService`)
- Uses the reserved `ownedBoats` and `equippedBoatId` fields already defined in `PlayerProfile_v1` (`[[DataStore Persistence]]`).
- `PlayerInventoryService.BuyBoat` validates price & ownership, deducts Coins (mirrored to `leaderstats.Coins`), unlocks and auto-equips the boat, marks `dirty = true`, and emits `EconomyStateChanged`.
- `PlayerInventoryService.EquipBoat` verifies ownership, updates `equippedBoatId`, marks `dirty = true`, and emits `EconomyStateChanged`.

## Island approach visuals

See [[Forest Grass and Rock Reference]] for the grass and exposed rock design used around island approaches. Keep docks and travel sightlines clear.
