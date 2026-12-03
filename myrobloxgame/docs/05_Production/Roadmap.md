---
title: Roadmap
status: active
area: production
updated: 2026-12-03
---

# Roadmap

Fishing is the game. Story stays optional, skippable, and lightweight. Features ship in clean vertical phases so every release feels complete. See [[Concept_Summary]], [[Season 1 Mechanics Plan]], [[Sprint Board]], and [[Story_Bible]].

## Implemented Launch Foundation *(Live in `src/`)*
- **Core Loop & Modes:** Easy (AFK + Auto-Recast) and optional Challenge Mode (`Perfect` / `Good` / `Miss` timing bar + `12` Resisting Fish predator species).
- **World & Zones:** `SunnyIsland` starter cove, `LanternHarbor` hub, and `4` connected outer zones (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) with `4` Floating Supply Rafts, day/night/tide/weather (`Clear`–`Squall`), and server-wide `GlowtideSurge` world events.
- **Fish, Hotspots & Pity:** `65` species across `7` active tiers (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`, `Normal`, `Big`, `Huge`, `Colossal`) with `1 in X` odds, `10` mutations (up to 2 per catch), unified **Luck** scaling across rarity/mutation/size, `FeedingFrenzy` / `ShimmeringSchool` Hotspots, Roaming Trophy schools, and Fair-Odds Pity (`PlayerProfile_v1.pity`).
- **Gear, Boats & Upgrades:** `7` main ladder nets (`Twine` → `Silver`) + `8` special side nets (`LanternNet` → `GoldenNet`), `6` drivable boats (`Rowboat` → `LanternGalleon`) with passive perks, Set-Course Auto-Sail & Fast-Travel docks, Co-op Crew Aura & Shared Net Casting, per-net/per-boat/per-second Showcase upgrades (`+5x` scale), `1–3` Enchant slots (`AutoSellWeave`), and Coin-only Bait & Chum.
- **Meta & Social Features:** Fishing License Lv. `1–50` + **Rebirths starting at Lv. 10**, **Fish Book** (`Book • X/65` + Harbor Light relighting + optional Season 1 Replay Journal backend), Daily (`16` pool) & Weekly (`12` pool) Tasks, `14` Barnaby/Mira NPC Quests, Cosmetic Shop (Coins + `GamePassId = 0` Robux placeholders), Career Record Boards (4 Server Crowns + Top-5), Photo Mode, and `PlayerProfile_v1` DataStore saving.

---

## Pre-Art & Pre-Publish Milestones
1. **2-Player QA Stress Test:** Multi-player validation of Crew Aura, Shared Nets, boat seating/despawns, Record Board updates, and DataStore integrity.
2. **Narrative Companion & Audio Layers *(Parked until QA completes)*:** Nori companion & float-tap ritual (`M2`), Season 1 Climax scenes & *Nori's Corner*/helper pets (`D4`), Season 1 sub-zone buoys (`M6`), and `SoundController` / `AudioConfig` SFX & Hum (`D1`).
3. **3D World Art & Blender Polish Pass:** Custom island props, harbor/boat/fish models, foliage, and recorded voice clips.
4. **Pre-Publish Gate:** Finalize game title, enable Studio API Services, save `.rbxl` cleanly, assign live Robux GamePass IDs, and verify [[Monetization]] / Paid Random Items policy compliance.

---

## Update 1 & 2: Coastal Expansion & Base Building
- **Custom Land & 16-Player Base Plots:** Dedicated big starting shore layout (map-edge starter cove anchoring the open sea) and up to `16` individual player base/dock land plots with furniture, lights, plants, and relax items (hammock, campfire, music).
- **Custom Land Models & Sub-Zone Islands:** Sculpt standalone islands for *Willowbend*, *Coral Gardens*, *Kelpwood*, *Moonwake Bay*, *Icebreak Strait*, *Stormwake Sea*, and *Pearl Deep* + co-op *Postcards* stories.
- **Helper Pets, Crafting & Social:** Seagull/otter companion behaviors, material-based Net Crafting, message-in-a-bottle finds, deterministic Comfort Passes, and rotating cosmetics.

---

## Update 3 & Seasons 2–6: Outer Realms & Endgame
- **Reserved Rarity Tiers (#13–#37), Nets & Boats:** `UltraRare` → `Glitch/Paradox/Unobtainable`, `Coral`/`Pearl`/`Starweave`/`Ancient` + `GhostNet` nets, remaining roadmap boats (`Canoe`, `Speedboat`, `Catamaran`, `Storm Cutter`, `Ice Breaker`, `Deep Diver`), and reserved mutations (`Ember`, `Crystal`, `Pearl`, `Ghost`, `Neon`, `Candy`, `Sand`, `Ink`).
- **Seasons 2–6 Arc ([[Story_Bible]]):** *The Dredge* (Ember Shoals, Crystal Reach, Dredgeport, Glowtide Gate), *The First Weavers* (Old Netways), *The Keeper* co-op world boss (Deep Trench), *Skyward* (Star Sea), and *The Last Net* (The Edge).
- **Live Ops:** Recurring 6–8 week Season Pass tracks, seasonal events, and trading policy review (`IsPaidItemTradingAllowed`).

---

## Core Principles
- Cozy early, adventurous later; danger is always optional.
- Gates (net tier, zone access, License level) come from play only.
- Fair drops: pity timer, visible mechanics, zero Paid Random Items traps.
- No player-to-player trading for now.

## Open Questions
- Final game title (working title *Nori's List*)
- Exact layout sizing for 16-player home land/base plots in Update 1+
