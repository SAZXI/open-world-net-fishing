---
title: Fish Roster
status: active
area: systems
updated: 2026-12-27
---

# Fish Roster

> **Asset status, Dec 27:** **65/65 (100%)** of launch species now have hero model templates wired in `FishConfig` (`Common` 10, `Uncommon` 10, `Unusual` 9, `Fine` 9, `Rare` 9, `DoubleRare` 9, `SuperRare` 9), all normalized (`SmoothPlastic`, white vertex-color tint, `Atomic` streaming, 4-bone rig) with all existing shadow families and catch tables preserved. See [[Current Build and Next Steps]] and [[Fishnett Fish Detail Design Guide]].

**65 active species** across **7 active rarity tiers** (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`, `Normal`, `Big`, `Huge`, `Colossal`), and **10 mutations** (up to **2 mutations per catch**). Every species below is sourced directly from `ReplicatedStorage/Shared/FishConfig` (`+5x` economy scale). See [[Rarity_Tiers]], [[Fish Spawner System]], [[Fish Book]], [[Net Casting System]], [[Common Fish Blender Batch Spec]], [[Fish Animation and Locomotion Reference]], and [[Cute Stylized Fantasy Fish Design Reference]].

Naming rules: one or two simple words, real fish names where possible, mutation as prefix (`"Gold Perch"`, `"Star Storm Marlin"`).

## Common (10) — Net Cap: Twine (`Rank 1`)
| Id         | Display Name | Zones                          | Base Value (C) | Weight (kg) | SpawnWeight | Base 1 in X | Notes / Flavor                                                         |
| ---------- | ------------ | ------------------------------ | -------------- | ----------- | ----------- | ----------- | ---------------------------------------------------------------------- |
| `Minnow`   | Minnow       | `SunnyIsland`                  | `400`          | `0.2–0.6`   | `24`        | `1 in 2`    | Tiny darting swimmers that gather in shimmering schools by the dock.   |
| `Perch`    | Perch        | `SunnyIsland`                  | `600`          | `0.7–2.0`   | `16`        | `1 in 10`   | A cheerful little fish that loves the warm shallows.                   |
| `Sardine`  | Sardine      | `SunnyIsland`                  | `450`          | `0.3–0.8`   | `22`        | `1 in 4`    | Silver and swift, flashing like dropped coins in the afternoon surf.   |
| `Sunfish`  | Sunfish      | `SunnyIsland`                  | `500`          | `0.5–1.4`   | `18`        | `1 in 8`    | Warms its rounded sides right beneath the sunlit surface of the cove.  |
| `Goby`     | Goby         | `SunnyIsland`                  | `450`          | `0.3–0.9`   | `20`        | `1 in 6`    | A curious little bottom-dweller that peeks from sandy cove pebbles.    |
| `Carp`     | Carp         | `SunnyIsland`, `LanternHarbor` | `600`          | `1.2–3.2`   | `14`        | `1 in 11`   | A calm, sturdy cruiser that drifts unhurried through coastal shallows. |
| `Anchovy`  | Anchovy      | `LanternHarbor`                | `450`          | `0.2–0.6`   | `24`        | `1 in 3`    | Zippy harbor swimmers that school tightly around the stone quay.       |
| `Herring`  | Herring      | `LanternHarbor`                | `550`          | `0.6–1.8`   | `18`        | `1 in 9`    | Travels in steady silver ribbons along the outer harbor wall.          |
| `Smelt`    | Smelt        | `LanternHarbor`                | `500`          | `0.3–0.9`   | `22`        | `1 in 5`    | Slender and bright, riding the cool evening tide into Lantern Harbor.  |
| `Bluegill` | Bluegill     | `SunnyIsland`, `LanternHarbor` | `500`          | `0.4–1.3`   | `18`        | `1 in 7`    | Playful and bold, nibbling near every wooden pier from cove to harbor. |

## Uncommon (10) — Net Cap: Rope (`Rank 2`)
*Full economy/Showcase math, BCF swimming kinematics, 5-role palettes, 5 Blender archetypes + `Shadow_Spear`, and 4-bone rig tuning live in [[Uncommon Fish Production Spec]].*

| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Base 1 in X | Notes / Flavor |
|---|---|---|---|---|---|---|---|
| `Bass` | Bass | `SunnyIsland` | `1,200` | `1.4–3.8` | `8` | `1 in 16` | A proud cove hunter that lurks in the deeper shadows past the pier. |
| `Catfish` | Catfish | `SunnyIsland` | `1,350` | `2.2–5.6` | `6` | `1 in 28` | Whiskered and mellow, resting peacefully along the sandy floor. |
| `Trout` | Trout | `SunnyIsland` | `1,250` | `1.3–3.5` | `8` | `1 in 22` | Sleek and speckled, preferring the clearest currents off Sunny Island. |
| `SunCarp` | Sun Carp | `SunnyIsland` | `1,400` | `1.8–4.6` | `6` | `1 in 30` | Its scales shine brighter on sunny days. |
| `Mullet` | Mullet | `SunnyIsland`, `LanternHarbor` | `1,100` | `1.0–2.6` | `9` | `1 in 12` | Known for joyful leaps across calm cove water at golden hour. |
| `Mackerel` | Mackerel | `LanternHarbor` | `1,200` | `1.4–3.8` | `8` | `1 in 18` | Fast blue-green stripes built for cruising the breezy harbor channel. |
| `Snapper` | Snapper | `LanternHarbor` | `1,300` | `2.0–5.0` | `7` | `1 in 24` | A rosy-finned harbor prize loved by quay cooks and collectors alike. |
| `LanternFish` | Lantern Fish | `LanternHarbor` | `1,300` | `1.5–4.0` | `6` | `1 in 26` | Follows the harbor lights home at night. |
| `Garfish` | Garfish | `LanternHarbor` | `1,250` | `1.2–3.4` | `8` | `1 in 20` | Long and needle-quick, gliding just beneath the harbor ripples. |
| `Butterfish` | Butterfish | `SunnyIsland`, `LanternHarbor` | `1,150` | `0.8–2.2` | `9` | `1 in 14` | Smooth, gleaming scales that catch the soft glow of dock lanterns. |

## Unusual (9) — Net Cap: Reed (`Rank 3`)
*Full Driftshore economy/Showcase math, BCF swimming kinematics, 5-role palettes, 4 Blender archetypes + `Shadow_Flat`, and `Flounder`/`Sole` dorsoventral rig overrides live in [[Unusual Fish Production Spec]].*

| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Base 1 in X | Notes / Flavor |
|---|---|---|---|---|---|---|---|
| `Tilapia` | Tilapia | `Driftshore` | `2,750` | `0.9–2.6` | `15` | `1 in 40` | Warm-water coastal cousin cruising the sheltered inlets of Driftshore. |
| `Crappie` | Crappie | `Driftshore` | `2,850` | `0.7–2.1` | `15` | `1 in 45` | Dappled little schooler hovering quietly beneath drifting foam lines. |
| `Whitefish` | Whitefish | `Driftshore` | `3,000` | `1.4–3.8` | `14` | `1 in 55` | Clean, silver-flanked swimmer favoring the crisp outer Driftshore currents. |
| `Grayling` | Grayling | `Driftshore` | `3,150` | `1.2–3.4` | `13` | `1 in 66` | Carries a sailboat dorsal fin that glints sapphire when breaking the surface. |
| `Pickerel` | Pickerel | `Driftshore` | `3,300` | `1.8–4.8` | `12` | `1 in 80` | Patient ambush swimmer tucked along the sunlit sandbar drop-offs. |
| `Shad` | Shad | `Driftshore` | `2,700` | `1.8–4.5` | `16` | `1 in 35` | Silver coastal runners that ride the breezy Driftshore swells. |
| `Flounder` | Flounder | `Driftshore` | `2,900` | `2.0–5.2` | `15` | `1 in 50` | Rests flat along sunlit sandbars until a net drifts overhead. |
| `Cod` | Cod | `Driftshore` | `3,100` | `3.2–7.8` | `14` | `1 in 60` | A hearty cold-current traveler prized by harbor kitchens. |
| `Sole` | Sole | `Driftshore` | `3,250` | `2.4–6.0` | `13` | `1 in 72` | Glides silently across the outer shelf with ribbon-smooth fins. |

## Fine (9) — Net Cap: Bamboo (`Rank 4`)
| Id           | Display Name | Zones                    | Base Value (C) | Weight (kg) | SpawnWeight | Base 1 in X | Notes / Flavor                                                                       |
| ------------ | ------------ | ------------------------ | -------------- | ----------- | ----------- | ----------- | ------------------------------------------------------------------------------------ |
| `Pike`       | Pike         | `Driftshore`             | `7,500`        | `3.5–9.5`   | `7`         | `1 in 155`  | **Resisting.** A sharp-snouted predator that strikes fast and tests every net weave. |
| `Salmon`     | Salmon       | `Driftshore`, `Bluewide` | `7,250`        | `3.0–8.5`   | `8`         | `1 in 140`  | Strong silvery migratory swimmer bounding cleanly over open swells.                  |
| `Walleye`    | Walleye      | `Driftshore`             | `7,000`        | `2.2–6.0`   | `8`         | `1 in 110`  | Pale-eyed twilight hunter drifting along the deeper Driftshore ledges.               |
| `Clownfish`  | Clownfish    | `Driftshore`             | `6,750`        | `0.5–1.4`   | `9`         | `1 in 95`   | Bright orange bands darting playfully around outer shelf currents.                   |
| `Angelfish`  | Angelfish    | `Driftshore`             | `7,250`        | `1.2–3.0`   | `8`         | `1 in 125`  | Graceful tall fins that shimmer like stained glass in clear water.                   |
| `ReefRay`    | Reef Ray     | `Driftshore`, `Bluewide` | `7,750`        | `4.5–11.0`  | `7`         | `1 in 185`  | Sweeps wide turquoise circles where the coastal shelf drops away.                    |
| `KelpEel`    | Kelp Eel     | `Driftshore`, `Bluewide` | `7,750`        | `2.5–6.8`   | `7`         | `1 in 170`  | Olive-green ribbon winding gracefully between swaying current lines.                 |
| `Pufferfish` | Pufferfish   | `Driftshore`, `Bluewide` | `8,000`        | `1.0–2.8`   | `7`         | `1 in 200`  | Plump and spiky-sweet, bobbing along calmly like a floating lantern.                 |
| `Barracuda`  | Barracuda    | `Driftshore`, `Bluewide` | `8,250`        | `5.0–12.5`  | `6`         | `1 in 220`  | **Resisting.** A sleek silver arrow that flashes past boats in open water.           |

## Rare (9) — Net Cap: Iron (`Rank 5`)
| Id           | Display Name | Zones                  | Base Value (C) | Weight (kg) | SpawnWeight | Base 1 in X | Notes / Flavor                                                                 |
|---|---|---|---|---|---|---|---|
| `Tuna`       | Tuna         | `Bluewide`             | `18,500`       | `18.0–46.0` | `8`         | `1 in 260` | A tireless deep-sea sprinter built for the wide blue expanse.                  |
| `Swordfish`  | Swordfish    | `Bluewide`             | `20,750`       | `25.0–65.0` | `6`         | `1 in 560` | **Resisting.** Cuts the deep horizon with a gleaming blade and fearless grace. |
| `MahiMahi`   | Mahi Mahi    | `Bluewide`             | `19,500`       | `10.0–26.0` | `7`         | `1 in 340` | Dazzling emerald and gold flanks leaping across sunny Bluewide waves.          |
| `MoonCarp`   | Moon Carp    | `Bluewide`             | `19,000`       | `6.0–16.0`  | `7`         | `1 in 300` | Pale crescent scales that mirror moonlight across calm Bluewide waves.         |
| `MorayEel`   | Moray Eel    | `Bluewide`, `DeepReef` | `19,750`       | `8.0–22.0`  | `7`         | `1 in 380` | Long emerald serpent gliding effortlessly between deep sea ledges.             |
| `Stingray`   | Stingray     | `Bluewide`, `DeepReef` | `20,000`       | `14.0–36.0` | `6`         | `1 in 420` | Broad velvet-winged glider sweeping the dark sandy channels.                   |
| `Sturgeon`   | Sturgeon     | `Bluewide`             | `21,250`       | `22.0–58.0` | `5`         | `1 in 620` | An armored ocean elder said to remember every lighthouse beam.                 |
| `Halibut`    | Halibut      | `Bluewide`, `DeepReef` | `20,500`       | `20.0–52.0` | `6`         | `1 in 460` | Heavy flatfish giant resting motionless over deep cold shelves.                |
| `ArcticChar` | Arctic Char  | `Bluewide`             | `20,750`       | `5.5–14.5`  | `6`         | `1 in 510` | Flame-bellied northern wanderer thriving where icy offshore currents meet.     |

## Double Rare (9) — Net Cap: Steel (`Rank 6`)
| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Base 1 in X | Notes / Flavor |
|---|---|---|---|---|---|---|---|
| `Marlin` | Marlin | `DeepReef` | `46,000` | `45.0–120.0` | `8` | `1 in 750` | **Resisting.** Slices through Deep Reef swells with a cobalt crest and dazzling speed. |
| `Sailfish` | Sailfish | `DeepReef` | `47,000` | `35.0–95.0` | `8` | `1 in 850` | Unfurls a tall sapphire sail as it dances across the outer currents. |
| `StormEel` | Storm Eel | `DeepReef` | `48,000` | `24.0–65.0` | `7` | `1 in 950` | Crackles across whitecap swells like a lightning streak beneath the foam. |
| `PearlShark` | Pearl Shark | `DeepReef` | `49,000` | `55.0–145.0` | `7` | `1 in 1,050` | **Resisting.** Iridescent nacre-grey prowler circling the glowing spires of Deep Reef. |
| `MantaRay` | Manta Ray | `DeepReef` | `50,000` | `80.0–210.0` | `7` | `1 in 1,200` | Glides like a gentle sea kite above the glowing Deep Reef drop-off. |
| `GiantGrouper` | Giant Grouper | `DeepReef`, `SunkenReach` | `51,000` | `70.0–185.0` | `6` | `1 in 1,350` | Broad, mossy sea boulder of a fish guarding sunken coral arches. |
| `Hammerhead` | Hammerhead | `DeepReef`, `SunkenReach` | `52,000` | `90.0–240.0` | `6` | `1 in 1,500` | **Resisting.** Patrols the twilight ridge between Deep Reef and the Sunken Reach. |
| `Oarfish` | Oarfish | `DeepReef`, `SunkenReach` | `54,000` | `65.0–180.0` | `5` | `1 in 1,800` | A shimmering silver ribbon that rises from abyssal trenches at dusk. |
| `Anglerfish` | Anglerfish | `DeepReef`, `SunkenReach` | `53,000` | `18.0–48.0` | `5` | `1 in 1,650` | Bobs a tiny warm lure above the pitch-black abyssal shelf. |

## Super Rare (9) — Net Cap: Silver (`Rank 7`)
| Id              | Display Name   | Zones                     | Base Value (C) | Weight (kg)   | SpawnWeight | Base 1 in X  | Notes / Flavor                                                                                   |
| --------------- | -------------- | ------------------------- | -------------- | ------------- | ----------- | ------------ | ------------------------------------------------------------------------------------------------ |
| `GreatWhite`    | Great White    | `SunkenReach`             | `122,500`      | `220.0–540.0` | `5`         | `1 in 3,500` | **Resisting.** An apex silhouette that turns the deepest waters dead silent as it passes.        |
| `WhaleShark`    | Whale Shark    | `SunkenReach`             | `125,000`      | `320.0–780.0` | `4`         | `1 in 4,600` | **Resisting.** Star-speckled and serene, swimming like a living constellation beneath the waves. |
| `TigerShark`    | Tiger Shark    | `SunkenReach`             | `115,000`      | `180.0–440.0` | `5`         | `1 in 2,800` | **Resisting.** Bold dark stripes prowling the outer storm border above the trench.               |
| `MakoShark`     | Mako Shark     | `SunkenReach`             | `117,500`      | `150.0–370.0` | `5`         | `1 in 3,100` | **Resisting.** Blue-torpedo predator built for breathtaking bursts across open trench water.     |
| `ThresherShark` | Thresher Shark | `DeepReef`, `SunkenReach` | `122,500`      | `130.0–320.0` | `5`         | `1 in 3,800` | **Resisting.** Whips its long scythe tail through shimmering schools over the abyss.             |
| `BluefinTuna`   | Bluefin Tuna   | `SunkenReach`             | `110,000`      | `110.0–290.0` | `6`         | `1 in 2,200` | A legendary deep-sea monarch prized across every harbor in the archipelago.                      |
| `MolaMola`      | Mola Mola      | `SunkenReach`             | `115,000`      | `140.0–360.0` | `6`         | `1 in 2,500` | A colossal sun-basking gentle giant drifting peacefully over the trench.                         |
| `Sawfish`       | Sawfish        | `SunkenReach`             | `125,000`      | `160.0–400.0` | `4`         | `1 in 4,200` | **Resisting.** Sweeps a toothed bronze blade just above ancient sunken wrecks.                   |
| `Coelacanth`    | Coelacanth     | `SunkenReach`             | `127,500`      | `55.0–140.0`  | `4`         | `1 in 5,000` | An ancient lantern-eyed relic from the oldest floor of the Sunken Reach.                         |

## Active Mutations (10)
All 10 mutations are active in `FishConfig.Mutations` (`Gold` 2.5x, `Bubble` 1.75x, `Moss` 1.5x, `Frost` 2.0x, `Lantern` 2.25x, `Coral` 2.0x, `Storm` 3.0x, `Star` 3.5x, `Shadow` 4.0x, `Rainbow` 10.0x):
- **Weather / Time / Zone Boosts (`FishSpawnerService`):** `Lantern` & `Star` boost at Night/Dusk, `Frost` boosts in `DeepReef`/`SunkenReach`, `Coral` boosts in `Driftshore`/`DeepReef`, `Storm` boosts in `Bluewide`/`SunkenReach` or `LightRain`/`Squall`, `Shadow` boosts in `SunkenReach` or Night, and `Rainbow` stays ultra-rare across all waters (with Luck tilt favoring `Weight <= 16` rare mutations).
- **Dual-Mutation Rolls:** Total luck `>= 1.25` or `Perfect` Challenge hauls can roll a second distinct mutation (`FishInstance.mutations` capped at 2 distinct entries), stacking both multipliers multiplicatively.
- **Resisting Predator Species (`IsResisting = true`):** `Pike`, `Barracuda`, `Swordfish`, `Marlin`, `PearlShark`, `Hammerhead`, `GreatWhite`, `WhaleShark`, `TigerShark`, `MakoShark`, `ThresherShark`, and `Sawfish` trigger tightened Challenge timing windows (`0.80x` width) with extra Challenge bonus rewards (`+1` roll, `+0.25x` luck).

## 5 Fish Size Tiers (`FishConfig.SizeTiers`) & `1 in X` Odds
| Size Tier | Base Odds (`1x` Luck) | Weight Mult (on `[Min, Max]`) | Value Mult | Visual Scale (`Showcase`) |
|---|---|---|---|---|
| `Small` | `20.0%` (`1 in 5`) | `0.65x – 0.85x` | `0.85x` | `0.80x` |
| `Normal` | `64.0%` (`1 in 1.56`) | `0.85x – 1.15x` | `1.00x` | `1.00x` |
| `Big` | `12.0%` (`1 in 8.33`) | `1.15x – 1.55x` | `1.35x` | `1.22x` |
| `Huge` | `3.5%` (`1 in 28.6`) | `1.55x – 2.15x` | `2.00x` | `1.50x` |
| `Colossal` | `0.5%` (`1 in 200`) | `2.15x – 3.00x` | `3.50x` | `1.85x` |

- **`1 in X` Formula (`FishConfig.ComputeCatchOdds`):** Multiplies each species's unique `BaseOddsDenom` (`1 in 2` `Minnow` → `1 in 5,000` `Coelacanth`, with tier-level fallback if `fishId` is omitted) × `mutationDenom` (`1` unmutated; exact product weight fraction for 1 or 2 mutations) × `sizeDenom` (`0.85` Small, `1` Normal, `8.33` Big, `28.57` Huge, `200` Colossal) and formats cleanly via `FishConfig.FormatOdds` (e.g. `1 in 2`, `1 in 5,000`, `1 in 1.12M`, `1 in 29.21M`).

## Held for Later Tiers
Mythic tier (#24), reserved for future updates: Golden Whale, Lantern Ray, Moon Whale, Storm Shark, Giant Squid, Sea Serpent, Dragon Koi.

Epic (#17), Legendary (#23), and all other reserved tiers get fresh species when their zones open in Seasons 2–6.

## Notes
- All **65 active species** map across the **6 live water zones** (`SunnyIsland`, `LanternHarbor`, `Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`), with starter coves (`SunnyIsland`, `LanternHarbor`) kept strictly `Common` / `Uncommon`.
- **12 active resisting predators (`IsResisting = true`):** `Pike`, `Barracuda`, `Swordfish`, `Marlin`, `PearlShark`, `Hammerhead`, `GreatWhite`, `WhaleShark`, `TigerShark`, `MakoShark`, `ThresherShark`, and `Sawfish`.
- Contextual mutation fits (`FishSpawnerService`): `Coral` in `Driftshore`/`DeepReef`, `Frost` in `DeepReef`/`SunkenReach`, `Storm` in `Bluewide`/`SunkenReach`/`LightRain`/`Squall`, `Shadow` in `SunkenReach`/`Night`, and `Lantern`/`Star` at `Dusk`/`Night`.
- `FishConfig.LegacyIdMigrations` cleanly preserves compatibility whenever legacy IDs (`SeaBass`, `Koi`, `LanternEel`, etc.) are migrated in old saves.
