---
title: Fish Spawner System
status: active
area: systems
updated: 2026-12-27
---

# Fish Spawner System

> The nine imported Rare models are hero art, not a new spawner or shadow system. Keep shadow-family assignments, fish IDs, and spawn/catch rules unchanged when wiring them. See [[Fish_Roster]] and [[Current Build and Next Steps]].

## 1. Overview & Launch Scope
Wild fish appear as animated water-surface shadows (and nearby submerged 3D hero swimmers) that players locate and net from docks, shorelines, or boats. See [[Concept_Summary]], [[Net Casting System]], [[Fish_Roster]], [[Rarity_Tiers]], [[Tides, Day-Night, and Weather]], [[World Events]], [[RemoteEvent Contracts]], [[Common Fish Blender Batch Spec]], and [[Fish Animation and Locomotion Reference]].

- **Server-Authoritative Spawner:** `FishSpawnerService` (`ServerScriptService/NetCasting/FishSpawnerService`) discovers `Water`-tagged zone bounds, spawns calm waypoint-roaming shadows, manages timed **Dynamic Fishing Hotspots** and **Roaming Trophy Shadows**, and rolls catches server-side using shared read-only `FishConfig`.
- **Roster:** **65 launch species** across **7 active rarity tiers** (`Common` → `SuperRare`) and **6 water zones** (`SunnyIsland`, `LanternHarbor`, `Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`), paired with the full **10-mutation pool** (up to 2 distinct mutations per catch).

---

## 2. Species Pool, Size Tiers, Weight, Value, Mutations & Fair-Odds Pity
- **Canonical Species & Pricing:** See [[Fish_Roster]] for all **65 active species** (`Minnow`–`Coelacanth`) and [[Rarity_Tiers]] for base tier pricing (`Common = 500` mean → `SuperRare = 120,000` mean; `FishConfig.LegacyIdMigrations` preserves backward compatibility with retired prototype IDs).
- **5 Fish Size Tiers (`Small`, `Normal`, `Big`, `Huge`, `Colossal`) & Weight Roll:** Each catch first rolls a `sizeTier` (`20% / 64% / 12% / 3.5% / 0.5%` base; higher **Luck** reduces `Small` and boosts `Big`/`Huge`/`Colossal`, while **Roaming Trophy Shadows** exclude `Small`/`Normal` and guarantee `Big+`). Final weight equals `baseWeight([MinWeight, MaxWeight]) * tierMult([WeightMultMin, WeightMultMax])` (rounded to `0.01 kg`).
- **Estimated Value & `1 in X` Odds Formula (`FishConfig`):**
  - `withinTierMult = 0.90 + 0.20 * ((weight - tierMin) / (tierMax - tierMin))`.
  - `estimatedValue = math.max(1, math.round(BaseValue * withinTierMult * SizeTier.ValueMult * totalMutationMult))` (`SizeTier.ValueMult` scales `0.85x` Small to `3.50x` Colossal).
  - `oddsDenom = FishConfig.ComputeCatchOdds(rarity, mutations, sizeTier)` combines `rarity × mutation × size` into a unified `1 in X` display value.
- **Unified Luck Alignment (`effectiveLuck = compressEffectiveLuck(rawLuck)`, `luckDelta = math.max(0, effectiveLuck - 1.0)`):**
  - **Soft Luck Compression (`compressEffectiveLuck`):** Linear `1:1` up to `2.5` raw luck; above `2.5`, excess luck compresses smoothly via `2.5 + excess / (1 + excess * 0.25)` (approaches `6.5` asymptotically) so endgame stacks (Best Net + Enchant + Bait + Hotspot + Challenge + World Event + Pity) remain rewarding without saturating rarity, mutation, or size-tier rolls.
  - **Zone-Relative Rarity Weights & Shadow Boost:** Each catch computes `minRank` across the active candidate pool (`zone + netRarityCap`) so outer zones without `Common` fish still scale properly. Above-baseline species (`RarityRank > minRank`) receive the Shadow (`1.35x`) or Open-Water (`0.75x`) boost and scale by `effectiveLuck ^ ((RarityRank - minRank) * 0.45)`.
  - **Mutations & Dual-Mutations:** First mutation roll caps at `0.45` (`effectiveLuck >= 1.25` unlocks dual mutations, capping at `0.10` with `+0.03` from Perfect Challenge), stacked mutation weight multipliers cap at `5.0x`, and rare mutations (`Weight <= 16`: `Storm`, `Star`, `Shadow`, `Rainbow`) receive a restrained Luck tilt (`up to 1.4x`). Contextual weather boosts include `Rain` (`Bubble 1.8x`, `Storm 1.5x`), `Squall` (`Storm 3.2x`, `Bubble 1.5x`), and `Storm` (`Storm 4.0x`, `Bubble 1.4x`).
  - **Size Tiers:** `Small` divides by `1 + 0.35 * luckDelta`, while `Big` (`1 + 0.45x`), `Huge` (`1 + 0.65x`), and `Colossal` (`min(1.6, 1 + 0.25x)`) scale up cleanly.
- **10 Active Mutations (`FishConfig.Mutations`):** `Gold` (`2.5x`, W=`22`), `Bubble` (`1.75x`, W=`34`), `Moss` (`1.5x`, W=`40`), `Frost` (`2.0x`, W=`26`), `Lantern` (`2.25x`, W=`24`), `Coral` (`2.0x`, W=`26`), `Storm` (`3.0x`, W=`16`), `Star` (`3.5x`, W=`12`), `Shadow` (`4.0x`, W=`10`), and `Rainbow` (`10.0x`, W=`2`). Up to **2 distinct mutations** may roll on a single catch (multiplicative multipliers).
- **Fair-Odds Pity (`PlayerProfile_v1.pity` — server-only):**
  - **Rarity Dry-Streak Pity:** When `targetRank > 1`, `rarityDryStreak > 12` (`PITY_RARITY_SOFT_START`) adds `+0.06` luck/dry catch (capped `+1.20`) and `+8%` target-rank weight/dry catch; at `>= 35` (`PITY_RARITY_HARD_FLOOR`) the next catch guarantees the zone's highest catchable rarity (`<= targetRank`).
  - **Mutation Dry-Streak Pity:** `mutationDryStreak > 8` (`PITY_MUTATION_SOFT_START`) adds `+3.5%` mutation chance/dry catch (capped `95%`); at `>= 20` (`PITY_MUTATION_HARD_FLOOR`) the next catch guarantees at least one mutation.

---

## 3. Spawning, Smooth Water Roaming, & Despawning

### Zone Discovery
- Every `Water`-tagged surface across **Sunny Island**, **Lantern Harbor**, and all **4 outer zones** (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) registers a spawn zone via attributes:
  - `ZoneId` (defaults to `"SunnyIsland"`)
  - `MaxShadows` (defaults to `8`)
  - `RespawnDelay` (defaults to `5` seconds)

### Server-Authoritative Data, Client-Rendered Motion
- **Zero 60Hz Part Replication:** The server never moves `BasePart` instances across the network. Instead, `FishSpawnerService` maintains lightweight waypoint segments (`startPos`, `endPos`, `moveStartTime`, `moveDuration`) evaluated deterministically against `workspace:GetServerTimeNow()`.
- **Client Interpolation, Surface Shadows & Rigged Hero Swimmers (`FishShadowVisualController` + `FishVisualRigUtil`):**
  - Clients interpolate each shadow's waypoint position at 60fps and batch all root `MeshPart`/`Part` transforms via `workspace:BulkMoveTo` in `RenderStepped` (with smooth `1.5s` spawn/despawn fades).
  - **Flush `Y = 0` Surface Shadows:** Rigged 4-bone shadow proxies (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`) sit flush and level on the `Y = 0` water surface (`SHADOW_SURFACE_Y = 0.015`, `pitch = 0 / roll = 0`, zero detached XZ offset, cleanly above `OceanBackdrop` at `Y = -0.20`), rendering at `0.36` transparency for shadow-only fish (`0.40` procedural fallback) and `0.50` above active hero swimmers.
  - **Nearby 3D Hero Swimmers:** Up to `MAX_VISIBLE_HERO_SWIMMERS = 6` within `95` studs (`+12` hysteresis) promote to rigged 3D hero fish seated cleanly inside the `Y = 0` water plane directly beneath the shadow (`heroY = -(heroHalfH + shadowHalfH) + bobY`, `bobY = ±0.02`, banking `±10°`, pitch `±2.5°`).
  - **Dynamic Cadence & `PreSimulation` Turn Flex:** `FishVisualRigUtil.ComputeSwimSpeed` scales `Swim_Loop` smoothly from a `0.42` idle/hover floor up through cruise and burst speeds (weighted by species `BaseAnimSpeed` and inverse size/trophy scale), while a centralized `RunService.PreSimulation` loop applies archetype-weighted rotation-only yaw curvature to `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (leaving `Spine_Head` untouched).

### Lifecycle
1. **Spawning:** The spawner loop ticks every `0.25s`. Below the zone cap it attempts batches of 2–4 fish every `0.6s–1.2s`, checking water and spacing. Zone caps range from 39 to 45. Fish receive a rarity, stock and a `55s–95s` lifetime before `ShadowSpawned` is broadcast.
2. **Roaming:** Shadows glide calmly at `0.9–1.7 studs/s` along `6–13` stud in-water waypoints, pausing gently (`2.0s–4.5s` drift) between segments before the server picks the next valid water waypoint and broadcasts `ShadowUpdated`.
3. **Despawning:** A shadow despawns when `stock <= 0` (`Depleted`) or when its natural lifetime expires (`Expired`, deferred while a player's net is actively soaking on it). The server broadcasts `ShadowDespawned` (clients fade out over `1.5s`) and respects the staggered `1.5s–3.0s` spawn pacing before replacing it.

---

## 4. Net Casting Integration
- **Shared `FishConfig` + Server-Only RNG:** `ReplicatedStorage/Shared/FishConfig` holds the authoritative 65-species, 10-mutation, Hotspot, and Trophy tables rolled exclusively server-side (`DevTestWater.luau` activates only as a fallback test dock when no world `Water` geometry exists).
- **Aim Soft-Snap & Auto-Cast Selection:**
  - On `RequestCast`, `NetCastingService` queries `FishSpawnerService` using live server-evaluated shadow positions (`workspace:GetServerTimeNow()`) for aim soft-snap (`AIM_SHADOW_SNAP_RADIUS = 6`) or Easy Auto-Cast priority targeting.
- **Radius Detection During Soaking:**
  - On each soak catch tick, `NetCastingService` queries `FishSpawnerService.GetShadowsInRadius(targetPos, netRadius + 1.5)` for any shadows currently inside or swimming through the net's landing radius.
  - **Shadow Inside Radius:** Evaluates at the shadow `CatchInterval` with `SHADOW_BITE_CHANCE` (`0.85`). The server selects a catchable shadow and rolls weight and mutations. Silhouettes roll a species from the zone and rarity. Visible swimmers retain their displayed species. A successful bite decrements stock.
  - **Deep swimmers:** On ordinary spawns, 60% attempt to display a species model 4–9 studs below the surface. They can be caught by the same horizontal net check as shadows. Each visible swimmer has one stock.
  - **Catch feedback:** Successful shadow catches show a surface ripple and a short splash at the server's catch position.
  - **Empty Radius / Mid-Soak Departure:** If no catchable shadow is inside the net's radius (or a shadow swims out / depletes mid-soak), the net seamlessly falls back to open-water soaking (`CatchInterval * 1.25`, `0.65` bite chance, zone pool capped by `net.RarityCapRank`).
  - **Pity Floor:** If `MaxSoakTime` expires with `0` catches, the server awards `1` baseline-rarity fish from the current zone (`usedPity = true`, falling back to `Common` only if the zone pool is empty) with a rolled weight and no mutations.
- **Client Aim Sync:** The client's shadow renderer tags locally interpolated shadow models with `"FishShadow"` and maintains `ShadowId`, `Rarity`, `ZoneId`, `Stock`, and `IsTrophy` attributes so `NetAimPreview` snaps smoothly onto live swimming shadows with zero extra network calls.

---

## 5. Dynamic Fishing Hotspots & Roaming Trophy Shadows (D2)

### Dynamic Fishing Hotspots (`FeedingFrenzy` & `ShimmeringSchool`)
- **Concurrency & Cadence:** Up to **4** active hotspots server-wide (at most **1 per zone**, before event modifiers). First hotspot spawns `15s–25s` after startup; subsequent spawns occur every `35s–55s` when below cap. Active lifetime is `90s`.
- **Placement & Safety (`Y = 0`):** Zones with a player within `220` studs receive `3x` weight (`1x` otherwise). Radius is `14` studs (`SunnyIsland`/`LanternHarbor`) or `16` studs (outer zones). `probeHotspotWaterPoint` checks center + 8 perimeter rays at `radius + 4` studs for `Water`, keeps `radius + EDGE_MARGIN` inside zone bounds, maintains `>= radius + 16` studs clearance from `NetShopAnchor` supply rafts/docks, and separates hotspots by `>= 40` studs.
- **Hotspot Types & Bonuses (Net radius within `hotspot.radius + netRadius * 0.5`):**
  - **`FeedingFrenzy` (65% — Gold Ring):** `0.80x` catch interval, `+0.30` bonus luck, `1.20x` mutation chance. Attempts to spawn 30–40 silhouettes and 20–28 visible fish.
  - **`ShimmeringSchool` (35% — Cyan Ring):** `0.90x` catch interval, `+0.45` bonus luck, `1.50x` mutation chance (`2.0x` on `Gold`, `Bubble`, `Star`; `1.35x` on `Rainbow`). Attempts to spawn 16–24 silhouettes and 28–36 visible fish.
  - Both hotspot types mix silhouettes and visible fish in batches. Visible fish share a species within each hotspot and retain that species on catch. Each hotspot fish has one stock.
- **Clean Cleanup & Raycast Safety:** When an expired hotspot retires (`soakLocks == 0`), all remaining `hotspotId` shadows are despawned cleanly so standard zone shadow counts stay strictly `<= maxShadows`. All hotspot visual parts (`CanQuery = false`, `CanCollide = false`) live inside raycast-excluded `workspace.FishShadows`.

### Roaming Trophy Shadows
- **Concurrency & Cadence:** Max **1** active Roaming Trophy Shadow server-wide (`45s–65s` initial spawn, `120s–165s` respawn after despawn, `120s` lifetime deferred while soaked, `stock = 1`).
- **Multi-Point Trajectory & Soak Hold:** Cruises in `22–42` stud legs at `2.6–3.4 studs/s` (`0.8s–1.4s` turns), probing `0.25`, `0.5`, `0.75`, and `1.0` along every leg for water and anchor clearance. Locking onto a Trophy with `SetSoakLock` holds it in place cleanly through the throw/soak cycle (`+4.5` stud catch grace).
- **Rolls, Challenge & Visuals:** Spawns at the zone's highest rarity (falling back cleanly to the fisher's `effectiveRarityCapRank` if needed), sets `isResisting = true` (Challenge mode only—zero Easy/Auto penalty), grants `0.95` bite chance, `+0.60` bonus luck, `1.65x` mutation chance, and rolls weights in the top 35% (`t = 0.65 + 0.35 * rand`). Rendered at `1.45x` `"L"` scale with pulsing golden shimmer, `0.9s` wake ripples, and trophy-gold aim snaps in `NetAimPreview`.

### Studio Debug Commands (`RunService:IsStudio()`)
- `/hotspot spawn [zoneId] [frenzy|shimmer]` — Spawn a Dynamic Fishing Hotspot immediately.
- `/hotspot clear` — Retire all active hotspots cleanly.
- `/trophy spawn [zoneId]` — Spawn a Roaming Trophy Shadow immediately.
- `/trophy clear` — Despawn any active Trophy shadow.

---

## 6. Reproducible Offline RNG Model & Runtime Verification Scope
- **In-Repo Simulator:** `tools/phase2_rng_economy_sim.py` (`py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`) parses `FishConfig`, `BaitConfig`, `NetConfig`, `BoatConfig`, `CastingConstants`, `WorldEnvironmentConfig`, and `WorldEventConfig` directly from `src/ReplicatedStorage/Shared/` and enforces `20/20` startup formula parity checks against `FishSpawnerService.luau` and `NetCastingService.luau`.
- **Verified Offline (`N = 200,000`, deterministic across identical seeds):** Soft-compressed `effectiveLuck` (`<= 2.5` linear, asymptotic `6.5` cap), zone-relative `minRank` rarity pools (Open-Water `0.75x` & Shadow `1.35x` active in all 6 zones), 5 size tiers + Trophy `Big+` floor, 10 mutations + `effectiveLuck >= 1.25` dual-mutation gate + `rareTilt`, `PredatorChum` `2.0x` `IsResisting` species weight, contextual zone/time/weather (`Rain`/`Squall`/`Storm`)/event multipliers, and sequential rarity/mutation pity (`N = 100,000`).
- **Runtime Checks Still Required:** Offline Python MT19937 modeling validates config weights and mathematical parity, not live Roblox server `Random.new()` execution, real-time shadow stock contention across multiple players, or long-session pity/telemetry behavior in Studio/live servers.
