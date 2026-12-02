---
title: Fish Spawner System
status: draft
area: systems
updated: 2026-11-30
---

# Fish Spawner System

## 1. Overview & MVP Scope
Wild fish appear as animated underwater shadows that players locate and net from docks, shorelines, or boats. See [[Concept_Summary]], [[Net Casting System]], [[Fish_Roster]], [[Rarity_Tiers]], and [[RemoteEvent Contracts]].

- **MVP Goal:** Replace the temporary `MockFishPool` and static `DevTestWater` shadows with a server-authoritative zone spawner (`FishSpawnerService`), a shared read-only `FishConfig` module (`ReplicatedStorage/Shared/FishConfig`), and smooth client-rendered water shadows.
- **Scope:** 20 starter Common and Uncommon fish species across `Sunny Island` (Sunny Cove) and `Lantern Harbor` (canonical list in [[Fish_Roster]]), paired with the 3 MVP mutations (`Gold`, `Bubble`, `Moss`).

---

## 2. Species Pool, Weight, Value & Mutation Rules
- **Canonical Species & Pricing:** See [[Fish_Roster]] for the 10 Common (`Twine` net) and 10 Uncommon (`Rope` net) starter species across Sunny Cove and Lantern Harbor, and [[Rarity_Tiers]] for base tier pricing (`Common = 100`, `Uncommon = 250`, scaling ~`2.5x` per tier).
- **Sync Note:** `FishConfig` is synced to the 20-species launch starter roster (`Minnow`–`LanternFish`) with 2.5x tier pricing (`Common = 100` mean, `Uncommon = 250` mean) and `LegacyIdMigrations` for retired prototype fish IDs.
- **Weight Roll:** Rolled inside `[MinWeight, MaxWeight]` with a mild lower-mid bias (`t^1.35`) so heavier trophy weights feel rewarding without inflating early economy.
- **Estimated Value Formula:**
  - `weightMult = 0.85 + 0.60 * ((weight - MinWeight) / (MaxWeight - MinWeight))` (`0.85x` at min weight up to `1.45x` at max weight).
  - `estimatedValue = math.floor(BaseValue * weightMult * totalMutationMult + 0.5)`.
- **MVP Mutations (3):** `Gold` (`2.5x`), `Bubble` (`1.75x`), and `Moss` (`1.5x`). Up to 2 distinct mutations may roll on a single catch, scaled by `net.Luck`.

---

## 3. Spawning, Smooth Water Roaming, & Despawning

### Zone Discovery
- Any `Water`-tagged surface (including `DevTestWater`'s `TestWaterPool` in Studio testing and future `Sunny Island` / `Lantern Harbor` water zones) defines a spawn zone via optional attributes:
  - `ZoneId` (defaults to `"SunnyIsland"`)
  - `MaxShadows` (defaults to `8`)
  - `RespawnDelay` (defaults to `5` seconds)

### Server-Authoritative Data, Client-Rendered Motion
- **Zero 60Hz Part Replication:** The server never moves `BasePart` instances across the network. Instead, `FishSpawnerService` maintains lightweight waypoint segments (`startPos`, `endPos`, `moveStartTime`, `moveDuration`) evaluated deterministically against `workspace:GetServerTimeNow()`.
- **Client Interpolation:** Clients interpolate each shadow's position at 60fps just below the water surface (`waterY - 0.35`), adding subtle S-curve swim sway, heading rotation, size-class silhouette (`S` / `M` / `L`), a faint Uncommon shimmer hint, and smooth `1.5s` transparency fades (`1 -> 0.45` on spawn, `0.45 -> 1` on despawn).

### Lifecycle
1. **Spawning:** The spawner loop ticks every `0.25s`, enforcing a staggered `1.5s–3.0s` delay between individual spawns per zone so fish enter gradually rather than in a batch. When `activeCount < MaxShadows`, it probes candidate points within the zone's water bounds (verifying a downward water hit and `>= 4` stud clearance from docks/shoreline), rolls a rarity (`Common` vs `Uncommon` from the zone's species weights), assigns `stock` (`3–5` for Common, `2–4` for Uncommon) and natural lifetime (`55s–95s`), pauses briefly while fading in, and broadcasts `ShadowSpawned`.
2. **Roaming:** Shadows glide calmly at `0.9–1.7 studs/s` along `6–13` stud in-water waypoints, pausing gently (`2.0s–4.5s` drift) between segments before the server picks the next valid water waypoint and broadcasts `ShadowUpdated`.
3. **Despawning:** A shadow despawns when `stock <= 0` (`Depleted`) or when its natural lifetime expires (`Expired`, deferred while a player's net is actively soaking on it). The server broadcasts `ShadowDespawned` (clients fade out over `1.5s`) and respects the staggered `1.5s–3.0s` spawn pacing before replacing it.

---

## 4. Net Casting Integration (Replacing Mock Data)
- **Shared `FishConfig` + Server-Only RNG:** `ReplicatedStorage/Shared/FishConfig` holds the read-only species and mutation tables. Server-only rolling replaces `MockFishPool.luau`, and `DevTestWater.luau` stops creating hardcoded shadows (providing only fallback test water/dock when no map water exists).
- **Aim Soft-Snap & Auto-Cast Selection:**
  - On `RequestCast`, `NetCastingService` queries `FishSpawnerService` using live server-evaluated shadow positions (`workspace:GetServerTimeNow()`) for aim soft-snap (`AIM_SHADOW_SNAP_RADIUS = 6`) or Easy Auto-Cast priority targeting.
- **Radius Detection During Soaking:**
  - On each soak catch tick, `NetCastingService` queries `FishSpawnerService.GetShadowsInRadius(targetPos, netRadius + 1.5)` for any shadows currently inside or swimming through the net's landing radius.
  - **Shadow Inside Radius:** Evaluates at the faster shadow `CatchInterval` with `SHADOW_BITE_CHANCE` (`0.85`), selects the highest catchable shadow (`rarityRank <= net.RarityCapRank`), rolls a species matching that shadow's rarity and zone along with `weight` and `mutations`, decrements shadow `stock` by `1` (`ShadowUpdated` / `ShadowDespawned`), and records `{ fishId, rarity, weight, mutations, estimatedValue }`.
  - **Empty Radius / Mid-Soak Departure:** If no catchable shadow is inside the net's radius (or a shadow swims out / depletes mid-soak), the net seamlessly falls back to open-water soaking (`CatchInterval * 1.25`, `0.65` bite chance, zone pool capped by `net.RarityCapRank`).
  - **Pity Floor:** If `MaxSoakTime` expires with `0` catches, the server awards `1` Common zone fish (`usedPity = true`) with a rolled weight and no mutations.
- **Client Aim Sync:** The client's shadow renderer tags locally interpolated shadow models with `"FishShadow"` and maintains `ShadowId`, `Rarity`, `ZoneId`, and `Stock` attributes so `NetAimPreview` snaps smoothly onto live swimming shadows with zero extra network calls.
