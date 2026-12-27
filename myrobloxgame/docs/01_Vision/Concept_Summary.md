---
title: Concept Summary
status: active
area: vision
updated: 2026-12-27
---

# Fishnett — Open-World Net Fishing

> For the current release state, see [[Current Build and Next Steps]]. Story is optional in the design and its player-facing UI is deferred for this release. The one glass-front aquarium is a Plot 01 pilot; the three logical showcase slots remain.

## Pitch
Sail or walk across **Horizon** and fish with a **net** instead of a rod. Starts cozy and relaxed on **Sunny Island**, then grows into adventure with storms, deep waters, and the **Glowtide** legend. Fishing is the game; story ([[Story_Bible]]) is optional background delivered via text bubbles and short voice lines.

## Core Loop
1. **Cast** the net from the dock or a boat, aimed anywhere on water.
2. **Haul** automatically when full or on a timer.
3. **Sell** fish for cash, or **showcase** them for passive income.
4. **Upgrade** nets, boats, and the dock.
5. **Travel** to new zones for better fish and higher rarity tiers.

## Casting Modes
- **Easy (AFK):** tap once, auto-aim at nearby fish shadows, auto-haul. Slower but steady progress.
- **Challenge:** aim and timing. Higher rarity odds and bonus fish.
- Challenge is optional and never required for progression.

## Fish Visibility
Fish appear as **shadows under the water**. Silhouette size and glow hint at rarity.

## Tone Arc
- **Cozy (early):** safe waters, no failure, calm music.
- **Transition (mid):** weather, fog, currents, night fishing.
- **Adventure (late):** storm seas, wrecks, trenches, sea monster bosses.
- Danger is always optional until the player chooses to go farther.

## World
- **Sunny Island (`SunnyIsland`):** Main starting island with calm shallows, Selling NPC (`SellingNpcPad`), 3 showcase pools, Marina (`BoatDockPad`), Career Record Board (`RecordBoardPad`), and Barnaby's dock quests.
- **Lantern Harbor (`LanternHarbor`):** Cozy evening hub with Fast-Travel Dock (`HarborBoatDock`), `HarborFishBuyerPad`, `HarborGearStallPad`, Career Record Board, and Harbor Keeper Mira's quests.
- **Outer Playable Waters & Supply Rafts (4 zones):** `Driftshore`, `Bluewide`, `DeepReef`, and `SunkenReach`, each with an anchored Supply Raft (`DriftshoreSupplyRaft`, `BluewideSupplyRaft`, `DeepReefSupplyRaft`, `SunkenReachSupplyRaft`) stocking late-ladder and special side nets.
- **Future Sub-Zones & Seasons 2–6:** Narrative sub-locales and Update 1+ realms live in [[Story_Bible]] and [[Lore_and_Concept]].

## Fish Rarity (launch: 7 active tiers of 37 planned)
Active: Common, Uncommon, Unusual, Fine, Rare, Double Rare, Super Rare.
Reserved for updates: Ultra Rare through Glitch/Paradox/Unobtainable (see [[Rarity_Tiers]]).
Roster: 65 species at launch (see [[Fish_Roster]]).

## Mutations (10)
Gold, Bubble, Frost, Lantern, Coral, Storm, Moss, Star, Shadow, Rainbow (rarest).
- Some are gated by weather or time of day.
- A fish can carry two at once.
- Special nets boost matching mutations.

## Nets
### Main Net Ladder (one net per rarity tier)
Each net has a rarity cap, the highest tier it can catch. Higher nets still catch lower fish, but tier odds shift toward rare fish.

| # | Net | Rarity cap | Capacity |
|---|---|---|---|
| 1 | Twine Net | Common | 5 |
| 2 | Rope Net | Uncommon | 8 |
| 3 | Reed Net | Unusual | 11 |
| 4 | Bamboo Net | Fine | 14 |
| 5 | Iron Net | Rare | 18 |
| 6 | Steel Net | Double Rare | 23 |
| 7 | Silver Net | Super Rare | 30 |

Coral, Pearl, Starweave, and Ancient nets are reserved for later tiers.

- Twine and Rope match the early-zone rule (Common and Uncommon only).
- Each net has upgrade levels and its own luck, strength, and haul speed.
- Net looks change by tier so rarity is visible at a glance.
- Special nets (below) are side nets, not part of the main ladder.

### Stats and Special Nets
- **Core & Upgradeable Stats:** Size, Reach, Haul Speed, and Luck (upgraded per net in [[Upgrades]]), plus fixed net traits (Capacity, `MaxSoakTime`, `ChallengeBonus`).
- **8 Active Special Side Nets:** `LanternNet`, `TideNet`, `BubbleNet`, `NightNet`, `MagnetNet`, `StormNet`, `ChainNet`, and `GoldenNet` (each inherits the highest owned main-ladder `RarityCapRank`). `GhostNet` is reserved for Update 3+.
- **Extras:** Enchant slots (`1`–`3` unlocked per net + `AutoSellWeave` rare enchant), net cosmetics (`CosmeticsConfig`), and future net crafting.

## Boats
- **6 Active Drivable Boats (`BoatConfig`):** `Rowboat`, `Dinghy`, `Coastal Sailboat`, `Fishing Skiff`, `Trawler`, and `Galleon` (`LanternGalleon`), each upgradeable per boat (`Engine`, `CargoHold`, `Cabin`) with signature passive perks starting on `Sailboat`+.
- **12-Boat Full Roadmap (`[[Boats and Travel]]`):** 6 additional boats reserved for Update 1+ (`Canoe`, `Speedboat`, `Catamaran`, `Storm Cutter`, `Ice Breaker`, `Deep Diver`).
- **Travel:** Free manual sailing, Set-Course Auto-Sail (`Set-Course`), and instant dock-to-dock Fast Travel between `SunnyIsland` and `LanternHarbor` (with Co-op Crew Aura and Shared Net Casting between nearby players/boats).

## Economy
- **Income:** Selling fish (`SellingNpcPad`, `HarborFishBuyerPad`), 3 showcase pools (`ShowcasePools` Lv. 0–5), Daily & Weekly tasks, Island NPC quests, Fish Book milestone rewards, and Rebirths.
- **Value Scaling & Fish Sizes:** Base species values scale ~2.5x per tier across all 7 active tiers (`Common` `500 C` mean up to `SuperRare` `120,000 C` mean); **5 Fish Size tiers** (`Small` `0.85x`, `Normal` `1.00x`, `Big` `1.35x`, `Huge` `2.00x`, `Colossal` `3.50x`) multiply weight/value, mutations multiply `1.5x` to `10.0x` (up to 2 mutations per catch), and `1 in X` prestige odds multiply **rarity × mutation × size**.
- **Robux Store:** Comfort, cosmetics, and titles (`[[Cosmetic Shop]]`, `[[Monetization]]`)—never progression gates or Paid Random Items violations.
- **Upgrade Costs & First Hour:** Per-net/per-boat upgrades scale ~1.5x per level (rounded to `250 C`, `[[Upgrades]]`); Showcase pools pay **per-second (`Coins/sec`)** up to a ~40-minute cap.
- **AFK vs Active:** Easy AFK mode nets steady progress while active Challenge casts (~1.8–2.5x effective edge), Hotspots, and Roaming Trophy schools pull ahead.
- **Fair Drops & Unified Luck:** Total player **Luck** scales rarity weights (`rank^0.45`), mutation/dual-mutation chance & rare mutation weights, and `Big`/`Huge`/`Colossal` size odds, backed by server-tracked Fair-Odds Pity (`PlayerProfile_v1.pity`).

## Cozy Extras
Floating home dock decoration, showcase aquarium pools, pet companions (seagull, otter) that help haul.

## Long-Term Goals (fishing-first)
- **Collection:** **Fish Book** (`Book • X/65` UI; tied to *Nori's List* story journal) tracking species sketches, best weights/sizes, notes, and mutation sets.
- **Progression:** Zones, boats, nets, Fishing License (Lv. `1–50`), and **Rebirths** starting at **Lv. 10** (`120` catches).
- **Mastery:** Challenge records, `1 in X` rare catches, and Career Record Boards.
- Light backdrop: Fish Book collection milestones warm Horizon’s harbor lights and herald the Glowtide (see [[Story_Bible]]). No required cutscenes.
- Short fishing quests, daily and weekly goals, seasonal events.

## Social
Solo and co-op. Trading is out for now.

## Launch Build Snapshot
- **World & Zones:** `SunnyIsland`, `LanternHarbor`, and 4 open-water zones (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) with 4 anchored Supply Rafts, day/night/tide/weather cycles (`Clear`–`Squall`), and server-wide `GlowtideSurge` world events.
- **Fish & Spawning:** 65 species across 7 active rarity tiers (`Fish_Roster`), 10 mutations (up to 2 per fish), 5 Fish Size tiers (`Small`–`Colossal`) with `1 in X` catch odds, visible shadows, `FeedingFrenzy` / `ShimmeringSchool` Hotspots, Roaming Trophy schools, and Fair-Odds Pity.
- **Gear, Boats & Progression:** 7 main nets + 8 special side nets (`NetConfig`), 6 drivable boats (`BoatConfig`), per-net/per-boat upgrades, 1–3 Net Enchant slots (`AutoSellWeave`), Bait/Chum consumables, Cosmetics & Titles, Fishing License Lv. 1–50 & Rebirths (Lv. 10+), Daily/Weekly tasks, NPC quests, per-second Showcase pools (`Coins/sec`), **Fish Book**, Career Record Boards, and Photo Mode.
- **Co-op & Persistence:** Co-op Crew Aura, Shared Net Casting, optional Season 1 `StoryService` Journal backend, and `PlayerProfile_v1` DataStore persistence.

## Open Questions
- Semi-final game title: Fishnett. Final update zone names (see [[Story_Bible]])
- Challenge mode polish & feel
- Co-op features (Update 2)
