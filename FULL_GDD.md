# Open-World Net Fishing — Full Compiled GDD

> Flat single-file mirror of `myrobloxgame/` generated for AI/tool ingestion without modifying the Obsidian vault folder structure (excludes binary/compressed Excalidraw canvas files).

## Table of Contents (38 Files)

1. `myrobloxgame/00_Home.md`
2. `myrobloxgame/AGENTS.md`
3. `myrobloxgame/docs/01_Vision/Concept_Summary.md`
4. `myrobloxgame/docs/01_Vision/Lore_and_Concept.md`
5. `myrobloxgame/docs/01_Vision/Story_Bible.md`
6. `myrobloxgame/docs/02_Systems/Boats and Travel.md`
7. `myrobloxgame/docs/02_Systems/Cosmetic Shop.md`
8. `myrobloxgame/docs/02_Systems/Daily Tasks.md`
9. `myrobloxgame/docs/02_Systems/Economy and Showcase System.md`
10. `myrobloxgame/docs/02_Systems/Fish Book.md`
11. `myrobloxgame/docs/02_Systems/Fish Spawner System.md`
12. `myrobloxgame/docs/02_Systems/Fish_Roster.md`
13. `myrobloxgame/docs/02_Systems/Fishing License.md`
14. `myrobloxgame/docs/02_Systems/Island NPC Quests.md`
15. `myrobloxgame/docs/02_Systems/Monetization.md`
16. `myrobloxgame/docs/02_Systems/Net Casting System.md`
17. `myrobloxgame/docs/02_Systems/Net Progression and Shop.md`
18. `myrobloxgame/docs/02_Systems/Rarity_Tiers.md`
19. `myrobloxgame/docs/02_Systems/Story System.md`
20. `myrobloxgame/docs/02_Systems/Tides, Day-Night, and Weather.md`
21. `myrobloxgame/docs/02_Systems/Uncommon Fish Production Spec.md`
22. `myrobloxgame/docs/02_Systems/Upgrades.md`
23. `myrobloxgame/docs/02_Systems/World Events.md`
24. `myrobloxgame/docs/03_World/Island Blockout and Map Spec.md`
25. `myrobloxgame/docs/03_World/Lantern Harbor.md`
26. `myrobloxgame/docs/03_World/Sunny Island.md`
27. `myrobloxgame/docs/04_Tech/Common Fish Blender Batch Spec.md`
28. `myrobloxgame/docs/04_Tech/DataStore Persistence.md`
29. `myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md`
30. `myrobloxgame/docs/04_Tech/Unusual Fish Production Spec.md`
31. `myrobloxgame/docs/05_Production/Phase 2 Fresh-Profile 45-Minute Progression Report.md`
32. `myrobloxgame/docs/05_Production/Release Validation Phases.md`
33. `myrobloxgame/docs/05_Production/Roadmap.md`
34. `myrobloxgame/docs/05_Production/Season 1 Mechanics Plan.md`
35. `myrobloxgame/docs/05_Production/Sprint Board.md`
36. `myrobloxgame/docs/06_References/Cute Stylized Fantasy Fish Design Reference.md`
37. `myrobloxgame/docs/06_References/Fish Animation and Locomotion Reference.md`
38. `myrobloxgame/docs/06_References/Hybrid World Art and Asset Pipeline Reference.md`

---

<!-- SOURCE: myrobloxgame/00_Home.md -->

# Open-World Net Fishing — Home

### Vision & Production
- [[Story_Bible]] *(canonical story, Drift Isles & Glowtide lore, locked cast)*
- [[Concept_Summary]]
- [[Lore_and_Concept]] *(aligned Drift Isles & Nori's List lore, pillars, and world overview)*
- [[Roadmap]]
- [[Release Validation Phases]] *(current four-phase stability, gameplay, presentation, and release plan)*
- [[Season 1 Mechanics Plan]] *(approved 1-month Season 1 mechanics plan)*
- [[Sprint Board]]

### Systems (`02_Systems`)
- [[Net Casting System]]
- [[Fish Spawner System]]
- [[Fish_Roster]]
- [[Fish Book]] *(Book • X/65, Discovery Rewards & Milestones)*
- [[Story System]] *(Season 1 Episode Engine & Replay Journal)*
- [[Fishing License]] *(Lv. 1–50 Ranks & Lv. 10+ Rebirths)*
- [[Daily Tasks]] *(Daily & Weekly Tasks)*
- [[Island NPC Quests]] *(Barnaby & Mira 14-Quest Chains)*
- [[Cosmetic Shop]]
- [[Tides, Day-Night, and Weather]]
- [[World Events]] *(Ocean Surges — M4)*
- [[Rarity_Tiers]]
- [[Net Progression and Shop]] *(7 Main + 8 Special Side Nets & Supply Rafts)*
- [[Upgrades]] *(Per-Net, Per-Boat, Enchant Slots & Showcase Pools)*
- [[Economy and Showcase System]] *(Selling, Showcase Pools, Bait, Record Boards & Photo Mode)*
- [[Boats and Travel]] *(6 Boats, Set-Course Auto-Sail, Fast-Travel & Crew Aura)*
- [[Monetization]] *(Fair Store & Paid Random Items Compliance)*

### World (`03_World`)
- [[Island Blockout and Map Spec]] *(South-to-North Archipelago Layout & Outer Landmarks)*
- [[Sunny Island]]
- [[Lantern Harbor]]

### Tech (`04_Tech`)
- [[RemoteEvent Contracts]]
- [[DataStore Persistence]]
- [[Common Fish Blender Batch Spec]] *(10 Common Fish Silhouettes, Swatches & 4-Bone Spine Rig)*
- [[Uncommon Fish Production Spec]] *(10 Uncommon Fish: Systems, Kinematics, 5-Role Palettes & `Shadow_Spear`)*
- [[Unusual Fish Production Spec]] *(9 Unusual Driftshore Fish: Systems, Kinematics, 5-Role Palettes, Flatfish Override & `Shadow_Flat`)*

### References (`06_References`)
- [[Fish Animation and Locomotion Reference]] *(4-Bone Spine Rig, BCF Swim/Flop Curves, 5 Locomotion Modes & Mobile Budgets)*
- [[Cute Stylized Fantasy Fish Design Reference]] *(Chibi Proportions, Silhouette Readability, 5-Role Palettes & Mutation Survival)*
- [[Hybrid World Art and Asset Pipeline Reference]] *(Cozy Low-Poly + Painterly Landmark Hybrid, Batch 1 Terrain & Blender QA Pipeline)*

### AI & Documentation Rules
Always read `00_Home` and `Concept_Summary` before making major design or architecture changes.
1. Do not create new top-level folders; use the existing `docs/` structure (`00_Inbox`, `01_Vision`, `02_Systems`, `03_World`, `04_Tech`, `05_Production`, `06_References`).
2. Keep docs atomic, scannable, and tied to actual code (`src/`) and Studio blockout anchors.
3. Prioritize blockout geometry/anchors, core concept, and core gameplay mechanics before UI redesigns or 3D world art polish.
4. Never duplicate full Luau scripts in Obsidian—document architecture and RemoteEvent contracts in `04_Tech` instead.
5. Do not launch Play Solo, run automated game tests, or call `save_place` unless explicitly requested.
6. Whenever given a reference image, video, or link, save a note for it in `06_References` breaking down how it works in Roblox (mechanics, UI, layout, style), add a "Takeaways for My Game" section, and link it to related notes in `02_Systems`.
7. When asked to "wrap up session," update `Sprint Board` and note any new bugs or next steps.

---

<!-- SOURCE: myrobloxgame/AGENTS.md -->

# Obsidian GDD Rules (`myrobloxgame/`)

- Always read `00_Home.md` and `docs/01_Vision/Concept_Summary.md` before making design changes.
- Do not create new top-level folders; use the existing `docs/` structure (`00_Inbox`, `01_Vision`, `02_Systems`, `03_World`, `04_Tech`, `05_Production`, `06_References`, `99_Templates`).
- Use standard Obsidian YAML frontmatter (`title`, `status`, `area`, `updated: YYYY-MM-DD`) and `[[Wikilinks]]` to connect related notes.
- Never paste full Luau scripts into Obsidian notes; document architecture, state flows, and RemoteEvent contracts in `docs/04_Tech/` instead.
- When modifying `docs/05_Production/Sprint Board.md`, preserve the Obsidian Kanban plugin format (`kanban-plugin: board` frontmatter and the trailing `%% kanban:settings ... %%` block).
- Use the `reference-breakdown` skill whenever the user sends a reference image, video, link, or Roblox game example.
- Use the `wrap-up-session` skill whenever the user says "wrap up session".

---

<!-- SOURCE: myrobloxgame/docs/01_Vision/Concept_Summary.md -->

---
title: Concept Summary
status: active
area: vision
updated: 2026-12-03
---

# Open-World Net Fishing Game (Title TBD — working title: *Nori's List*)

## Pitch
Sail or walk across the **Drift Isles** and fish with a **net** instead of a rod. Starts cozy and relaxed on **Sunny Island**, then grows into adventure with storms, deep waters, and the **Glowtide** legend. Fishing is the game; story ([[Story_Bible]]) is optional background delivered via text bubbles and short voice lines.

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
- Light backdrop: Fish Book collection milestones warm the Drift Isles' harbor lights and herald the Glowtide (see [[Story_Bible]]). No required cutscenes.
- Short fishing quests, daily and weekly goals, seasonal events.

## Social
Solo and co-op. Trading is out for now.

## Launch Build Snapshot
- **World & Zones:** `SunnyIsland`, `LanternHarbor`, and 4 open-water zones (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) with 4 anchored Supply Rafts, day/night/tide/weather cycles (`Clear`–`Squall`), and server-wide `GlowtideSurge` world events.
- **Fish & Spawning:** 65 species across 7 active rarity tiers (`Fish_Roster`), 10 mutations (up to 2 per fish), 5 Fish Size tiers (`Small`–`Colossal`) with `1 in X` catch odds, visible shadows, `FeedingFrenzy` / `ShimmeringSchool` Hotspots, Roaming Trophy schools, and Fair-Odds Pity.
- **Gear, Boats & Progression:** 7 main nets + 8 special side nets (`NetConfig`), 6 drivable boats (`BoatConfig`), per-net/per-boat upgrades, 1–3 Net Enchant slots (`AutoSellWeave`), Bait/Chum consumables, Cosmetics & Titles, Fishing License Lv. 1–50 & Rebirths (Lv. 10+), Daily/Weekly tasks, NPC quests, per-second Showcase pools (`Coins/sec`), **Fish Book**, Career Record Boards, and Photo Mode.
- **Co-op & Persistence:** Co-op Crew Aura, Shared Net Casting, optional Season 1 `StoryService` Journal backend, and `PlayerProfile_v1` DataStore persistence.

## Open Questions
- Final game title (TBD; working title *Nori's List*) and final update zone names (see [[Story_Bible]])
- Challenge mode polish & feel
- Co-op features (Update 2)

---

<!-- SOURCE: myrobloxgame/docs/01_Vision/Lore_and_Concept.md -->

---
title: Lore and Concept
status: active
area: vision
updated: 2026-12-03
---

# Lore and Concept — Drift Isles (*Nori's List*)

**Working Title:** *Nori's List* (final title TBD; replaces the retired *Lantern Tides* pitch — canonical narrative & cast details live in [[Story_Bible]]). Legacy internal code IDs (`LanternHarbor`, `LanternFish`, `LanternNet`, `LanternOil`, `LanternGalleon`) remain preserved in `src/` for DataStore and RemoteEvent compatibility.

See [[Story_Bible]], [[Concept_Summary]], [[Sunny Island]], [[Lantern Harbor]], [[Story System]], [[World Events]], [[Fish Spawner System]], [[Fish Book]], [[Fish_Roster]], [[Net Casting System]], [[Boats and Travel]], [[Fishing License]], [[Island NPC Quests]], and [[Roadmap]].

## One-Paragraph Pitch
Sail the **Drift Isles** as a young **Netcaster** ("Knots") fishing with a hand-woven **net** instead of a rod. You start cozy on **Sunny Island** after hauling up a drawn-on driftwood plank—**Nori's List**—and sail outward through calm coves, breezy coasts, open seas, squalls, deep reefs, and trenches toward the legendary **Glowtide**. Fishing is the core game; story ([[Story_Bible]]) is optional, skippable, and never blocks progression.

## Design Pillars
1. **Relaxing first.** Starter waters (`SunnyIsland` and `LanternHarbor`) are safe with no forced failure; danger and Challenge resistance only happen when the player chooses to sail farther or opt in.
2. **Always one more catch.** Visible underwater fish shadows, Dynamic Hotspots, Roaming Trophy schools, 65 species across 7 active rarity tiers, 10 mutations, **5 Fish Size tiers (`Small`–`Colossal`)**, **`1 in X`** odds, and the **Fish Book** give a constant reason to cast again.
3. **Fish your way.** Easy mode (auto-aim and auto-haul) supports relaxed AFK play, while optional Challenge mode (manual aim, timing ring, and Resisting Fish tug) boosts luck and bonus fish—solo or with Co-op Crew Aura and Shared Net Casting.
4. **Fair progress.** Nets, boats, zones, Fishing License ranks (Lv. 1–50 & Rebirths), and Fair-Odds Pity come strictly from playing; Robux never gates progression or sells story revivals.
5. **Grows through seasons.** Season 1 opens across the Drift Isles, while Seasons 2–6 expand into the Far Reaches, Old Netways, Deep Trench, Star Sea, and The Edge.

## Audience and Feel
- Built for players who enjoy cozy collection games and AFK-friendly progress alongside players chasing Challenge records, trophy schools, and mutation hunting.
- Supports short check-ins or long relaxed sessions, solo or in co-op boat crews.
- Visual arc moves from sunlit coastal warmth (`SunnyIsland`, `LanternHarbor`, `Driftshore`) through crisp open-ocean days and moonlit beacons (`Bluewide`), into dramatic `Squall` storms, deep reefs (`DeepReef`), and bioluminescent trench waters (`SunkenReach`).

---

# Lore of the Drift Isles

## Culture and Netcasters
- Across the Drift Isles, fishers are **Netcasters** who weave hand-made nets rather than rods because island fish travel in schools that slip away.
- Every net carries **knots** tied by friends who helped mend it; Knots's starter `TwineNet` bears an unreadable knot tied by his grandmother.
- Boats are the roads between islands, docks are the archipelago's gathering spots, and a Netcaster's standing follows the **Fishing License** ladder from **Deckhand** to **Open-Sea Hand** (Lv. 1–50).

## Core Themes and Motifs
- **Holding on versus letting go:** *"Nets let the small things through. They keep what matters."*
- **Promises & Friendship:** The bond between **Knots** and **Nori** (both 18–19) is a close, strictly platonic friendship with zero romance—built on trust, banter, and shared wonder rather than drama.
- **Nori's List:** A driftwood plank covered in fish sketches and notes, mirrored in-game as the **Fish Book**.
- **The Ritual:** Two taps on the net float and *"Cast it, Knots!"* before the first cast of a trip.
- **The Hum & The Glowtide:** A low, distant resonance heard near deep night waters when the **Glowtide**—a glowing migratory school rising from the trench—draws near.

## History Before Arrival
- **The First Weavers:** Early Netcasters who mapped the **Old Netways** beneath the sea and learned the tides and weather by heart.
- **The Glowtide Cycle:** Periodic surges of bioluminescent schools rising from the deep trench when the sea settles; elders say the Glowtide carries lost things home, though the surges have been thinning.
- **The Dredgers:** Industrial steel-net trawlers out of **Dredgeport**, led by **Captain Vane**, whose relentless over-netting drives the dimming of the Glowtide for a deeply personal reason (**Edda**, revealed in Season 2).
- **The Long Squall (five years before the game):** A devastating storm shattered an outer stilt village. Unknown to each other until Season 1 Episode 14 (*Moonlit*), both **Knots** (rescued clinging to a net) and **Nori** (guided ashore by the Glow's light, living since aboard her patched dinghy *Patchwork*) survived the same storm.

## Harbor Lights and Coastline Milestones
As Netcasters explore and fill out **Nori's List**, the coastline's existing beacons warm up visually and textually—flavor celebrating collection milestones already built into the `Fish Book` without requiring cutscenes or quest gates:

| Fish Book Milestone | Coastline Moment |
|---|---|
| `SunnyIsland` Explorer | The Sunny Island main dock lantern burns brighter at dusk over the home cove |
| `LanternHarbor` Explorer | The Lantern Harbor Lighthouse beacon flares and sweeps cleanly across the strait |
| Starter Master | The Lighthouse beam stretches toward the outer waters and deep-sea horizon |

## Why Fish Have Mutations (10)
Fish carry ecological traces of where and when they swim (up to **two mutations** per catch, amplified by matching special nets, weather, time of day, and world events):
- **Sun & Shallows:** `Gold` (sunlight), `Bubble` (clean shallows), `Moss` (river & coastal weed), `Coral` (reef life).
- **Night, Cold & Coast:** `Frost` (chill currents), `Lantern` (harbor light), `Star` (clear night sky).
- **Storm & Trench:** `Storm` (lightning & `Squall` seas), `Shadow` (deep abyssal water).
- **Rainbow:** All coastal and deep lights braided together—the rarest sign of the Glowtide brushing the upper sea.

## Weather, Tides, Squalls, and the Glowtide Surge
- **Day, Night, and Tides:** Dusk and night deepen harbor lantern warmth and shift surface mood while subtle weather and tide modifiers nudge luck and mutation odds.
- **Squall Weather:** Periodic dark ocean storms trigger `Squall` conditions, pairing with the `StormNet` and `Storm` mutation surges.
- **Glowtide Surge (`GlowtideSurge`):** A server-wide oceanic surge (`[[World Events]]`) that cycles from warning to active glow across the sea—boosting luck, raising mutation rates (especially `Star`, `Rainbow`, and `Lantern`), accelerating hotspots, and honoring the Drift Isles' Glowtide lore in live gameplay.

## The Lantern Galleon and Beyond Season 1
- **The Lantern Galleon (`LanternGalleon`):** The legendary flagship and top progression vessel—built as an end-game collector and crew goal.
- **The Dredgers & Vane (Seasons 2–3):** Rivalry in the Far Reaches turns personal as Knots and Nori confront Dredgeport's steel nets and learn why Vane cannot let go.
- **The Keeper (Season 4):** Far down in the Deep Trench sleeps **The Keeper**, guardian of whatever the sea claims—an encounter about understanding, not defeating a monster.

---

# World and Playable Zones

## Currently Playable Water Zones (6 Zones + 4 Floating Supply Rafts)
While `[[Story_Bible]]` names 12 Season 1 narrative locales, current open-world gameplay groups the Drift Isles into **6 live water zones** plus **4 outer-water Supply Rafts**:

| Zone ID | Story Locales & Feel | Active Rarity Band | Key Anchors |
|---|---|---|---|
| `SunnyIsland` | **Sunny Island / Cove** — warm, safe sandy shallows | Common, Uncommon | Main dock, 3 showcase pools, east market stall (`SellingNpcPad`), east boat marina |
| `LanternHarbor` | **Lantern Harbor** — cozy evening stone quay | Common, Uncommon | Lantern Arch pier, Lighthouse, second boat dock, `HarborFishBuyerPad`, `HarborGearStallPad` |
| `Driftshore` | Open coast (*Willowbend*, *Coral Gardens*, *Kelpwood* beats) | Unusual, Fine | Coastal waters + `DriftshoreSupplyRaft` |
| `Bluewide` | Open blue sea (*Moonwake Bay*, *Icebreak Strait* beats) | Rare | Open-sea waters + `BluewideSupplyRaft` (`StormNet` stocked here) |
| `DeepReef` | Deep reef & storm seas (*Stormwake Sea*, *Pearl Deep* beats) | Double Rare | Reef waters + `DeepReefSupplyRaft` |
| `SunkenReach` | Wrecks & trench edge where the Glowtide rises | Super Rare | Deep trench mouth + `SunkenReachSupplyRaft` |

## Tone Arc by Zone
- **Cozy:** `SunnyIsland`, `LanternHarbor`, and `Driftshore` (`Willowbend` / coastal calm).
- **Transition:** `Bluewide` (open horizon, night and chill water beats).
- **Adventure:** `DeepReef` and `SunkenReach` (`Squall` storm waves, wrecks, Roaming Trophy schools, and `GlowtideSurge` trench boosts).

## Future Realms (Seasons 2–6)
- **Season 2 — The Far Reaches:** *Ember Shoals*, *Crystal Reach*, *Dredgeport*, and *Glowtide Gate* (Ultra Rare through Fabled tiers).
- **Seasons 3–6 Horizon:** *Old Netways* (S3), *The Deep Trench* (S4), *The Star Sea* (S5), and *The Edge* (S6).

---

# Characters *(Locked Canonical Names from [[Story_Bible]])*

## Core Cast
| Character | Anchor / Where | Role |
|---|---|---|
| **Knots** *(Player)* | Starts at `SunnyIsland` | Quiet, patient 18–19-year-old Netcaster afraid of deep water who grows into a steady sea captain |
| **Nori** | *Patchwork* / Drift Isles | Spirited 18–19-year-old drifter and artist behind **Nori's List**, hunting the Glowtide she saw after the Long Squall |
| **Barnaby** (`OldManBarnaby`) | `SunnyIsland` main dock | Wry old angler who gives early Sunny Island quests and teaches patience |
| **Mira** (`HarborKeeperMira`) | `LanternHarbor` quay | Harbor keeper who tends the Lighthouse, gives Harbor quests, and first shares the Glowtide legend |
| **Pip** (`HarborGearStallPad`) | `LanternHarbor` market row | Eager harbor kid running bait/gear stalls who grows alongside Knots across seasons |
| **Fishmonger** (`SellingNpcPad`, `HarborFishBuyerPad`) | `SunnyIsland` & `LanternHarbor` | Buys hauls and anchors early dock trading |

## Drift Isles Supporting Cast (Season 1 Zones)
| Character | Story Locale | Role |
|---|---|---|
| **Hollis** | Willowbend | Ferry keeper who teaches patience |
| **Wren** | Driftshore | Lookout with a calm voice when land disappears |
| **Juno** | Coral Gardens | Bright reef diver who later joins the crew |
| **Tam** | Kelpwood | Forager who knows the kelp paths |
| **Ash** | Bluewide | Open-sea trader carrying island news |
| **Luma** | Moonwake Bay | Stargazer who reads night skies |
| **Brisk** | Icebreak Strait | Blunt, kind ice fisher |
| **Captain Ro** | Stormwake Sea | Seasoned storm captain who becomes crew |
| **Sable** | Pearl Deep | Quiet hermit who knows the wreck of Nori's family boat |

## Seasons 2–4 Cast
- **Captain Vane & Edda:** Leader of Dredgeport's steel fleet and the sister he lost in the Long Squall; Vane mirrors Knots's grief before later turning ally.
- **The Keeper:** Vast guardian of the Deep Trench in Season 4.

## License Ranks as Story Voice
Fishing License progression (Lv. 1–50) gives NPCs a natural seafarer ladder to address the player by rank: **Deckhand**, **Netter**, **Skiffhand**, **Tidecaster**, **Seaweaver**, **Driftfarer**, **Current Runner**, **Squallhand**, **Wayfinder**, and **Open-Sea Hand**.

---

# Story-to-Mechanics Alignment

| Lore / Story Element | Implemented Game System (`src/` & Docs) |
|---|---|
| **Nori's List** | **Fish Book** (`FishBookUiController`, HUD `Book • X/65`) with species catalog, best weight/size records, and replayable **Journal** tab |
| **Season 1 Story (Eps 1–24)** | Optional `StoryService` + `StoryEpisodesConfig` (skippable scenes, persistent Journal replay, never blocks play) |
| **Knots Tied in Nets** | 7 main nets (`Twine` → `Silver`) + 8 special side nets (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`), upgrades & enchants |
| **Sailing & Crew** | 6 active drivable boats (`Rowboat` → `LanternGalleon`), Set-Course Auto-Sail, Fast-Travel docks, plus Co-op Crew Aura & Shared Net Casting |
| **Living Ocean** | `FishSpawnerService` visible shadows, Dynamic Hotspots (`FeedingFrenzy`, `ShimmeringSchool`), Roaming Trophy schools, and Fair-Odds Pity |
| **The Glowtide** | `WorldEventService` (`GlowtideSurge`) server-wide event + `Squall` weather cycles |
| **Records & Photos** | In-world Career Record Boards (`RecordBoardService`, 4 Server Crowns + Top 5) and client Photo Mode (`PhotoModeController`) |

> [!NOTE] Production Focus
> While the Season 1 episode engine and Replay Journal are live in code, interactive Nori companion behaviors, dialogue cutscenes, and audio passes are parked until core multiplayer gameplay mechanics finish polishing.

---

# Nori's List Flavor Examples *(Canonical Species)*
- **Perch:** "A cheerful little fish that hugs the warm Sunny Cove pilings."
- **Sunfish:** "Lazy as afternoon light—tilts sideways just to catch the sun."
- **Lantern Fish:** "Follows the harbor beams home as soon as dusk hits the pier."
- **Moon Carp:** "Only breaks the stillness when the moon sits high over open water."
- **Marlin:** "Cuts clean across whitecaps; test your timing when a squall rolls in."
- **Coelacanth:** "Ancient silver from the trench lip—if you see one near the Glow, don't blink."

---

# Open Questions
- **Final game title:** TBD (working title *Nori's List*; additional candidates in `[[Concept_Summary]]`).
- **Audio & voice pass timing:** Currently parked behind core gameplay mechanics polish (`[[Sprint Board]]`).
- **Seasons 3–6 detailed beats:** Kept high-level in `[[Story_Bible]]` until launch and Season 1 polish wrap up.
- **Dedicated sub-area geometry:** How future updates split `Driftshore`, `Bluewide`, and `DeepReef` story locales into bespoke islands.

---

<!-- SOURCE: myrobloxgame/docs/01_Vision/Story_Bible.md -->

---
title: Story Bible
status: active
area: vision
updated: 2026-12-03
---

# Story Bible — Title TBD (working title: *Nori's List*)

Replaces the earlier *Lantern Tides* lore (note: legacy internal code IDs such as `LanternHarbor`, `LanternFish`, `LanternNet`, `LanternOil`, and `LanternGalleon` remain unchanged in `src/` for DataStore and RemoteEvent compatibility). See also [[Concept_Summary]], [[Lore_and_Concept]], [[Story System]], [[Fish_Roster]], [[Rarity_Tiers]], [[Roadmap]], and [[Upgrades]].

## 1. Logline
A quiet young man (around 18–19) who is afraid of the deep sea catches a driftwood plank in his first net, covered in drawings of fish. Its owner, a fearless young woman his own age (18–19), turns up on the beach demanding it back. Together they chase a promise: to find the Glow at the bottom of the sea. The journey takes them across a whole archipelago, and across seasons of updates, until the friend he loves is lost and he has to keep casting.

## 2. Themes and Motifs
- **Holding on versus letting go.** The net is the symbol: *"Nets let the small things through. They keep what matters."*
- **Promises.** Promises move the story and are what the player carries forward.
- **Grief that doesn't end the journey.** The loss changes him, but it doesn't stop him.
- **Passing it on.** What he learns becomes what he teaches.
- **Friendship.** The bond is a close, platonic friendship. There is no romance plot.

**Recurring motifs**
- **The ritual:** before the first cast of any trip, Nori taps the net's float twice and says *"Cast it, Knots!"* Later, no one says it.
- **Knots:** every net carries a knot tied by someone he met. His starter Twine Net has one knot he can't read. Nori's nickname for him is **Knots**.
- **Nori's List:** a driftwood plank covered in her fish drawings and notes. In the game it is the Fish Book.
- **The Hum:** a low, far-off sound heard at night near the Glowtide.
- **The Glow:** soft shimmering light from a school of glowing fish.

---

## 3. The World: the Drift Isles
An archipelago in a warm, tidal sea. Tides carry driftwood, fish, and news from island to island, and people live by the water.

**Culture**
- People fish with **nets, not rods**, because the sea's fish school and slip away. Nets are woven by hand and gain a knot from each friend who helps mend them.
- Boats are the only roads. Docks are meeting places, and every island has at least one.
- Fishers are called **Netcasters**. Their rank is the Fishing License: **Deckhand** up to **Open-Sea Hand** (Lv. 1–50).

**The Glowtide.** Once in a long while, a school of glowing fish rises from the deepest trench. Fishers tell it as a legend, and old ones say it carries lost things home. It really happens, and it is thinning.

**Ecology and mood.** Fish carry traces of where they live. Mutations (Gold, Bubble, Frost, Lantern, Coral, Storm, Moss, Star, Shadow, Rainbow) show that. Weather, tides, and time of day change what swims where.

---

## 4. Exposition: What Happened Before the Game

**Long ago: the First Weavers.** The first Netcasters wove the earliest nets and learned the sea's moods. Their route markers, the Old Netways, still lie under the water. Their stories are mostly lost.

**The Glowtide's cycle.** The Glow rises when the sea is calm enough. Some who have seen it say they heard it hum.

**The Dredgers.** Years ago, a harbor town called Dredgeport began netting everything it could, with huge steel nets. Its captain, **Vane**, took the fleet farther each year. His reason was personal, and it is revealed in Season 2.

**The Long Squall (five years before the game).** A huge storm wrecked a stilt village on the edge of the isles and scattered boats and families. Two young survivors did not know each other:
- **The player (Knots).** Clinging to a net, rescued and raised by relatives. He grew up afraid of open water and learned knots from his grandmother, who gave him the Twine Net.
- **Nori (his age, 18–19).** Her family's boat was lost in the same storm. The Glow's light guided her to shore, and she has lived since on a patched-up dinghy called *Patchwork*, drifting between islands, sketching the fish she wants to see.

*(Reveal timing: the shared storm is revealed in Season 1, Episode 14, Moonlit.)*

**Arrival.** He comes to Sunny Island because it has the calmest cove. His first haul brings up a driftwood plank scratched with fish drawings. A minute later a soaking-wet girl runs down the beach to claim it.

---

## 5. Characters *(Locked Canonical Names)*

### The player (the Netcaster / "Knots")
- A quiet, careful young man around **18–19** (same age as Nori). Unnamed in dialogue, so the story always says "you."
- **Strength:** patient, precise, a gifted knot-tyer and net-caster.
- **Flaw:** fear of open water and of losing things. **Want:** safety. **Need:** to trust others and the sea.
- **Arc:** guarded, opening, brave, grieving, carrying on, teaching.

### Nori (the companion)
- A spirited young woman around **18–19** (same age as Knots). Chatty, fearless, funny, a little reckless. A better sailor than he is, and he's the better net-caster, so they complete each other.
- **Quirks:** sneaks snacks (especially sardines), naps on the boat, hums while sketching, calls him Knots, does a victory dance on rare catches, gets jealous when he showcases a fish she wanted to name.
- **Flaw:** she rushes ahead and avoids staying anywhere long, because she has lost everything once. **Want:** to see the Glow again. **Need:** to know she belongs somewhere.
- **Arc:** a drifter, then learns patience (Willowbend), then loyalty and a home. Her last act is love, not carelessness.

### Barnaby (Sunny Island)
Old angler. Gentle, wry. Gives the first quests. In Season 3 he tells about the friend he lost, which gives the player's grief a voice.

### Mira (Lantern Harbor)
Harbor keeper. Warm, practical. First to tell the Glowtide legend, and keeper of harbor lore.

### Pip (Lantern Harbor)
A harbor kid who sells bait and dreams of being a Netcaster. Clumsy and eager. Over the seasons, Pip grows from a kid he helps into a partner, then the next Netcaster and the one who takes the net at the end.

### Supporting cast by zone
| Character | Where | Role |
|---|---|---|
| Hollis | Willowbend | Ferry keeper. Teaches patience. |
| Wren | Driftshore | Lookout. Calm voice when land disappears. |
| Juno | Coral Gardens | Reef diver. Bright, funny. Becomes crew. |
| Tam | Kelpwood | Forager. Knows the kelp paths. |
| Ash | Bluewide | Trader. Carries news. |
| Luma | Moonwake Bay | Stargazer. Reads the sky. |
| Brisk | Icebreak Strait | Ice fisher. Blunt, kind. |
| Captain Ro | Stormwake Sea | Storm captain. Becomes crew. |
| Sable | Pearl Deep | Hermit. Knows the wreck of Nori's family boat. |

### Vane (antagonist, Seasons 2 and 3)
Captain of the Dredgers. Charming, driven. His sister **Edda** was lost in the Long Squall, and he believes the Glowtide carries the lost home, so he wants to net it and bring her back. He mirrors the player: both lost someone, and the difference is that he refuses to let go. He ends as a quiet ally.

### The Keeper (Season 4)
A vast guardian of the trench. Not a villain. It keeps whatever the sea takes, and facing it is about understanding.

---

## 6. Settings
### Season 1 zones
| Zone | Type | Fish tier | Story role |
|---|---|---|---|
| Sunny Island | Start | Common, Uncommon | Meeting. He's guarded. |
| Lantern Harbor | Hub | Common, Uncommon | Belonging. Glowtide legend. |
| Willowbend | River | Unusual | Patience |
| Driftshore | Coast | Unusual, Fine | First open water |
| Coral Gardens | Reef | Fine | Joy |
| Kelpwood | Kelp forest | Fine | Trust and a scare |
| Bluewide | Open ocean | Rare | Confidence |
| Moonwake Bay | Night waters | Rare | Confession |
| Icebreak Strait | Cold waters | Rare | Conflict and repair |
| Stormwake Sea | Storm seas | Double Rare | Courage |
| Pearl Deep | Deep reef | Double Rare | Nori's roots |
| Sunken Reach | Wrecks and trench | Super Rare | The Glowtide |

### Season 2 zones (the Far Reaches)
| Zone | Mood | Tier band |
|---|---|---|
| Ember Shoals | Warm tide-pool shallows | Ultra Rare |
| Crystal Reach | Cold crystal caves that echo | Heroic |
| Dredgeport | Vane's smoky industrial port | Masterwork |
| Glowtide Gate | The source of the Glow | Fabled |

*Note: your docs group the outer waters into four zones (Driftshore, Bluewide, Deep Reef, Sunken Reach). The zones above can be built as sub-areas as updates arrive.*

---

## 7. Conflict Structure
| Type | Conflict | Seasons |
|---|---|---|
| Inner (him) | Fear of the deep, then grief and guilt | 1 to 3 |
| Inner (Nori) | Fear of losing the Glow, and of staying anywhere | 1, 2 |
| Him versus Nori | An argument about caution versus rushing | 1 (Eps 15, 16) |
| Him versus Vane | A rival who mirrors him | 2 |
| Him versus the sea | Storms, deep water, wrecks (nature, not a villain) | All |
| Overfishing | The Dredgers drain the Glowtide | 2 |
| The Keeper | Understanding what the sea keeps | 4 |

---

## 8. Season 1: *Nori's List* (24 episodes)
Pure friendship and adventure. It ends in triumph and a hook. Each episode fills one page of Nori's List.

### Chapter 1: Sunny Island
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 1 | Driftwood | Your first haul brings up a drawn-on plank. Nori storms down the beach to claim it. | Perch |
| 2 | The List | She shows her sketchbook and the plank. You set up your first showcase pool. | Sunfish |
| 3 | Not Past the Pier | You refuse to leave the dock. Rope Net. | Bass |

### Chapter 2: Lantern Harbor
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 4 | The Boat | Your first boat. She teaches you to steer. You meet Pip. | Mackerel |
| 5 | Harbor Lights | Mira tells the Glowtide legend. Night fishing. | Lantern Fish |

### Chapter 3: Willowbend
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 6 | Slow Water | Nori, who never stays still, learns to sit and fish. | Whitefish |
| 7 | Rain Day | Thunder reminds her of the Long Squall. You stay with her. | Crappie |

### Chapter 4: Driftshore
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 8 | Open Water | Land disappears. You panic, and she steadies you. | Sole |
| 9 | The One That Got Away | A Pike beats you (first Challenge mode). | Pike |

### Chapter 5: Coral Gardens and Kelpwood
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 10 | Color | The happiest day, with Juno. | Clownfish |
| 11 | Nori's Corner | You decorate your home dock with her keepsakes. | Angelfish |
| 12 | Lost in Green | Nori vanishes into the kelp for a long minute. | Kelp Eel |

### Chapter 6: Bluewide, Moonwake Bay, Icebreak Strait
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 13 | The Big Blue | You take the lead for the first time. | Tuna |
| 14 | Moonlit | She remembers the Glow. You both realize you survived the same storm. | Moon Carp |
| 15 | Cold Shoulder | You argue about caution versus rushing. | Arctic Char |
| 16 | Thaw | You make up and renew the promise. | Sturgeon |

### Chapter 7: Stormwake Sea, Pearl Deep, Lantern Harbor, Sunken Reach
| Ep | Title | Beat | List fish |
|---|---|---|---|
| 17 | Braving the Storm | Nori faces her fear of storms to help you. | Marlin |
| 18 | Captain Nori | A silly day: Captain Ro lets Nori steer. | Storm Eel |
| 19 | The Old Cove | She finds the wreck of her family's boat. It's quiet and peaceful, and she leaves a shell charm. | Pearl Shark |
| 20 | Sable's Night | A calm evening with the hermit. Nori dozes off on deck while you watch the stars. | Giant Grouper |
| 21 | Welcome Back | A homecoming party with Pip, Mira, and Barnaby. For the first time, she says "home." | Sardine |
| 22 | The Hum | The hum returns and leads you into the trench. | Mola Mola |
| 23 | The Glowtide | You net the last page together and Nori sees the Glow. Her happiest moment. | Coelacanth |
| 24 | Torn Net | The Glow is thinner than she remembered. You find a torn net with a rival's mark. | *(a fragment of net)* |

**Season 1 emotional checkpoints:** laughter by Ep 5, joy by Ep 10, an anxious scare at Ep 12, a fight and repair at Eps 15 and 16, triumph at Ep 23, and a hook at Ep 24.

---

## 9. Season 2: *The Dredge* (16 episodes)
Zones: Ember Shoals (1 to 4), Crystal Reach (5 to 8), Dredgeport (9 to 12), Glowtide Gate (13 to 16).

| Ep | Title | Beat |
|---|---|---|
| 1 | Warm Water | A new sea. You and Nori worry about the dimming Glow. |
| 2 | Tide Pool Day | A funny, happy day exploring tide pools. |
| 3 | Strange Nets | A huge torn net with the Dredger mark. |
| 4 | The Rival | Vane challenges you to a friendly fishing race. He's charming. |
| 5 | Echoes | Crystals replay voices. Nori hears a faint call that sounds like her mother's. |
| 6 | Frozen Promise | Nori admits she's scared of losing the Glow, her last link to her family. You promise to protect it. |
| 7 | Shared Net | You and Pip net together, and Nori teaches Pip her ritual. (Co-op moment.) |
| 8 | Vane's Offer | Vane invites you to join him. You're tempted. |
| 9 | Smoke and Salt | Dredgeport. Ro disapproves of the port's nets. |
| 10 | Nori Sneaks In | A comic heist where Nori swipes the fleet's plans. |
| 11 | What Vane Keeps | You see Vane's room, full of Edda's things. It mirrors Nori's Corner. |
| 12 | Last Chance | You beg Vane to stop. He refuses. |
| 13 | Race to the Gate | Both fleets rush for the Gate in a storm. |
| 14 | The Fleet's Last Cast | Vane casts the Dredge Net into the Glowtide. The sea turns. |
| **15** | **The Cut Line** | Snagged in the Dredge Net as the hull groans toward the trench wall, Nori fails to untie the knot, locks eyes with Knots, whispers *"Cast it, Knots,"* and slashes the line—saving the boat and the Glow before the surge sweeps her away. |
| **16** | **Let Through** | Vane lowers his net in stunned silence. After the storm breaks, *Nori's List* floats back alone. Back at the dock, you tap the float twice and no one answers; Pip arrives quietly beside the open blank pages. |

**The loss, in detail.** As the storm peaks at the Glowtide Gate, your boat's main net line fouls inside Vane's steel Dredge Net. Both vessels jerk toward the jagged trench wall inch by inch—splinters screaming, waves over the gunwale, every knot drawn bar-taut. You try hauling back while Nori fights to slip the knot with numb, salt-raw fingers. The timber starts to buckle. She stops, looks back at you over her shoulder, and realizes there is only one way to keep the boat—and the rising school of Glow—from being crushed into the rock. Stepping forward to the bow, she gives the float a single quiet tap, mouths *"Cast it, Knots,"* and draws her fishing knife across the strained line. The snap throws the hull clear. As the boat lurches back to safety, the rebound and breaking surge carry her over the rail into the deep. Below the surface, the Glowtide rises gently to meet her, bearing her softly out of sight as every sound drains away into silence. No graphic violence—only the weight of a choice made cleanly out of love. Vane watches from his deck and lowers his Dredge Net for good. When morning stills the water, only *Nori's List* drifts back to your bow, soaking wet, with fresh blank pages waiting at the end.

---

## 10. Seasons 3 to 6 (rough future placeholders — detailed beats TBD later)
*(Detailed episode beats for Seasons 3–6 are intentionally left **to be decided later (TBD)** so active development stays focused on polishing the launch game and Season 1 foundation.)*

| Season | Tiers | Realm | Broad Direction (TBD) | Mechanics (TBD) |
|---|---|---|---|---|
| **3: The First Weavers** | Epic through Heirloom | Old Netways | Knots carries his grief; Barnaby shares an old loss; the Old Netways suggest the Glow is the sea's memory; Vane becomes a quiet ally. | Hidden spots, crafting, enchant slots, Ghost and Crystal mutations |
| **4: The Keeper** | Legendary through Exalted | The Deep Trench | The whole server faces The Keeper, guardian of what the sea takes; the goal is understanding rather than defeat. | World boss, co-op strength nets, Deep Diver boat |
| **5: Skyward** | Divine through Cosmic | The Star Sea | The Glow rises skyward; Knots fishes among stars and glimpses a constellation shaped like *Patchwork* with a figure at the bow. | Star and Rainbow mutations, night fishing, Galleon |
| **6: The Last Net** | Immortal through Glitch/Paradox | The Edge | Knots passes the net and the List on to Pip; top tiers lean into a playful endgame. | Leaderboards, final cosmetics, Fish Book retrospective |

**Threads across seasons:** Nori's List always has new blank pages. Pip grows each season. Juno and Ro become his crew. The nets motif returns every time.

---

## 11. Attachment Toolkit (all stat-free)
| Device | How it works |
|---|---|
| Personality quirks | Snack thefts, naps, humming, jealousy about naming fish |
| Rituals | Two taps on the float and "Cast it, Knots!" before the first cast, plus a victory dance |
| Reactive animations | Rare fish, mutations, rain, night, big hauls |
| Haul help | She helps pull the net as crew, so you rely on her |
| Nori's Corner | Her keepsakes appear on your home dock |
| Friendship moments | Bond levels unlock animations and emotes only |
| Photo mode | Players snap their own pictures with her |
| Her List | Sketches and a line in her voice for each fish |

---

## 12. Mechanics Map
| Story element | Game system |
|---|---|
| Nori's List | Fish Book |
| Nori as companion | Crew companion on boats and docks (haul help, no stats) |
| Episodes | Unlock through License level and Fish Book progress |
| Knots in nets | Net tiers and enchants |
| The Glowtide | Server event with Star and Rainbow mutation surge |
| Co-op moments | Shared nets, crew roles (Update 2) |
| Zones | Fish tiers and net rarity caps |
| Galleon | Trophy boat (`LanternGalleon`) |

---

## 13. Delivery Rules
- Story is **optional, skippable, and short**: **both text bubbles and short voice lines**, keeping scenes to 20–40 seconds max with no long cutscenes.
- Episodes open by playing, never by paying.
- A Journal lets players replay any episode.
- Fishing stays the main activity, and the story never blocks progress.
- Nori, her keepsake (*Nori's Float*, a stat-free net glow), and any "revival" are never sold, and the grief scene is never used to prompt purchases.
- Characters (Knots and Nori) are around **18–19** (late teens / young adults); tone stays warm, heartfelt, and accessible with nothing graphic, and their friendship remains strictly platonic.

## 14. Release Map
| Release             | Episodes                         | What opens                                           |
| ------------------- | -------------------------------- | ---------------------------------------------------- |
| Launch              | S1 Eps 1 to 5                    | Sunny Island, Lantern Harbor                         |
| Update 1            | S1 Eps 6 to 12                   | Willowbend, Driftshore, Coral Gardens, Kelpwood      |
| Update 2            | *Postcards* (co-op side stories) | Pip and crew stories for shared nets and crew roles  |
| Update 3, part A    | S1 Eps 13 to 16                  | Bluewide, Moonwake Bay, Icebreak Strait              |
| Update 3, part B    | S1 Eps 17 to 21                  | Stormwake Sea, Pearl Deep, Lantern Harbor homecoming |
| Update 3, part C    | S1 Eps 22 to 24                  | Sunken Reach and the Glowtide                        |
| Season 2 and beyond | See sections 9 and 10            | As the reserved tiers open                           |

## 15. Open Questions
- **Final game title:** TBD (working title *Nori's List*; other name ideas live in [[Concept_Summary]]).
- **Seasons 3 to 6 detailed beats:** TBD later (high-level direction only until the launch game and Season 1 are polished).

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Boats and Travel.md -->

---
title: Boats and Travel
status: active
area: systems
updated: 2026-12-13
---

# Boats and Travel

## 1. Overview & Launch Scope
Players unlock, spawn, upgrade, and sail boats from either registered dock — Sunny Island's east marina (`BoatDockPad`, `DockId = "SunnyIsland"`) or Lantern Harbor's dock (`HarborBoatDock`, `DockId = "LanternHarbor"`) — to explore open waters and fish directly from the boat when slowed or anchored. See [[Concept_Summary]], [[Upgrades]], [[Sunny Island]], [[Lantern Harbor]], [[Net Casting System]], [[Economy and Showcase System]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

- **Active Boats:** 6 drivable boats — **Rowboat**, **Dinghy**, **Coastal Sailboat**, **Fishing Skiff**, **Trawler**, and **Galleon** (`LanternGalleon`) — built for Sunny Cove through outer `Driftshore`, `Bluewide`, `DeepReef`, and `SunkenReach` waters (upgradeable per-boat via `Engine`, `CargoHold`, and `Cabin` in [[Upgrades]]).
- **Fishing Integration & Safe Despawn:** Casting from a boat uses `NetCastingService`'s existing `Humanoid.SeatPart` origin and enforces `MAX_BOAT_SPEED <= 6 studs/s` (`BOAT_MOVING_TOO_FAST`). Despawning or fast-traveling while crew are aboard cleanly clears seat welds and invokes `NetCastingService.CancelPlayerCast(..., "BoatDespawned" / "FastTravel")` so no passenger stays stuck mid-haul or Challenge window.

---

## 2. Shared `BoatConfig` (`ReplicatedStorage/Shared/BoatConfig`)

| BoatId           | Display Name     | Price (Coins) | Top Speed (studs/s) | Reverse Speed | Turn Rate (rad/s) | Seat Count                      | Visual Style                                                        |
| ---------------- | ---------------- | ------------- | ------------------- | ------------- | ----------------- | ------------------------------- | ------------------------------------------------------------------- |
| `Rowboat`        | Rowboat          | `15,000`      | `22`                | `10`          | `1.8`             | `2` *(1 Driver + 1 Passenger)*  | Warm oak hull, cross-benches, side oar accents                      |
| `Dinghy`         | Dinghy           | `70,000`      | `34`                | `14`          | `2.3`             | `3` *(1 Driver + 2 Passengers)* | Cream & navy hull, bow windshield, compact outboard motor           |
| `Sailboat`       | Coastal Sailboat | `275,000`     | `44`                | `16`          | `2.5`             | `4` *(1 Driver + 3 Passengers)* | Crisp white hull, coastal teal trim, mast & sunlit sail             |
| `FishingSkiff`   | Fishing Skiff    | `925,000`     | `54`                | `20`          | `2.7`             | `4` *(1 Driver + 3 Passengers)* | Deep seafoam hull, wide teak deck, helm console & twin outboards    |
| `Trawler`        | Trawler          | `2,900,000`   | `60`                | `22`          | `2.6`             | `5` *(1 Driver + 4 Passengers)* | Rust-red hull, slate trim, pilothouse cabin & twin aft gantries     |
| `LanternGalleon` | Galleon          | `9,750,000`   | `72`                | `26`          | `2.8`             | `6` *(1 Driver + 5 Passengers)* | Mahogany & gold galleon with twin sails & glowing twin bow lanterns |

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
  - Samples active boats every `0.5s` on `RunService.Heartbeat`, checking horizontal displacement speed against `EffectiveTopSpeed * 1.8 + 14 studs/s`, vertical displacement speed against `36 studs/s`, and finite ocean world bounds (`X ∈ [-540, 540]`, `Z ∈ [-1440, 240]`, `Y ∈ [-20, 30]` — 60 studs inside the `1200 × 1800` open ocean plane `X[-600..600], Z[-1500..300]` which has no physical perimeter walls).
  - On any speed or out-of-bounds violation, pivots the boat back to its last safe `CFrame`, zeroes `AssemblyLinearVelocity` and `AssemblyAngularVelocity`, temporarily reclaims server network ownership (`SetNetworkOwner(nil)`), and restores ownership to the seated driver after `0.5s`.
  - **Play Solo Verification (2026-12-11):** Verified on a spawned `Rowboat` with zero false positives during full-throttle `W` driving (`44.0` studs in `2.0s`), exact `0.0`-stud safe-pivot rollback + ownership reclaim/restore on horizontal teleport (`+120` studs) and out-of-bounds `X = 560` crossing, and correction on sustained client-side vertical fly-hack (`Y = 50`).

---

## 4b. Set-Course Auto-Sail & Fast-Travel Docks
- **Canonical Sea Waypoints (`BoatConfig.WAYPOINTS`):**

| Waypoint ID | Display Name | Zone Label | Target Coordinates `(X, Y, Z)` |
|---|---|---|---|
| `SunnyIsland` | Sunny Island | Starter Cove | `(36, 0, -98)` |
| `LanternHarbor` | Lantern Harbor | Harbor Cove | `(18, 0, -432)` |
| `Driftshore` | Driftshore | Unusual–Fine | `(0, 0, -680)` |
| `Bluewide` | Bluewide | Fine–Rare | `(0, 0, -830)` |
| `DeepReef` | Deep Reef | 2x Rare Reef | `(0, 0, -990)` |
| `SunkenReach` | Sunken Reach | Super Rare | `(0, 0, -1160)` |

- **Set-Course Auto-Sail (`BoatDriveController` & `BoatUiController`):**
  - Displays a compact **Set Course** waypoint panel on `BoatHUD` only while seated in the active boat's `DriverSeat`.
  - Steers smoothly toward the selected waypoint, using automatic east/west open-water bypass legs (`X = 122` or `-114` at `Z = -408` / `-645`) whenever the direct path crosses Lantern Harbor's island landmass.
  - Decelerates smoothly within `55` studs and dead-stops on arrival inside `14` studs (`<= 6 studs/s`) so `NetCastingService` boat-fishing checks pass immediately upon arrival.
  - Cancels immediately on any manual `W/A/S/D` steering/throttle input, exiting the seat, or clicking **Cancel Course**.
  - **Playtest issue (2026-12-13):** From Driftshore, Set Course → Lantern Harbor drove the Dinghy into `DriftshoreSupplyRaft` near `(68, 2, -680)` and left it stuck until manually reversed clear. See `P2_Prog_28m_DinghyStuck` in [[Phase 2 Fresh-Profile 45-Minute Progression Report]]. Review the route bypass waypoints and raft clearance before treating this path as verified.
- **Fast-Travel Docks (`FastTravelDock`):**
  - Inside `BoatDockModal` (accessible when within `<= 16` studs of `Sunny Island Marina` or `Lantern Harbor Dock`), a **Fast Travel** footer button sends `FastTravelDock { dockId }` to `BoatService`.
  - The server enforces a `1.5s` debounce, alive character status, `<= 16` stud dock proximity, and distinct destination dock, cancels any active net cast/soak/haul/auto-cast cleanly via `NetCastingService.CancelPlayerCast`, unseats & destroys active `SeatWeld`s before despawning any active boat, and teleports (`PivotTo`) them safely to the destination dock's arrival pad.

---

## 5. Persistence Wiring (`PlayerInventoryService` & `DataStorePersistenceService`)
- Uses the reserved `ownedBoats` and `equippedBoatId` fields already defined in `PlayerProfile_v1` (`[[DataStore Persistence]]`).
- `PlayerInventoryService.BuyBoat` validates price & ownership, deducts Coins (mirrored to `leaderstats.Coins`), unlocks and auto-equips the boat, marks `dirty = true`, and emits `EconomyStateChanged`.
- `PlayerInventoryService.EquipBoat` verifies ownership, updates `equippedBoatId`, marks `dirty = true`, and emits `EconomyStateChanged`.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Cosmetic Shop.md -->

---
title: Cosmetic Shop
status: active
area: systems
updated: 2026-12-03
---

# Cosmetic Shop & Fair Robux Store Framework

## 1. Overview & 100% Fair Monetization Rule
Players can express their coastal style with Coins earned through fishing **or** optional Robux supporter passes, strictly honoring our zero pay-for-progress rules:
- **Zero Stat Boosts:** Cosmetics never grant luck, net speed, bag capacity, License XP, or drop-rate bonuses.
- **No Paid Progression Skips or Loot Boxes:** Every net tier, boat tier, island, and License rank remains 100% play-earned, with direct item purchases and visible pricing.

See [[Monetization]], [[Concept_Summary]], [[Roadmap]], [[Lantern Harbor]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Cosmetic Slots & Launch Catalog (9 Items across 3 Slots)

### `netSkin` *(Net ring/mesh & splash VFX tint; `EquippedNetSkin` attribute)*
| ID | Name | Source / Price | Visual Style |
|---|---|---|---|
| `NetSkin_CoralWeave` | Coral Weave Net | `12,500 Coins` | Warm coral-pink woven ring (`RGB(246, 134, 118)`) |
| `NetSkin_SeafoamGlow` | Seafoam Glow Net | `22,500 Coins` | Coastal seafoam neon accent (`RGB(108, 232, 198)`) |
| `NetSkin_LanternGold` | Lantern Gold Net | `149 Robux` (`GamePassId = 0` placeholder) | Golden harbor-lantern shimmer (`RGB(255, 212, 102)`) |

### `boatTrim` *(Spawned hull trim paint & optional bow lantern; `EquippedBoatTrim` attribute)*
| ID | Name | Source / Price | Visual Style |
|---|---|---|---|
| `BoatTrim_SunburstOak` | Sunburst Oak Trim | `17,500 Coins` | Warm golden-oak trim & crisp canvas accents |
| `BoatTrim_HarborTeal` | Harbor Teal Trim | `30,000 Coins` | Deep harbor teal paint & brass trim |
| `BoatTrim_MidnightLantern` | Midnight Lantern Trim | `199 Robux` (`GamePassId = 0` placeholder) | Midnight navy hull trim + glowing warm bow lantern |

### `title` *(Cozy overhead angler tag; `EquippedTitle` attribute)*
| ID | Name | Source / Price | Display |
|---|---|---|---|
| `Title_CoveRegular` | Cove Regular | `10,000 Coins` | Soft sky-blue `"Cove Regular"` tag |
| `Title_TideWatcher` | Tide Watcher | `25,000 Coins` | Seafoam `"Tide Watcher"` tag |
| `Title_HarborSupporter` | Harbor Supporter | `99 Robux` (`GamePassId = 0` placeholder) | Warm gold `"Harbor Supporter"` tag |

---

## 3. Dual-Currency & `MarketplaceService` Robux Framework
- **Coin Cosmetics:** `BuyCosmetic` validates `0.3s` per-player debounce, alive player, non-ownership, and `coins >= Price`. Deducts Coins, unlocks the cosmetic, auto-equips its slot, marks profile dirty, and pushes `EconomyStateChanged` + `CosmeticActionResult`.
- **Robux GamePass Flow (`GamePassId > 0`):**
  - On player join, `MonetizationService` reconciles published passes via `pcall(MarketplaceService.UserOwnsGamePassAsync, ...)`.
  - Calling `BuyCosmetic` on a Robux item responds with `action = "PromptPass", gamePassId` so the client invokes `MarketplaceService:PromptGamePassPurchase(...)`.
  - Server listens to `MarketplaceService.PromptGamePassPurchaseFinished` to grant and auto-equip the cosmetic authoritatively (and scaffolds `MarketplaceService.ProcessReceipt` for future Developer Products).
- **Studio Dev-Mode Mock Toggle (`ALLOW_STUDIO_MOCK_ROBUX`):**
  - When `RunService:IsStudio()` is true and `GamePassId == 0`, `CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX = true` enables testing the full Robux grant/save/equip flow directly in Studio (clearly labeled `"Studio Mock"` in UI).
  - In live production servers (`not RunService:IsStudio()`), any unconfigured `GamePassId == 0` cleanly rejects with `errorCode = "PASS_NOT_CONFIGURED"` and never grants free items.

---

## 4. Persistence (`PlayerProfile_v1`)
- Stored additively in `PlayerProfile_v1.cosmetics`:
  - `ownedCosmetics: string[]` (default `{}`)
  - `equippedCosmetics: { netSkin?: string, boatTrim?: string, title?: string }` (default `{}`)
- **Safe Load Reconciliation:** Defaults empty on legacy profiles, strips unknown IDs against `CosmeticsConfig`, deduplicates `ownedCosmetics`, clears unowned or slot-mismatched `equippedCosmetics` entries, and mirrors `EquippedNetSkin`, `EquippedBoatTrim`, and `EquippedTitle` attributes on the `Player` instance.

---

## 5. Minimal UI & World Access (Zero Top-Bar Clutter)
- **Compact Bottom-Right `Shop` Pill (`UDim2.new(1, -18, 1, -18)`, `96 × 36`):** Keeps the top-bar HUD pills clean (alongside `PhotoModeController`'s `Photo [P]` pill immediately to its left) while giving one-click access anywhere, plus an in-world `CosmeticShopPrompt` at Lantern Harbor's `HarborGearStallPad`.
- **`CosmeticShopModal` (`460 × 360`, dark-frosted):** Features a `"Cosmetics Only • Zero Stat Boosts"` fairness pill, 3 category tabs (`Net Skins`, `Boat Trim`, `Titles`), color/style swatches, clear Coin vs. Robux price badges, `Buy` / `Equip` / `Unequip` CTAs, `Esc`/`X` close, and lightweight toast feedback.

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/CosmeticsConfig` + `EconomyConstants` + `NetCastingServer`: Frozen catalog (`9` cosmetics across `3` slots), `ALLOW_STUDIO_MOCK_ROBUX`, and `BuyCosmetic` / `EquipCosmetic` / `CosmeticActionResult` remotes.
2. `PlayerInventoryService` + `EconomyService` + `MonetizationService`: Additive `cosmetics` persistence/reconciliation, `MarketplaceService` GamePass reconciliation/prompts (`ProcessReceipt` scaffold + Studio mock), `Equipped*` attribute mirroring, and `BoatService` boat trim hook.
3. Visual & World Wiring: Apply `EquippedNetSkin` tint in `NetVisualController`, render `EquippedTitle` billboard tags above players, and wire `CosmeticShopPrompt` on Lantern Harbor's `HarborGearStallPad`.
4. `CosmeticShopUiController` + `EconomyStateStore` + `EconomyClient.client`: Bottom-right `Shop` pill, `CosmeticShopModal`, `MarketplaceService:PromptGamePassPurchase` trigger, and reactive equip/purchase states.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Daily Tasks.md -->

---
title: Daily Tasks
status: active
area: systems
updated: 2026-12-13
---

# Daily & Weekly Tasks

## 1. Overview & Fair-Play Principles
**Daily Tasks** give players 3 bite-sized, cozy fishing objectives every UTC day, awarding **Coins** and **Fishing License XP** per task plus a completion bonus for finishing all 3. All tasks are selected deterministically by UTC day, tracked server-side, and 100% play-earned (no paid rerolls or skips).

See [[Concept_Summary]], [[Roadmap]], [[Fishing License]], [[Fish Book]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Daily Rotation, License-Gated Pool & UTC Reset

### Deterministic UTC Reset
- **Day Key:** `dayKey = math.floor(os.time() / 86400)` (resets at `00:00 UTC`).
- **License-Gated Daily Selection:** Each UTC day deterministically selects 3 distinct tasks seeded by `dayKey` (`Random.new(dayKey)`) and gated by the player's current Fishing License level (`MinLicenseLevel`):
  - **Lv. 1–4:** `2 Starter` + `1 Stretch` (keeps brand-new players on immediately reachable cove/harbor tasks).
  - **Lv. 5–9:** `1 Starter` + `1 eligible Mid` + `1 remaining eligible (Mid + Stretch)`.
  - **Lv. 10+:** `1 eligible Mid` + `1 eligible Endgame` + `1 remaining eligible (Endgame + Mid + Stretch)`.
- **Mid-Day Rejoin Preservation & Rollover:** Active tasks rolled for today are preserved in order on rejoin so leveling up mid-day never discards in-flight progress; `dayKey` rollover is checked on profile load (`hydrateProfile`), before every progress/claim mutation, and during the server's `10s` periodic tick loop.

### Expanded Task Pool (16 Templates)
| Task ID | Title | Pool | Min Lv. | Objective | Target | Coins | License XP |
|---|---|---|---|---|---|---|---|
| `CatchAny_8` | Catch 8 Fish | Starter | `1` | `CatchAny` | `8` | `1,750 C` | `35 XP` |
| `HaulNets_3` | Haul 3 Nets | Starter | `1` | `HaulCount` | `3` | `1,500 C` | `30 XP` |
| `SellFish_5` | Sell 5 Fish | Starter | `1` | `SellCount` | `5` | `1,625 C` | `35 XP` |
| `EarnCoins_120` | Earn 6,000 Coins from Sales | Starter | `1` | `SellCoins` | `6,000` | `2,250 C` | `40 XP` |
| `CatchSunny_6` | Catch 6 Fish at Sunny Island | Starter | `1` | `CatchZone` (`SunnyIsland`) | `6` | `1,875 C` | `35 XP` |
| `CatchHarbor_5` | Catch 5 Fish at Lantern Harbor | Stretch | `1` | `CatchZone` (`LanternHarbor`) | `5` | `3,500 C` | `55 XP` |
| `CatchUncommon_2` | Catch 2 Uncommon Fish | Stretch | `1` | `CatchRarity` (`Uncommon`) | `2` | `3,250 C` | `50 XP` |
| `CatchMutated_1` | Catch 1 Mutated Fish | Stretch | `1` | `CatchMutated` | `1` | `4,000 C` | `60 XP` |
| `CatchUnusual_3` | Catch 3 Unusual Fish | Mid | `5` | `CatchRarity` (`Unusual`) | `3` | `11,000 C` | `85 XP` |
| `ChallengeCatch_4` | Catch 4 Fish in Challenge Mode | Mid | `5` | `ChallengeCatch` | `4` | `9,000 C` | `75 XP` |
| `EarnCoins_8000` | Earn 40,000 Coins from Sales | Mid | `6` | `SellCoins` | `40,000` | `12,000 C` | `90 XP` |
| `DeepZoneCatch_Driftshore_6` | Catch 6 Outer-Sea Fish (Driftshore+) | Mid | `7` | `CatchZones` (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) | `6` | `13,000 C` | `95 XP` |
| `CatchRare_2` | Catch 2 Rare Fish | Endgame | `10` | `CatchRarity` (`Rare`) | `2` | `32,500 C` | `140 XP` |
| `ChallengeCatch_8` | Catch 8 Fish in Challenge Mode | Endgame | `10` | `ChallengeCatch` | `8` | `26,000 C` | `125 XP` |
| `EarnCoins_35000` | Earn 175,000 Coins from Sales | Endgame | `12` | `SellCoins` | `175,000` | `42,500 C` | `160 XP` |
| `DeepZoneCatch_DeepReef_5` | Catch 5 Deep-Water Fish (Deep Reef+) | Endgame | `14` | `CatchZones` (`DeepReef`, `SunkenReach`) | `5` | `55,000 C` | `190 XP` |

---

## 2b. Weekly Tasks (`WeeklyTasksConfig`, 7-Day UTC Rotation)
- **UTC Week Key:** `weekKey = math.floor(os.time() / 604800)` (resets every 7 UTC days).
- **License-Gated Selection:** Rolls 3 distinct weekly tasks deterministically by `weekKey` and License level (`Lv. 1–4`: `3 Starter`; `Lv. 5–9`: `1 Starter + 2 Mid`; `Lv. 10+`: `1 Mid + 2 Endgame`), preserving active weekly progress mid-week on level-ups.
- **All-3 Weekly Bonus:** **`+60,000 C` + `+320 XP`** (`ClaimWeeklyTaskReward` supports `"Task"`, `"Bonus"`, or `"All"` via the `Daily | Weekly` tab toggle inside `DailyTasksModal`).

### Weekly Task Pool (12 Templates)
| Task ID | Title | Pool | Min Lv. | Objective | Target | Coins | License XP |
|---|---|---|---|---|---|---|---|
| `Weekly_CatchAny_45` | Catch 45 Fish | Starter | `1` | `CatchAny` | `45` | `15,000 C` | `140 XP` |
| `Weekly_HaulNets_15` | Complete 15 Net Hauls | Starter | `1` | `HaulCount` | `15` | `13,000 C` | `125 XP` |
| `Weekly_CatchMutated_5` | Catch 5 Mutated Fish | Starter | `1` | `CatchMutated` | `5` | `21,000 C` | `165 XP` |
| `Weekly_ChallengeCatch_12` | Catch 12 Fish in Challenge Mode | Starter | `1` | `ChallengeCatch` | `12` | `19,000 C` | `155 XP` |
| `Weekly_CatchUnusual_10` | Catch 10 Unusual Fish | Mid | `5` | `CatchRarity` (`Unusual`) | `10` | `42,500 C` | `240 XP` |
| `Weekly_EarnCoins_45000` | Earn 225,000 Coins from Sales | Mid | `6` | `SellCoins` | `225,000` | `47,500 C` | `260 XP` |
| `Weekly_ChallengeCatch_25` | Catch 25 Fish in Challenge Mode | Mid | `6` | `ChallengeCatch` | `25` | `45,000 C` | `250 XP` |
| `Weekly_DeepZone_25` | Catch 25 Outer-Sea Fish (Driftshore+) | Mid | `7` | `CatchZones` (`Driftshore`+) | `25` | `52,500 C` | `275 XP` |
| `Weekly_CatchRare_8` | Catch 8 Rare Fish | Endgame | `10` | `CatchRarity` (`Rare`) | `8` | `120,000 C` | `380 XP` |
| `Weekly_CatchMutated_12` | Catch 12 Mutated Fish | Endgame | `10` | `CatchMutated` | `12` | `140,000 C` | `400 XP` |
| `Weekly_CatchDoubleRare_4` | Catch 4 Double Rare Fish | Endgame | `12` | `CatchRarity` (`DoubleRare`) | `4` | `210,000 C` | `480 XP` |
| `Weekly_DeepReef_20` | Catch 20 Deep-Water Fish (Deep Reef+) | Endgame | `14` | `CatchZones` (`DeepReef`+) | `20` | `240,000 C` | `520 XP` |

### Fresh-Profile Playtest Observation (2026-12-13)
- A memory-only 45-minute Easy/Auto playthrough completed the three rolled Starter weekly tasks (`Weekly_CatchAny_45`, `Weekly_HaulNets_15`, `Weekly_CatchMutated_5`) and claimed all task rewards plus the weekly bonus at `18m39s`, receiving `+109,000 C` in total (`15,000 + 13,000 + 21,000 + 60,000`). The payout materially accelerated the mid-game unlock sequence; this is flagged for a design decision, not treated as proof that the configured reward is incorrect. No task values were changed. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].

---

## 3. Progress Hooks & Rewards (Server-Authoritative)
- **Progress Hooks:**
  - `PlayerInventoryService.AddCatches(player, rawCatches, zoneId?, castMode?)` (with `zoneId` and `castMode` passed from `NetCastingService`): increments `HaulCount` (`+1` per haul when catches > 0), `CatchAny` (`+#added`), `CatchZone` (when `zoneId` matches), `CatchZones` (when `zoneId` is in `ZoneIds`), `CatchRarity` (when `entry.rarity` matches), `CatchMutated` (when `#entry.mutations > 0`), and `ChallengeCatch` (when `castMode == "Challenge"`), clamped to each task's `Target`.
  - `PlayerInventoryService.SellFish`: increments `SellCount` (`+soldCount`) and `SellCoins` (`+coinsEarned`), clamped to `Target`.
- **Rewards & Claims (`ClaimDailyTaskReward`):**
  - **Per-Task Claim (`claimType = "Task"`):** Awards the task's Coin + License XP reward.
  - **All-3 Daily Bonus (`claimType = "Bonus"`):** Unlocked once all 3 daily tasks reach `progress >= target`; awards **`6,000 C` + `90 XP`**.
  - **One-Click Claim All (`claimType = "All"`):** Atomically claims every completed, unclaimed task and the Daily Bonus (if unlocked).
  - Claimable anywhere on the map (no proximity requirement); Coins mirror to `leaderstats.Coins` and XP flows through `PlayerInventoryService`'s Fishing License leveling loop.

---

## 4. DataStore Persistence (`PlayerProfile_v1`)
- Additive `dailyTasks = { dayKey: number, tasks: { { id: string, progress: number, claimed: boolean } }, bonusClaimed: boolean }` field inside `schemaVersion = 1`.
- When `dayKey` is absent or differs from the current UTC `dayKey`, load reconciliation generates a fresh 3-task set for today (`bonusClaimed = false`). Otherwise it validates task IDs against today's deterministic 3-task rotation and clamps `progress` to `[0, target]`.
- See [[DataStore Persistence]] for full schema and reconciliation details.

---

## 5. Minimal UI (`DailyTasksHUD` & `DailyTasksModal`)
Matches the dark frosted pill aesthetic of `CoinPill`, `FishBookPill`, and `LicensePill`:
- **HUD Trigger Pill (`DailyTasksPill`):** Top-right frosted pill (`Tasks • X/3`, shortcut `T`, gold indicator dot when any Daily or Weekly task/bonus is ready to claim) positioned cleanly beside `FishBookPill` and `CoinPill`.
- **Modal (`DailyTasksModal`, `440 × 380`, closes via `×` or `Esc`):**
  - **Tabs & Header:** `Daily | Weekly` switcher, live `"Resets in ..."` UTC countdown, and warm gold `Claim All` button when unclaimed rewards `> 0`.
  - **3 Task Cards:** Title, `progress / target` counter, rounded progress bar, `+Coins • +XP` tag, and `Claim` / `Claimed` / `In Progress` state.
  - **Bonus Footer Card:** `"All 3 Daily Tasks Bonus"` (`+6,000 C • +90 XP`) or `"All 3 Weekly Tasks Bonus"` (`+60,000 C • +320 XP`).
  - **Toast (`DailyTaskToast`):** Top-center payout/error feedback pill.

---

## 6. Architecture Summary (Active)
1. `ReplicatedStorage/Shared/DailyTasksConfig` & `WeeklyTasksConfig`: 16 Daily templates + 12 Weekly templates, license-gated deterministic UTC selectors, and All-3 bonus constants (`EconomyConstants` remote names).
2. `ServerScriptService/NetCasting/NetCastingServer` & `NetCastingService`: Exposes `ClaimDailyTaskReward` / `DailyTaskRewardResult` and `ClaimWeeklyTaskReward` / `WeeklyTaskRewardResult`, and forwards `initialZoneId` + `castMode` into `PlayerInventoryService.AddCatches`.
3. `ServerScriptService/Economy/PlayerInventoryService` & `EconomyService`: Tracks `dailyTasks` and `weeklyTasks` in `PlayerProfile_v1`, checks UTC rollovers, advances progress in `AddCatches` / `SellFish` (including `AutoSellWeave`), and enforces `0.3s` claim debounces.
4. `StarterPlayerScripts/Economy/EconomyStateStore` & `DailyTasksUiController`: Mirrors both task lists and renders `DailyTasksPill` (`T`), `Daily | Weekly` modal tabs, and `DailyTaskToast`.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Economy and Showcase System.md -->

---
title: Economy and Showcase System
status: active
area: systems
updated: 2026-12-03
---

# Economy and Showcase System

## 1. Overview & Launch Scope
Players convert hauled catches into **Coins** at Sunny Island's and Lantern Harbor's Fish Markets, display prize catches inside **3 Showcase Slots** on Sunny Island's west promenade for passive Coin income, buy Coin-only **Bait & Chum** consumables, track server crowns on **Career Record Boards**, and capture clean shots in **Photo Mode**. See [[Concept_Summary]], [[Rarity_Tiers]], [[Upgrades]], [[Fishing License]], [[Monetization]], [[Net Casting System]], [[Fish Spawner System]], [[Sunny Island]], [[Lantern Harbor]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

- **Server Authority:** `PlayerInventoryService` owns player coins, caught fish instances, showcase slot states, bait charges, and career records.
- **World Anchors:** Wired to `SunnyIsland.ReservedPads.SellingNpcPad`, `LanternHarbor` `HarborFishBuyerPad`, `SunnyIsland.ReservedPads.ShowcaseSlots` (`Slot1`–`Slot3`), and both `RecordBoardPad` installations (`SunnyIsland` & `LanternHarbor`).

---

## 2. Server-Authoritative Inventory & Coins (`PlayerInventoryService`)
- **Coins:** Stored server-side (`coins: number`, starting at `0`), mirrored to `leaderstats.Coins` (`IntValue`) and the top-right `CoinPill`.
- **Dynamic Fish Bag Capacity:** Base `100` slots, expanded permanently by `+2` per peak Fishing License level (`100 + (highestLicenseLevel - 1) * 2`, up to `198` at Lv. 50) plus equipped boat `CargoHold` upgrades (`+15/lv`). Wired into `NetCastingService`'s pre-cast `INVENTORY_FULL` check and `AutoSellWeave` enchant flow.
- **Showcased Fish Separation:** Placing a fish into a showcase slot moves it from the active bag into `showcase[slotIndex]`, guaranteeing **Sell All** never sells displayed fish.

### `FishInstance` Data Structure
| Field | Type | Description |
|---|---|---|
| `uid` | `string` | Unique server-generated GUID assigned when a haul commits. |
| `fishId` | `string` | Species ID matching `FishConfig` (`65` active species). |
| `rarity` | `string` | Any of the `7` active tiers (`"Common"` through `"SuperRare"`). |
| `weight` | `number` | Weight in kg (rounded to 2 decimal places). |
| `sizeTier` | `string` | Size tier ID (`"Small" \| "Normal" \| "Big" \| "Huge" \| "Colossal"`). |
| `oddsDenom` | `number` | Rounded catch prestige denominator (`1 in X` = `rarity × mutation × size`). |
| `mutations` | `string[]` | Zero to two mutations across the `10`-mutation pool (`Gold`, `Bubble`, `Moss`, `Frost`, `Lantern`, `Coral`, `Storm`, `Star`, `Shadow`, `Rainbow`). |
| `value` | `number` | Authoritative server-calculated sell value in Coins (`+5x` scale). |

---

## 3. Fish Buyer NPCs & Market Modal (`MarketModal`)
- **World Anchors:** **Fishmonger** at `SunnyIsland.ReservedPads.SellingNpcPad` (`SellingNpcAnchor`) and **Harbor Fish Buyer** at `LanternHarbor` (`HarborFishBuyerPad`), both with `ProximityPrompt` (`ActionText = "Open Market"`, `HoldDuration = 0`, `MaxActivationDistance = 10`).
- **Market UI (`Sell` | `Nets` | `Upgrades`):** Sleek dark frosted modal matching `NetHudController`'s pill aesthetic (auto-closes if the player walks `> 16` studs away):
  - **Sell Tab:** Bag count (`N / bagCapacity`), total bag value, scrollable catch list sorted highest value first, row selection, **`Sell Selected (N • X C)`**, and **`Sell All (Y C)`**.
  - **Nets & Upgrades Tabs:** Zone-stocked net purchases ([[Net Progression and Shop]]), per-net upgrades & Enchant Slots (`1`–`3`), Showcase Pool upgrades (`[[Upgrades]]`), and Bait & Chum packs (§5).
- **Server Validation:** Verifies alive player, `<= 16` stud proximity to a Fish Buyer / Market anchor, `0.3s` per-player debounce, server-recomputed `FishInstance.value`, removes sold fish, increments `coins`, updates Daily/Weekly sell counters, and fires `EconomyStateChanged` + `SellCompleted`.

---

## 4. 3 Showcase Slots (`Slot1`–`Slot3` on West Promenade)
- **World Wiring:** Bound to `Workspace.SunnyIsland.ReservedPads.ShowcaseSlots.Slot1`–`Slot3` (`SlotIndex = 1 | 2 | 3`).
- **Personal-View Cozy Design:** Each player owns their own 3 showcase slots server-side. The client renders the local player's showcased fish gently floating over each `PoolWater` basin (size-scaled species silhouette by `SizeTier.VisualScale`, mutation color/shimmer, and a clean `220×48` `BillboardGui` showing size + fish name, mutations, compact `Coins/sec`, `1 in X` odds, and claimable `storedCoins`) so players never compete for starter pads.
- **Slot Interaction (`ProximityPrompt` per slot, `MaxActivationDistance = 9`):**
  - **Empty Slot:** Opens a compact Fish Picker modal sorted descending by Showcase `rate` → `oddsDenom` → `value` → `weight` to place any fish from the active bag (`SetShowcaseSlot`).
  - **Occupied Slot:** Opens a minimal Slot Action bar with **`Claim +X C`** (enabled when `storedCoins > 0`), **`Swap Fish`**, and **`Remove`**.

### Passive Income, Upgrades & Auto-Claim Safety (`Coins/sec`)
- **Odds-Linked Passive Rate & Cap:** Base passive rate scales with each fish's `1 in X` catch odds (`oddsDenom` from rarity × mutation × size, with `FishConfig.ComputeCatchOdds` fallback if absent): `baseRate = math.clamp(math.floor(math.sqrt(oddsDenom) + 0.5), 1, 25000)` (`SHOWCASE_MAX_BASE_CPS = 25000`). Final rate applies `UpgradesConfig.GetShowcaseYieldMultiplier(showcaseUpgradeLevel)` (`1 + 0.10 * level`), accrued every `PASSIVE_TICK_SECONDS = 2` online and per second offline clamped to `SHOWCASE_MAX_OFFLINE_SECONDS = 86400` (`24h`), with `maxStoredCoins = math.max(500, rate * 2400)` (`SHOWCASE_CAP_SECONDS = 2400`, a `40`-minute fill window).
- **Sample Odds → Base Showcase Rates (Lv. 0 `ShowcasePools`):**
  - `Common`, `Normal` (`1 in 2`): **`1 C/sec`** (cap `2,400 C`)
  - `Rare`, `Normal` (`1 in 120`): **`11 C/sec`** (cap `26,400 C`)
  - `SuperRare`, `Normal` (`1 in 1,500`): **`39 C/sec`** (cap `93,600 C`)
  - `Rare`, `Huge`, `Gold` (`1 in 236.0K`): **`486 C/sec`** (cap `1,166,400 C`)
  - `SuperRare`, `Colossal`, `Rainbow` (`1 in 227.14M`): **`15,071 C/sec`** (cap `36,170,400 C`)
  - Dual-Mutation Ultra Catch (`≥ 625M`): **`25,000 C/sec`** base cap (`60,000,000 C` cap before `ShowcasePools`)
- **Showcase Pools Upgrade & Rebirth Sync:** `ShowcasePools` Lv. `0 → 5` (`+1` max level per Rebirth) multiplies yield rate and scales storage cap proportionally (`rate * 2400`). Both `BuyShowcaseUpgrade` and `PerformRebirth` recompute occupied slot rates/caps immediately while preserving existing `storedCoins` up to the new cap ([[Upgrades]]).
- **Auto-Claim on Swap/Remove:** Swapping or removing a showcased fish automatically claims any uncollected `storedCoins` into the player's `coins` balance so earned passive income is never lost.

---

## 5. Coin-Purchased Bait & Chum (`BaitConfig`)
Players can buy **Coin-only consumables** inside `MarketModal`'s `Upgrades` tab (`Bait & Chum` section) when within `16` studs of the Fish Market or Gear Stall (`BuyBait`), and equip or unequip owned charges anywhere (`EquipBait`):
- **Active Bait Lineup (`BaitConfig`, max `50` charges per type):**
  - `QuickChum` (`6,000 C`, `15` charges): `-15%` bite interval.
  - `TideLure` (`12,000 C`, `12` charges): `+0.14x` luck & `1.6x` `Coral`/`Bubble` mutation weight boost.
  - `LanternOil` (`21,000 C`, `10` charges): `+0.10x` luck & `Lantern`/`Star`/`Gold` mutation weight boost.
  - `PredatorChum` (`32,500 C`, `10` charges): `+0.12x` luck & `+75%` weight toward `IsResisting` predator species.
- **Charge Consumption:** `NetCastingService` consumes `1` charge of the player's `equippedBaitId` whenever a completed haul commits `>= 1` catch (`ConsumeEquippedBaitCharge`). Empty stacks automatically clear `equippedBaitId`.

---

## 6. Career Record Boards (`RecordBoardService` + `RecordBoardUiController`)
- **World Anchors (`RecordBoardAnchor`):** Greybox wooden boards on `SunnyIsland.ReservedPads.RecordBoardPad` (`(-11.0, 3.5, -4.0)` facing `+Z`) and `LanternHarbor.ReservedPads.RecordBoardPad` (`(12.0, 4.0, -511.5)` facing `+Z`) displaying live `SurfaceGui` server highlights and a `RecordBoardPrompt` (`ActionText = "View Records"`, `MaxActivationDistance = 12`, auto-close `> 16` studs).
- **Zero DataStore Schema Churn:** `RecordBoardService` aggregates live session highlights strictly in memory from connected players' existing `PlayerProfile_v1.records`, `fishBook`, and `license` via `PlayerInventoryService.GetCareerBoardSummary` (broadcasts throttled `>= 2.0s`).
- **Modal Tabs:**
  - **`My Records`:** Displays License rank & Rebirths, dynamic Fish Book % (`discovered / #FishConfig.Order`), total hauls, total catches, perfect Challenges, heaviest catch, and best value catch.
  - **`Server Board`:** Displays the **4 Server Crowns** (`Heaviest`, `Best Catch`, `Most Perfects`, `Fish Book` — deterministic lowest-`UserId` tie-breaker) plus Top-5 live server standings.

---

## 7. Photo Mode (`PhotoModeController`)
- **Toggle:** Bottom-right **`Photo [P]`** pill (`PhotoModeHUD`, `DisplayOrder = 40`, placed cleanly left of `ShopPill`) or keyboard **`P`**.
- **Safe Hide & Restore:** Snapshots every other `PlayerGui` `ScreenGui.Enabled` state (plus `ChildAdded` while active), standard `CoreGui` visibility (`PlayerList`, `Backpack`, `Chat`, `EmotesMenu`), and `Camera.FieldOfView`, sets `PhotoModeActive = true` on `LocalPlayer` (suppressing `NetInputController` casts and hiding `NetAimPreview`), and restores everything cleanly on **`P`**, **`Esc`**, **`Exit`**, or `CharacterRemoving`.
- **Framing Strip:** Bottom bar provides `FOV -` / `Reset` / `FOV +` (`50°–85°`), **`Hide Bar [H]`** (or **`Hide Bar`** on touch-only devices, tap anywhere to restore) for 100% UI-free captures, and **`Exit [P]`** (or **`Exit`** on touch-only devices).

---

## Phase 2 RNG & Bait/Progression Economy Verification (2026-12-13)

Reproducible in-repo model: `tools/phase2_rng_economy_sim.py` (`py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`). Parses live configs directly from `src/ReplicatedStorage/Shared/*.luau` and runs `18/18` startup parity checks against `FishSpawnerService.luau` and `NetCastingService.luau` (verified bit-for-bit identical across repeated `--seed 42` runs).

> [!NOTE] Analytical Model vs. Live Runtime
> These figures are **analytical / Python MT19937 model estimates** derived from current Luau configs and server formulas—separate from Play Solo spot observations (`Twine` `SunnyIsland` Challenge hauls: `9,920 C` Perfect / `2,308 C` Good / `1,872 C` Miss / `1,331 C` Timeout). Passing the Python simulation validates config weights and math, **not** Roblox's live `Random.new()` server runtime or multi-player shadow contention.

### 1. RNG Distribution Audit (`N = 200,000`, `seed = 42` & cross-check `seed = 123`)
- **Zones (Open-Water `0.75x` & Shadow `1.35x` non-Common boost):** All 6 zones passed chi-square goodness-of-fit (`p = 0.141–0.760`, `max|z| <= 1.47`).
- **Size Tiers (`Luck = 1.0, 1.5, 2.2`, Trophy `Big+`):** Matched analytical weights across both seeds (initial `seed = 42` `Luck = 2.2` variance `p = 0.002` resolved cleanly on `seed = 123` with `p = 0.685, max|z| = 1.21`).
- **Mutations & Dual-Mutation Gate:** Verified `luck >= 1.25` dual-mutation unlock (`0.000%` dual at `Luck = 1.0` Easy; `0.753%` obs vs `0.801%` exp at `Luck = 1.30` Easy, `p = 0.885`; `14.805%` obs vs `14.973%` exp on `Silver` Perfect `Luck = 2.65`, `p = 0.189`), `rareTilt` on `Weight <= 16` mutations, `PredatorChum` `1.75x` `IsResisting` species weight, and exact sequential pity (`N = 100,000`).

### 2. Recalculated Bait Economy (Current `BaitConfig.luau`)
- **Current Source Costs & Charge Rule:** `QuickChum` (`6,000 C / 15 = 400 C/haul`, `0.85x` interval), `TideLure` (`12,000 C / 12 = 1,000 C/haul`, `+0.14` luck, `1.6x` Coral/Bubble), `LanternOil` (`21,000 C / 10 = 2,100 C/haul`, `+0.10` luck, `2.2x` Lantern / `1.8x` Star / `1.5x` Gold), `PredatorChum` (`32,500 C / 10 = 3,250 C/haul`, `+0.12` luck, `1.75x` `IsResisting`). `NetCastingService` consumes `1` charge per completed haul with `>= 1` catch (including empty-soak pity catches; `0` charges on cancelled/rejected casts).
- **Corrected Findings (Supersedes Stale `350–2,200 C` Scratch Estimate):**
  - **Early Game (`Twine`–`Rope`) Is Properly Cost-Gated:** On `Twine@SunnyIsland`, all 4 baits are **net-negative** in `EasyOpen` (`QuickChum -125 C/min`, others `-4.6k` to `-15.2k C/min`); only `QuickChum` is modestly positive in `EasyShadow` (`+736 C/min`, `+38.1%` ROI) and `ChallengePerfect` (`+1,822 C/min`, `+63.4%` ROI). `TideLure`, `LanternOil`, and `PredatorChum` remain net-negative through `Rope@LanternHarbor` and reach break-even around `Reed@Driftshore` (`ChallengePerfect`) / `Bamboo@Bluewide` (`EasyShadow`).
  - **`QuickChum` Is NOT Strictly Dominant:** While `QuickChum` leads net profit across `Easy` modes (`+23.6k` at `Reed` → `+1.11M C/min` at `Silver` `EasyShadow`), `NetCastingService`'s **`0.65s` interval floor** caps `QuickChum` on `Silver@SunkenReach` `ChallengePerfect` (`0.6875s → 0.65s`), where **`PredatorChum` (`+824,785 C/min`)** and **`LanternOil` (`+706,866 C/min`)** both beat `QuickChum` (`+650,361 C/min`). On an upgraded `Silver` net (`0.85x` interval), `QuickChum` yields **`-1,015 C/min` (`-100%` ROI)** in `ChallengePerfect`, while `PredatorChum` nets `+907,616 C/min`.
  - **`TideLure` Lacks a Coin-Farming Niche:** Across every tested stage and mode, `TideLure` never ranks #1 in net profit (useful primarily for targeted `Coral`/`Bubble` collection).

### 3. Main Ladder EPM (No Bait, Exact Server Formulas) & Open Design Options
- **Stock 7-Net Ladder (Day/Clear, Analytical):** `Twine` `9,571` (`EasyShadow`) / `36,730` (`ChalPerf`) → `Rope` `20,144` / `64,776` → `Reed` `87,777` / `291,750` → `Bamboo` `280,322` / `886,874` → `Iron` `904,505` / `2.53M` → `Steel` `2.16M` / `6.26M` → `Silver` `6.28M` / `18.69M C/min` (`25.6m` total stock net unlock time `EasyShadow`, `8.2m` `ChallengePerfect`). These are analytical model estimates; the real-time fresh-profile playtest was completed separately and is documented in [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
- **Observed Fresh-Profile Run (2026-12-13; separate from the analytical model):** In `45` real-time minutes of Easy/Auto play with no bait, upgrades, Challenge casts, or Showcase income, the player reached Bamboo Net and Bluewide. At `4m29s`, liquid Coins plus unsold bag value exceeded the Rope Net's `24,000 C` price, but the exact time spendable Coins reached the price was not captured; the actual purchase at `8m09s` was confounded by story UI and MCP input overhead. The player claimed a `+109,000 C` Day-1 weekly task/bonus payout at `18m39s`. Total gross value was `1,351,558 C`, including `33,651 C` liquid, `668,907 C` unsold fish, `55,000 C` unclaimed Fish Book rewards, and `594,000 C` already spent. Treat this as one observed casual run, not a guaranteed rate or balance verdict; no economy values were changed. Details and caveats: [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
- **Design Choices / Options (No Balance Edits Applied):**
  1. **Bait:** Keep current `BaitConfig` as-is (early game is already well-gated and endgame Challenge naturally shifts to `PredatorChum`/`LanternOil`), OR optionally nudge `TideLure` (`BonusLuck +0.14 → +0.22` or slight interval perk) if a mid-game coin-farming niche is desired.
  2. **`SunkenReach` `66.7%` Baseline `SuperRare` Share (`73.9%` at `Silver` Luck `2.20`):** Intentional endgame design choice (rewards `11M C` `Silver` unlock and makes chasing `Huge`/`Colossal` + dual-mutation `SuperRare` catches feasible); leave unchanged unless a slower endgame chase is chosen.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Fish Book.md -->

---
title: Fish Book
status: active
area: systems
updated: 2026-12-03
---

# Fish Book

## 1. Overview & Launch Scope
The **Fish Book** (UI pill `Book • X/65`, titled *Nori's List* in [[Story_Bible]] lore) is an always-accessible collection log covering all **65 launch species** in `FishConfig.Order` across all 7 active rarity tiers (`Common` through `Super Rare`) and all 6 active zones (**Sunny Island**, **Lantern Harbor**, **Driftshore**, **Bluewide**, **Deep Reef**, **Sunken Reach**). It tracks discovered species, total catch counts, heaviest weight & **best size tier** records (`Small`–`Colossal`), and discovered mutations across the full **10-mutation pool**, hosts the optional Season 1 **Journal** tab ([[Story System]]), feeds live **Career Record Board** `%` completion (`RecordBoardService`), and rewards discovery progress with Coins, License XP, and **Drift Isles harbor lights & Glowtide** visual milestones.

See [[Story_Bible]], [[Concept_Summary]], [[Story System]], [[Fish_Roster]], [[Rarity_Tiers]], [[Fishing License]], [[DataStore Persistence]], [[RemoteEvent Contracts]], and [[Roadmap]].

---

## 2. Tracking Rules (`PlayerInventoryService.AddCatches`)
Every species entry is keyed by its canonical `fishId` (`entries[fishId]`) and stores:
- **`count` (`number >= 1`):** Total number of times the player has caught that species.
- **`bestWeight` (`number`):** Heaviest weight ever recorded for that species (rounded to 2 decimal places).
- **`bestSizeTier` (`string?`):** Highest recorded size tier (`Small` < `Normal` < `Big` < `Huge` < `Colossal`).
- **`mutations` (`string[]`):** Deduplicated list of discovered mutations for that species across the 10-mutation pool (`Gold`, `Bubble`, `Moss`, `Frost`, `Lantern`, `Coral`, `Storm`, `Star`, `Shadow`, `Rainbow`).
- **`rewardClaimed` (`boolean`):** Whether the first-discovery Coin reward for that species has been claimed.

### Recording & Backfill
- **Live Catch Recording:** Whenever `PlayerInventoryService.AddCatches` commits a haul, each catch updates `entries[fishId]` (`count += 1`, `bestWeight`, `bestSizeTier`, and new mutations), marks `profile.dirty = true`, and includes `fishBook` in `EconomyStateChanged`.
- **Bag & Showcase Backfill:** During `hydrateProfile`, any fish already present in a player's `fishBag` or `showcaseSlots` is reconciled into `fishBook.entries` so existing progress is immediately credited.

---

## 3. Discovery Rewards & Harbor Light / Glowtide Milestones (Server-Authoritative)
Players can claim Fish Book rewards from anywhere on the map (no dock or NPC proximity requirement). First-discovery **License XP** (`+15 XP` Common up to `+500 XP` Super Rare, see [[Fishing License]]) is awarded automatically on catch, while **Coins** and milestone XP (`+100 / +150 / +300 XP`) are validated server-side on claim and mirrored to `leaderstats.Coins`. Claiming milestones also triggers persistent client-side harbor light & Lighthouse visuals in `WorldEnvironmentController`.

### First-Discovery Species Rewards (`claimType = "Species"`, `+5x` scale)
- **Common (10):** `625 C` each
- **Uncommon (10):** `1,750 C` each
- **Unusual (9):** `4,500 C` each
- **Fine (9):** `11,000 C` each
- **Rare (9):** `27,500 C` each
- **Double Rare (9):** `70,000 C` each
- **Super Rare (9):** `160,000 C` each

### Collection Milestones (`claimType = "Milestone"`)
| Milestone ID | Label | Requirement | Reward | Harbor Light / Glowtide Moment |
|---|---|---|---|---|
| `SunnyIsland` | Sunny Island Explorer | Discover all `13` Sunny Island species (`7` Common, `6` Uncommon) | `10,000 C` | Sunny Island's `MainDock` lantern burns brighter (`PointLight` brightness & range boost + warm golden shimmer motes) and dusk/night ambient warmth on Sunny Island subtly increases. |
| `LanternHarbor` | Lantern Harbor Explorer | Discover all `11` Lantern Harbor species (`5` Common, `6` Uncommon) | `15,000 C` | `HarborLighthouse`'s beacon flares stronger (particle sparks + brightness boost) and sweeps smoothly across the Drift Isles harbor waters. |
| `AllStarter` | Starter Master | Discover all `20` launch starter species | `30,000 C` | The `HarborLighthouse` beam reaches toward the open horizon, calling out across the Drift Isles toward the distant Glowtide. |

### One-Click Claim All (`claimType = "All"`)
- Atomically claims every unlocked, unclaimed species discovery reward and unlocked, unclaimed milestone in a single request and returns the combined Coin payout.

---

## 4. DataStore Persistence (`PlayerProfile_v1`)
- Extends `PlayerProfile_v1` with an additive `fishBook` object (`entries`, `claimedMilestones`) while keeping `schemaVersion = 1` backwards-compatible for existing profiles (empty defaults when absent).
- Legacy prototype fish IDs in saved `fishBook.entries` are resolved and merged via `FishConfig.ResolveId` on load (`count` summed, `bestWeight` maxed, `mutations` unioned, `rewardClaimed` OR'd), marking `profile.dirty = true` to persist migrated keys.
- See [[DataStore Persistence]] for the exact field schema and reconciliation rules.

---

## 5. Minimal UI (`FishBookModal` & HUD Pill)
Designed to match the dark frosted pill aesthetic of `EconomyUiController` and `BoatUiController`:
- **HUD Trigger Pill:** Top-right dark frosted pill (`Book • X/65`, keyboard shortcut `B`, dynamically bound to `#FishConfig.Order`) positioned alongside the Coins/Bag pill, showing a small gold notification dot whenever unclaimed rewards `> 0`.
- **Modal Shell (`FishBookModal`):** Closes via `×` button or `Esc` key.
  - **Header:** `"Fish Book"`, overall discovery counter (`X / 65 Discovered`, dynamically bound to `#FishConfig.Order`), and a one-click **`Claim All (+N C)`** button when total claimable coins `> 0`.
  - **Tabs & Filter Bar:** `Fish` | `Journal (X/24)` tabs, Zone filter pills (`All` | `Sunny` | `Harbor` | `Drift` | `Bluewide` | `Deep Reef` | `Sunken`) and Rarity filter pills (`All` | `Common` | `Uncommon` | `Unusual` | `Fine` | `Rare` | `2x Rare` | `Super`).
  - **Milestone Strip:** 3 compact starter progress cards (`Sunny Island` 13/13, `Lantern Harbor` 11/11, `Starter Master` 20/20) showing `current / target`, harbor light hint (`CardHint`) or flavor quote (`LanternFlavor`), and inline `Claim +10,000/15,000/30,000 C` or `Lit • Claimed` state. Claiming a milestone also fires a warm gold toast featuring its title and flavor line.
  - **Species List / Grid:**
    - **Undiscovered:** Muted silhouette card (`"???"`) displaying zone and rarity hints plus a spoiler-free prompt (`"Catch this fish to record it in your Fish Book."`).
    - **Discovered:** Species name, zone & rarity tags, `Caught: N • Best: X.XX kg (SizeTier)`, the species' 1-line `Flavor` description from `FishConfig`, 10 mutation indicator pips, and a contextual `Claim +N C` button or `Claimed` badge.

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/EconomyConstants`: `ClaimFishBookReward` / `FishBookRewardResult` remote names, discovery reward amounts, and milestone definitions with `LanternTitle`, `LanternFlavor`, and `CardHint`.
2. `ServerScriptService/NetCasting/NetCastingServer`: Creates and passes the economy remotes under `ReplicatedStorage/Remotes/Economy`.
3. `ServerScriptService/Economy/PlayerInventoryService`: `fishBook` state, catch tracking, load reconciliation/backfill, and server-side claim logic (`PlayerProfile_v1.fishBook`).
4. `ServerScriptService/Economy/EconomyService`: Validates `ClaimFishBookReward` (`0.3s` debounce, payload sanity, alive player) and emits `FishBookRewardResult`.
5. `StarterPlayerScripts/Economy/EconomyStateStore` & `WorldEnvironmentController`: Mirror `fishBook` from `EconomyStateChanged` and drive persistent client-side harbor light & Lighthouse milestone VFX as milestones are claimed.
6. `StarterPlayerScripts/Economy/FishBookUiController` + `EconomyClient`: Render the dynamic `Book • X/65` HUD pill, `B` shortcut, `FishBookModal` (`Fish Book`) filters/milestones/species cards, harbor light milestone flavor text, and reward toasts.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Fish Spawner System.md -->

---
title: Fish Spawner System
status: active
area: systems
updated: 2026-12-10
---

# Fish Spawner System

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
- **Unified Luck Alignment (`luckDelta = math.max(0, effectiveLuck - 1.0)`):**
  - **Rarity Weights:** Non-Common fish scale by `effectiveLuck ^ ((RarityRank - 1) * 0.45)`.
  - **Mutations & Dual-Mutations:** First mutation roll caps at `0.72` (`luck >= 1.25` unlocks dual mutations), while rare mutations (`Weight <= 16`: `Storm`, `Star`, `Shadow`, `Rainbow`) receive an extra Luck tilt (`up to 3.0x`).
  - **Size Tiers:** `Small` divides by `1 + 0.35 * luckDelta`, while `Big` (`1 + 0.45x`), `Huge` (`1 + 0.85x`), and `Colossal` (`min(5.0, 1 + 1.40x)`) scale up cleanly.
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
1. **Spawning:** The spawner loop ticks every `0.25s`, enforcing a staggered `1.5s–3.0s` delay between individual spawns per zone so fish enter gradually rather than in a batch. When `activeCount < MaxShadows`, it probes candidate points within the zone's water bounds (verifying a downward water hit and `>= 4` stud clearance from docks/shoreline/anchors), rolls an active rarity from the zone's species weights (`Common`/`Uncommon` in starter coves up to `SuperRare` in `SunkenReach`), assigns `stock` and natural lifetime (`55s–95s`), pauses briefly while fading in, and broadcasts `ShadowSpawned`.
2. **Roaming:** Shadows glide calmly at `0.9–1.7 studs/s` along `6–13` stud in-water waypoints, pausing gently (`2.0s–4.5s` drift) between segments before the server picks the next valid water waypoint and broadcasts `ShadowUpdated`.
3. **Despawning:** A shadow despawns when `stock <= 0` (`Depleted`) or when its natural lifetime expires (`Expired`, deferred while a player's net is actively soaking on it). The server broadcasts `ShadowDespawned` (clients fade out over `1.5s`) and respects the staggered `1.5s–3.0s` spawn pacing before replacing it.

---

## 4. Net Casting Integration
- **Shared `FishConfig` + Server-Only RNG:** `ReplicatedStorage/Shared/FishConfig` holds the authoritative 65-species, 10-mutation, Hotspot, and Trophy tables rolled exclusively server-side (`DevTestWater.luau` activates only as a fallback test dock when no world `Water` geometry exists).
- **Aim Soft-Snap & Auto-Cast Selection:**
  - On `RequestCast`, `NetCastingService` queries `FishSpawnerService` using live server-evaluated shadow positions (`workspace:GetServerTimeNow()`) for aim soft-snap (`AIM_SHADOW_SNAP_RADIUS = 6`) or Easy Auto-Cast priority targeting.
- **Radius Detection During Soaking:**
  - On each soak catch tick, `NetCastingService` queries `FishSpawnerService.GetShadowsInRadius(targetPos, netRadius + 1.5)` for any shadows currently inside or swimming through the net's landing radius.
  - **Shadow Inside Radius:** Evaluates at the faster shadow `CatchInterval` with `SHADOW_BITE_CHANCE` (`0.85`), selects the highest catchable shadow (`rarityRank <= net.RarityCapRank`), rolls a species matching that shadow's rarity and zone along with `weight` and `mutations`, decrements shadow `stock` by `1` (`ShadowUpdated` / `ShadowDespawned`), and records `{ fishId, rarity, weight, mutations, estimatedValue }`.
  - **Empty Radius / Mid-Soak Departure:** If no catchable shadow is inside the net's radius (or a shadow swims out / depletes mid-soak), the net seamlessly falls back to open-water soaking (`CatchInterval * 1.25`, `0.65` bite chance, zone pool capped by `net.RarityCapRank`).
  - **Pity Floor:** If `MaxSoakTime` expires with `0` catches, the server awards `1` Common zone fish (`usedPity = true`) with a rolled weight and no mutations.
- **Client Aim Sync:** The client's shadow renderer tags locally interpolated shadow models with `"FishShadow"` and maintains `ShadowId`, `Rarity`, `ZoneId`, `Stock`, and `IsTrophy` attributes so `NetAimPreview` snaps smoothly onto live swimming shadows with zero extra network calls.

---

## 5. Dynamic Fishing Hotspots & Roaming Trophy Shadows (D2)

### Dynamic Fishing Hotspots (`FeedingFrenzy` & `ShimmeringSchool`)
- **Concurrency & Cadence:** Max **2** active hotspots server-wide (at most **1 per zone**). First hotspot spawns `15s–25s` after startup; subsequent spawns occur every `75s–110s` when below cap. Active lifetime is `90s` (`2.0s` client fade-in/out; expiry waits if any attached shadow has `soakLocks > 0`).
- **Placement & Safety (`Y = 0`):** Zones with a player within `220` studs receive `3x` weight (`1x` otherwise). Radius is `14` studs (`SunnyIsland`/`LanternHarbor`) or `16` studs (outer zones). `probeHotspotWaterPoint` checks center + 8 perimeter rays at `radius + 4` studs for `Water`, keeps `radius + EDGE_MARGIN` inside zone bounds, maintains `>= radius + 16` studs clearance from `NetShopAnchor` supply rafts/docks, and separates hotspots by `>= 40` studs.
- **Hotspot Types & Bonuses (Net radius within `hotspot.radius + netRadius * 0.5`):**
  - **`FeedingFrenzy` (65% — Gold Ring):** `0.80x` catch interval (`-20%`), `+0.30` bonus luck, `1.20x` mutation chance, spawns `2–3` extra hotspot shadows with `+1` stock each (cap `6`).
  - **`ShimmeringSchool` (35% — Cyan Ring):** `0.90x` catch interval (`-10%`), `+0.45` bonus luck, `1.50x` mutation chance (`2.0x` on `Gold`, `Bubble`, `Star`, `Rainbow`), spawns `2` extra shadows biased toward `RarityRank >= 2`.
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
- **In-Repo Simulator:** `tools/phase2_rng_economy_sim.py` (`py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`) parses `FishConfig`, `BaitConfig`, `NetConfig`, `BoatConfig`, `CastingConstants`, `WorldEnvironmentConfig`, and `WorldEventConfig` directly from `src/ReplicatedStorage/Shared/` and enforces `18/18` startup formula parity checks against `FishSpawnerService.luau` and `NetCastingService.luau`.
- **Verified Offline (`N = 200,000`, deterministic across identical seeds):** Zone rarity pools (Open-Water `0.75x` & Shadow `1.35x`), 5 size tiers + Trophy `Big+` floor, 10 mutations + `luck >= 1.25` dual-mutation gate + `rareTilt`, `PredatorChum` `1.75x` `IsResisting` species weight, contextual zone/time/event multipliers, and sequential rarity/mutation pity (`N = 100,000`).
- **Runtime Checks Still Required:** Offline Python MT19937 modeling validates config weights and mathematical parity, not live Roblox server `Random.new()` execution, real-time shadow stock contention across multiple players, or long-session pity/telemetry behavior in Studio/live servers.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Fish_Roster.md -->

---
title: Fish Roster
status: active
area: systems
updated: 2026-12-03
---

# Fish Roster

**65 active species** across **7 active rarity tiers** (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`, `Normal`, `Big`, `Huge`, `Colossal`), and **10 mutations** (up to **2 mutations per catch**). Every species below is sourced directly from `ReplicatedStorage/Shared/FishConfig` (`+5x` economy scale). See [[Rarity_Tiers]], [[Fish Spawner System]], [[Fish Book]], [[Net Casting System]], [[Common Fish Blender Batch Spec]], [[Fish Animation and Locomotion Reference]], and [[Cute Stylized Fantasy Fish Design Reference]].

Naming rules: one or two simple words, real fish names where possible, mutation as prefix (`"Gold Perch"`, `"Star Storm Marlin"`).

## Common (10) — Net Cap: Twine (`Rank 1`)
| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Notes / Flavor |
|---|---|---|---|---|---|---|
| `Minnow` | Minnow | `SunnyIsland` | `400` | `0.2–0.6` | `24` | Tiny darting swimmers that gather in shimmering schools by the dock. |
| `Perch` | Perch | `SunnyIsland` | `550` | `0.7–2.0` | `16` | A cheerful little fish that loves the warm shallows. |
| `Sardine` | Sardine | `SunnyIsland` | `450` | `0.3–0.8` | `22` | Silver and swift, flashing like dropped coins in the afternoon surf. |
| `Sunfish` | Sunfish | `SunnyIsland` | `500` | `0.5–1.4` | `18` | Warms its rounded sides right beneath the sunlit surface of the cove. |
| `Goby` | Goby | `SunnyIsland` | `450` | `0.3–0.9` | `20` | A curious little bottom-dweller that peeks from sandy cove pebbles. |
| `Carp` | Carp | `SunnyIsland`, `LanternHarbor` | `600` | `1.2–3.2` | `14` | A calm, sturdy cruiser that drifts unhurried through coastal shallows. |
| `Anchovy` | Anchovy | `LanternHarbor` | `450` | `0.2–0.6` | `24` | Zippy harbor swimmers that school tightly around the stone quay. |
| `Herring` | Herring | `LanternHarbor` | `600` | `0.6–1.8` | `18` | Travels in steady silver ribbons along the outer harbor wall. |
| `Smelt` | Smelt | `LanternHarbor` | `500` | `0.3–0.9` | `22` | Slender and bright, riding the cool evening tide into Lantern Harbor. |
| `Bluegill` | Bluegill | `SunnyIsland`, `LanternHarbor` | `500` | `0.4–1.3` | `18` | Playful and bold, nibbling near every wooden pier from cove to harbor. |

## Uncommon (10) — Net Cap: Rope (`Rank 2`)
*Full economy/Showcase math, BCF swimming kinematics, 5-role palettes, 5 Blender archetypes + `Shadow_Spear`, and 4-bone rig tuning live in [[Uncommon Fish Production Spec]].*

| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Notes / Flavor |
|---|---|---|---|---|---|---|
| `Bass` | Bass | `SunnyIsland` | `1,200` | `1.4–3.8` | `8` | A proud cove hunter that lurks in the deeper shadows past the pier. |
| `Catfish` | Catfish | `SunnyIsland` | `1,350` | `2.2–5.6` | `6` | Whiskered and mellow, resting peacefully along the sandy floor. |
| `Trout` | Trout | `SunnyIsland` | `1,250` | `1.3–3.5` | `8` | Sleek and speckled, preferring the clearest currents off Sunny Island. |
| `SunCarp` | Sun Carp | `SunnyIsland` | `1,400` | `1.8–4.6` | `6` | Its scales shine brighter on sunny days. |
| `Mullet` | Mullet | `SunnyIsland`, `LanternHarbor` | `1,100` | `1.0–2.6` | `9` | Known for joyful leaps across calm cove water at golden hour. |
| `Mackerel` | Mackerel | `LanternHarbor` | `1,200` | `1.4–3.8` | `8` | Fast blue-green stripes built for cruising the breezy harbor channel. |
| `Snapper` | Snapper | `LanternHarbor` | `1,300` | `2.0–5.0` | `7` | A rosy-finned harbor prize loved by quay cooks and collectors alike. |
| `LanternFish` | Lantern Fish | `LanternHarbor` | `1,300` | `1.5–4.0` | `6` | Follows the harbor lights home at night. |
| `Garfish` | Garfish | `LanternHarbor` | `1,250` | `1.2–3.4` | `8` | Long and needle-quick, gliding just beneath the harbor ripples. |
| `Butterfish` | Butterfish | `SunnyIsland`, `LanternHarbor` | `1,150` | `0.8–2.2` | `9` | Smooth, gleaming scales that catch the soft glow of dock lanterns. |

## Unusual (9) — Net Cap: Reed (`Rank 3`)
*Full Driftshore economy/Showcase math, BCF swimming kinematics, 5-role palettes, 4 Blender archetypes + `Shadow_Flat`, and `Flounder`/`Sole` dorsoventral rig overrides live in [[Unusual Fish Production Spec]].*

| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Notes / Flavor |
|---|---|---|---|---|---|---|
| `Tilapia` | Tilapia | `Driftshore` | `2,700` | `0.9–2.6` | `15` | Warm-water coastal cousin cruising the sheltered inlets of Driftshore. |
| `Crappie` | Crappie | `Driftshore` | `2,850` | `0.7–2.1` | `15` | Dappled little schooler hovering quietly beneath drifting foam lines. |
| `Whitefish` | Whitefish | `Driftshore` | `3,000` | `1.4–3.8` | `14` | Clean, silver-flanked swimmer favoring the crisp outer Driftshore currents. |
| `Grayling` | Grayling | `Driftshore` | `3,150` | `1.2–3.4` | `13` | Carries a sailboat dorsal fin that glints sapphire when breaking the surface. |
| `Pickerel` | Pickerel | `Driftshore` | `3,300` | `1.8–4.8` | `12` | Patient ambush swimmer tucked along the sunlit sandbar drop-offs. |
| `Shad` | Shad | `Driftshore` | `2,750` | `1.8–4.5` | `16` | Silver coastal runners that ride the breezy Driftshore swells. |
| `Flounder` | Flounder | `Driftshore` | `2,900` | `2.0–5.2` | `15` | Rests flat along sunlit sandbars until a net drifts overhead. |
| `Cod` | Cod | `Driftshore` | `3,100` | `3.2–7.8` | `14` | A hearty cold-current traveler prized by harbor kitchens. |
| `Sole` | Sole | `Driftshore` | `3,250` | `2.4–6.0` | `13` | Glides silently across the outer shelf with ribbon-smooth fins. |

## Fine (9) — Net Cap: Bamboo (`Rank 4`)
| Id           | Display Name | Zones                    | Base Value (C) | Weight (kg) | SpawnWeight | Notes / Flavor                                                                       |
| ------------ | ------------ | ------------------------ | -------------- | ----------- | ----------- | ------------------------------------------------------------------------------------ |
| `Pike`       | Pike         | `Driftshore`             | `7,500`        | `3.5–9.5`   | `7`         | **Resisting.** A sharp-snouted predator that strikes fast and tests every net weave. |
| `Salmon`     | Salmon       | `Driftshore`, `Bluewide` | `7,250`        | `3.0–8.5`   | `8`         | Strong silvery migratory swimmer bounding cleanly over open swells.                  |
| `Walleye`    | Walleye      | `Driftshore`             | `7,000`        | `2.2–6.0`   | `8`         | Pale-eyed twilight hunter drifting along the deeper Driftshore ledges.               |
| `Clownfish`  | Clownfish    | `Driftshore`             | `6,750`        | `0.5–1.4`   | `9`         | Bright orange bands darting playfully around outer shelf currents.                   |
| `Angelfish`  | Angelfish    | `Driftshore`             | `7,250`        | `1.2–3.0`   | `8`         | Graceful tall fins that shimmer like stained glass in clear water.                   |
| `ReefRay`    | Reef Ray     | `Driftshore`, `Bluewide` | `7,750`        | `4.5–11.0`  | `7`         | Sweeps wide turquoise circles where the coastal shelf drops away.                    |
| `KelpEel`    | Kelp Eel     | `Driftshore`, `Bluewide` | `7,750`        | `2.5–6.8`   | `7`         | Olive-green ribbon winding gracefully between swaying current lines.                 |
| `Pufferfish` | Pufferfish   | `Driftshore`, `Bluewide` | `8,000`        | `1.0–2.8`   | `7`         | Plump and spiky-sweet, bobbing along calmly like a floating lantern.                 |
| `Barracuda`  | Barracuda    | `Driftshore`, `Bluewide` | `8,250`        | `5.0–12.5`  | `6`         | **Resisting.** A sleek silver arrow that flashes past boats in open water.           |

## Rare (9) — Net Cap: Iron (`Rank 5`)
| Id           | Display Name | Zones                  | Base Value (C) | Weight (kg) | SpawnWeight | Notes / Flavor                                                                 |
| ------------ | ------------ | ---------------------- | -------------- | ----------- | ----------- | ------------------------------------------------------------------------------ |
| `Tuna`       | Tuna         | `Bluewide`             | `18,500`       | `18.0–46.0` | `8`         | A tireless deep-sea sprinter built for the wide blue expanse.                  |
| `Swordfish`  | Swordfish    | `Bluewide`             | `20,750`       | `25.0–65.0` | `6`         | **Resisting.** Cuts the deep horizon with a gleaming blade and fearless grace. |
| `MahiMahi`   | Mahi Mahi    | `Bluewide`             | `19,500`       | `10.0–26.0` | `7`         | Dazzling emerald and gold flanks leaping across sunny Bluewide waves.          |
| `MoonCarp`   | Moon Carp    | `Bluewide`             | `19,000`       | `6.0–16.0`  | `7`         | Pale crescent scales that mirror moonlight across calm Bluewide waves.         |
| `MorayEel`   | Moray Eel    | `Bluewide`, `DeepReef` | `19,750`       | `8.0–22.0`  | `7`         | Long emerald serpent gliding effortlessly between deep sea ledges.             |
| `Stingray`   | Stingray     | `Bluewide`, `DeepReef` | `20,000`       | `14.0–36.0` | `6`         | Broad velvet-winged glider sweeping the dark sandy channels.                   |
| `Sturgeon`   | Sturgeon     | `Bluewide`             | `21,250`       | `22.0–58.0` | `5`         | An armored ocean elder said to remember every lighthouse beam.                 |
| `Halibut`    | Halibut      | `Bluewide`, `DeepReef` | `20,500`       | `20.0–52.0` | `6`         | Heavy flatfish giant resting motionless over deep cold shelves.                |
| `ArcticChar` | Arctic Char  | `Bluewide`             | `20,750`       | `5.5–14.5`  | `6`         | Flame-bellied northern wanderer thriving where icy offshore currents meet.     |

## Double Rare (9) — Net Cap: Steel (`Rank 6`)
| Id | Display Name | Zones | Base Value (C) | Weight (kg) | SpawnWeight | Notes / Flavor |
|---|---|---|---|---|---|---|
| `Marlin` | Marlin | `DeepReef` | `46,000` | `45.0–120.0` | `8` | **Resisting.** Slices through Deep Reef swells with a cobalt crest and dazzling speed. |
| `Sailfish` | Sailfish | `DeepReef` | `48,000` | `35.0–95.0` | `8` | Unfurls a tall sapphire sail as it dances across the outer currents. |
| `StormEel` | Storm Eel | `DeepReef` | `47,000` | `24.0–65.0` | `7` | Crackles across whitecap swells like a lightning streak beneath the foam. |
| `PearlShark` | Pearl Shark | `DeepReef` | `49,000` | `55.0–145.0` | `7` | **Resisting.** Iridescent nacre-grey prowler circling the glowing spires of Deep Reef. |
| `MantaRay` | Manta Ray | `DeepReef` | `50,000` | `80.0–210.0` | `7` | Glides like a gentle sea kite above the glowing Deep Reef drop-off. |
| `GiantGrouper` | Giant Grouper | `DeepReef`, `SunkenReach` | `51,000` | `70.0–185.0` | `6` | Broad, mossy sea boulder of a fish guarding sunken coral arches. |
| `Hammerhead` | Hammerhead | `DeepReef`, `SunkenReach` | `52,000` | `90.0–240.0` | `6` | **Resisting.** Patrols the twilight ridge between Deep Reef and the Sunken Reach. |
| `Oarfish` | Oarfish | `DeepReef`, `SunkenReach` | `54,000` | `65.0–180.0` | `5` | A shimmering silver ribbon that rises from abyssal trenches at dusk. |
| `Anglerfish` | Anglerfish | `DeepReef`, `SunkenReach` | `53,000` | `18.0–48.0` | `5` | Bobs a tiny warm lure above the pitch-black abyssal shelf. |

## Super Rare (9) — Net Cap: Silver (`Rank 7`)
| Id              | Display Name   | Zones                     | Base Value (C) | Weight (kg)   | SpawnWeight | Notes / Flavor                                                                                   |
| --------------- | -------------- | ------------------------- | -------------- | ------------- | ----------- | ------------------------------------------------------------------------------------------------ |
| `GreatWhite`    | Great White    | `SunkenReach`             | `122,500`      | `220.0–540.0` | `5`         | **Resisting.** An apex silhouette that turns the deepest waters dead silent as it passes.        |
| `WhaleShark`    | Whale Shark    | `SunkenReach`             | `125,000`      | `320.0–780.0` | `4`         | **Resisting.** Star-speckled and serene, swimming like a living constellation beneath the waves. |
| `TigerShark`    | Tiger Shark    | `SunkenReach`             | `115,000`      | `180.0–440.0` | `5`         | **Resisting.** Bold dark stripes prowling the outer storm border above the trench.               |
| `MakoShark`     | Mako Shark     | `SunkenReach`             | `117,500`      | `150.0–370.0` | `5`         | **Resisting.** Blue-torpedo predator built for breathtaking bursts across open trench water.     |
| `ThresherShark` | Thresher Shark | `DeepReef`, `SunkenReach` | `122,500`      | `130.0–320.0` | `5`         | **Resisting.** Whips its long scythe tail through shimmering schools over the abyss.             |
| `BluefinTuna`   | Bluefin Tuna   | `SunkenReach`             | `110,000`      | `110.0–290.0` | `6`         | A legendary deep-sea monarch prized across every harbor in the archipelago.                      |
| `MolaMola`      | Mola Mola      | `SunkenReach`             | `115,000`      | `140.0–360.0` | `6`         | A colossal sun-basking gentle giant drifting peacefully over the trench.                         |
| `Sawfish`       | Sawfish        | `SunkenReach`             | `125,000`      | `160.0–400.0` | `4`         | **Resisting.** Sweeps a toothed bronze blade just above ancient sunken wrecks.                   |
| `Coelacanth`    | Coelacanth     | `SunkenReach`             | `127,500`      | `55.0–140.0`  | `4`         | An ancient lantern-eyed relic from the oldest floor of the Sunken Reach.                         |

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

- **`1 in X` Formula (`FishConfig.ComputeCatchOdds`):** Multiplies `rarityDenom` (`Common=2` → `SuperRare=1,500`) × `mutationDenom` (`1` unmutated; exact product weight fraction for 1 or 2 mutations) × `sizeDenom` (`1` for Normal, `5` Small, `8.33` Big, `28.57` Huge, `200` Colossal) and formats cleanly via `FishConfig.FormatOdds` (e.g. `1 in 2`, `1 in 2,976`, `1 in 1.12M`, `1 in 235.7M`).

## Held for Later Tiers
Mythic tier (#24), reserved for future updates: Golden Whale, Lantern Ray, Moon Whale, Storm Shark, Giant Squid, Sea Serpent, Dragon Koi.

Epic (#17), Legendary (#23), and all other reserved tiers get fresh species when their zones open in Seasons 2–6.

## Notes
- All **65 active species** map across the **6 live water zones** (`SunnyIsland`, `LanternHarbor`, `Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`), with starter coves (`SunnyIsland`, `LanternHarbor`) kept strictly `Common` / `Uncommon`.
- **12 active resisting predators (`IsResisting = true`):** `Pike`, `Barracuda`, `Swordfish`, `Marlin`, `PearlShark`, `Hammerhead`, `GreatWhite`, `WhaleShark`, `TigerShark`, `MakoShark`, `ThresherShark`, and `Sawfish`.
- Contextual mutation fits (`FishSpawnerService`): `Coral` in `Driftshore`/`DeepReef`, `Frost` in `DeepReef`/`SunkenReach`, `Storm` in `Bluewide`/`SunkenReach`/`LightRain`/`Squall`, `Shadow` in `SunkenReach`/`Night`, and `Lantern`/`Star` at `Dusk`/`Night`.
- `FishConfig.LegacyIdMigrations` cleanly preserves compatibility whenever legacy IDs (`SeaBass`, `Koi`, `LanternEel`, etc.) are migrated in old saves.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Fishing License.md -->

---
title: Fishing License
status: active
area: systems
updated: 2026-12-03
---

# Fishing License

## 1. Overview & Fair-Play Principles
- The **Fishing License** tracks long-term angler mastery across **Levels 1–50** (and supports **Rebirth** resets starting at **Lv. 10** alongside preserved peak Bag Capacity and permanent perks). All XP, levels, and Rebirths are **100% earned through gameplay** (catching fish, discovering species, completing Fish Book milestones, Daily/Weekly Tasks, and NPC quests)—never sold for Robux or bypassed via paid skips. See also [[Economy and Showcase System]] for Career Records and Leaderboard Crowns.

See [[Concept_Summary]], [[Roadmap]], [[Fish Book]], [[Rarity_Tiers]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Server-Authoritative XP Sources (`EconomyConstants`)
All XP awards happen exclusively on the server inside `PlayerInventoryService`:
- **Catch XP (`ComputeCatchXp`):**
  - Base XP by rarity: `Common = 10`, `Uncommon = 25`, `Unusual = 55`, `Fine = 110`, `Rare = 220`, `DoubleRare = 450`, `SuperRare = 900`.
  - Mutation multiplier: `1 + 0.5 * math.clamp(#mutations, 0, 2)` (`1.0x` unmutated, `1.5x` for 1 mutation, `2.0x` for 2 mutations, rounded).
- **Fish Book First-Discovery Bonus:** Automatic bonus XP granted the first time a species is discovered: `Common = +15`, `Uncommon = +35`, `Unusual = +65`, `Fine = +110`, `Rare = +180`, `DoubleRare = +300`, `SuperRare = +500`.
- **Fish Book Milestones, Tasks & Quests:** Claimable XP rewards from Fish Book milestones ([[Fish Book]]), Daily & Weekly Tasks ([[Daily Tasks]]), and Island NPC Quests ([[Island NPC Quests]]).

---

## 3. Level Curve, Ranks & Level-Up Rewards (`Levels 1–50`)

### XP Curve (`MAX_LICENSE_LEVEL = 50`)
- Required XP to advance from `level` to `level + 1`:
  `xpToNext(level) = math.floor(240 + (level - 1) * 120 + (level - 1)^2 * 18)`
- Sample thresholds: `Lv.1 → 2 = 240 XP`, `Lv.2 → 3 = 378 XP`, `Lv.5 → 6 = 1,008 XP`, `Lv.10 → 11 = 2,778 XP`, `Lv.49 → 50 = 49,218 XP`.
- Overflow XP carries across multiple level-ups cleanly; at `Lv.50`, `xpToNext = 0` and `xp` clamps to `0`.

### License Ranks
| Levels | Rank Title |
|---|---|
| `1–2` | **Deckhand** |
| `3–5` | **Netter** |
| `6–8` | **Skiffhand** |
| `9–12` | **Tidecaster** |
| `13–16` | **Seaweaver** |
| `17–20` | **Driftfarer** |
| `21–25` | **Current Runner** |
| `26–32` | **Squallhand** |
| `33–40` | **Wayfinder** |
| `41–50` | **Open-Sea Hand** |

### Automatic Level-Up Rewards & Passive Perks
- **Coin Bonus:** `750 * newLevel` Coins awarded automatically on every level-up (`1,500 C` at Lv.2 up to `37,500 C` at Lv.50), mirrored to `leaderstats.Coins`.
- **Preserved Bag Capacity Perk (`highestLicenseLevel`):** `+2` bag slots per peak level above Lv.1 (`100 + (highestLicenseLevel - 1) * 2`, scaling from `100` at Lv.1 to `198` at Lv.50, plus equipped boat `CargoHold`), preserved across Rebirths.
- **Passive Luck Perk:** `+0.01x` (`+1%`) luck per 2 current License levels above Lv.1 (`math.floor((level - 1) / 2) * 0.01`, up to `+0.24x` at Lv.50), stacked with Rebirth passive luck across **rarity, mutation, and size-tier rolls** without bypassing net rarity caps.

---

## 4. Rebirth System (`EconomyConstants` & `PlayerInventoryService`)
- **Requirements for Rebirth `r → r + 1` (0-indexed current `rebirths`):**
  - **License Level:** `10, 15, 20, 25, 30, 35, 40, 45, 50...` (`math.min(50, 10 + rebirths * 5)`).
  - **Total Fish Caught (`records.totalCatches`):** `120, 350, 750, 1350, 2200` for R1–R5 (`REBIRTH_CATCH_MILESTONES`); beyond R5, each step adds `+300` to the prior delta (`3,350`, `4,800`, etc.).
- **Resets on Rebirth:** `coins = 0` (`leaderstats.Coins = 0`) and `license = { level = 1, xp = 0 }`.
- **Preserved on Rebirth:** Current net/boat/showcase upgrade levels (`netUpgrades`, `boatUpgrades`, `showcaseUpgradeLevel`), `ownedNets`, `ownedBoats`, `netEnchants`, `baitCharges`, `fishBag`, `showcaseSlots`, `fishBook`, `quests`, `cosmetics`, `dailyTasks`, `weeklyTasks`, `records`, and peak bag capacity (`highestLicenseLevel`).
- **Permanent Rewards per Rebirth:** **`+0.03x` permanent Luck** (`ComputeRebirthLuckBonus`) and **`+1` extra max upgrade level** (`ComputeRebirthExtraUpgradeLevels`) on all net stat tier caps, boat upgrade tier caps, and Home Dock `ShowcasePools` max level.

---

## 5. DataStore Persistence (`PlayerProfile_v1`)
- Stores `license = { level: number, xp: number }` (`default { level = 1, xp = 0 }`), `highestLicenseLevel: number` (`default 1`), and `rebirths: number` (`default 0`) inside `schemaVersion = 1`.
- On load, legacy profiles without `license` default cleanly to `{ level = 1, xp = 0 }`; existing records clamp `level` to `[1, 50]` and `xp` to `[0, xpToNext - 1]`, reconcile `rebirths` (`0..20`) before upgrades, set `highestLicenseLevel = math.clamp(math.max(level, savedHighest or 1), 1, 50)`, recompute peak-level-scaled `bagCapacity`, and mirror `LicenseLevel`, `HighestLicenseLevel`, and `Rebirths` on the `Player` instance.
- See [[DataStore Persistence]] for schema and reconciliation details.

---

## 6. Minimal UI (`LicenseHUD` & Level-Up Toast)
Matches the dark frosted pill aesthetic of `CoinPill` and `FishBookPill`:
- **Top-Left Frosted Pill (`LicensePill`):** Positioned top-left (`204 × 42` at `(18, 16)`) so the top-right remains uncluttered, displaying rank-colored `Lv. X`, Rank Title, `xp / xpToNext` (or `MAX`), and a sleek rounded XP progress bar along the bottom edge. Clicking toggles `LicensePopover` (Perks summary + **Career Records** block + **Rebirth** status, requirements & two-click confirmation button — zero new HUD pills) that closes on click or `Esc`.
- **Level-Up & Rebirth Toast (`LicenseLevelUpToast`):** Celebratory top-center frosted banner showing `"License Level X! • +Y C • Bag Z"` (plus `"New Rank: <Rank>!"` on rank transitions) and Rebirth confirmations, auto-dismissing after `4.0s`.

---

## 7. Implementation Status (Active)
1. `ReplicatedStorage/Shared/EconomyConstants`: `MAX_LICENSE_LEVEL = 50`, 10 rank tiers (`Deckhand`–`Open-Sea Hand`), Rebirth milestone/bonus helpers, and `RequestRebirth` / `RebirthResult` remote names.
2. `ServerScriptService/NetCasting/NetCastingServer`: Creates `LicenseLevelUp`, `RequestRebirth`, and `RebirthResult` under `ReplicatedStorage/Remotes/Economy`.
3. `ServerScriptService/Economy/PlayerInventoryService` & `EconomyService`: Server-authoritative XP/level-ups, `highestLicenseLevel`-preserved Bag Capacity, `PerformRebirth`, and `RequestRebirth` debounce/handler.
4. `ServerScriptService/NetCasting/NetCastingService`: Stacks `PlayerInventoryService.GetLicenseLuckBonus(player)` + `GetRebirthLuckBonus(player)` during catch & mutation rolls.
5. `StarterPlayerScripts/Economy/EconomyStateStore` + `LicenseUiController` + `EconomyClient`: Mirrors `license`, `highestLicenseLevel`, and `rebirths`, renders `LicensePill` + Rebirth-enabled `LicensePopover`, and fires `RequestRebirth`.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Island NPC Quests.md -->

---
title: Island NPC Quests
status: active
area: systems
updated: 2026-12-03
---

# Island NPC Quests

## 1. Overview & Cozy Design Goals
Simple fishing-first delivery quests from friendly island locals give players gentle goals across **Sunny Island** and **Lantern Harbor** without heavy quest logs, timers, or combat.

See [[Story_Bible]], [[Concept_Summary]], [[Fish_Roster]], [[Fishing License]], [[Sunny Island]], [[Lantern Harbor]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

---

## 2. Cozy Starter → Endgame Questlines (2 NPCs, 14 Sequential Quests)

Players can hold **up to 1 active quest per NPC concurrently** (2 active quests total across both islands). Completing an NPC's quest immediately unlocks that NPC's next quest in sequence across Starter waters and out into `Driftshore`, `Bluewide`, `DeepReef`, and `SunkenReach`.

Both NPCs also greet the player by their current [[Fishing License]] rank (`Deckhand` through `Open-Sea Hand`, 10 rank tiers) via `NpcQuestsConfig.GetNpcRankGreeting`.

### NPC 1 — `OldManBarnaby` ("Barnaby", Sunny Island Angler)
- **Location:** `Workspace.SunnyIsland.QuestNpcs.OldManBarnaby` on `GrassCrown` beside the `MainDock` approach (`(-10.2, 5.0, -21.9)`).

| Order | Quest ID | Title | Requirement | Rewards |
|---|---|---|---|---|
| 1 | `Sunny_Perch3` | First Haul on the Cove | Bring **3 Perch** (`Perch`, any) | **+3,250 Coins**, **+45 License XP** |
| 2 | `Sunny_Bass2` | Past the Pier Shadows | Bring **2 Bass** (`Bass`, any — encourages Rope Net) | **+7,500 Coins**, **+75 License XP** |
| 3 | `Sunny_Mutated1` | A Trace of the Glow | Bring **1 Mutated Fish** (any species, any mutation) | **+10,000 Coins**, **+100 License XP** |
| 4 | `Sunny_DriftshoreUnusual3` | Where the Land Fades | Bring **3 Unusual Driftshore Fish** (`ZoneId = "Driftshore"`, `Rarity = "Unusual"`) | **+37,500 Coins**, **+160 License XP** |
| 5 | `Sunny_BluewideTuna2` | Running the Big Blue | Bring **2 Tuna** (`Tuna`, `ZoneId = "Bluewide"`, `Rarity = "Rare"`) | **+140,000 Coins**, **+260 License XP** |
| 6 | `Sunny_DeepReefDoubleRare2` | Weight of the Deep Reef | Bring **2 Double Rare Deep Reef Fish** (`ZoneId = "DeepReef"`, `Rarity = "DoubleRare"`) | **+425,000 Coins**, **+420 License XP** |
| 7 | `Sunny_SunkenSuperRare1` | What the Trench Keeps | Bring **1 Super Rare Sunken Reach Fish** (`ZoneId = "SunkenReach"`, `Rarity = "SuperRare"`) | **+1,100,000 Coins**, **+700 License XP** |

### NPC 2 — `HarborKeeperMira` ("Mira", Lantern Harbor Keeper)
- **Location:** `Workspace.LanternHarbor.QuestNpcs.HarborKeeperMira` on `HarborStoneQuay` near the head of `HarborPier` (`(-11.8, 6.9, -511.9)`).

| Order | Quest ID | Title | Requirement | Rewards |
|---|---|---|---|---|
| 1 | `Harbor_Anchovy3` | Quay Side Welcome | Bring **3 Anchovies** (`Anchovy`, any) | **+4,250 Coins**, **+55 License XP** |
| 2 | `Harbor_LanternFish1` | The Harbor Lights | Bring **1 Lantern Fish** (`LanternFish`, any) | **+9,000 Coins**, **+90 License XP** |
| 3 | `Harbor_MutatedHarbor1` | Echo of the Beacon | Bring **1 Mutated Lantern Harbor Fish** (`ZoneId = "LanternHarbor"`, any mutation) | **+15,000 Coins**, **+130 License XP** |
| 4 | `Harbor_DriftshoreCod3` | Supplies for the Outer Run | Bring **3 Cod** (`Cod`, `ZoneId = "Driftshore"`, `Rarity = "Unusual"`) | **+42,500 Coins**, **+175 License XP** |
| 5 | `Harbor_BluewideFineRare3` | Charting the Outer Lanes | Bring **3 Fine Bluewide Fish** (`ZoneId = "Bluewide"`, `Rarity = "Fine"`) | **+90,000 Coins**, **+230 License XP** |
| 6 | `Harbor_DeepReefMarlin1` | Through Storm and Reef | Bring **1 Marlin** (`Marlin`, `ZoneId = "DeepReef"`, `Rarity = "DoubleRare"`) | **+360,000 Coins**, **+380 License XP** |
| 7 | `Harbor_SunkenMutated1` | The Hum in the Deep | Bring **1 Mutated Sunken Reach Fish** (`ZoneId = "SunkenReach"`, any mutation) | **+1,300,000 Coins**, **+800 License XP** |

---

## 3. Server-Authoritative Turn-In & Delivery Rules
- **Validation & Security:** `AcceptNpcQuest` and `TurnInNpcQuest` enforce a `0.3s` per-player debounce, an alive player character, valid canonical quest IDs, and horizontal/Euclidean proximity **`<= 16` studs** to the quest's registered NPC anchor (`QuestNpcId` attribute).
- **Bag-Only Delivery:** Turn-ins scan and consume fish strictly from `fishBag` (fish placed in `showcaseSlots` are never touched).
- **Prized-Catch Protection (Consumption Priority):** When choosing matching fish from `fishBag` to fulfill a quest requirement:
  1. If the quest does **not** require a mutation, strictly prefer **unmutated** fish (`#mutations == 0`) before any mutated fish.
  2. Sort candidates ascending by `value` (lowest Coin value consumed first).
  3. Break ties ascending by `weight` (lightest catch consumed first).
- **Atomic Commit:** Removes the selected fish UIDs from `fishBag`, moves `questId` from `activeQuestIds` to `completedQuestIds`, credits Coins and License XP (`GrantLicenseXp`), marks the profile dirty, and fires `EconomyStateChanged` + `NpcQuestActionResult`.

---

## 4. Persistence (`PlayerProfile_v1`)
- Stored additively in `PlayerProfile_v1.quests`:
  - `activeQuestIds: string[]` (default `{}`)
  - `completedQuestIds: string[]` (default `{}`)
- **Live Bag Progress:** Quest progress (e.g., `2/3 Perch`) is derived directly from the player's current `fishBag` contents so selling fish never creates stale or desynced progress counters.
- **Safe Load Reconciliation:** On load, unknown quest IDs are stripped, duplicates are removed, quests present in `completedQuestIds` are purged from `activeQuestIds`, and at most 1 active quest per NPC is retained.

---

## 5. Minimal In-World UI & Overhead Indicators
Zero extra top-bar HUD pills are added—quests live cleanly inside the world:
- **Interaction:** A `ProximityPrompt` (`ActionText = "Talk"`) on each Quest NPC opens a compact dark-frosted `QuestDialogModal` (`380 × 324`, matching `FishBookModal` / `DailyTasksModal` styling).
- **Modal Contents:** NPC name & island subtitle, a rank-colored greeting banner (`RankGreetingCard`) addressing the player by their current Fishing License rank (`Deckhand` → `Open-Sea Hand`), Story Bible-aligned 1–2 line quest prompt with chain step indicator (`(1/7)`–`(7/7)`), live bag progress (e.g., `Perch in Bag: 2 / 3`), brief prized-catch protection note (`Unmutated & lowest-value matches used first`, or `Requires any mutated match` across all 10 mutations), Coin + XP reward chips, and a single `Accept Quest` or `Turn In` CTA (`X` or `Esc` to close).
- **Readable Turn-In Reply Step:** Turning in a quest holds the NPC's `TurnInDialogue` reaction and earned Coin/XP chips in the modal with a `Next Quest` (or `Continue` after quest `7/7`) button so the reply stays readable instead of being immediately overwritten by the next quest in the chain. Optional non-blocking `VoiceLineId` metadata (`PromptVoiceLineId`, `TurnInVoiceLineId`, `CompletedVoiceLineId`, `RankGreetingVoiceLineIds`) lets future audio lines hook in cleanly.
- **Overhead Indicators (`BillboardGui` `QuestIndicator`):**
  - Gold **`!`** — Next quest available to accept
  - Silver **`?`** — Active quest in progress (`bagCount < requiredCount`)
  - Glowing green **`?`** — Active quest ready to turn in (`bagCount >= requiredCount`)
  - Hidden — All quests for that NPC completed

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/NpcQuestsConfig`: Frozen NPC specs (including `RankGreetings` across all 10 License ranks, `GetNpcRankGreeting`, `GetNpcRankGreetingVoiceLineId`, and optional `CompletedVoiceLineId` / `RankGreetingVoiceLineIds`), 14-quest chain definitions (including `TurnInDialogue`, `PromptVoiceLineId`, `TurnInVoiceLineId`, and optional `Rarity`, `ZoneId`, `SpeciesId`, `RequireMutated` filters), bag-matching counter helper, and lowest-value selection comparator.
2. `PlayerInventoryService` + `EconomyService` + `DataStorePersistenceService`: Additive `quests` persistence/reconciliation, `AcceptNpcQuest` / `TurnInNpcQuest` handlers (`0.3s` debounce, `<= 16` stud NPC proximity), `EconomyStateChanged.quests`, and `NpcQuestActionResult`.
3. Studio NPC Placement (`Workspace.SunnyIsland.QuestNpcs.OldManBarnaby` & `Workspace.LanternHarbor.QuestNpcs.HarborKeeperMira`): Friendly anchored blockout NPCs with `QuestNpcId` attributes, `"QuestNpc"` tags, and `QuestNpcPrompt` `ProximityPrompt`s.
4. `StarterPlayerScripts/Economy/NpcQuestUiController` + `EconomyStateStore` + `EconomyClient.client`: Prompt listener, `QuestDialogModal` with rank-colored greeting banner, 14-quest progress display, and reactive `!` / `?` overhead indicators.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Monetization.md -->

---
title: Monetization
status: active
area: systems
updated: 2026-12-03
---

# Monetization (Robux) & Store Compliance

Direction: **earn steadily** through cosmetics, supporter titles, and optional deterministic comfort passes—while keeping all progression, zones, rarity odds, bait, and Fishing License levels **100% play-earned** and fully compliant with Roblox policies. See [[Cosmetic Shop]], [[Economy and Showcase System]], [[Upgrades]], and [[Fishing License]].

## Store Categories (`CosmeticsConfig` & Future Comfort Passes)
| Category | Examples | Fairness & Policy Rule | Status |
|---|---|---|---|
| **Cosmetics** *(main seller)* | Net skins (`NetSkin_LanternGold`), Boat trim (`BoatTrim_MidnightLantern`), Titles (`Title_HarborSupporter`), sails, dock decor, pet skins | Zero stats or progress effects | **3 Robux passes live in `CosmeticsConfig`** (`GamePassId = 0` Studio mock) |
| **Supporter & VIP** | Overhead title tags, chat style, private-server perks | Social expression only | **Title slot live** |
| **Comfort Passes** *(one-time, deterministic)* | Extra Home Dock plot, extra Showcase slot, deterministic convenience toggles *(no RNG odds modifiers)* | Saves effort, never skips tiers | **Reserved (Update 1+)** |
| **Play-Earned Only** *(Never Sold for Robux)* | Bait & Chum (`BaitConfig`), Luck boosts, Coins, Rare Fish, Zone/Net/License unlocks, Story Revivals | Eliminates pay-to-win & Paid Random Items compliance risk | **Locked strictly to gameplay Coins/XP** |

---

## Fairness Rules
1. **Gates cannot be bought:** Net tier, boat tier, zone access, and Fishing License level (`Lv. 1–50` + Rebirths) come from gameplay only.
2. **Cosmetics have zero stats (`CosmeticsConfig`):** Robux and Coin cosmetics change appearance/titles only.
3. **Never sell Bait, Luck Potions, Coins, or Story Revivals:** Bait & Chum (`QuickChum`, `TideLure`, `LanternOil`, `PredatorChum`), Enchant rolls (`EnchantsConfig`), and Luck bonuses come strictly from in-game Coins and progression.
4. **Fair odds in gameplay:** Server-tracked Fair-Odds Pity (`PlayerProfile_v1.pity`) guarantees rare/mutated relief on dry streaks (`[[Fish Spawner System]]`).
5. **Lesson from Fisch:** Never lock high-tier drop rates behind Robux luck multipliers or paid boost stacks.

---

## Roblox Paid Random Items Compliance Checklist *(Pre-Publish Gate)*
Per Roblox policy, any item whose **drop probabilities can be influenced directly or indirectly by Robux** (for example: if any future update ever introduced Robux luck boosts, Robux bait, or Coins purchasable for Robux that feed RNG Enchant rolls) triggers **Paid Random Items** compliance requirements:
1. **Explicit Numerical `%` Odds Disclosure:**
   - Every random reward source must disclose exact numerical probability percentages (including how a purchased modifier changes odds) via a clearly labeled **"Info"** or **"Details"** popup (never a standalone `(i)` icon).
2. **Regional Policy Gate (`PolicyService`):**
   - Server must query `PolicyService:GetPolicyInfoForPlayerAsync(player)` on join and **hide/block purchases** whenever `ArePaidRandomItemsRestricted == true` (and enforce `IsPaidItemTradingAllowed` if trading is ever enabled).
3. **Our Current Architecture Safeguard:**
   - Because `BaitConfig`, `EnchantsConfig`, `UpgradesConfig`, and Coins are **strictly non-Robux / play-earned only**, and Robux GamePasses are strictly **deterministic cosmetics/comfort** (`CosmeticsConfig`) with trading disabled, the launch build stays outside Paid Random Items scope while keeping `GamePassId = 0` Studio placeholders gated behind `CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX` (rejected on live servers until real published GamePass IDs are configured in `Pre-publish setup`).

---

## Recurring & Future Store Roadmap (Update 1+)
- **Published GamePass IDs:** Assign live Roblox GamePass IDs to `NetSkin_LanternGold` (`149 R$`), `BoatTrim_MidnightLantern` (`199 R$`), and `Title_HarborSupporter` (`99 R$`) during pre-publish setup.
- **Rotating Cosmetics & Seasonal Events:** Monthly cosmetic rotations (`149–399 R$`) and Home Dock decorative packs.
- **Deterministic Comfort Passes (`199–399 R$`):** Extra Showcase slots or dock decor plots—strictly zero RNG modifiers.
- **Roblox Premium Engagement:** Relaxed open-world fishing sessions naturally earn Premium engagement payouts without aggressive monetization walls.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Net Casting System.md -->

---
title: Net Casting System
status: active
area: systems
updated: 2026-12-03
---

# Net Casting System

## 1. Overview & Launch Scope
Players fish by casting a net from a dock, shoreline, or boat rather than a traditional fishing rod. See [[Concept_Summary]], [[Net Progression and Shop]], [[Upgrades]], [[Fish_Roster]], [[Rarity_Tiers]], [[Fish Spawner System]], [[Boats and Travel]], [[Economy and Showcase System]], and [[RemoteEvent Contracts]].

- **Easy (AFK) Mode:** One-tap cast from dock or boat → auto-aim at nearby fish shadows (with open-water fallback) → soak and collect catches → auto-haul when full or when the soak timer expires → optional AFK auto-recast loop.
- **Challenge Mode (Active Timing):** Optional active-play cast (`mode = "Challenge"`) featuring a server-timed release window during `Casting` / `Soaking` for faster catch ticks, bonus luck, faster haul, and bonus catch rolls (~2.5x active pace vs. Easy Auto), while missed timings fall back seamlessly to normal Easy-mode rates (cozy, zero-punishment design).

---

## 2. State Machine

```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Casting : "RequestCast (valid origin & water)"
    Casting --> Soaking : "Splashdown (CastDuration ~0.5s)"
    Soaking --> Hauling : "caughtCount >= Capacity OR soakElapsed >= MaxSoakTime"
    Hauling --> Cooldown : "HaulDuration complete (commits catches)"
    Cooldown --> Casting : "autoCastEnabled == true & valid position"
    Cooldown --> Idle : "autoCastEnabled == false OR invalid position"

    Casting --> Idle : "Cancel / Tether break / Unequip / Death"
    Soaking --> Idle : "Cancel / Tether break / Unequip / Death"
    Hauling --> Idle : "Unequip / Death"
```

| State | Purpose | Typical Duration | Transitions Out |
|---|---|---|---|
| `Idle` | Net equipped; waiting for cast input or AFK toggle. | — | `Casting` on valid `RequestCast`. |
| `Casting` | Net arcs from player/boat to server-resolved water target. | `~0.5s` | `Soaking` on splashdown; `Idle` on cancel/tether break/unequip/death. |
| `Soaking` | Net rests in water; server ticks catches every `CatchInterval`. | Up to `MaxSoakTime` | `Hauling` when `caughtCount >= Capacity` or `soakElapsed >= MaxSoakTime`; `Idle` on cancel/failure. |
| `Hauling` | Net reels back to player/boat; catches commit to inventory on completion. | `1.2s–1.6s` (scales with `HaulSpeed`) | `Cooldown` on haul completion; `Idle` on unequip/death. |
| `Cooldown` | Short recovery window before next cast. | `~0.6s` | `Casting` if `autoCastEnabled` and still valid; otherwise `Idle`. |

---

## 3. Auto-Aim Targeting (Easy Mode)
1. **Server-Authoritative Origin:** Computed from the player's server-side `HumanoidRootPart` (dock/shore) or seated boat anchor (when driving/riding a boat). Client-submitted origin coordinates are never trusted.
2. **Reach Boundary:** Target search is bounded by the equipped net's `Reach` stat (in studs).
3. **Shadow Selection Priority:**
   - Gather active fish shadows sitting in valid water within `Reach`.
   - Prefer shadows whose rarity tier is at or below the equipped net's `RarityCap`.
   - Break ties by highest catchable rarity, then closest distance with a slight forward-facing bias (dot product against character/boat forward vector) so casts feel natural.
   - **Non-exclusive / cozy design:** Multiple players can cast onto the same shadow without hard-griefing each other; shadows track remaining stock or respawn when depleted.
4. **Open-Water Fallback:** If no shadows are within `Reach`, the server resolves the nearest valid water point in front of the player at roughly `65%` of `Reach`. Soaking still yields zone-appropriate catches (capped by effective `RarityCapRank`) at a slightly slower tick rate (`CatchInterval * 1.25`, `0.65` bite chance) so AFK play never stalls.
5. **Hint Verification:** The client may send optional `suggestedShadowId` and `aimDirection` hints for responsiveness, but the server always validates water surface hit, `distance <= Reach` (plus small latency tolerance), and shadow existence.

---

## 4. Haul Timer & Auto-Haul Logic
- **Auto-Haul Triggers** (whichever occurs first):
  1. **Capacity reached:** `caughtCount >= net.Capacity`
  2. **Timer expired:** `soakElapsed >= net.MaxSoakTime`
- **Catch Ticks & Multi-System Modifiers:** During `Soaking`, the server evaluates a catch roll every `CatchInterval` (faster when targeting a shadow than during open-water fallback). Each roll selects a species, `sizeTier` (`Small`–`Colossal`), and `oddsDenom` (`1 in X`) from the active zone pool (`SunnyIsland` → `SunkenReach`), constrained by effective `RarityCapRank` (side nets inherit the player's highest owned main-ladder cap) and scaled across **rarity, mutation, and size odds** by unified **Luck** (net `Luck` + Net Luck upgrades + boat `Cabin` & signature perks + License & Rebirth luck + Bait/Chum + Weather/Tide/`GlowtideSurge` + Hotspots/Trophies + `EnchantsConfig` + Co-op Crew/Shared Nets) and **Fair-Odds Pity**.
- **Pity Floor & Auto-Sell Weave:** If `MaxSoakTime` expires with `0` catches, the server awards `1` Normal Common zone fish (`usedPity = true`). When a net carries the `AutoSellWeave` enchant, unmutated `Common`/`Uncommon` catches are converted directly into Coins on haul completion (advancing `SellCount`/`SellCoins` Daily & Weekly tasks) while keeping all mutated catches and `Unusual+` fish safe in the bag (respecting bag capacity on chain pulls). Haul banners display total Coin value (`+N fish • X C`) alongside standout size/odds highlights (e.g., `[Colossal • 1 in 2.4K]`).
- **Inventory Commit:** Catches are held in the active server session during `Soaking` and committed to `PlayerInventoryService` only when `Hauling` completes cleanly.
- **AFK Auto-Recast:** Players can toggle `SetAutoCast` (`true`/`false`). While enabled and the player remains in a valid casting position, `Cooldown` automatically transitions back to `Casting`. Overall AFK income pacing targets ~40% of active Challenge play (per [[Concept_Summary]]).

---

## 5. Challenge Mode (Aim & Timing Window)
- **Trigger & Auto-Cast Rule:** Activated via `RequestCast { mode = "Challenge" }` (`[Q]` key or bottom HUD `Challenge` button). Automatically disables `autoCastEnabled` for that cast since Challenge Mode is active play.
- **Server-Validated Timing Window:** At cast launch, the server starts a `1.4s` sweep timer with a per-cast randomized sweet-spot center in `[0.48, 0.78]` and broadcasts `challengeWindow` to the owner. When `SubmitChallengeTiming { cycleId }` arrives, the server grades elapsed time against `workspace:GetServerTimeNow()` (`±0.08` `Perfect`, `±0.19` `Good`, `120ms` network grace at expiry; late/unsubmitted casts resolve cleanly to `Miss`).
- **Cozy Reward Scaling:**
  - **Perfect:** `0.55x` catch interval, `0.75x` haul duration, `+0.45` bonus luck, `+2` guaranteed bonus catch rolls, and boosted **Dual-Mutation** roll odds (`rollMutations`, capped at 2 distinct mutations).
  - **Good:** `0.75x` catch interval, `0.88x` haul duration, `+0.20` bonus luck, and `+1` guaranteed bonus catch roll.
  - **Miss:** `1.0x` normal Easy-mode catch interval, haul speed, and luck (`0` bonus rolls) — no lost cast or punishment.
- **Resisting Fish Challenges:** Shadows spawned from aggressive predator species (`IsResisting = true` across `12` species: `Pike`, `Barracuda`, `Swordfish`, `Marlin`, `PearlShark`, `Hammerhead`, `GreatWhite`, `WhaleShark`, `TigerShark`, `MakoShark`, `ThresherShark`, and `Sawfish`) tighten the `Perfect`/`Good` timing window by `20%` (`0.80x` width), emit `isResisting = true` in `CastStateChanged` (showing a `"Resisting!"` prompt on the timing bar), and award `+1` extra bonus catch roll plus `+0.25x` extra luck on `Good`/`Perfect` grades (`PredatorChum` bait raises resisting species spawn weights `+75%`).

---

## 5b. Co-op Crew Aura & Shared Net Casting Synergy (D3 — Same-Boat Only)
- **Same-Boat Requirement:** Both Crew Aura and Shared Net Casting require you and qualifying allies to be seated on the **same `ActiveBoats` vessel** (`DriverSeat` or `PassengerSeat`). There is zero co-op bonus on foot, on docks, or across separate boats.
- **Co-op Crew Aura (`NetCastingService`):** Counts unique boatmates on your vessel currently in an active fishing state (`Casting`, `Soaking`, `Hauling`, `Cooldown`; never idle/AFK):
  - **Same Boat (`ActiveBoats` seat sharing):** **`+12%` luck** and **`-6%` catch interval** per active boatmate.
  - **Crew Caps:** **`+36%` bonus luck** (`+0.36`) and **`-18%` catch interval reduction** (`0.82x` floor multiplier, still honoring the `0.65s` global interval floor).
- **Shared Net Casting Synergy:** Counts unique boatmates on your same vessel currently `Soaking` whose landed net either sits inside the **same active D2 Hotspot** or within **`14` studs XZ** of yours:
  - Grants **`+12%` luck** (`+0.24` cap) and **`+15%` mutation chance** (`1.30x` cap) per shared soaking boatmate across shadow catches, open-water catches, and Challenge bonus rolls.
- **Live Status Sync:** The server sends refreshed co-op status when a player starts casting, enters soaking, begins hauling, changes seats, or returns to idle. This clears Shared Net status as soon as a boatmate leaves `Soaking` while preserving Crew Aura for other active fishing states.
- **Minimal HUD & Studio Debug Helper:** Reuses `CastStateChanged.coop` to show a non-blocking `CoopPill` inside the bottom HUD cluster only while seated with active boatmates (`sameBoatAllies > 0` or `sharedAllies > 0`). In Studio (`RunService:IsStudio()`), `/coop mock <0..3>` *(or `/coop mock boat <0..3>`)* simulates boatmates solo while you are seated on a boat.

---

## 6. Net Ladder & Special Side Nets
See [[Net Progression and Shop]] for the single-source-of-truth stats across all **7 main ladder nets** (`Twine` → `Silver`) and **8 active side nets** (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`), plus [[Upgrades]] for per-net upgrades and Enchant Slots (`1`–`3`).

---

## 7. Edge Cases & Failure Handling

| Scenario | Expected Behavior |
|---|---|
| **No water in range (inland tap)** | Reject with `NO_WATER_IN_RANGE`, stay `Idle`, show subtle UI feedback, and disable Auto-Cast if active. |
| **Walks away / tether break (`dist > Reach * 1.5`)** | During `Casting` or `Soaking`, cancel cleanly to `Idle`, clear net visuals, award `0` fish, and pause/disable Auto-Cast. |
| **Fish shadow despawns mid-cast** | Net still splashes down at the resolved target coordinates and seamlessly falls back to open-water soaking. |
| **Enters or exits boat seat / Boat despawns mid-cast** | Cancels active `Casting` / `Soaking` / `Hauling` session cleanly to `Idle` (`BoatDespawned` / `FastTravel` also clears seat welds safely for drivers and passengers). |
| **Profile still hydrating (`not IsProfileLoaded`)** | Early `RequestCast` packets before DataStore hydration completes return cleanly to `Idle` without stuck UI locks; client suppresses casts during `PhotoModeActive`. |
| **Boat moving too fast (`> 6 studs/s`)** | Reject new casts with `BOAT_MOVING_TOO_FAST`. Accelerating past speed/tether limits mid-soak cancels to `Idle`. |
| **Unequips or swaps net mid-cast** | Immediately cancel session, clean up timers/visuals, and return to `Idle`. |
| **Death, respawn, or disconnect (`Humanoid.Died` / `PlayerRemoving`)** | Server immediately aborts active casting tasks/timers and clears session state to prevent leaks or phantom rewards. |
| **Double-tap / spam clicking** | Server enforces `state == "Idle"` plus a `0.3s` per-player debounce; extra requests are ignored or rejected with `BUSY`. |
| **Inventory full (bag capacity reached)** | Reject new casts and AFK Auto-Cast toggles immediately with `INVENTORY_FULL`, and pause an active AFK loop cleanly right after a bag-filling haul without spamming failed recasts. |
| **High latency / client desync** | Server owns all timers and RNG; clients interpolate animations from server-sent `duration` and `targetPos` values. |

---

## Phase 2 Play Solo & Mobile UI Verification (2026-12-12)

- **Fishing Modes & Validation (PASS in Play Solo):** Verified `Easy` manual cast, `Auto-Cast` (2 consecutive cycles + clean disable), `Challenge` (`Perfect` `+2` bonus rolls, `Good` `+1`, `Miss`, and `Timeout` with zero penalty), `PlayerCancel`, `NO_WATER_IN_RANGE`, `TETHER_BROKEN`, `BOAT_MOVING_TOO_FAST` (`> 6 studs/s`), `INVENTORY_FULL`, `SetForcePity`, `NaN`/malformed payload safety, and authoritative reach clamping.
- **All 15 Nets & All 6 Zones (PASS in Play Solo):** Purchased, equipped, and validated all 7 main + 8 special side nets across all 6 `NetShopAnchor`s (`SellingNpcPad`, `HarborGearStallPad`, and 4 outer supply rafts), rejected unknown/unowned/wrong-zone/too-far remotes, verified `NetUpgrades`, `Bait`, `Enchants`, and caught zone-compliant fish across all 6 zones (`56` active shadows replicated).
- **Mobile UI Fixes Applied & Retested:** Added `ResponsiveHud.client.luau` (`UIScale` on viewports `< 1020x600`, floor `0.55`), added a touch-accessible `CancelButton` during `Casting`/`Soaking` in `NetHudController.luau`, and hid keyboard-only hints (`[Q]`, `[P]`, `[H]`, `(WASD)`) on touch-only devices. Retest confirmed `12/12` `ScreenGui`s scaled with `0` overlaps, `0` clipping, and `0` oversized modals on `844x390` (`iPhone 14`) and `667x375` (`iPhone SE`).
- **Follow-Up Status:** The two-player Server & Clients run and co-op status-sync retest passed as recorded below. Physical/emulated phone touch-gesture playtest remains open.

## Phase 2 Server & Clients Verification (2026-12-13)

- **Test environment:** Roblox Studio Server & Clients, `2` players, `GameId = 0` / `PlaceId = 0` (memory-only disposable profiles). No cloud DataStore validation was performed in this run.
- **A — Separate profiles and simultaneous casts: PASS.** Both clients cast concurrently; catches, XP, and profile summaries remained separate.
- **B — Same-boat crew aura: PASS on retest.** Both clients symmetrically reported `crewAllies = 1`, `sameBoatAllies = 1`, `sharedAllies = 0`, `bonusLuckPct = 12`, `intervalReductionPct = 6`, and `mutChanceBonusPct = 0` when targets were more than `14` studs XZ apart and during Hauling transitions; results passed in both cast orders.
- **C — Shared-net synergy: PASS on retest.** Both clients symmetrically reported `sharedAllies = 1`, `bonusLuckPct = 24`, `intervalReductionPct = 6`, and `mutChanceBonusPct = 15` for close Soaking targets (`6.0` studs); Shared Net cleared to `0` on both clients when one player entered Hauling.
- **D — Seating and player-leave cleanup: PASS.** Player2 left during a cast; their cast/profile session and passenger seat cleared while Player1's boat remained. The boat despawned after its owner left.
- **E — Profile isolation and Career Record Board: PASS.** The two memory-only player records remained attributed to the correct players; the board removed the departed player's standing. Co-op boundary checks also passed: `13.5` studs XZ shared, `14.5` did not; idle, unseated/on-foot, and separate-boat players received no co-op bonus.
- **Follow-up fix:** `NetCastingService` refreshes `CastStateChanged.coop` on cast start and Hauling transition and refreshes boatmates at those transitions. Retest confirmed symmetry in both cast orders.
- **Test limit:** Seats were established directly for test setup, so ordinary player seat-entry UX was not established by this run. Server source matched disk byte-for-byte (`62,699` bytes; blob `5dce85e`). `GameId = 0`, `PlaceId = 0`, `memoryOnlyMode = true`; no cloud DataStore write, place save, or publish was performed.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Net Progression and Shop.md -->

---
title: Net Progression and Shop
status: active
area: systems
updated: 2026-12-13
---

# Net Progression and Shop

## 1. Overview & Launch Scope
Gives players a clear Coin sink and progression ladder across the **7 active main-ladder nets** (`Twine` → `Rope` → `Reed` → `Bamboo` → `Iron` → `Steel` → `Silver`) plus **8 Special Side Nets** (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`), with an intended first net upgrade (`Rope Net`) target of roughly 3–5 minutes of casual fishing. In the 2026-12-13 fresh-profile run, combined liquid Coins and unsold bag value crossed the `24,000 C` price at `4m29s`, but spendable balance at that time was not verified; Rope was purchased at `8m09s` after story UI and test-control overhead. The run therefore does not confirm the purchase-time target. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]]. See [[Concept_Summary]], [[Rarity_Tiers]], [[Net Casting System]], [[Upgrades]], [[Economy and Showcase System]], [[Sunny Island]], and [[RemoteEvent Contracts]].

---

## 2. Active Net Unlock Ladder & Stats (`NetConfig`)

| NetId | Display Name | Shop Zone | Price (Coins) | Rarity Cap | Capacity | Reach (studs) | Max Soak | Catch Interval | Haul Duration | Luck |
|---|---|---|---|---|---|---|---|---|---|---|
| `Twine` | Twine Net | Sunny Island | `0` *(Starter)* | Common | `5` | `28` | `10s` | `2.2s` | `1.6s` | `1.00x` |
| `Rope` | Rope Net | Sunny Island | `24,000` | Uncommon | `8` | `36` | `12s` | `2.0s` | `1.4s` | `1.15x` |
| `Reed` | Reed Net | Lantern Harbor | `110,000` | Unusual | `11` | `44` | `14s` | `1.8s` | `1.2s` | `1.30x` |
| `Bamboo` | Bamboo Net | Lantern Harbor | `375,000` | Fine | `14` | `52` | `16s` | `1.65s` | `1.1s` | `1.48x` |
| `Iron` | Iron Net | Driftshore Raft | `1,200,000` | Rare | `18` | `60` | `18s` | `1.50s` | `1.0s` | `1.68x` |
| `Steel` | Steel Net | Bluewide Raft | `3,600,000` | Double Rare | `23` | `68` | `20s` | `1.38s` | `0.92s` | `1.90x` |
| `Silver` | Silver Net | Sunken Reach Raft | `11,000,000` | Super Rare | `30` | `78` | `22s` | `1.25s` | `0.85s` | `2.20x` |

- `ReplicatedStorage/Shared/NetConfig` serves as the single source of truth for net pricing, `ShopZoneId` / `ShopZoneLabel`, stats, and special perks across all **7 main ladder nets** (`Twine` → `Silver`) and **8 active side nets** (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`).
- Future prestige net tiers (`Coral`, `Pearl`, `Starweave`, `Ancient`, `GhostNet`) are documented in [[Upgrades]] and [[Rarity_Tiers]].

---

## 2b. Special Side Nets (8 Active)
Side nets (`IsSpecial = true`) are situational alternatives outside the main ladder. Each dynamically inherits the player's **highest owned main-ladder `RarityCapRank`** (`Twine`..`Silver`) so switching to a niche net never gates you out of rare catches.

| NetId | Display Name | Shop Zone | Price (Coins) | Capacity | Reach | Interval | Haul | Luck | Niche Perk |
|---|---|---|---|---|---|---|---|---|---|
| `LanternNet` | Lantern Net | Lantern Harbor | `190,000` | `10` | `46` | `1.75s` | `1.15s` | `1.32x` | `+3.0x` `Lantern` mutation odds & `+0.25x` luck during Night/Dusk |
| `NightNet` | Night Net | Deep Reef Raft | `475,000` | `13` | `50` | `1.65s` | `1.10s` | `1.42x` | `-20%` bite interval & `+0.20x` luck at Night/Dusk + `+2.8x` `Star`/`Shadow` odds |
| `TideNet` | Tide Net | Lantern Harbor | `700,000` | `14` | `54` | `1.60s` | `1.05s` | `1.45x` | `+0.25x` luck at High Tide / `-18%` interval & `+2.2x` `Moss` at Low Tide + `+2.5x` `Coral`/`Bubble` |
| `BubbleNet` | Bubble Net | Driftshore Raft | `900,000` | `15` | `54` | `1.52s` | `0.98s` | `1.50x` | `+4.0x` `Bubble` & `+2.2x` `Coral` odds, `+25%` overall mutation roll chance & `-12%` bite interval in Clear/Breezy/Day |
| `MagnetNet` | Magnet Net | Driftshore Raft | `1,600,000` | `18` *(+2)* | `58` | `1.50s` | `1.00s` | `1.55x` | `+2` haul capacity, full-speed open-water soaking & `+2.0x` `Storm` odds |
| `StormNet` | Storm Net | Bluewide Raft | `2,400,000` | `20` | `62` | `1.45s` | `0.96s` | `1.68x` | `+4.0x` `Storm` odds; `-22%` bite interval, `+0.30x` luck & full-speed open water in `Squall` (`-12%` / `+0.14x` in `LightRain`) |
| `ChainNet` | Chain Net | Deep Reef Raft | `3,100,000` | `21` | `60` | `1.46s` | `0.96s` | `1.72x` | `28%` chance per soak catch (with spare capacity) to chain-pull `+1` bonus catch, `+2.2x` `Shadow`/`Frost` & `+0.15x` Hotspot/Deep luck |
| `GoldenNet` | Golden Net | Sunken Reach Raft | `4,250,000` | `22` | `64` | `1.40s` | `0.95s` | `1.85x` | `+0.20x` bonus luck & `+3.5x` `Gold` / `+4.0x` `Rainbow` mutation odds |

---

## 2c. Per-Net Enchant Slots (1–3)
- Owned nets can unlock `1`–`3` passive **Enchant Slots** (see [[Upgrades]]): `1` slot for `Twine`/`Rope`, `2` slots for `Reed`/`Bamboo`/Special Side Nets, and `3` slots for `Iron`/`Steel`/`Silver`.
- Enchant slots are unlocked and rolled from the **`Upgrades` tab** of the Fish Market / Harbor Gear Stall (`<= 16` studs). Each net tracks its own unlocked slots and rolled perks (`EnchantsConfig`).

---

## 3. Ownership Tracking & Equip Flow
- **Profile State (`PlayerInventoryService`):** Tracks `ownedNets: { [string]: boolean }` (default `{ Twine = true }`) and `equippedNetId: string` (default `"Twine"`) alongside `coins`, `fish`, and `showcase`.
- **Auto-Equip on Purchase:** Buying a net immediately sets `equippedNetId = netId` and updates `player:SetAttribute("EquippedNet", netId)`.
- **Reactive Downstream Sync:** Updating `EquippedNet` triggers `NetCastingService`'s attribute listener to cancel any active cast/soak/haul session cleanly back to `Idle`, while `NetHudController` (net badge name, color, capacity) and `NetAimPreview` (reach & ring diameter) update automatically.

---

## 4. Shop Access, Zone Gating & Floating Supply Rafts
- **Zone-Gated Net Purchasing (`ShopZoneId`):** Each net in `NetConfig` defines `ShopZoneId` and `ShopZoneLabel` and can only be purchased at a `"NetShopAnchor"` matching its zone (`SellingNpcPad` = `SunnyIsland`, `HarborGearStallPad` = `LanternHarbor`, plus 4 greybox Floating Supply Rafts under `Workspace.OuterWaters`).
- **4 Greybox Outer-Zone Floating Supply Rafts (`MaxBuyDistance = 36` studs):** Anchored at water level (`Y = 0`, off the autopilot/casting centerline) with boat-friendly `NetShopPrompt` (`MaxActivationDistance = 30`):
  - `DriftshoreSupplyRaft` (`ShopZoneId = "Driftshore"`) — `Iron`, `BubbleNet`, `MagnetNet`
  - `BluewideSupplyRaft` (`ShopZoneId = "Bluewide"`) — `Steel`, `StormNet`
  - `DeepReefSupplyRaft` (`ShopZoneId = "DeepReef"`) — `NightNet`, `ChainNet`
  - `SunkenReachSupplyRaft` (`ShopZoneId = "SunkenReach"`) — `Silver`, `GoldenNet`
- **Fish Market & Harbor Gear Stall (`Sell` | `Nets` | `Upgrades`):** Players sell catches, buy zone-stocked nets, and manage per-net stat upgrades, Enchant Slots (`1`–`3`), Showcase Pools, and Coin-purchased Bait & Chum from the island stalls (`MaxBuyDistance = 16` studs). Outer-zone Supply Rafts open `MarketModal` directly to the single-tab `Nets` view (`hideSellTab = true`, `hideUpgradesTab = true`, `36`-stud auto-close radius).
- **Owned-Net Quick Switcher:** Clicking the bottom **`NetBadge`** HUD pill opens the owned-net drawer so players can swap between already-owned nets anywhere on the map (`Buy` remains gated to the net's `ShopZoneId` anchor).
- **Per-Net Shop State:** When opened at a zone shop, nets stocked at `activeShopZoneId` sort cleanly to the top with `Buy • <Price> C`; unowned nets from other zones remain visible with a disabled location badge (`Sold at <ShopZoneLabel>`).

---

## 5. Server-Authoritative Validation Rules
- **`BuyNet` (`Client → Server`):**
  - Validates `0.3s` per-player debounce, alive player, valid `NetConfig` entry (`INVALID_NET`), and proximity within an anchor's `MaxBuyDistance` (`16` studs for island stalls, `36` studs for outer-zone Supply Rafts) to a `"NetShopAnchor"` matching `netSpec.ShopZoneId` (`WRONG_SHOP_ZONE` if at another zone's net shop; `TOO_FAR` if not near any net shop).
  - Validates `not ownedNets[netId]` (`ALREADY_OWNED`) and `profile.coins >= netSpec.Price` (`INSUFFICIENT_COINS`).
  - Deducts `netSpec.Price`, mirrors to `leaderstats.Coins`, unlocks and equips `netId`, updates `EquippedNet`, and fires `EconomyStateChanged` + `NetShopResult`.
- **`EquipNet` (`Client → Server`):**
  - Validates `0.3s` per-player debounce, alive player, valid `NetConfig` entry (`INVALID_NET`), and `ownedNets[netId] == true` (`NOT_OWNED`). Allowed anywhere on the map.
  - Updates `equippedNetId` and `EquippedNet`, then fires `EconomyStateChanged` + `NetShopResult`.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Rarity_Tiers.md -->

---
title: Rarity Tiers
status: active
area: systems
updated: 2026-12-03
---

# Rarity Tiers

37 tiers are planned across the full seasonal roadmap. **7 tiers (`65` species) are active at launch**, while tiers 13–37 remain reserved for updates so each new tier arrives alongside new zones, nets, and species. See [[Fish_Roster]], [[Net Progression and Shop]], [[Fish Spawner System]], and [[Economy and Showcase System]].

Numbering follows the full 37-tier design list (slots 3–7 intentionally unused between `Uncommon` and `Unusual`).

## Active at Launch (`FishConfig`)
| Design # | Canonical Tier ID | Mean Base Value (C) | Base `1 in X` Odds | Net Ladder Cap | Launch Species |
|---|---|---|---|---|---|
| 1 | `Common` *(C)* | `500` | `1 in 2` | Twine (`Rank 1`) | `10` |
| 2 | `Uncommon` *(UC)* | `1,250` | `1 in 5` | Rope (`Rank 2`) | `10` |
| 8 | `Unusual` | `3,000` | `1 in 15` | Reed (`Rank 3`) | `9` |
| 9 | `Fine` | `7,500` | `1 in 40` | Bamboo (`Rank 4`) | `9` |
| 10 | `Rare` *(R)* | `20,000` | `1 in 120` | Iron (`Rank 5`) | `9` |
| 11 | `DoubleRare` *(RR)* | `50,000` | `1 in 400` | Steel (`Rank 6`) | `9` |
| 12 | `SuperRare` *(SR)* | `120,000` | `1 in 1,500` | Silver (`Rank 7`) | `9` |

Value scales roughly **2.5x per active tier** (`Common` mean `500 C` up to `SuperRare` mean `120,000 C`). See [[Fish_Roster]] for **5 Fish Size tiers (`Small`–`Colossal`)** and combined `rarity × mutation × size` `1 in X` catch odds.

## Reserved for Updates
| #   | Tier                            |
| --- | ------------------------------- |
| 13  | Ultra Rare (UR)                 |
| 14  | Heroic                          |
| 15  | Masterwork                      |
| 16  | Fabled                          |
| 17  | Epic                            |
| 18  | Exotic                          |
| 19  | Secret Rare (SEC)               |
| 20  | Ancient                         |
| 21  | Relic / Artifact                |
| 22  | Heirloom                        |
| 23  | Legendary (LR)                  |
| 24  | Mythic / Mythical               |
| 25  | Ascended                        |
| 26  | Exalted                         |
| 27  | Divine / Godly (GR)             |
| 28  | Sacred / Seraphic               |
| 29  | Celestial                       |
| 30  | Astral                          |
| 31  | Ethereal                        |
| 32  | Cosmic / Galactic               |
| 33  | Immortal / Eternal              |
| 34  | Transcendent                    |
| 35  | Omega / Supreme                 |
| 36  | Abyssal / Void / Oblivion       |
| 37  | Glitch / Paradox / Unobtainable |

## Rules
- Each main-ladder net has a **`RarityCapRank` (`1`–`7`)**: the highest tier it can catch (`Special` side nets inherit the player's highest owned main-ladder rank). Higher nets and unified **Luck** scale weight odds upward (`effectiveLuck ^ ((RarityRank - 1) * 0.45)`) while still catching lower tiers.
- Early starter coves (`SunnyIsland`, `LanternHarbor`) produce `Common` and `Uncommon` species only.
- New tiers ship together with new realms, nets, and species (`Seasons 2–6` in [[Story_Bible]]).
- Reserved future net tiers (`Coral`, `Pearl`, `Starweave`, `Ancient`) map onto later rarity bands.
- **Fair Drops & No Paid RNG:** Server-tracked Fair-Odds Pity (`PlayerProfile_v1.pity` in [[Fish Spawner System]]) protects dry streaks, and neither rarity tiers nor Paid Random Items are sold for Robux ([[Monetization]]).

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Story System.md -->

---
title: Story System
status: active
area: systems
updated: 2026-12-13
---

# Story System — Season 1 (*Nori's List*, Eps 1–24)

Server-authoritative narrative episode progression, optional non-blocking dialogue playback, and replay Journal integrated inside [[Fish Book]] (*Nori's List*).

See [[Story_Bible]], [[Lore_and_Concept]], [[Season 1 Mechanics Plan]], [[RemoteEvent Contracts]], and [[DataStore Persistence]].

---

## 1. Architecture & Code Modules
- **`ReplicatedStorage/Shared/StoryEpisodesConfig.luau`** — Read-only (`table.freeze`) config holding Season 1 Chapters 1–7 and Episodes `S1_E01`–`S1_E24`, trigger definitions, unlock hint summaries, spoken dialogue lines (canonical cast names, 18–19 close platonic friendship tone), and `VO_S1_E##_##` string placeholders (audio playback deferred).
- **`ServerScriptService/Story/StoryService.luau`** — Server-authoritative trigger evaluator, chronological catch-up sweep engine, and remote handler (`RequestStorySync`, `CompleteStoryEpisode`, `ReplayStoryEpisode` → `StoryStateChanged`). Also exposes `NotifyHaulCompleted(...)` and `NotifyWorldEvent(playerOrAll, hookId)` (wired to `WorldEventService`'s `GlowtideSurge` hooks).
- **`ServerScriptService/Economy/PlayerInventoryService.luau`** — Kept thin: persists `PlayerProfile_v1.story` (`unlockedIds`, `completedIds`), provides minimal read/write accessors, and emits lightweight lifecycle notifications via `SetStoryEventSink`.
- **`StarterPlayerScripts/Story/StoryUiController.luau` & `StoryClient.client.luau`** — Renders `StoryHUD` (`StoryUnlockBanner` + `StoryDialogueModal`) and publishes live story state to `FishBookUiController`.
- **`StarterPlayerScripts/Economy/FishBookUiController.luau`** — Hosts the **`Fish List | Journal (X/24)`** tab switcher inside `FishBookModal` and lights `FishBookPill`'s gold `NotifyDot` whenever rewards OR unwatched episodes (`#pendingIds > 0`) are available.

---

## 2. Unlock, Catch-Up Sweep & Completion Rules
- **Non-blocking Unlock Flow:** Unlocking an episode pops a bottom-center `StoryUnlockBanner` with **Watch** and **Later**.
  - **Watch** opens `StoryDialogueModal` (`440 × 176`, click text / **Next** / `Return` to advance, **Skip** to finish). All banner/modal controls set `Active = true` so clicks never leak to cast nets or Challenge taps; `Escape` and `Space` are intentionally unbound.
  - **Later** dismisses the banner while leaving the episode in `pendingIds` (keeping `FishBookPill`'s gold `NotifyDot` and the `Journal` tab's unwatched badge lit).
- **Catch-Up & Rare-Fish Safety (`S1_E01`–`S1_E23`):** Prerequisites require the previous episode to be **unlocked** rather than watched, and `StoryService` sweeps persistent profile state (`fishBook.entries`, `ownedNets`, `ownedBoats`, `showcase`, `license.level`, `records.totalHauls`) on profile load, milestone updates, live hauls, and episode completions. Clicking **Later** never stalls future unlocks or forces players to re-catch a rare species.
  - *Exception — `S1_E21` (Welcome Back):* Does not auto-trigger from an old Chapter 1 Sardine; unlocks when returning for a haul in `SunnyIsland` or `LanternHarbor` after `S1_E20`, or upon reaching 45 Fish Book species.
- **Season 1 Finale Gate (`S1_E24` — *Torn Net*):** Strictly gated on completing (`completedIds`) Episode 23 (`S1_E23` — *The Glowtide*) so the final cliffhanger always follows Nori's Glowtide celebration.

---

## 3. Season 1 Episode Trigger Map (Eps 1–24)

| Chapter | Ep | Title | Target Zone / Hook | Trigger Condition |
|---|---|---|---|---|
| 1. Sunny Island | `S1_E01` | Driftwood | `SunnyIsland` | Catch `Perch` or complete 1st haul |
| 1. Sunny Island | `S1_E02` | The List | `SunnyIsland` | Catch `Sunfish` or place a Showcase fish |
| 1. Sunny Island | `S1_E03` | Not Past the Pier | `SunnyIsland` | Catch `Bass` or buy `Rope` Net |
| 2. Lantern Harbor | `S1_E04` | The Boat | `LanternHarbor` | Catch `Mackerel`, own any boat, or haul in `LanternHarbor` |
| 2. Lantern Harbor | `S1_E05` | Harbor Lights | `LanternHarbor` | Catch `LanternFish` or Dusk/Night haul in `LanternHarbor` |
| 3. Willowbend River | `S1_E06` | Slow Water | `Driftshore` *(M6 sub-zone)* | Catch `Whitefish` or License Lv. 6+ |
| 3. Willowbend River | `S1_E07` | Rain Day | `Driftshore` *(M6 sub-zone)* | Catch `Crappie` or `LightRain`/`Squall` haul in `Driftshore` |
| 4. Driftshore | `S1_E08` | Open Water | `Driftshore` | Catch `Sole` or haul in `Driftshore` |
| 4. Driftshore | `S1_E09` | The One That Got Away | `Driftshore` | Catch `Pike` or Challenge haul in `Driftshore` |
| 5. Coral & Kelpwood | `S1_E10` | Color | `Driftshore` *(M6 sub-zone)* | Catch `Clownfish` |
| 5. Coral & Kelpwood | `S1_E11` | Nori's Corner | `Driftshore` *(M6 sub-zone)* | Catch `Angelfish` or discover 20 Fish Book species |
| 5. Coral & Kelpwood | `S1_E12` | Lost in Green | `Driftshore` *(M6 sub-zone)* | Catch `KelpEel` |
| 6. Bluewide & Straits | `S1_E13` | The Big Blue | `Bluewide` | Catch `Tuna` |
| 6. Bluewide & Straits | `S1_E14` | Moonlit | `Bluewide` *(M6 sub-zone)* | Catch `MoonCarp` or Night haul in `Bluewide` (License Lv. 15+) |
| 6. Bluewide & Straits | `S1_E15` | Cold Shoulder | `Bluewide` *(M6 sub-zone)* | Catch `ArcticChar` |
| 6. Bluewide & Straits | `S1_E16` | Thaw | `Bluewide` *(M6 sub-zone)* | Catch `Sturgeon` |
| 7. Deep Reef & Glowtide | `S1_E17` | Braving the Storm | `DeepReef` *(M6 sub-zone)* | Catch `Marlin` or `Squall` haul in `DeepReef` |
| 7. Deep Reef & Glowtide | `S1_E18` | Captain Nori | `DeepReef` *(M6 sub-zone)* | Catch `StormEel` |
| 7. Deep Reef & Glowtide | `S1_E19` | The Old Cove | `DeepReef` *(M6 sub-zone)* | Catch `PearlShark` |
| 7. Deep Reef & Glowtide | `S1_E20` | Sable's Night | `DeepReef` *(M6 sub-zone)* | Catch `GiantGrouper` or Night haul in `DeepReef` |
| 7. Deep Reef & Glowtide | `S1_E21` | Welcome Back | `LanternHarbor` | Return haul in `SunnyIsland`/`LanternHarbor`, or 45 Fish Book species |
| 7. Deep Reef & Glowtide | `S1_E22` | The Hum | `SunkenReach` *(M4 Glowtide)* | Catch `MolaMola`, Night haul in `SunkenReach`, or `GlowtideStart` |
| 7. Deep Reef & Glowtide | `S1_E23` | The Glowtide | `SunkenReach` *(M4 Glowtide)* | Catch `Coelacanth` or `GlowtideClimax` |
| 7. Deep Reef & Glowtide | `S1_E24` | Torn Net | `SunkenReach` *(M4 Glowtide)* | Complete `S1_E23` (`The Glowtide`) or `GlowtideAftermath` |

---

## 4. Studio Debug Chat Commands
When `RunService:IsStudio()` is true:
- `/story unlock <1..24|all>` — Unlocks up to Episode `n` (or all 24) and surfaces the unlock banner.
- `/story play <1..24>` — Ensures Episode `n` is unlocked and immediately plays it in `StoryDialogueModal`.
- `/story reset` — Clears saved Story progress (`unlockedIds` & `completedIds`).

## 5. Playtest UI Finding (2026-12-13)
- During the fresh-profile progression run, `StoryDialogueModal` for Chapter 1 Episode 1 covered the Fish Market `Sell All` action, and `StoryUnlockBanner` instances for Episodes 4 and 6 overlapped `BoatDockModal` Fast Travel and lower MarketModal cards. This was observed on desktop Studio and is a UI layering issue; no fix was applied during the progression test. Track and verify it separately from the Device Simulator mobile overlap findings. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]] and [[Sprint Board]].

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Tides, Day-Night, and Weather.md -->

---
title: Tides, Day-Night, and Weather
status: active
area: systems
updated: 2026-12-14
---

# Tides, Day-Night, and Weather

## 1. Overview & Atmosphere Goals
A server-authoritative world rhythm drives lighting, calm tides, and weather modifiers across **Sunny Island**, **Lantern Harbor**, and all **4 outer sea zones** (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`)—staying gentle and cozy near shore while delivering dramatic `Squall` storms in deep outer waters and composing cleanly with [[World Events]].

See [[Concept_Summary]], [[Roadmap]], [[Fish Spawner System]], [[World Events]], [[Sunny Island]], [[Lantern Harbor]], and [[RemoteEvent Contracts]].

---

## 2. Day/Night Cycle (`DAY_LENGTH_SECONDS = 900`)
- **Server Clock Anchor (Zero 60Hz Replication):** The server tracks a canonical clock anchor (`clockTime` at `serverTime`) and broadcasts `WorldStateChanged` on player join, phase changes, or debug overrides. Clients advance and interpolate `Lighting.ClockTime`, `Lighting.Brightness`, `Ambient`, `OutdoorAmbient`, and `Lighting.Atmosphere` smoothly each frame using `workspace:GetServerTimeNow()`.
- **4 Lighting Phases (15 Real-World Minutes per Full Day):**
  | Phase | `ClockTime` Window | Atmosphere & Feel |
  |---|---|---|
  | `Dawn` | `05:30 – 07:30` | Warm peach/gold horizon, rising morning mist |
  | `Day` | `07:30 – 17:30` | Bright clear coastal sun (`Brightness = 3.0`) |
  | `Dusk` | `17:30 – 19:30` | Amber sunset glow, lanterns warm up |
  | `Night` | `19:30 – 05:30` | Cozy moonlit blue sky (`Brightness = 1.15`, readable water & shadows) |
- **Lantern & Lighthouse Glow:** Clients smoothly scale existing `SunnyIsland` and `LanternHarbor` dock, `LanternArch`, stall, and `HarborLighthouse` `PointLight`s from `0.25x` daytime standby → `0.85x` at `Dawn`/`Dusk` → `1.35x` at `Night` (with `HarborLighthouse.BeaconCore.PointLight` pulsing gently around `1.5x` at night).

---

## 3. Tides (`Low`, `Mid`, `High` — `TIDE_CYCLE_SECONDS = 450`)
- **Gentle 7.5-Minute Cycle:** Cycles smoothly through `Low → Mid → High → Mid` (2 tide cycles per in-game day).
- **Buoyancy & Dock Safety Rule:** The authoritative water raycast and boat buoyancy plane **remains fixed at `Y = 0`** (`BoatConfig.WATER_SURFACE_Y = 0`) so boats, `BoatSpawnMarker`s, docks, and `FishSpawnerService` probes never clip or desync. Tides express visually via subtle client water tint/transparency shifts and gentle shoreline shimmer/foam cues.
- **Subtle Fishing Modifiers:**
  - `Low`: `+10%` `Moss` mutation weight (exposed tidepool/kelp edge feel)
  - `Mid`: Neutral baseline (`+0%`)
  - `High`: `+0.08x` catch luck nudge (respects equipped net rarity caps)

---

## 4. Weather (`Clear`, `Breezy`, `LightRain`, `Misty`, `Squall`)
The server rolls a weighted weather state (`Clear 40%`, `Breezy 23%`, `LightRain 16%`, `Misty 11%`, `Squall 10%`) automatically (`240–420s` normal duration; `180–270s` for `Squall`):

| Weather | Roll Weight | Client Visuals | Server Fishing Modifiers |
|---|---|---|---|
| `Clear` | `40%` | Crisp sky & standard `Atmosphere` (`Density = 0.30`) | Neutral baseline |
| `Breezy` | `23%` | Subtle drifting wind-leaf/sea-spray particle wisps | `+0.04x` catch luck |
| `LightRain` | `16%` | Soft camera-tracked client rain `ParticleEmitter`, overcast `Atmosphere` | `+0.06x` catch luck, `+50%` `Bubble` mutation weight |
| `Misty` | `11%` | Warm hazy `Atmosphere` (`Density = 0.44`, `Haze = 2.0`), soft ambient glow | `+0.05x` catch luck, `+35%` `Gold` mutation weight |
| `Squall` | `10%` | Sheltered cozy rain (`Rate = 110`, warm lanterns `1.25x`) in Sunny/Harbor (`Z >= -560`); heavy slanted storm rain (`Rate = 280`), dark haze (`BrightnessMult = 0.56`), periodic lightning (`7–14s`), outer-sea Gerstner swells (`Amp = 2.20`), & 4-point boat wave coupling (`±5.0°` pitch / `±7.5°` roll, attenuated heave, `0` drift/heave while stopped/autopilot settling) in outer waters (`Z <= -650`) | `+0.14x` catch luck, `+250%` `Storm` mutation weight (`3.50x`), `+35%` `Bubble` weight (`1.35x`) |

---

## 4b. Hybrid Ocean Wave System (`OceanWaveMath` + `OceanWaveVisualController`)

A deterministic, client-rendered **Hybrid Ocean Wave** architecture keeps sheltered island coves calm at `Y = 0` while driving weather- and surge-reactive `EditableMesh` Gerstner waves and 4-point boat hull sampling in outer seas—with **zero server-to-client wave replication**, zero changes to `PlayerProfile_v1` or `ReplicatedStorage/Remotes/World`, and `BoatConfig.WATER_SURFACE_Y = 0` preserved for gameplay authority.

### Fixed-Frequency 4-Wave Gerstner Spectrum (`g = 32.0`)
Wavelengths (`L`) and angular frequencies (`omega = sqrt(g * 2π / L)`) are permanently locked across all weather/event states (zero phase snapping/rewinding), with `tMod = workspace:GetServerTimeNow() % wave.Period` preventing long-uptime float drift. Per-wave steepness is clamped `q <= 0.85` and total steepness `sum(k * A * q) <= 0.90` so crests never self-intersect. Analytical normals use right-handed `normalize(Binormal × Tangent)` (`+Y` up).

| Wave | Role | `L` (studs) | `Dir (X, Z)` | `Weight` | `SteepRatio` | `Period` |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Primary Swell | `120.0` | `(0.866, 0.500)` | `0.48` | `0.30` | `4.854s` |
| 2 | Cross Swell | `72.0` | `(0.422, 0.906)` | `0.28` | `0.25` | `3.760s` |
| 3 | Wind Chop 1 | `38.0` | `(-0.500, 0.866)` | `0.16` | `0.20` | `2.732s` |
| 4 | Wind Chop 2 | `20.0` | `(0.940, -0.342)` | `0.08` | `0.15` | `1.982s` |

### Weather & M4 Ocean Surge Wave Profiles (`~3.5s` Smooth Transition)
When an M4 Ocean Surge (`[[World Events]]`) is in `Warning` (`35%` blend) or `Active` (`100%` blend), `OceanWaveMath.ResolveTargetProfile` uses a **non-downgrading envelope** (`math.max(weather, surge)` for Amplitude, Steepness, and UV Scroll Speed) so surges never calm down a rougher weather state while still blending their bioluminescent `EmissiveStrength` and `EmissiveTint` (`MoteColorStart`), returning `EmissiveStrength` cleanly to `0` on `Idle`.

| Source | ID | `Amplitude` (studs) | `Steepness` | `UvScrollSpeed` | `EmissiveStrength` (Warn / Active) |
| --- | --- | --- | --- | --- | --- |
| Weather | `Misty` | `0.18` | `0.15` | `0.03` | `0 / 0` |
| Weather | `Clear` | `0.25` | `0.20` | `0.05` | `0 / 0` |
| Weather | `Breezy` | `0.55` | `0.42` | `0.11` | `0 / 0` |
| Weather | `LightRain` | `0.75` | `0.52` | `0.15` | `0 / 0` |
| Weather | `Squall` | `2.20` | `0.85` | `0.28` | `0 / 0` |
| M4 Surge | `GlowtideSurge` | `0.90` | `0.55` | `0.14` | `0.35 / 1.00` |
| M4 Surge | `NightDrift` | `0.65` | `0.46` | `0.12` | `0.20 / 0.55` |
| M4 Surge | `DeepFrenzy` | `1.25` | `0.65` | `0.18` | `0.25 / 0.70` |
| M4 Surge | `StormSurge` | `3.00` | `0.92` | `0.36` | `0.25 / 0.65` |

### Spatial Smoothstep Attenuation & Circular Shelters
- **Outer Ramp (`GetSmoothOuterFactor`):** C1 cubic smoothstep ($3t^2 - 2t^3$) from `Z >= -560` (`0`) to `Z <= -650` (`1`), yielding `baseScale = 0.08 + 0.92 * smoothOuter`.
- **Circular Shelters (Frozen Data — `StreamingEnabled`-Safe):**
  - **`SunnyIsland`:** Center `(0, -25)`, `InnerRadius = 120`, `OuterRadius = 190`.
  - **`LanternHarbor`:** Center `(0, -495)`, `InnerRadius = 105`, `OuterRadius = 160`.
  - Inside `InnerRadius` (`shelterFactor = 1`), `spatialScale` drops to **`0.04`** and the visual `EditableMesh` applies a smooth **`-0.35 * shelterFactor`** depression so even peak `StormSurge` crests (`+0.12`) stay cleanly at `Y <= -0.23` under `SunnyCoveWater` and `LanternHarborWater` (`topY = 0`), preventing cove poke-through and Z-fighting.
- **Outer Backdrop Clearance:** `Workspace.SunnyIsland.TerrainBlockout.Water` (`topY = -0.2`, `CanQuery = true`) stays intact as the invisible off-shore raycast plane while `OceanDeepBackdrop` (`topY = -3.50`, `botY = -4.00`, visual-only `CanQuery = false`) clears `StormSurge` troughs (`-2.87`) above `SeaFloor` (`topY = -4.0`). Outer `"Water"`-tagged slabs (`DriftshoreWater`–`SunkenReachWater`) are suppressed locally to `Transparency = 1` while the `EditableMesh` is active and restored automatically on Low/Fallback.

### Mobile 3-Tier LOD, Fallback & 4-Point Boat Coupling
- **LOD Selection (`TouchEnabled` + Rolling 2s `dt` Frame-Time Monitor):**
  - **High:** `40×40` `EditableMesh` (`1,600` verts / `3,042` tris) @ `60 Hz`, `280`-stud half-extent + camera-snapped visual-only horizon skirt.
  - **Medium:** `24×24` `EditableMesh` (`576` verts / `1,058` tris) @ `30 Hz` (alternate frames), `180`-stud half-extent + horizon skirt (default starting tier on touch devices).
  - **Low / Fallback** (or `CreateEditableMesh() == nil`): Static flat visual plane at `Y = -0.20` with dual-scrolling `Texture` offsets (`OffsetStudsU/V`), locally restoring `TerrainBlockout.Water` (`Transparency = 0.20`) and outer `"Water"` slabs for seamless continuity.
- **4-Point Boat Wave Coupling (`BoatDriveController` on `RunService.PreSimulation`):** Samples `Bow`, `Stern`, `Starboard`, and `Port` hull probes via `OceanWaveMath.SampleHeight`, applying boat-tier (`0.36x–1.00x`) and `EngineUpgradeLevel` (`max(0.55, 1 - 0.05 * lv)`) scaled pitch (`±5.0°`) / roll (`±7.5°`) to `AntiFlipStabilizer.CFrame` (`PrimaryAxisOnly` free yaw preserved) and attenuated average heave to `WaterBuoyancy` (`AlignPosition`) in outer waters (`outerWaveFactor > 0.1`), smoothly damping back to exact `BoatConfig.WATER_SURFACE_Y + FloatHeight` near docks, when `targetSpeed <= 8`, or during Set-Course autopilot slowdown.
- **Live-Publishing Requirements (`EditableMesh` & PBR):**
  - Requires a **13+ ID-verified creator account** and **`Studio > Game Settings > Security > Allow Mesh / Image APIs`** enabled for live servers (otherwise clients cleanly degrade to Low/Fallback with zero errors).
  - `Lighting.LightingStyle = Enum.LightingStyle.Realistic` (`PrioritizeLightingQuality = true`, `EnvironmentDiffuseScale = 1`, `EnvironmentSpecularScale = 1`).
  - Owned PBR maps (`ColorMap`, `NormalMap`, `RoughnessMap`, grayscale `EmissiveMask`) are created strictly via `AssetService:CreateSurfaceAppearanceAsync(...)` (never writing restricted texture properties directly on `Instance.new("SurfaceAppearance")` at runtime).

### Studio Debug Commands (`RunService:IsStudio()`)
- `/time dawn|day|dusk|night` — Jump server clock anchor to the selected phase.
- `/weather clear|breezy|rain|misty|squall|storm` — Force server weather state.
- `/tide low|mid|high` — Force server tide phase.

---

## 5. Minimal HUD Indicator (`WorldStatusHUD`)
- **Top-Left Frosted Pill (`WorldStatusPill`):** Positioned at `UDim2.fromOffset(232, 16)` (`216 × 36`, cleanly `10px` to the right of `LicensePill` with zero overlap against `LicensePopover` or the top-right pills).
- Displays a time-phase colored indicator dot and compact summary text: `"Day • Clear • High Tide"`.
- Clicking `WorldStatusPill` toggles a compact `WorldStatusPopover` (`232, 58`) showing current Time, Weather, Tide, and active fishing modifiers (closes on click or `Esc`).

---

## 6. Implementation Summary
1. `ReplicatedStorage/Shared/WorldEnvironmentConfig` & `OceanWaveMath`: Frozen config for `DAY_LENGTH_SECONDS`, `TIDE_CYCLE_SECONDS`, time phases, lighting presets, tide/weather modifiers, `World` remote names, plus the deterministic 4-wave Gerstner spectrum, weather/surge wave profiles, and circular shelter attenuation.
2. `ServerScriptService/World/WorldEnvironmentService` + `NetCastingServer`: Server world clock/tide/weather loop, `RequestWorldState` (`2.0s` debounce), `WorldStateChanged` broadcasts, Studio debug commands (`/time`, `/weather`, `/tide`), and modifier getters.
3. `ServerScriptService/NetCasting/FishSpawnerService` + `NetCastingService`: Apply active Tide + Weather luck & mutation weight nudges cleanly during catch rolls.
4. `StarterPlayerScripts/World/WorldEnvironmentController`, `OceanWaveVisualController`, `WorldStatusUiController`, and `WorldClient.client` + `Boats/BoatDriveController`: Smooth 60fps `Lighting`/lantern/lighthouse interpolation, camera-snapped `EditableMesh` ocean waves with 3-tier mobile LOD & Low/Fallback continuity, underwater camera tint/blur, distance-culled rain ripples, 4-point boat wave coupling (`PreSimulation`), and `WorldStatusHUD` pill + popover.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Uncommon Fish Production Spec.md -->

---
title: Uncommon Fish Production Spec
status: active
area: systems
updated: 2026-12-10
---

# Uncommon Fish Production Spec (10-Species Batch 2)

End-to-end production specification for all **10 Uncommon fish species** (`RarityRank = 2`) covering game systems, economy & Showcase math, biomechanical swimming kinematics, stylized 3D archetypes & 5-role palettes, and shared 4-bone rig/animation wiring.

See [[Fish_Roster]], [[Rarity_Tiers]], [[Fish Spawner System]], [[Economy and Showcase System]], [[Common Fish Blender Batch Spec]], [[Fish Animation and Locomotion Reference]], and [[Cute Stylized Fantasy Fish Design Reference]].

> [!IMPORTANT]
> **Binary Asset Boundary & Lore Guardrails:** All `.blend`, `.fbx`, `.png`, and manifest files live strictly outside Obsidian under `assets/blender/uncommon_fish/`—never inside `myrobloxgame/`. Keep all canonical `FishConfig` IDs, `ZoneId`s, `PlayerProfile_v1`, and `RemoteEvent` contracts unchanged (canonical setting is the **Drift Isles** / *Nori's List*, never retired pitch lore).

---

## 1. Roster Identity, Zones, Nets & Progression Hooks

### Canonical Uncommon Roster (`FishConfig.Order` Indices `11–20`)
All values verified directly against `src/ReplicatedStorage/Shared/FishConfig.luau`:

| Order | Id | Display Name | Zones | `SizeClass` | Base Value (C) | Weight (kg) | `SpawnWeight` | Flavor |
| :---: | :--- | :--- | :--- | :---: | ---: | :---: | :---: | :--- |
| 11 | `Mullet` | Mullet | `SunnyIsland`, `LanternHarbor` | `M` | `1,100` | `1.0–2.6` | `9` | Known for joyful leaps across calm cove water at golden hour. |
| 12 | `Butterfish` | Butterfish | `SunnyIsland`, `LanternHarbor` | `M` | `1,150` | `0.8–2.2` | `9` | Smooth, gleaming scales that catch the soft glow of dock lanterns. |
| 13 | `Bass` | Bass | `SunnyIsland` | `M` | `1,200` | `1.4–3.8` | `8` | A proud cove hunter that lurks in the deeper shadows past the pier. |
| 14 | `Trout` | Trout | `SunnyIsland` | `M` | `1,250` | `1.3–3.5` | `8` | Sleek and speckled, preferring the clearest currents off Sunny Island. |
| 15 | `Catfish` | Catfish | `SunnyIsland` | `L` | `1,350` | `2.2–5.6` | `6` | Whiskered and mellow, resting peacefully along the sandy floor. |
| 16 | `SunCarp` | Sun Carp | `SunnyIsland` | `L` | `1,400` | `1.8–4.6` | `6` | Its scales shine brighter on sunny days. |
| 17 | `Mackerel` | Mackerel | `LanternHarbor` | `M` | `1,200` | `1.4–3.8` | `8` | Fast blue-green stripes built for cruising the breezy harbor channel. |
| 18 | `Garfish` | Garfish | `LanternHarbor` | `M` | `1,250` | `1.2–3.4` | `8` | Long and needle-quick, gliding just beneath the harbor ripples. |
| 19 | `Snapper` | Snapper | `LanternHarbor` | `L` | `1,300` | `2.0–5.0` | `7` | A rosy-finned harbor prize loved by quay cooks and collectors alike. |
| 20 | `LanternFish` | Lantern Fish | `LanternHarbor` | `M` | `1,300` | `1.5–4.0` | `6` | Follows the harbor lights home at night. |

- **`FishConfig.LegacyIdMigrations` (Uncommon mappings preserved for `PlayerProfile_v1` compatibility):**
  - `LanternBream -> LanternFish`
  - `AmberFlounder -> SunCarp`
  - `TidepoolSnapper -> Snapper`
  - `CoralMackerel -> Mackerel`

### Starter Zone Pool, Net Gate & Progression Integration
- **Starter-Zone Exclusivity:** `SunnyIsland` (`SunnyCoveWater`) and `LanternHarbor` (`LanternHarborWater`) remain strictly `Common` (`Rank 1`) and `Uncommon` (`Rank 2`); `Unusual+` (`Rank >= 3`) species are excluded from starter waters.
- **Net Gate (`NetConfig`):** Unlocked by the **Rope Net** (`Rope`, `RarityCapRank = 2`, Capacity `8`), and catchable by all higher main-ladder and inherited special side nets.
- **`AutoSellWeave` Enchant Interaction:** Unmutated `Common` and `Uncommon` catches are eligible for automatic `AutoSellWeave` liquidation while keeping mutated or trophy specimens safely in inventory.
- **Quest, Story & Fish Book Hooks:**
  - `Bass` → Island NPC quest `Sunny_Bass2` & Season 1 episode trigger `S1_E03`.
  - `Mackerel` → Season 1 episode trigger `S1_E04`.
  - `LanternFish` → Harbor NPC quest `Harbor_LanternFish1` & Season 1 episode trigger `S1_E05` (plus Dusk/Night `Lantern` & `Star` mutation boosts).
  - **Fish Book Starter Milestones:** Completing Uncommon entries drives the `SunnyIsland`, `LanternHarbor`, and `AllStarter` discovery milestones in [[Fish Book]].

---

## 2. Economy, Size Tiers, `1 in X` Odds & Showcase Output

### Value Scaling & Unified Luck
- **Tier Baseline (`+5x` scale stacked on `10x` economy baseline):** Uncommon mean `BaseValue = 1,250 C` (`2.5x` Common mean `500 C`), spanning `1,100 C` (`Mullet`) to `1,400 C` (`SunCarp`).
- **Catch Value Formula (`FishConfig.ComputeEstimatedValue`):**
  - `withinTierWeightMult = 0.90 + 0.20 * ((weight - tierMin) / (tierMax - tierMin))`
  - `estimatedValue = max(1, round(BaseValue * withinTierWeightMult * SizeTier.ValueMult * totalMutationMult))`
- **Unified Luck Scaling (`luckDelta = max(0, effectiveLuck - 1.0)`):**
  - **Rarity Weight:** Uncommon (`RarityRank = 2`) scales by `effectiveLuck ^ ((2 - 1) * 0.45) = effectiveLuck ^ 0.45`.
  - **Size Tier Tilt:** Higher Luck suppresses `Small` (`0.85x` value, divided by `1 + 0.35 * luckDelta`) and boosts `Big` (`1.35x` value, `1 + 0.45 * luckDelta`), `Huge` (`2.00x` value, `1 + 0.85 * luckDelta`), and `Colossal` (`3.50x` value, `min(5.0, 1 + 1.40 * luckDelta)`).
  - **Roaming Trophy Floor:** Roaming Trophy shadows exclude `Small` and `Normal`, guaranteeing `Big+` rolls in the top `35%` weight range.

### `1 in X` Odds & Showcase Pool Income (`EconomyConstants` / `FishConfig.ComputeCatchOdds`)
- **Base Rarity Denominator:** `RARITY_ODDS_DENOM.Uncommon = 5`.
- **Showcase Per-Second Formula:**
  - `baseCPS = clamp(floor(sqrt(oddsDenom) + 0.5), 1, 25000)`
  - 40-minute storage cap: `cap = max(500, rate * 2400)` (`Lv. 5` Showcase Pool applies `1.5x` rate multiplier).

| Example Uncommon Catch | `oddsDenom` (`1 in X`) | Lv. 0 Rate (`Coins/sec`) | Lv. 0 Cap (40m) | Lv. 5 Rate (`1.5x`) | Lv. 5 Cap (40m) |
| :--- | :---: | ---: | ---: | ---: | ---: |
| **Normal Unmutated Uncommon** | `1 in 5` | `2 /sec` | `4,800 C` | `3 /sec` | `7,200 C` |
| **Big Gold Uncommon** | `1 in 2,976` | `55 /sec` | `132,000 C` | `83 /sec` | `199,200 C` |

> [!NOTE]
> Always treat `src/ReplicatedStorage/Shared/FishConfig.luau` as the single source of truth whenever rebalancing per-species `[MinWeight, MaxWeight]`, `BaseValue` overrides, or `SpawnWeight` values.

---

## 3. Swimming Kinematics & Behavior by Species

### Biomechanical BCF Scaling Laws (Ground Truth for Rig & Runtime Tuning)
- **Velocity–Frequency Relation (Bainbridge / Wardle):** $U = \frac{3}{4} L f - \frac{4}{3} L$ (tail-beat frequency $f$ drives cruise speed $U$ proportionally to body length $L$).
- **Traveling Midline Wave:** $Y(x, t) = A(x)\,\sin(kx - \omega t)$ with progressive amplitude envelope $A(x)$ growing smoothly from steady anterior head recoil to peak caudal sweep.
- **Amplitude & Strouhal Scaling:** Peak tail amplitude scales with body length ($A \propto L$, dimensionless $a/L$ tapering from `0.24` on small nimble species down to `0.13` on larger cruisers); maximum tail-beat frequency scales inversely with length ($f_{\max} \propto L^{-0.51}$); efficient propulsion stays inside Strouhal number $\mathrm{St} = fA/U \in [0.2, 0.4]$.
- **Acceleration & Pacing:** Burst/escape starts trigger a ~`+34%` tail amplitude jump; burst-and-coast glides save energy and break robotic motion; schooling species (`Mullet`, `Mackerel`, `Butterfish`) draft in neighboring wakes with gentle cohesion oscillation.

### 10-Species Kinematics & Roblox Spawner Translation

| Species | Biological Counterpart | Locomotion Mode | Quantitative Kinematic Baseline | Roblox Spawner & Runtime Translation (`FishConfig` / `FishShadowVisualController`) |
| :--- | :--- | :--- | :--- | :--- |
| **`Trout`** | Rainbow / Brook Trout | Subcarangiform | Steady `1.5–3.0 BL/s` cruise, rhythmic rear-half wave, agile stream darts | Medium cruise (`2.4–2.8 studs/s`), `8–13` stud legs, brief `1.8–2.8s` glides, brisk turn response |
| **`Bass`** | Largemouth / Coastal Bass | Subcarangiform (ambush) | Calm hover → explosive C-start strike (`+34%` amp), stiffer shoulders | Slower patrol (`1.8–2.2 studs/s`), longer `2.8–4.5s` ambush pauses near pier edges, sudden burst leg |
| **`Catfish`** | Channel / Coastal Catfish | Subcarangiform–Anguilliform benthic | Broad slow sinuous wave (`0.8–1.5 BL/s`), heavy low-frequency sweep | Slowest benthic cruiser (`1.5–1.9 studs/s`), wide `7–12` stud low turns, long `3.0–5.0s` rests |
| **`Mullet`** | Striped Coastal Mullet | Carangiform cruiser | Brisk steady `2.2–3.5 BL/s` schooling glides + occasional surface breach | Brisk cruiser (`2.6–3.2 studs/s`), long `10–15` stud legs, short `1.2–2.2s` pauses, frequent surface wake ripples |
| **`Butterfish`** | Atlantic Butterfish | Carangiform (compressed) | Stiff tall oval torso, rapid fluttering caudal peduncle, tight school cohesion | Smooth steady `2.1–2.6 studs/s`, tight circular cove/harbor loops, `1.5–2.5s` hover pauses |
| **`SunCarp`** | Golden Koi / Carp | Subcarangiform cruiser | Majestic low-frequency tail sweep (`1.0–1.8 BL/s`), stately turning radius | Calm heavyweight cruise (`1.8–2.2 studs/s`), `9–14` stud gentle arcs, `2.5–4.0s` unhurried drifts |
| **`Mackerel`** | Atlantic / Pacific Mackerel | Carangiform–Thunniform | Continuous high-cadence `3.0–5.0 BL/s` stiff-body cruising, rarely stops | Fastest harbor cruiser (`3.0–3.8 studs/s`), long `12–18` stud channel legs, minimal `0.8–1.5s` pauses, crisp wake cues |
| **`Snapper`** | Mangrove / Coastal Snapper | Carangiform | Deep firm torso, deliberate rear-third propulsion, cautious hover near structures | Deliberate `1.9–2.4 studs/s`, `8–12` stud harbor-wall legs, `2.4–3.8s` watchful pauses |
| **`LanternFish`** | Myctophid / Harbor Lanternfish | Subcarangiform (nocturnal) | Gentle drifting glide (`1.2–2.0 BL/s`), soft rhythmic tail beat near harbor lights | Calm nocturnal drift (`1.7–2.2 studs/s`), `7–11` stud smooth paths, `2.2–3.6s` glowing hover pauses |
| **`Garfish`** | Coastal Needlefish / Garfish | Anguilliform–Subcarangiform | Slender undulating ribbon wave (`2.5–4.2 BL/s`), darting straight-line skims | Agile spear darter (`2.9–3.6 studs/s`), straight `11–17` stud surface skims, `1.2–2.2s` still-stick pauses, sharp surface ripples |

---

## 4. Stylized 3D Design, 5-Role Palettes & Export Contract

### Proportions, Hygiene & Export Rules
- **Moderated `2.5-to-3-Head` Stylized Proportions:** Keep silhouettes expressive and charming without turning fish into over-bulky barrels or bug-eyed spheres (matching our refined Common fish standard in [[Common Fish Blender Batch Spec]]).
- **Geometry & Hygiene:** Closed watertight manifold 14-ring lofted body (`≥ 3` transverse edge loops per spine joint), longitudinally segmented beveled solid-thickness fins (`add_segmented_medial_fin`, zero single-sided planes, zero coplanar overlapping faces), tucked glossy eyes with subtle off-white catchlights, hero target **`500–750` tris** (hard cap `< 900` tris), shadow proxies **`110–150` tris** (hard cap `< 180` tris).
- **Scale & Coordinate Contract:** `1 BU = 1 stud`, Blender **`-Y` nose (front)** / `+Y` tail / `+Z` dorsal → FBX export with `axis_forward='-Z', axis_up='Y'` so Studio imports **nose directly at `-Z`**, tail at `+Z`, up at `+Y` (`MODEL_FORWARD_OFFSET = CFrame.identity`).

### 5 Blender Archetype Templates & 5 Shadow Proxies
1. **Fusiform Cruisers** → `Trout`, `Mackerel`, `Mullet` *(paired with **`Shadow_Oval`**)*
2. **Deep / Compressed** → `Bass`, `Snapper`, `Butterfish` *(explicitly **no pelvic fins** for accurate oval-disk anatomy)*, `SunCarp` *(paired with **`Shadow_Disky`**)*
3. **Benthic Whiskered** → `Catfish` *(flat sandy belly, wide flattened head, 2–3 pairs of stylized downward mouth barbels; paired with **`Shadow_Bottom`**)*
4. **Elongated Spear** → `Garfish` *(elongated needle-beak snout, rear-set dorsal & anal fins opposite each other; paired with new **`Shadow_Spear`** proxy)*
5. **Nocturnal Bioluminescent** → `LanternFish` *(rounded blunt snout, larger glossy night eyes, subtle ventral photophore accents & glowing lure/flank dots; paired with **`Shadow_Slender`**)*

### Complete 5-Role Cozy Fantasy Palette Table

| Species | Archetype | Shadow Proxy | Target Length (studs) | Dorsal Anchor | Mid Flank | Light Belly | Fin Tone | Focal / Glow Accent |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :--- |
| **`Mullet`** | Fusiform Cruiser | `Shadow_Oval` | `3.2` | `#2F586E` | `#A8C4D4` | `#F0F6FA` | `#7494A6` | `#E6C46A` (golden iris ring) |
| **`Butterfish`** | Deep / Compressed | `Shadow_Disky` | `2.8` | `#4A6B8C` | `#CEDEEB` | `#FAF8EE` | `#9AB5CC` | `#F5D678` (warm butter-gold sheen) |
| **`Bass`** | Deep / Compressed | `Shadow_Disky` | `3.8` | `#2C4D2A` | `#6E9454` | `#EDEAD0` | `#537340` | `#1E331D` (bold dark lateral blotches) |
| **`Trout`** | Fusiform Cruiser | `Shadow_Oval` | `3.6` | `#345E4C` | `#8FB8A4` | `#F2EDE0` | `#7C9C86` | `#E87684` (rosy lateral stripe & speckles) |
| **`Catfish`** | Benthic Whiskered | `Shadow_Bottom` | `4.4` | `#3E4A59` | `#7A8A99` | `#DCE2E6` | `#586675` | `#C99D68` (warm whisker barbels) |
| **`SunCarp`** | Deep / Compressed | `Shadow_Disky` | `4.3` | `#B85324` | `#F2A238` | `#FCE8A8` | `#E36F2D` | `#FFE066` (sunlit dorsal crest glint) |
| **`Mackerel`** | Fusiform Cruiser | `Shadow_Oval` | `3.7` | `#1C4B75` | `#7DB8CC` | `#F0F7FC` | `#4E7E99` | `#143252` (crisp wavy tiger-back stripes) |
| **`Garfish`** | Elongated Spear | `Shadow_Spear` | `4.5` | `#1F5E66` | `#8CC9C4` | `#EFFAF9` | `#5DA19E` | `#4EF0D8` (aqua-mint beak & tail glint) |
| **`Snapper`** | Deep / Compressed | `Shadow_Disky` | `4.1` | `#A6383E` | `#E37868` | `#FCE3D4` | `#CC474B` | `#F5C25B` (warm golden eye & fin rim) |
| **`LanternFish`** | Nocturnal Biolum. | `Shadow_Slender` | `3.1` | `#1F2B52` | `#46629E` | `#BBD0F2` | `#354C82` | `#7BF5FF` (clamped cyan photophore dots) |

### Color Encoding & Mutation Survival
- Write vertex colors to `mesh.color_attributes["Col"]` (`BYTE_COLOR`, `CORNER`) strictly via **`.color_srgb`** alongside a shared `512×256` flat-swatch PNG atlas (`Closest` interpolation, `MAT_UncommonFishPalette`, embedded in `.fbx`).
- Keep Studio templates strictly at **`MeshPart.Color = Color3.new(1, 1, 1)`** and **`Material = Enum.Material.SmoothPlastic`** so Roblox does not darken textures.
- Keep `LanternFish` emissive accents clamped cleanly (optional subtle `SurfaceAppearance` or small focal swatch) so all 10 mutations and dual-mutation blends (`Highlight` + sparkle particles) remain unmistakable even under dark `Shadow` or vivid `Rainbow`.

---

## 5. Shared 4-Bone Rig, Animation Tuning & Studio Runtime Guardrails

### Shared 4-Bone Spine Rig (`FishRig_<Id>`)
- **Exact Bone Chain:** `Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin` (`CFrame.identity` rest pose at frame `0`, `add_leaf_bones = False`, `use_armature_deform_only = True`, rotation-only curves, `bake_anim_simplify_factor = 0.0`).
- **Topology & Skinning Hygiene:**
  - `≥ 3` evenly spaced transverse edge loops straddling every bone joint seam (`Head/Mid`, `Mid/Tail`, `Tail/Fin`).
  - Unified C0-continuous longitudinal spine weights shared identically across torso and all segmented fins (`Auto Normalize`, `Limit Total = 4`, `Normalize All`, `Clean (0.001)`).
  - Strict **`Spine_Head = 1.0`** weight lock on eyes, off-white catchlights, `Garfish` elongated beak, and `Catfish` mouth barbels so delicate head landmarks never warp.

### Archetype Animation Envelopes (`Swim_Loop` 30f / `Flop_Loop` 24f)

| Archetype | Species | `Swim_Loop` (30f = `1.0s`, Yaw Only) Amps (`Head / Mid / Tail / Fin`) | `Swim_Loop` Phase Lag | `Flop_Loop` (24f = `0.8s`, Rotation-Only C-Start) |
| :--- | :--- | :--- | :--- | :--- |
| **Fusiform Cruiser** | `Trout`, `Mackerel`, `Mullet` | `3.4° / 9.2° / 17.5° / 26.5°` *(Mackerel `0.90x` stiffer)* | `0° / -60° / -125° / -190°` | Short coil (`f1–5`) → explosive asymmetric whip (`yaw ±15°→±50°`, `pitch ±13°..±20°`, `roll ±40°→±4°`) + trailing tail lag (`+1.6f` / `+2.8f`) |
| **Deep / Compressed** | `Bass`, `Snapper`, `Butterfish`, `SunCarp` | `2.8° / 7.6° / 15.8° / 25.0°` | `0° / -58° / -122° / -188°` | Tighter torso curl, strong lateral flank roll + crisp caudal follow-through |
| **Benthic Whiskered** | `Catfish` | `3.2° / 9.5° / 18.2° / 26.8°` | `0° / -60° / -125° / -190°` | Heavy slower-feeling C-bend arch + wide tail slap |
| **Elongated Spear** | `Garfish` | `3.8° / 11.2° / 19.8° / 27.5°` | `0° / -62° / -128° / -194°` | High-flex sinusoidal ribbon whip while keeping `Spine_Head` beak rigid |
| **Nocturnal Biolum.** | `LanternFish` | `3.6° / 10.0° / 18.5° / 27.0°` | `0° / -60° / -125° / -190°` | Snappy compact C-start struggle with luminous flank flash |

### Studio Runtime Pipeline & Non-Negotiable Guardrails
- **Dynamic Speed & Size Scaling (`FishVisualRigUtil.ComputeSwimSpeed`):** Smoothly drives `AnimationTrack:AdjustSpeed` from the `0.42` idle/hover floor up through cruise (`1.00`) and burst/dart (`1.95+`), scaled by species `BaseAnimSpeed` and inversely by size tier (`Small 1.14x` → `Colossal 0.74x`) and Trophy (`0.80x`).
- **Priority Crossfading (`AdjustWeight`):** `Swim_Loop` on `Movement`, `Flop_Loop` on `Action`; smooth `0.15–0.22s` crossfades when hauled fish clear `Y = 0`.
- **Zero Bone-Fighting (`RunService.PreSimulation`):** All root `MeshPart` transforms batch through `workspace:BulkMoveTo` in `RenderStepped`; additive rotation-only turn curvature (`CFrame.Angles(0, 0, flexRad)`) runs strictly inside `RunService.PreSimulation` on `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (leaving `Spine_Head` locked `0°`, auto-damped to `0` in `Flop` mode).
- **Streaming, Mobile Budgets & Water Rules:**
  - `ModelStreamingMode = Enum.ModelStreamingMode.Atomic` on all Uncommon hero & `Shadow_Spear` templates; `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false`.
  - Respect `MAX_VISIBLE_HERO_SWIMMERS = 6` + Showcase + active Haul cap.
  - Keep `Y = 0` `SmoothPlastic` water planes and `Y = -0.20` `OceanBackdrop` untouched; seat shadows flush at `SHADOW_SURFACE_Y = 0.015` (level `pitch = 0 / roll = 0`, zero detached XZ offset) with hero swimmers seated cleanly beneath (`heroY = -(heroHalfH + shadowHalfH) + bobY`).

## Related Docs
- [[Fish_Roster]]
- [[Rarity_Tiers]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Common Fish Blender Batch Spec]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Sprint Board]]

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/Upgrades.md -->

---
title: Upgrades
status: active
area: systems
updated: 2026-12-13
---

# Upgrades

Three upgrade families: **nets**, **boats**, and the **home dock** (plus Coin-purchased **Bait & Chum** consumables under `[[Economy and Showcase System]]`). See [[Sprint Board]], [[Net Progression and Shop]], [[Boats and Travel]], [[DataStore Persistence]], and [[RemoteEvent Contracts]].

## General Rules
- Upgrade costs rise about **1.5x per level** (rounded to the nearest `250 C`).
- Cheap early, costly late, following the economy curve.
- Each item has a **tier upgrade cap**, so players are pushed to buy the next tier instead of overspending on an old one.
- Gates (net tier, zone access, license level) come from play only, never Robux.
- One cash sink per stage: each new zone adds something new to buy.

---

## Launch Implementation (`UpgradesConfig`)

### 1A. Per-Net Stat Upgrades (`netUpgrades[netId][statId]`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab), applying per-net to the **currently equipped net**. Each **Rebirth** adds **`+1` extra max upgrade level** to every net tier cap (`ComputeRebirthExtraUpgradeLevels`).
- **Tier Caps & Cost Multipliers:**
  - **Twine Net** (`Twine`): Max **Lv. 2** (`1.0x` base price) — upgrade cap nudges players toward **Rope Net**.
  - **Rope Net** (`Rope`): Max **Lv. 3** (`2.2x` base price) — upgrade cap nudges players toward **Reed Net**.
  - **Reed Net** (`Reed`): Max **Lv. 4** (`4.5x` base price) — upgrade cap nudges players toward **Bamboo Net**.
  - **Bamboo Net** (`Bamboo`): Max **Lv. 5** (`9.0x` base price) — upgrade cap nudges players toward **Iron Net**.
  - **Iron Net** (`Iron`): Max **Lv. 6** (`18.0x` base price) — upgrade cap nudges players toward **Steel Net**.
  - **Steel Net** (`Steel`): Max **Lv. 7** (`36.0x` base price) — upgrade cap nudges players toward **Silver Net**.
  - **Silver Net** (`Silver`): Max **Lv. 8** (`72.0x` base price).
  - **Special Side Nets (`IsSpecial = true`):** **Lantern Net** (Max **Lv. 4**, `5.0x`), **Night Net** (Max **Lv. 5**, `8.0x`), **Tide Net** (Max **Lv. 5**, `10.0x`), **Bubble Net** (Max **Lv. 5**, `12.0x`), **Magnet Net** (Max **Lv. 6**, `16.0x`), **Storm Net** (Max **Lv. 6**, `22.0x`), **Chain Net** (Max **Lv. 6**, `26.0x`), **Golden Net** (Max **Lv. 7**, `32.0x`).

| Stat ID | Display Name | Effect / Level | Base Price (Twine Lv. 1) | Twine (Cap Lv. 2) | Rope (Cap Lv. 3) | Reed (Cap Lv. 4) |
|---|---|---|---|---|---|---|
| `Size` | Net Size | `+1` haul capacity / lv | `3,500 C` | `3,500` → `5,250` | `7,750` → `11,500` → `17,250` | `15,750` → `23,750` → `35,500` → `53,250` |
| `Reach` | Cast Reach | `+3` studs reach / lv | `2,500 C` | `2,500` → `3,750` | `5,500` → `8,250` → `12,500` | `11,250` → `17,000` → `25,250` → `38,000` |
| `HaulSpeed` | Haul Speed | `-5%` bite interval & `-6%` haul duration / lv (min `0.8s` / `0.6s`) | `3,250 C` | `3,250` → `5,000` | `7,250` → `10,750` → `16,000` | `14,750` → `22,000` → `33,000` → `49,500` |
| `Luck` | Net Luck | `+0.04x` rarity, mutation & size luck / lv | `3,000 C` | `3,000` → `4,500` | `6,500` → `10,000` → `14,750` | `13,500` → `20,250` → `30,500` → `45,500` |

### 1B. Per-Boat Upgrades (`boatUpgrades[boatId][upgradeId]`)
- **Where:** Sunny Island Marina & Lantern Harbor Boat Dock (`Upgrades` tab), applying per-boat to each owned boat (drive/cargo/cabin bonuses reflect the currently equipped/driven boat).
- **Tier Caps & Cost Multipliers (+1 max level per Rebirth):**
  - **Rowboat** (`Rowboat`): Max **Lv. 2** (`1.0x` base price) — upgrade cap nudges players toward **Dinghy**.
  - **Dinghy** (`Dinghy`): Max **Lv. 4** (`2.2x` base price) — upgrade cap nudges players toward **Coastal Sailboat**.
  - **Coastal Sailboat** (`Sailboat`): Max **Lv. 5** (`5.0x` base price) — upgrade cap nudges players toward **Fishing Skiff**.
  - **Fishing Skiff** (`FishingSkiff`): Max **Lv. 6** (`11.0x` base price) — upgrade cap nudges players toward **Trawler**.
  - **Trawler** (`Trawler`): Max **Lv. 7** (`24.0x` base price) — upgrade cap nudges players toward **Galleon**.
  - **Galleon** (`LanternGalleon`): Max **Lv. 8** (`52.0x` base price).

| Upgrade ID | Display Name | Effect / Level | Base Price (Rowboat Lv. 1) | Rowboat (Cap Lv. 2) | Dinghy (Cap Lv. 4) |
|---|---|---|---|---|---|
| `Engine` | Engine & Oars | `+8%` Top & Reverse Speed, `+6%` Turn Rate / lv | `6,000 C` | `6,000` → `9,000` | `13,250` → `19,750` → `29,750` → `44,500` |
| `CargoHold` | Cargo Hold | `+15` Bag Capacity while equipped / lv | `5,000 C` | `5,000` → `7,500` | `11,000` → `16,500` → `24,750` → `37,250` |
| `Cabin` | Cabin Comfort | `+0.04x` Luck & `-4%` Bite Interval while boat-fishing / lv | `5,500 C` | `5,500` → `8,250` | `12,000` → `18,250` → `27,250` → `40,750` |

### 1C. Home Dock Showcase Pools (`showcaseUpgradeLevel`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab, under Home Dock section).
- **Effect:** `ShowcasePools` (base Lv. `0 → 5`, plus `+1` max level per Rebirth) increases all Showcase Slots' passive **`Coins/sec`** yield and maximum storage cap by `+10%` per level (up to `+50%` base, scaling higher after Rebirth), recomputed live when upgraded and persisted for offline accrual.
- **Cost (~1.5x scaling from `6,000 C`):** `6,000` → `9,000` → `13,500` → `20,250` → `30,500 C` (and continued `1.5x` scaling for Rebirth-unlocked levels).

### 1D. Per-Net Enchant Slots (`EnchantsConfig`)
- **Where:** `Fishmonger` / `Pip` (`Upgrades` tab), applying per-net to the currently equipped net.
- **Slot Caps by Net Tier:**
  - `Twine`, `Rope`: **1 slot** max
  - `Reed`, `Bamboo`, & all 8 Special Side Nets (`LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`): **2 slots** max
  - `Iron`, `Steel`, `Silver`: **3 slots** max
- **Sequential Unlock & Roll Costs (`EnchantsConfig`):**
  - Unlocking Slot 1 (`12,500 C`), Slot 2 (`90,000 C`), and Slot 3 (`425,000 C`).
  - Rolling/rerolling an unlocked slot excludes enchants already equipped on other slots of the same net (no duplicate enchants per net):
    - **Main Ladder:** `Twine` `5,000 C` • `Rope` `10,000 C` • `Reed` `22,500 C` • `Bamboo` `45,000 C` • `Iron` `90,000 C` • `Steel` `175,000 C` • `Silver` `325,000 C`.
    - **Side Nets:** `LanternNet` `25,000 C` • `NightNet` `42,500 C` • `TideNet` `52,500 C` • `BubbleNet` `65,000 C` • `MagnetNet` `80,000 C` • `StormNet` `110,000 C` • `ChainNet` `130,000 C` • `GoldenNet` `150,000 C`.
- **Enchant Pool (`6` Passive Perks & Weights):**
  - `SwiftMesh` *(W = 20)*: `-6%` bite interval during soaking
  - `LongLine` *(W = 20)*: `+4` studs cast reach
  - `DeepSinker` *(W = 16)*: `+0.08x` luck in `Bluewide`, `DeepReef`, and `SunkenReach`
  - `GildedThread` *(W = 16)*: `+20%` mutation roll chance
  - `HeavyHaul` *(W = 16)*: `+2` net haul capacity
  - `AutoSellWeave` *(W = 12)*: automatically sells **unmutated `Common` and `Uncommon`** catches at haul completion (`SellCount` / `SellCoins` tasks still advance) while keeping **all mutated catches and `Unusual+` rarities** safe in the bag.

> [!NOTE] Design Rule (Merged from Legacy Upgrade Audit)
> All net stat upgrades, enchant slots, and boat upgrades are strictly **per-net** (`netUpgrades[netId]`, `netEnchants[netId]`) and **per-boat** (`boatUpgrades[boatId]`) inside `UpgradesConfig` and `EnchantsConfig`—preventing global stat carryover that would trivialize newly purchased higher-tier gear.

---

## 2. Reserved Net & Boat Roadmap (Update 1+)

### Main Net Ladder Overview (Launch + Reserved Tiers)
| # | Net | Rarity cap | Capacity | Status |
|---|---|---|---|---|
| 1 | Twine Net | Common | 5 | Launch |
| 2 | Rope Net | Uncommon | 8 | Launch |
| 3 | Reed Net | Unusual | 11 | Launch |
| 4 | Bamboo Net | Fine | 14 | Launch |
| 5 | Iron Net | Rare | 18 | Launch |
| 6 | Steel Net | Double Rare | 23 | Launch |
| 7 | Silver Net | Super Rare | 30 | Launch |

Reserved for Update 1+ tiers: Coral, Pearl, Starweave, Ancient (and `GhostNet` side net).

### Reserved Net Stats & Extras (Update 1+)
| Stat | Effect | Status |
|---|---|---|
| Size, Reach, Haul Speed, Luck | Core launch stat upgrades (`netUpgrades`) | **Launch** |
| Auto-sell | Sends unmutated Common/Uncommon catches straight to market on haul | **Launch (`AutoSellWeave` enchant)** |
| Mesh | Finer mesh catches smaller, rarer fish | Reserved (Update 1+) |
| Strength | Resists big fish tearing the net | Reserved (Update 1+) |
| Durability | Net wears down in dangerous zones and needs repair | Reserved (Update 1+) |
| Sink speed | Reaches deeper water faster | Reserved (Update 1+) |
| Crafting | Combine fish parts and materials for unique nets | Reserved (Update 1+) |

### Special Nets Summary (`8` Active, Remaining Update 3+)
- **Active (`NetConfig`):** `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet` (dynamic `RarityCapRank` matching best owned main-ladder net; upgradeable per-net in `UpgradesConfig`).
- **Reserved (Update 3+):** `GhostNet`, Frost, Coral, Moss special nets.

---

## 3. Boats Roadmap (`BoatConfig` + Reserved Update 1+ Vessels)

| # | Boat | Speed | Hull | Cargo | Range | Net slots | Unlock | Status |
|---|---|---|---|---|---|---|---|---|
| 1 | Rowboat | 2 | 2 | 2 | 1 | 1 | Sunny Island | Launch |
| 2 | Dinghy | 3 | 2 | 3 | 2 | 1 | Sunny Island / Harbor | Launch |
| 3 | Coastal Sailboat (`Sailboat`) | 4 | 3 | 3 | 3 | 2 | Lantern Harbor | Launch |
| 4 | Canoe | 4 | 2 | 2 | 3 | 1 | River zone | Reserved (Update 1+) |
| 5 | Fishing Skiff | 5 | 4 | 5 | 4 | 2 | Mid game docks | Launch |
| 6 | Trawler | 4 | 6 | 8 | 5 | 3 | Mid/Late docks | Launch |
| 7 | Speedboat | 8 | 3 | 3 | 5 | 2 | Mid game | Reserved (Update 1+) |
| 8 | Catamaran | 6 | 6 | 6 | 6 | 3 | Reef and beyond | Reserved (Update 1+) |
| 9 | Storm Cutter | 7 | 8 | 6 | 7 | 3 | Storm zones | Reserved (Update 3+) |
| 10 | Ice Breaker | 5 | 9 | 7 | 8 | 3 | Cold waters | Reserved (Update 3+) |
| 11 | Deep Diver | 6 | 9 | 7 | 9 | 4 | Trench and wrecks | Reserved (Update 3+) |
| 12 | Galleon (`LanternGalleon`) | 7 | 10 | 10 | 10 | 5 | End-game trophy | Launch |

### Signature Boat Perks & Reserved Updates
- **Active (`BoatConfig.PassivePerk` while boat-fishing):** `Sailboat` (`+0.06x` luck), `FishingSkiff` (`-8%` bite interval), `Trawler` (`+3` haul capacity), `LanternGalleon` (`+0.12x` Dusk/Night luck & `+35%` `Lantern` mutation weight).
- **Reserved Boat Upgrades (Update 1+):** Hull plating, Fuel/sail range tank, extra Net rig slot, and `Speedboat` sprint burst perk.
- **Boat Cosmetics & Travel Notes:** Boat Trim cosmetics supported via [[Cosmetic Shop]]; Set-Course Auto-Sail scales with upgraded `Engine` multipliers; Fast-Travel Docks link `SunnyIsland` and `LanternHarbor`.
- **Home Dock Additions (Update 1+):** Additional Showcase slots beyond 3, dock furniture/lights/plants, extra dock plots, and relax items (`hammock, campfire, music`).

---

## 4. Pacing & Pricing Formula (`UpgradesConfig`)
- **Upgrade Price Formula:** `math.max(250, math.floor(BasePrice * CostMult * (1.5 ^ currentLevel) / 250 + 0.5) * 250)`.
- **Active Launch Footprint:** All **7 main ladder nets**, **8 Special Side Nets**, **6 drivable boats**, **6 Net Enchants (1–3 slots)**, and **`ShowcasePools` (Lv. 0–5, +1/Rebirth)** are active in `src/ReplicatedStorage/Shared/`.
- **First-Hour Pacing:** First `TwineNet` upgrade within ~5 minutes (`2,500–3,500 C`), capped at Lv. 2 so advancing to `Rope Net` (`24,000 C`) feels natural; reaching `LanternHarbor` within ~30–45 minutes.
- **Observed Fresh-Profile Comparison (2026-12-13):** The 45-minute Easy/Auto run reached Lantern Harbor at `14m26s`, Reed Net at `21m36s`, and Bamboo Net at `39m14s`. A natural Glowtide Surge, Book/task rewards, and a `+109,000 C` Day-1 weekly payout influenced the pace. This is faster than the current Lantern Harbor target, but one run does not establish a typical rate; review intended pacing before changing prices or rewards. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
- **AFK vs Active Balance:** Easy mode delivers steady ~40% baseline efficiency while active Challenge casts, Hotspots, and Trophy schools reward active play.

---

<!-- SOURCE: myrobloxgame/docs/02_Systems/World Events.md -->

---
title: World Events
status: active
area: systems
updated: 2026-12-14
---

# World Events — Ocean Surges (M4)

Server-wide ocean surge event rotation built on top of [[Tides, Day-Night, and Weather]], [[Fish Spawner System]], [[Story System]], [[Lore_and_Concept]], and [[RemoteEvent Contracts]]. *(Mechanics-only at launch: companion audio playback and animated climax cutscenes remain deferred).*

---

## 1. Architecture & Modules
- **`ReplicatedStorage/Shared/WorldEventConfig.luau`** — Read-only (`table.freeze`) config holding all 4 Ocean Surge specs (`GlowtideSurge`, `NightDrift`, `DeepFrenzy`, `StormSurge`), weighted rotation order (`ORDER`), outer-zone helper (`IsOuterZone`), colors, and countdown formatter.
- **`ServerScriptService/World/WorldEventService.luau`** — Server-authoritative state machine (`Idle` → `Warning` → `Active` → `Idle`), non-repeating weighted event rotation, expanded `GetFishingModifiers(zoneId)` and `GetHotspotSurgeModifiers()`, late-join sync via `Remotes/World`, passive `StoryService.NotifyWorldEvent(nil, "M4_Glowtide")` strictly on `GlowtideSurge` activation, and Studio `/event` debug commands cleaned up on `PlayerRemoving`.
- **`ServerScriptService/NetCasting/FishSpawnerService.luau` & `NetCastingService.luau`** — Consumes event luck, mutation chance, mutation weights, soak/bite intervals, outer-zone hotspot spawn weights, Challenge timing window forgiveness & Challenge bonus luck, and `StormNet` synergy (`IsEventActive("StormSurge")`).
- **`StarterPlayerScripts/World/WorldEnvironmentController.luau`, `OceanWaveVisualController.luau` & `WorldStatusUiController.luau`** — Composable ~`3s` lighting/water tint (`Y = 0` untouched, `GlowtideSurgeVFX` with `CanQuery = false`), per-event Gerstner wave escalation (`GlowtideSurge 0.90`, `NightDrift 0.65`, `DeepFrenzy 1.25`, `StormSurge 3.00`, non-downgrading envelope) + `SurfaceAppearance` bioluminescent `EmissiveStrength`/`EmissiveTint` (`MoteColorStart`, restoring to `0` on `Idle`, see [[Tides, Day-Night, and Weather]]), per-event mote colors & `StormSurge` outer-sea squall cues, live countdown & event label inside `WorldStatusPill` / `WorldStatusPopover`, and non-blocking `WorldEventToast` (`Active = false`).

---

## 2. Ocean Surge Schedule & Event Lineup
- **Cadence:** First Warning starts **`420s–540s`** (`7–9 min`) after server startup; subsequent surges repeat **`900s–1200s`** (`15–20 min`) after each active phase ends, picking randomly without repeating the previous event.

| Event ID | Display Name | Weight | Warn / Active | Core Fishing & World Modifiers | D2 Hotspot Boosts |
|---|---|---|---|---|---|
| `GlowtideSurge` | **Glowtide Surge** | `30` | `20s` / `180s` | `+0.35` Luck, `1.45x` Mut Chance, `Star 4.0x`, `Rainbow 4.5x`, `Lantern 2.5x`; `SunkenReach` gets `+0.20` extra Luck & `1.5x` `Star`/`Rainbow`; triggers `M4_Glowtide` | Cap `2 → 3`, `0.5x` interval, `2.0x` `ShimmeringSchool` weight (`70`) |
| `NightDrift` | **Night Drift** | `25` | `15s` / `150s` | `+0.20` Luck, `1.25x` Mut Chance, `0.92x` soak interval, `Bubble 2.8x`, `Frost 3.0x`; outer zones (`Driftshore`–`SunkenReach`) get `0.85x` interval & `+0.10` extra Luck | Cap `2 → 3`, `0.75x` interval, `1.25x` Shimmer weight, `1.5x` outer weight |
| `DeepFrenzy` | **Deep Frenzy** | `25` | `15s` / `150s` | `+0.18` Luck, `1.20x` Mut Chance, `0.92x` soak interval, `Coral 2.6x`, `Moss 2.4x`; outer zones get `+0.22` extra Luck (`+0.40` total), `0.90x` interval, `1.4x` `Coral` / `1.3x` `Moss` | Cap `2 → 3`, `0.65x` interval, `2.5x` outer-zone spawn weight |
| `StormSurge` | **Storm Surge** | `20` | `15s` / `150s` | `+0.22` Luck, `1.30x` Mut Chance, `0.95x` soak interval, `Storm 3.8x`, `+20%` Challenge window scale (`1.20x`), `+0.18` Challenge Good/Perfect Luck, `ForceSquallVisuals = true`, activates `StormNet` storm perk | Cap `2 → 3`, `0.70x` interval, `1.2x` Shimmer weight, `1.5x` outer weight |

---

## 3. Studio Debug Chat Commands (`RunService:IsStudio()`)
- `/event glowtide [seconds]` (or `/event surge [seconds]`) — Starts `GlowtideSurge` immediately (`180s` default, clamped `15..600s`).
- `/event nightdrift [seconds]` (or `/event drift [seconds]`) — Starts `NightDrift` immediately (`150s` default).
- `/event deepfrenzy [seconds]` (or `/event frenzy [seconds]`) — Starts `DeepFrenzy` immediately (`150s` default).
- `/event stormsurge [seconds]` (or `/event storm [seconds]`) — Starts `StormSurge` immediately (`150s` default).
- `/event warn [eventId] [seconds]` — Starts the Warning countdown for `glowtide` (default), `nightdrift`, `deepfrenzy`, or `stormsurge`.
- `/event clear` (or `/event stop`) — Resets any active or warning event back to `Idle`.

---

<!-- SOURCE: myrobloxgame/docs/03_World/Island Blockout and Map Spec.md -->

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

---

<!-- SOURCE: myrobloxgame/docs/03_World/Lantern Harbor.md -->

---
title: Lantern Harbor
status: active
area: world
updated: 2026-12-13
---

# Lantern Harbor — Blockout & Hub Spec

## Overview & Travel Pacing
Lantern Harbor is the second island destination in the **Drift Isles** (see [[Story_Bible]]), positioned north (`-Z`) across open water from Sunny Island. It serves as an atmospheric coastal harbor hub where players meet **Mira** (the harbor keeper who tells the Glowtide legend) and **Pip**, and sail to catch Lantern Harbor's exclusive species (`Anchovy`, `Herring`, `Smelt`, `Mackerel`, `Snapper`, `Lantern Fish`, `Garfish`) alongside shared starter catches (see [[Fish_Roster]]).

- **Distance & Sail Time:** From Sunny Island's `MainDock` north tip (`Z = -70`) to Lantern Harbor's south harbor water (`Z ≈ -421`) and `HarborPier` (`Z ≈ -495`), the open-water crossing is ~350–445 studs:
  - **Rowboat (`22` studs/s):** ~16–20 seconds
  - **Dinghy (`34` studs/s):** ~10–13 seconds
- **Open-Ocean Backdrop:** Sunny Island's shared `OceanBackdrop` (`Name = "Water"`, top `Y = -0.2`, size `1200 × 4 × 1800` centered at `(0, -2.2, -600)`) bridges Sunny Cove (`Y = 0`) seamlessly across Lantern Harbor (`Y = 0`) and out through all 4 outer zones (`Z = -680` to `-1160`) with zero Z-fighting.

## Spatial Layout

```mermaid
flowchart TD
    Sunny["Sunny Island MainDock (Z = -70)"] -->|350-445 studs North -Z| Water["LanternHarborWater (Z = -421 to -505)"]
    Water --> Pier["HarborPier & LanternArch"]
    Water --> BoatDock["HarborBoatDock (East Slip, +Z Spawn)"]
    Pier --> Quay["HarborStoneQuay"]
    Quay --> Market["HarborMarketRow (Reserved Shop Pads)"]
    Quay --> Crown["HarborHillCrown"]
    Crown --> Lighthouse["HarborLighthouse Beacon (Visible from Sunny Island)"]
    West["WestBreakwater"] --- Water
    East["EastRockyHeadland"] --- Water
```

## Workspace Hierarchy & Blockout Dimensions

All harbor geometry lives under `Workspace.LanternHarbor` (all structural parts `Anchored = true`).

| Folder / Part | Role | Shape / Orientation | Size `(X, Y, Z)` | Center Position `(X, Y, Z)` | Key Properties / Attributes |
| --- | --- | --- | --- | --- | --- |
| `LanternHarborWater` | Castable harbor water zone | `Block` | `(116, 2, 84)` | `(0, -1, -463)` | Top at `Y = 0`, `Anchored = true`, `CanCollide = false`, `CanQuery = true`, `Material = SmoothPlastic`, `Color = RGB(40, 166, 218)`, `Transparency = 0.32` (matching `SunnyCoveWater`); CollectionService tag `"Water"`; Attributes: `ZoneId = "LanternHarbor"`, `MaxShadows = 10`, `RespawnDelay = 3` |
| `HarborStoneQuay` | Main stone waterfront promenade | `Block` | `(110, 8, 56)` | `(0, 0, -533)` | Top at `Y = 4`, slate/cobble stone (`CanCollide = true`) |
| `HarborHillCrown` | Elevated grassy headland behind quay | `Cylinder`, `Orientation = (0, 0, 90)` | `(4, 88, 88)` | `(0, 6, -578)` | Top at `Y = 8`, grass green (`CanCollide = true`) |
| `WestBreakwater` | Western stone seawall sheltering the cove | `Block` | `(18, 7, 92)` | `(-68, 0.5, -478)` | Top at `Y = 4`, stone block framing `LanternHarborWater` |
| `EastRockyHeadland` | Eastern rocky point & lighthouse bluff | `Block` | `(24, 9, 96)` | `(70, 1.5, -486)` | Top at `Y = 6`, supports `HarborLighthouse` |
| `HarborPier` | Wooden pier jutting into harbor water | `Block` | `(14, 1.5, 44)` | `(0, 2.75, -483)` | Top at `Y = 3.5`, wood plank ramp connecting down from `HarborStoneQuay` (`Y = 4`) |
| `LanternArch` | Glowing wooden & iron lantern gateway on `HarborPier` | `Model` (2 posts + crossbeam + warm lantern parts) | `~ (16, 12, 3)` | `(0, 9.5, -468)` | Warm `Neon` lantern bulbs + `PointLight` (`Brightness = 2.5`, `Range = 40`, warm amber `255, 195, 110`) |
| `HarborLighthouse` | Tall glowing coastal beacon visible from Sunny Island | `Model` (tapered tower + lantern room + beacon ring) | `~ (16, 56, 16)` | `(70, 34, -502)` | Tower reaches `Y ≈ 62`; warm glowing `Neon` beacon (`PointLight` + distant visual silhouette clear from Sunny Island's `MainDock`) |

> **No-overlap rule:** `LanternHarborWater` spans `X = ±58`, `Z = -505 to -421`, so it only touches (never intersects) `WestBreakwater` (`X = -77 to -59`), `EastRockyHeadland` (`X = 58 to 82`), and `HarborStoneQuay` (`Z = -561 to -505`). Overlap is intended only for `HarborPier`, `LanternArch`, and `HarborBoatDock`, which sit over the water. This keeps shadows from spawning under solid blockout.

### Water Zone Fish Pool (`ZoneId = "LanternHarbor"`)
`FishSpawnerService` automatically populates any part tagged `"Water"` using `FishConfig` (canonical pool in [[Fish_Roster]]). Setting `ZoneId = "LanternHarbor"` spawns:
- **Common:** `Anchovy`, `Herring`, `Smelt` (harbor-exclusive), plus shared `Carp`, `Bluegill`
- **Uncommon:** `Mackerel`, `Snapper`, `Lantern Fish`, `Garfish` (harbor-exclusive), plus shared `Mullet`, `Butterfish`

## Secondary Boat Dock (`HarborBoatDock`)

Placed on the sheltered east side of the harbor water (`X ≈ 42`, `Z ≈ -452`) so boats arriving from Sunny Island have an open slip without crowding `HarborPier`:

- **`HarborBoatDock` Folder (`Workspace.LanternHarbor.HarborBoatDock`):**
  - **`BoatDockPad`**: Wooden slip deck (`Size = (16, 1.5, 16)`, top `Y = 2.75`, connected to `HarborStoneQuay` / `EastRockyHeadland` via a walkway ramp).
  - **`BoatDockSign`**: Styled dock signpost matching Sunny Island's dock sign, containing a `ProximityPrompt` (`Name = "BoatDockPrompt"`, `ActionText = "Boat Dock"`, `ObjectText = "Lantern Harbor Dock"`, `MaxActivationDistance = 10` (same as Sunny Island's dock sign)).
  - **`BoatSpawnMarker`**: `Anchored = true`, `CanCollide = false`, `Transparency = 1` marker floating just off the slip in open water (`(32, 0.2, -434)`), oriented so spawned boats face **`+Z`** (back toward Sunny Island).

### Multi-Dock Support (`BoatService`)
`BoatService` scans registered docks (`SunnyIsland` `BoatDockPad` and `LanternHarbor` `HarborBoatDock`), validates dock proximity (`<= 16` studs) and hull-aware spawn clearance (`GetPartBoundsInBox`), supports Set-Course Auto-Sail waypoints, and enables instant **Fast Travel** between Sunny Island Marina and Lantern Harbor Dock ([[Boats and Travel]]).

### Playtest Access Finding (2026-12-13)
- During the 45-minute fresh-profile run, a swimming player at `Y = 0` could not climb directly onto `PierDeck` (top at `Y = 4`) and had to swim to the lower `BoatPier` / `BoardwalkToQuay` route (top at `Y = 3`). This is an observed world-access friction point, not yet a verified geometry defect or fix. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]] and [[Sprint Board]].

## Reserved Shop Pads (`HarborMarketRow`) & Record Board

Two storefront pads along `HarborStoneQuay` (`Y = 4`, facing `+Z` toward the pier), **Mira** (`QuestNpcs.HarborKeeperMira` at `(-11.8, 6.9, -511.9)`), and the Harbor **Career Record Board** anchor Lantern Harbor's services:
- `Workspace.LanternHarbor.ReservedPads.HarborFishBuyerPad` (`(-28, 4.25, -530)`) — **Fishmonger** (Harbor Fish Buyer stall, `IsHarborBuyer = true`)
- `Workspace.LanternHarbor.ReservedPads.HarborGearStallPad` (`(28, 4.25, -530)`) — **Pip** (Nets, Upgrades, Enchants, Bait & Outfitter Cosmetics)
- `Workspace.LanternHarbor.ReservedPads.RecordBoardPad` (`(12.0, 4.0, -511.5)`, `BoardBacking` at `(12.0, 7.0, -511.5)` facing `+Z`) — Live Server Crowns & Career Record Board (`RecordBoardPrompt`)

---

<!-- SOURCE: myrobloxgame/docs/03_World/Sunny Island.md -->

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

---

<!-- SOURCE: myrobloxgame/docs/04_Tech/Common Fish Blender Batch Spec.md -->

---
title: Common Fish Blender Batch Spec
status: active
area: tech
updated: 2026-12-10
---

# Common Fish Blender Batch Spec

Technical asset specification for generating all **10 Common Fish** hero meshes, **4 silhouette-group shadow proxies**, shared palette swatch atlas + vertex colors, and shared **4-bone horizontal spine rig** (`Swim_Loop` and `Flop_Loop`) via headless **Blender 5.3** (`bpy`).

> [!IMPORTANT]
> **Binary Asset Boundary:** All heavy binary assets (`.blend`, `.fbx`, `.png` textures, renders) live strictly outside this Obsidian vault under `assets/blender/common_fish/`. Never copy `.blend`/`.fbx`/texture binaries into `myrobloxgame/`.

## 1. Coordinate, Scale & Pivot Contract

Aligned with `blender-lpm-skill` (`-Y` front, `+Z` up), `assets/blender/starter_island_terrain.py` (`1 BU = 1 stud`), and Roblox Studio client orientation (`FishVisualRigUtil.luau`, `ShowcaseVisualController.luau`, `FishShadowVisualController.luau`, where `CFrame.lookAt` faces `-Z` and tail offsets toward `+Z` with **`MODEL_FORWARD_OFFSET = CFrame.identity`**).

| Property | Blender Authoring Space | Roblox FBX Export (`axis_forward='-Z', axis_up='Y'`) |
|---|---|---|
| **Forward (Nose)** | `-Y` (Blender front) | `-Z` (Roblox forward, zero offset) |
| **Back (Tail)** | `+Y` (Blender back) | `+Z` (tail direction) |
| **Up (Dorsal)** | `+Z` | `+Y` (world up) |
| **Sides** | Symmetric across `X = 0` | Symmetric across `X = 0` |
| **Scale** | `1 Blender unit = 1 stud` (`scale == (1,1,1)`) | Import with `Scale Unit = Stud` (or `--meter-scale` for `0.28 m/stud`) |
| **Origin / Pivot** | `(0, 0, 0)` at center of mass (`Spine_Head`–`Spine_Mid` seam) | Balanced pivot for net catch, hand-hold, and showcase orbit |

## 2. Triangle Budgets & Mesh Hygiene

| Asset Class | Actual / Target Tris | Hard Cap | Rules |
|---|---|---|---|
| **Hero Caught / Showcase Meshes (×10)** | **488 – 544 tris** | `< 900 tris` | Closed watertight manifold 14-ring lofted body (`≥ 3` transverse edge loops per spine joint) + longitudinally segmented beveled solid-thickness fins (`add_segmented_medial_fin`, zero single-sided planes) + tucked glossy stylized eyes with subtle off-white catchlights. Balanced sleek proportions, crisp flat shading. |
| **Shadow Proxies (×4 silhouette groups)** | **112 – 120 tris** | `< 180 tris` | Flattened top-down silhouette (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`), dark swatch, bound to the exact same 4-bone spine so shadows stay species-anonymous while matching body class. |
| **Automated QA Gate** | — | `0` errors | Applied All Transforms (`loc=0, rot=0, scale=1`), triangulated, `0` non-manifold edges, `0` loose vertices, `0` degenerate faces, positive signed volume per closed shell, `≤ 4` normalized bone weights (`0` unnormalized), round-trip FBX verification (`-Z` nose, 4 bones, rotation-only curves). |

## 3. Palette UV & Vertex-Color Mapping

Every mesh receives **both** synchronized color channels:
1. **Shared Palette Swatch Atlas UV:** Procedurally generated `512×256` PNG (`textures/common_fish_palette.png`, 32×32 px flat tiles, exact tile-center UVs, `Closest` interpolation on single material `MAT_CommonFishPalette`, embedded in each `.fbx` via `embed_textures=True` → deduplicated in Studio as single `TextureID = rbxassetid://124796133427181`).
2. **Vertex Color Attribute (`Col`):** `BYTE_COLOR` on `CORNER` domain written strictly via **`.color_srgb`** (avoiding linear double-gamma darkening), with `active_color` and `render_color_index` set. In Studio, all templates keep `MeshPart.Color = Color3.new(1, 1, 1)` and `Material = Enum.Material.SmoothPlastic`.

## 4. The 10 Common Fish — 4 Silhouette Batches

All `Id`s and `SizeClass` values match `src/ReplicatedStorage/Shared/FishConfig.luau` and [[Fish_Roster]]. Each species uses a 5-role cozy fantasy palette (Dark Dorsal Anchor, Mid Flank, Light Belly, Fin Tone, Focal Accent).

### Batch 1 — Oval Swimmers (`Shadow_Oval`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Sardine` | `S` | `2.6` | Sleek compact oval, single perky dorsal, deeply forked tail | `#2E5278` | `#A9C7DE` | `#F2F7FC` | `#7E9EB8` | `#4ED0E8` (aqua gill glint) |
| `Herring` | `M` | `3.5` | Fuller oval cruiser with deeper keel belly, crisp forked tail | `#24596B` | `#BCD6E3` | `#F5FAFC` | `#6F96AB` | `#F2C45A` (gold iris & gill) |

### Batch 2 — Slender Darters (`Shadow_Slender`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Minnow` | `S` | `2.2` | Smallest dart-like fusiform body, rounded nose, soft fork tail | `#4B693B` | `#B5C795` | `#F5F3DF` | `#9AB37E` | `#2F3A26` (lateral stripe) |
| `Anchovy` | `S` | `2.45` | Slender darter, blunt overhanging snout, long anal fin, deep fork | `#2C4366` | `#C2D5E8` | `#F4F8FC` | `#839AB8` | `#7FD3F7` (cyan silver band) |
| `Smelt` | `S` | `2.85` | Sleek minty swimmer with signature small **adipose fin** behind dorsal | `#327573` | `#B6E0DC` | `#F2FCFB` | `#84BDB9` | `#5CE0CE` (turquoise sheen) |

### Batch 3 — Deeper / Arched / Disky (`Shadow_Disky`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Perch` | `M` | `3.6` | Arched back, **split double dorsal** (spiny front + rounded rear), notched tail | `#3B5929` | `#E5C353` | `#FAF0C8` | `#E86A33` | `#283D1C` (vertical bars) |
| `Carp` | `M` | `4.2` | Chunky arched shoulders, long scalloped dorsal, downward **mouth barbels**, fan tail | `#7A4624` | `#D99345` | `#F7E2B8` | `#C7582C` | `#E8B84B` (gold cheek/barbels) |
| `Sunfish` | `S` | `2.6` | Rounded shallow-cove disk panfish, continuous rounded dorsal & anal fins | `#357363` | `#F0B243` | `#FCE07E` | `#E37C34` | `#EB4F2E` (coral ear-flap dot) |
| `Bluegill` | `S` | `2.7` | Compressed diamond-disk panfish, longer swept pointed pectorals, notched tail | `#275473` | `#589DC2` | `#F5BE5B` | `#4483AB` | `#1B2F5E` (navy gill-ear dot) |

### Batch 4 — Bottom / Broad-Pectoral (`Shadow_Bottom`)
| Id | `SizeClass` | Length (studs) | Silhouette & Fin Anatomy | Dorsal | Flank | Belly | Fin | Accent |
|---|---|---|---|---|---|---|---|---|
| `Goby` | `S` | `2.7` | Flat belly, wide head, perched eyes, **broad splayed fan pectorals**, twin dorsals, **rounded paddle tail** | `#6E563B` | `#C7A982` | `#F2E6CE` | `#A8845B` | `#4A3826` (pebble saddles) |

## 5. Shared 4-Bone Horizontal Spine Rig & Actions

- **Armature:** `FishRig_<Id>` (identical 4-bone naming across all 10 hero fish and 4 shadow proxies; joint spans scale proportionally with body length `L`).
- **Bone Hierarchy (head-to-tail along `+Y` in Blender → `+Z` in Roblox):**
  1. `Spine_Head` *(root, `y: -0.26L → -0.02L`)* — head, eyes, catchlights, barbels, operculum
  2. `Spine_Mid` *(child of `Spine_Head`, `y: -0.02L → +0.20L`)* — mid-trunk, dorsal & pelvic fins
  3. `Spine_Tail` *(child of `Spine_Mid`, `y: +0.20L → +0.38L`)* — caudal peduncle & anal fin
  4. `Tail_Fin` *(child of `Spine_Tail`, `y: +0.38L → +0.55L`)* — caudal fin sweep
- **Unified Continuous Skinning (`bind_spine_weights`):**
  - Every torso vertex and **every fin vertex** (dorsal, rear dorsal, adipose, anal, caudal, pectoral, pelvic, and shadow fins) shares the **exact same C0-continuous longitudinal Gaussian spine weight field** with smooth shoulder/tail ramps (`MaxWeightMismatch <= 0.006`), `Auto Normalize`, `Limit Total = 4`, `Clean (0.001)`, and `Normalize All`. This guarantees fins curve smoothly with the body during `Swim_Loop` and `Flop_Loop` without rigid plank drift or self-clipping.
  - Only rigid facial details (eyes, catchlights, barbels, nose tip, `y <= j0`) stay locked `1.0` to `Spine_Head`.
- **Rotation-Only Actions (30 FPS, 2 shared Blender 5.3 Slotted Actions `Swim_Loop` & `Flop_Loop`, zero stray `.001` clutter, analytic `BEZIER` tangents, `0` non-zero bone translation curves, `CFrame.identity` rest pose on export):**
  - `Swim_Loop` (**exact 30 frames `1..30` / 1.0s seamless BCF glide**, zero duplicate frame `31`): strictly **yaw-only (`Z`)** traveling S-wave tuned per archetype:
    - `Oval` (`Sardine`, `Herring`): `3.4° / 9.2° / 17.5° / 26.5°` @ `0° / -60° / -125° / -190°`
    - `Slender` (`Minnow`, `Anchovy`, `Smelt`): `4.0° / 11.0° / 19.5° / 27.5°` @ `0° / -62° / -128° / -194°`
    - `Disky` (`Perch`, `Carp`, `Sunfish`, `Bluegill`): `2.8° / 7.6° / 15.8° / 25.0°` @ `0° / -58° / -122° / -188°`
    - `Bottom` (`Goby`): `3.0° / 9.0° / 18.0° / 26.8°` @ `0° / -60° / -125° / -190°`
  - `Flop_Loop` (**exact 24 frames `1..24` / 0.8s C-start struggle**, zero duplicate frame `25`): periodic cubic Hermite C-start phases — compressed anticipation coil (`f1–5`) → explosive asymmetric multi-axis snap (`yaw ±15°→±50°`, `pitch ±13°/±20°/±15°/±11°`, `roll ±40°→±4°`) → counter-rebound (`f13–24`) with trailing `Spine_Tail` (`+1.6f`) and `Tail_Fin` (`+2.8f`) whip follow-through.
- **FBX Export Settings:** `add_leaf_bones=False`, `use_armature_deform_only=True`, `bake_anim=True`, `bake_anim_use_nla_strips=True`, `bake_anim_use_all_actions=False`, `bake_anim_simplify_factor=0.0`, pose bones reset to exact `CFrame.identity` at frame `0`, verified by round-trip FBX re-import.

## 6. Studio Asset Paths, Streaming & Runtime Animation Wiring

- **Hero Fish Templates (`10`, `ModelStreamingMode = Atomic`):** `ReplicatedStorage/Assets/FishModels/Common/Fish_<Id>` (`Fish_Anchovy` … `Fish_Sunfish`), `PrimaryPart = MeshPart`, `Color = (1, 1, 1)`, `SmoothPlastic`, `Anchored = true`, `CanCollide/CanQuery/CanTouch/CastShadow = false`, `AnimationController + Animator`.
- **Shadow Proxy Templates (`4`, `ModelStreamingMode = Atomic`):** `ReplicatedStorage/Assets/ShadowModels/Shadow_<Group>` (`Shadow_Oval`, `Shadow_Slender`, `Shadow_Disky`, `Shadow_Bottom`).
- **Shared Studio Fallback Clips (`ReplicatedStorage/Assets/Animations`):** Clean `Swim_Loop` (`Priority = Movement`, `Loop = true`) and `Flop_Loop` (`Priority = Action`, `Loop = true`) `KeyframeSequence`s.
- **Shared Animation Constants (`FishConfig.Animations`):**
  - `SwimLoop`: `rbxassetid://PASTE_SWIM_LOOP_ID` *(in Studio, `FishVisualRigUtil` automatically falls back via `RunService:IsStudio()` + `KeyframeSequenceProvider:RegisterKeyframeSequence(...)` until numeric published IDs are pasted for live servers)*
  - `FlopLoop`: `rbxassetid://PASTE_FLOP_LOOP_ID` *(same Studio fallback)*
- **Runtime Wiring (`FishVisualRigUtil`, `FishShadowVisualController`, `ShowcaseVisualController`, `NetVisualController`):**
  - `MODEL_FORWARD_OFFSET = CFrame.identity` (`-Z` forward, `+Y` up directly). Move skinned `MeshPart` (`PrimaryPart`) via `CFrame` / `workspace:BulkMoveTo` in `RenderStepped`.
  - **Idle/Hover Cadence (`FishVisualRigUtil.ComputeSwimSpeed`):** Smooth speed curve from `0.42` idle/hover floor → `1.00` cruise → `1.95+` burst/dart, multiplied by species `BaseAnimSpeed` and inverse size-tier/size-class/trophy weight (`Small` faster, `Colossal`/Trophy heavier), smoothed exponentially via `SetSwimSpeed(handle, speed, dt)`.
  - **Procedural Turn Curvature (`RunService.PreSimulation`):** Centralized, leak-free `PreSimulation` loop applies rotation-only horizontal yaw (`CFrame.Angles(0, 0, flexRad)`) to `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` per archetype stiffness (`Slender ±22°`, `Oval ±18°`, `Bottom ±16°`, `Disky ±13°`). `Spine_Head` is never mutated (eyes/snouts stay locked), and turn flex auto-damps to `0` in `Flop` mode.
  - **Surface Shadow & Underwater Hero Alignment (`FishShadowVisualController`):** Shadows sit flush on `Y = 0` (`SHADOW_SURFACE_Y = 0.015`, level `pitch = 0 / roll = 0`, exact same XZ as the fish, `0.36` shadow-only / `0.50` hero-active transparency), while nearby 3D hero swimmers (`MAX_VISIBLE_HERO_SWIMMERS = 6`) glide cleanly inside the `Y = 0` water plane directly beneath the shadow (`heroY = -(heroHalfH + shadowHalfH) + bobY`).
  - Scale rigged clones uniformly via `Model:ScaleTo(...)` and render mutations via `Highlight` (`DepthMode.Occluded`) + sparkle particles without mutating `MeshPart.TextureID`. Unmodeled rarities (`Uncommon`–`SuperRare`) fall back automatically to procedural visuals.

## 7. External Generator & Asset Paths

- **Generator Script:** `assets/blender/common_fish/generate_common_fish.py`
- **Palette Texture:** `assets/blender/common_fish/textures/common_fish_palette.png`
- **Hero FBXs (×10):** `assets/blender/common_fish/fbx/hero/Fish_<Id>.fbx`
- **Shadow Proxy FBXs (×4):** `assets/blender/common_fish/fbx/shadow/Shadow_<Group>.fbx`
- **Master Scene & QA Outputs:** `assets/blender/common_fish/common_fish_batch.blend`, `common_fish_manifest.json`, `renders/common_fish_contact_sheet.png`, `renders/common_fish_animation_qa.png`

```powershell
py ".agents\skills\blender-lpm-skill\scripts\bl.py" --script "assets\blender\common_fish\generate_common_fish.py"
```

## Related Docs
- [[Fish_Roster]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Hybrid World Art and Asset Pipeline Reference]]
- [[Sprint Board]]

---

<!-- SOURCE: myrobloxgame/docs/04_Tech/DataStore Persistence.md -->

---
title: DataStore Persistence
status: active
area: tech
updated: 2026-12-13
---

# DataStore Persistence

## 1. Overview & Design Goals
`DataStorePersistenceService` (`ServerScriptService/Economy/DataStorePersistenceService`) hydrates and persists `PlayerInventoryService` profiles across sessions using `DataStoreService`, with an explicit `IsProfileLoaded(player)` gate guarding mutations and net casts until hydration finishes. See [[Concept_Summary]], [[Economy and Showcase System]], [[Net Progression and Shop]], and [[RemoteEvent Contracts]].

- **Zero Extra Persistence Remotes:** Hydration updates `PlayerInventoryService` and pushes state cleanly through `EconomyStateChanged`, `StoryStateChanged`, `RecordBoardUpdated`, and player attributes.
- **Anti-Data-Loss First:** Never overwrites cloud data if initial load failed, prevents gameplay until hydration succeeds, locks profiles across servers, and flushes cleanly on leave and server shutdown.

---

## 2. Store Config & Saved Schema (`schemaVersion = 1`)
- **DataStore Name:** `"PlayerProfile_v1"`
- **Key Format:** `"Player_" .. tostring(player.UserId)`

| Field | Type | Default | Description |
|---|---|---|---|
| `schemaVersion` | `number` | `1` | Version integer for forward migration helpers on load. |
| `coins` | `number` | `0` | Non-negative integer Coins balance (mirrored to `leaderstats.Coins`). |
| `fishBag` | `SavedFishEntry[]` | `{}` | Active bag fish (live cap `100` + `+2` per `highestLicenseLevel > 1` + `CargoHold * 15`; load preserves up to `math.max(bagCapacity, 300)`); each stores `uid`, `fishId`, `rarity`, `weight`, `sizeTier`, `oddsDenom`, `mutations`, `value`. |
| `showcaseSlots` | `SavedShowcaseSlot[]` | 3 empty slots | Slots `1..3`; each stores `slotIndex`, optional `fish`, `storedCoins` (odds-linked `Coins/sec` rate & `40m` / `2400s` cap), and `lastSavedAt` (`os.time()`). |
| `ownedNets` | `string[]` | `{ "Twine" }` | Unlocked net IDs (`"Twine"`, `"Rope"`, `"Reed"`, ...); see [[Net Progression and Shop]]. |
| `equippedNetId` | `string` | `"Twine"` | Currently equipped net ID. |
| `ownedBoats` | `string[]` | `{}` | Unlocked boat IDs (`"Rowboat"`, `"Dinghy"`); see [[Boats and Travel]]. |
| `equippedBoatId` | `string?` | `nil` | Currently equipped boat ID. |
| `fishBook` | `SavedFishBook` | `{ entries = {}, claimedMilestones = {} }` | Per-species discovery records (`count`, `bestWeight`, `bestSizeTier`, `mutations`, `rewardClaimed`) and claimed milestone IDs; see [[Fish Book]]. |
| `license` | `SavedLicense` | `{ level = 1, xp = 0 }` | Fishing License level (`1..50`) and current level XP; see [[Fishing License]]. |
| `highestLicenseLevel` | `number` | `1` | Peak License level reached across all Rebirths (`1..50`), preserving base Bag Capacity after Rebirth. |
| `rebirths` | `number` | `0` | Completed Rebirth count (`Lv. 10` + `120` catches for R1; `+0.03x` permanent luck & `+1` extra max upgrade level per Rebirth). |
| `dailyTasks` | `SavedDailyTasks` | Current UTC day's 3 tasks | Active UTC `dayKey`, 3 task entries (`id`, `progress`, `claimed`), and `bonusClaimed`; see [[Daily Tasks]]. |
| `quests` | `SavedQuests` | `{ activeQuestIds = {}, completedQuestIds = {} }` | Accepted active quest IDs and completed NPC quest IDs; see [[Island NPC Quests]]. |
| `cosmetics` | `SavedCosmetics` | `{ ownedCosmetics = {}, equippedCosmetics = {} }` | Unlocked cosmetic IDs and equipped slot map (`netSkin`, `boatTrim`, `title`); see [[Cosmetic Shop]]. |
| `netUpgrades` | `{ [netId]: { [statId]: number } }` | `{}` | Per-net stat upgrade levels (`Size`, `Reach`, `HaulSpeed`, `Luck`), clamped to each net tier's cap (`Twine`: 2, `Rope`: 3, `Reed`: 4); see [[Upgrades]]. |
| `boatUpgrades` | `{ [boatId]: { [upgradeId]: number } }` | `{}` | Per-boat upgrade levels (`Engine`, `CargoHold`, `Cabin`), clamped to each boat tier's cap (`Rowboat`: 2, `Dinghy`: 4); see [[Upgrades]]. |
| `showcaseUpgradeLevel` | `number` | `0` | Home Dock Showcase Pools upgrade level (`0..5`, +10%/lv passive rate & cap); see [[Upgrades]]. |
| `records` | `SavedCareerRecords` | `{ totalHauls = 0, totalCatches = 0, perfectChallenges = 0, heaviestWeightKg = 0, heaviestSpeciesId = nil, bestValueCoins = 0, bestValueLabel = nil }` | Lifetime angler career statistics & personal bests synced via `EconomyStateChanged.records`. |
| `baitCharges` | `{ [baitId]: number }` | `{}` | Remaining charges per Coin-purchased bait/chum ID (`0..50`); see [[Economy and Showcase System]]. |
| `equippedBaitId` | `string?` | `nil` | Currently active equipped bait ID (auto-cleared when charges hit `0`). |
| `netEnchants` | `{ [netId]: { unlockedSlots: number, slots: { [slotKey]: string } } }` | `{}` | Per-net unlocked enchant slot counts (`1..3`) and rolled enchant IDs (stored with JSON-safe string slot keys `"1"`–`"3"`); see [[Upgrades]]. |
| `weeklyTasks` | `SavedWeeklyTasks` | Current UTC week's 3 tasks | Active 7-day UTC `weekKey`, 3 weekly task entries (`id`, `progress`, `claimed`), and `bonusClaimed`; see [[Daily Tasks]]. |
| `pity` | `SavedPityState` | `{ rarityDryStreak = 0, mutationDryStreak = 0 }` | Server-only Fair-Odds Pity dry-streak counters (clamped `0..999`); drives soft luck/chance ramps & hard floors without extra remotes. |
| `story` | `SavedStoryState` | `{ unlockedIds = {}, completedIds = {} }` | Unlocked and watched/completed Season 1 episode IDs (`"S1_E01"`..`"S1_E24"`); see [[Story System]]. |
| `savedAt` | `number` | `os.time()` | Last successful save Unix timestamp. |

### Load Reconciliation & Offline Showcase Accrual
- Backfills missing fields from defaults and runs versioned migrations when `schemaVersion < CURRENT_SCHEMA_VERSION`.
- Future Update 1+ systems (such as home dock decor from [[Roadmap]]) will extend `PlayerProfile` via `schemaVersion` migration.
- Validates every `fishId` against `FishConfig` (transparently migrating retired prototype fish IDs to canonical IDs via `FishConfig.LegacyIdMigrations` and marking `dirty = true` to persist migrated IDs), validates fish mutations against the full 10-mutation pool in `FishConfig.Mutations`, and validates every `netId` against `NetConfig` (including all `7` active ladder nets `Twine`–`Silver` and all `8` Special Side Nets `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`; always ensures `"Twine"` is owned and falls back to `"Twine"` if `equippedNetId` is invalid or unowned).
- Reconciles `fishBook` safely for legacy profiles: initializes empty `entries` and `claimedMilestones` when absent, resolves and merges retired prototype fish IDs via `FishConfig.ResolveId` (`count` summed, `bestWeight` clamped against `0.65x..3.00x` size bounds & maxed, optional `bestSizeTier`, valid mutations deduplicated, `rewardClaimed` OR'd), validates `claimedMilestones`, and backfills any already-owned `fishBag` or `showcaseSlots` species as discovered (`dirty = true` when migrated/backfilled). Legacy fish without `sizeTier` / `oddsDenom` default cleanly to `"Normal"` and `FishConfig.ComputeCatchOdds`.
- Reconciles `license`, `highestLicenseLevel`, and `rebirths` safely for legacy profiles: defaults `license` to `{ level = 1, xp = 0 }` when absent, clamps `level` to `[1, 50]` and `xp` to `[0, xpToNext - 1]` (`0` at `level == 50`), reconciles `rebirths` (`0..20`) **before** per-net/boat/showcase upgrades so Rebirth extra max levels aren't truncated, clamps `highestLicenseLevel` to `[level, 50]`, recomputes peak-level-scaled `bagCapacity`, and mirrors `LicenseLevel`, `HighestLicenseLevel`, and `Rebirths` on the `Player` instance.
- Reconciles `dailyTasks` safely for legacy profiles and day rollovers: generates 3 fresh tasks for `math.floor(os.time() / 86400)` whenever `dailyTasks` is absent or saved `dayKey` differs from today's UTC key (`dirty = true`), otherwise validates each saved task ID against today's deterministic 3-task set, clamps `progress` to `[0, target]`, and sanitizes `claimed` / `bonusClaimed`.
- Reconciles `quests` safely for legacy profiles: defaults `{ activeQuestIds = {}, completedQuestIds = {} }` when absent, strips unknown quest IDs against `NpcQuestsConfig`, deduplicates entries, ensures completed quests cannot remain active, and enforces at most 1 active quest per NPC (`dirty = true` when sanitized).
- Reconciles `cosmetics` safely for legacy profiles: defaults `{ ownedCosmetics = {}, equippedCosmetics = {} }` when absent, strips unknown IDs against `CosmeticsConfig`, deduplicates `ownedCosmetics`, clears any unowned or slot-mismatched `equippedCosmetics` entries (`dirty = true` when sanitized), and mirrors `EquippedNetSkin`, `EquippedBoatTrim`, and `EquippedTitle` on the `Player` instance.
- Reconciles `netUpgrades`, `boatUpgrades`, and `showcaseUpgradeLevel` safely for legacy profiles:
  - Migrates legacy `statUpgrades.ShowcaseYield` into `showcaseUpgradeLevel` (`[0, 5]`) when `showcaseUpgradeLevel` is absent, and cleanly drops deprecated flat `statUpgrades` / flat `boatUpgrades` keys (`dirty = true`).
  - Migrates `"Bamboo"` → `"Reed"` inside `netUpgrades` via `NetConfig.ResolveId`, strips unknown net/boat/stat/upgrade IDs against `UpgradesConfig`, and clamps finite integer levels to each tier's `MaxLevel` (`Twine`: 2, `Rope`: 3, `Reed`: 4; `Rowboat`: 2, `Dinghy`: 4).
  - Hydrates `netUpgrades`, `boatUpgrades`, and `showcaseUpgradeLevel` **before** `fishBag` (so equipped `CargoHold` adds to `bagCapacity`) and `showcaseSlots` (so `showcaseUpgradeLevel` scales `coinsPerSecond` and `maxStoredCoins`), and mirrors `EquippedNetSizeBonus`, `EquippedNetReachBonus`, and `BoatUpgradesVersion` on the `Player` instance. `fishBag` hydration preserves up to `math.max(bagCapacity, 300)` saved entries so temporarily equipping a lower-capacity boat never truncates saved fish on rejoin (live catches remain capped at `bagCapacity`).
- Reconciles `records` safely for legacy profiles: initializes zeroed defaults (`totalHauls`, `totalCatches`, `perfectChallenges`, `heaviestWeightKg`, `heaviestSpeciesId`, `bestValueCoins`, `bestValueLabel`), clamps counts/coins/weights to finite non-negative bounds, validates `heaviestSpeciesId` through `FishConfig.ResolveId`, and backfills heaviest/best-value records from existing `fishBag` and `showcaseSlots` entries when `records` is absent.
- Reconciles `baitCharges` & `equippedBaitId`: strips unknown bait IDs against `BaitConfig`, clamps finite charge counts to `[0, spec.MaxStack]`, and clears `equippedBaitId` if invalid or if `baitCharges[equippedBaitId] <= 0`.
- Reconciles `netEnchants`: resolves net IDs via `NetConfig.ResolveId`, clamps `unlockedSlots` to `[0, EnchantsConfig.GetMaxSlotsForNet(netId)]`, validates slot indices against `1..unlockedSlots` and enchant IDs against `EnchantsConfig`, strips duplicate enchants on the same net, and stores slot keys as JSON-safe strings (`"1"`–`"3"`).
- Reconciles `weeklyTasks`: generates 3 fresh License-gated tasks for `math.floor(os.time() / 604800)` whenever absent or stale, otherwise preserves valid saved entries for the active `weekKey` and clamps `progress` to `[0, target]`.
- Reconciles `pity` safely for legacy profiles: defaults missing fields to `{ rarityDryStreak = 0, mutationDryStreak = 0 }`, clamping finite integers to `[0, 999]` (`dirty = true` if sanitized).
- Reconciles `story` safely for legacy profiles: defaults `{ unlockedIds = {}, completedIds = {} }`, filters IDs against `StoryEpisodesConfig.ById`, preserves `StoryEpisodesConfig.Order`, deduplicates entries, and ensures every `completedId` also appears in `unlockedIds` (`dirty = true` when repaired). See [[Story System]].
- Recomputes `coinsPerSecond` (`math.clamp(math.floor(math.sqrt(oddsDenom) + 0.5), 1, 25000)` scaled by `showcaseUpgradeLevel`, with `FishConfig.ComputeCatchOdds` fallback when `oddsDenom` is absent on legacy entries) and `maxStoredCoins` (`math.max(500, rate * 2400)`, 40-minute fill window) server-side from `EconomyConstants` and `showcaseUpgradeLevel`.
- Grants capped offline showcase earnings on join: adds `math.floor(coinsPerSecond * math.clamp(os.time() - lastSavedAt, 0, 86400))` to `storedCoins` (capped at `24h` offline elapsed via `SHOWCASE_MAX_OFFLINE_SECONDS` and `maxStoredCoins`).

---

## 3. Reliability, Retries, & Save Lifecycle

```mermaid
flowchart LR
    Join["PlayerAdded"] --> Load["UpdateAsync acquire session lease (3x retry)"]
    Load -->|Success / New| Hydrate["Hydrate Profile + Sync Client"]
    Load -->|Outage / foreign lock| Guard["Reject session; no unsaved play"]
    Hydrate --> Mutate["Gameplay Mutations (dirty = true)"]
    Mutate --> Auto["Autosave + lease renewal (every 60s)"]
    Mutate --> Leave["PlayerRemoving Flush"]
    Mutate --> Close["BindToClose Parallel Flush"]
```

- **`pcall` + Retry Backoff:** DataStore lease acquisition and writes wrap `UpdateAsync` in `pcall` with up to `3` attempts (`0.5s`, `1.5s`, `3.0s` backoff).
- **Explicit failure behavior:** If live DataStore initialization or profile loading fails, the profile remains unavailable and the player is asked to reconnect. Unsaved default profiles are never treated as successful loads or saves. Memory-only play is enabled only for the documented Studio fallback.
- **Cross-server session lease:** Each loaded profile stores an internal `__sessionLock` containing server identity, a unique token, and expiry time. Acquisition rejects a live foreign lease; saves require the current token and renew expiry; a 60-second loop renews active leases; PlayerRemoving and shutdown release the lease. Expired leases allow recovery after a crashed server. The internal field is stripped before hydration, preserving the existing `PlayerProfile_v1` fields and migrations.
- **Lease loss:** A failed renewal ends the player's session rather than allowing further unsaved progression.
- **Dirty Flag & `isSaving` Lock:** Inventory, coin, showcase, and net-shop mutations mark `profile.dirty = true`. A per-player `isSaving` flag prevents overlapping autosave and `PlayerRemoving` writes.
- **Save Triggers:**
  1. **Periodic Autosave and Lease Renewal:** Every `60s`, renews active profile leases and flushes loaded, non-failed, `dirty` profiles with slight stagger between players.
  2. **Session Exit (`PlayerRemoving`):** Immediately flushes if `loaded and not loadFailed and dirty`, then clears the session.
  3. **Server Shutdown (`game:BindToClose`):** Launches parallel flushes for all remaining dirty profiles and waits until complete (capped at `25s` in live servers or `10s` in Studio).

---

## 4. Graceful Studio Fallback (API Services Disabled)
When `RunService:IsStudio()` is true and Roblox rejects DataStore access (e.g., Studio API Services are disabled or the place is not published to a Universe):
1. Detect the API-disabled / unpublished error cleanly inside the first `pcall`.
2. Switch `DataStorePersistenceService` to **Memory-Only Studio Mode** for the remainder of the session.
3. Emit one clear `warn(...)` explaining how to enable `Game Settings → Security → Enable Studio Access to API Services` (and publish the place if needed) instead of throwing errors or delaying playtest stop.

---

## 5. Phase 1 Verification Status (2026-12-13)

See [[Release Validation Phases]] for the consolidated four-phase status. This section is the detailed evidence record for Phase 1 persistence checks.

- **Passed (Studio Isolated Tests & Staging Cloud DataStore — Private Staging Universe `10786649887` / Place `91883509902622`):**
  - **Isolated unit tests (`ServerStorage.UnitTest.RunUnitTest`):** **`14/14` passed (`0` failed)** in fresh Server VM, including shutdown flush-before-release ordering, concurrent in-flight save wait, and retaining the lease when a shutdown flush fails.
  - **Real Server VM serialization/migration (`EconomyDebug:Invoke("TestPersistenceRoundTrip")`):** Verified `schemaVersion = 1` snapshot/hydration, unknown net/boat stripping, legacy migration flag, and offline showcase accrual (`600 / 2400`).
  - **Direct Cloud `ProfileSessionStore` lease tests (`P1L_ec4f16ca-d254-49ac-8631-0e48a8a2e1ee`, `Player_-900001`, and `P1C2_2c44578a`):** Passed acquire, active foreign lease rejection, expired lease recovery, stale-owner `Write`/`Renew`/`Release` rejection (`false`), owner write, and clean release (all keys left `UNLOCKED`).
  - **Root cause diagnosed & fixed on staging (`Player_3423150293`):**
    1. **Production `FlushPlayer` / `BindToClose` shutdown race (`PlayerInventoryService.luau` + `DataStorePersistenceService.luau`):** `FlushPlayer` checked `not profile.dirty` before `if profile.isSaving` while clearing `profile.dirty = false` prior to yielding in `SavePlayerData`. Fixed by waiting on `profile.isSaving` before checking `not profile.dirty`, deduplicating concurrent `ReleasePlayerSession` calls via `releasingUsers`, extracting `DataStorePersistenceService.RunShutdownFlush` for `BindToClose`, and raising `BIND_TO_CLOSE_TIMEOUT_STUDIO` from `3s` to `10s`.
    2. **Studio test hook race (`PlayerInventoryService.luau` `EconomyDebug`):** Added `profile.loaded and not profile.loadFailed` guards to mutating debug actions and Studio-only readiness diagnostics (`loaded`, `loadFailed`, `dirty`, `isSaving`, `fishCount`, `memoryOnlyMode`) to `GetProfileSummary`.
  - **Post-fix staging cloud player-profile round-trip & `PlayerRemoving`/reconnect (`Player_3423150293`):** Passed across consecutive sessions (ending at `coins = 2185, fishBagLen = 2, UNLOCKED`), with `PlayerRemoving` + concurrent `BindToClose` finishing cleanly (`1.24s–1.92s`, `remaining = 0`).
  - **Check 1 — Isolated `BindToClose`-first shutdown (`Player_-902413` + unit tests):**
    - Real Roblox `game:BindToClose` callback executed `DataStorePersistenceService.RunShutdownFlush` on dedicated staging key `Player_-902413` (no `PlayerRemoving` event possible for `-902413`; pre-stop cloud state was `coins = nil, LOCKED`). On Stop Play Solo, `BindToClose` itself initiated `SavePlayerData` (`wrote = true`) and `ReleasePlayerSession` (`released = true`, `1.76s`, `remaining = 0`), leaving `Player_-902413` at `schema = 1, coins = 902, savedAt = 1797145267, testTag = BindToClose_First, UNLOCKED`.
    - Confirmed by `2` new isolated shutdown coordination unit tests (`13/13` passed).
  - **Check 2 — Active lease conflict & active-session lease loss (`Player_3423150293` + `P1C2_2c44578a`):**
    - **Join conflict:** With foreign lock `staging-foreign-server-A` active on `Player_3423150293`, Play Solo retried 3 times (`Load failed ... Profile is locked by another active server session`), set `loadFailed = true`, kicked with `"Your fishing data could not be loaded. Please reconnect in a moment; your saved progress is safe."`, and left both the foreign lock and `coins = 2185` untouched.
    - **Active-session lease loss:** After injecting a staging-only foreign takeover lock while Play Solo was connected, the live 60s renewal loop detected `RenewPlayerSession == false`, logged `Persistence session lock lost for 3423150293; ending session`, kicked with `"Your data session moved to another server. Please reconnect so your progress stays safe."`, and refused to release the foreign lock (`released = false`).
    - **Expired-lease recovery & stale-token write rejection:** After the foreign TTL expired, Play Solo recovered `Player_3423150293` cleanly (`loaded = true, coins = 2185, fishCount = 2`); `P1C2_2c44578a` verified `staleWriteA = false, staleRenewA = false, staleReleaseA = false, finalCoins = 42, UNLOCKED`.
  - **Check 3 — Real 60-second autosave & lease renewal (`Player_3423150293`):**
    - Baseline `coins = 2125`, `savedAt = 1797144520`, `lockExpiresAt = 1797144940`; mutated `+60` coins -> `2185` (`dirty = true`).
    - After running `68s` uninterrupted (`now = 1797144774 -> 1797144862`), autosave/renewal updated cloud without stopping Play Solo (`coins = 2185`, `savedAt = 1797144821` [`+301s`], `lockExpiresAt = 1797145001` [`+61s`], memory `dirty = false`, `playerStillConnected = true`, zero warnings). Clean stop released lock (`UNLOCKED`) and immediate reconnect hydrated `coins = 2185, fishCount = 2, dirty = false`.
  - **Project build check:** `argon build robloxgame.project.json` (`Argon 2.0.29`) succeeded cleanly (`exit 0`).
- **Remaining Blockers Before Final Phase 1 Sign-Off (Attempted 2026-12-13, Both Pending):**
  - **Check A — True two-server Cloud DataStore lease test (Pending):** Attempted launching a second independent `RobloxStudioBeta.exe` process both bare (`PID 21896`) and with `--task EditPlace --placeId 91883509902622 --universeId 10786649887` (`PID 15988`); Windows Roblox Studio handed off to the existing Studio instance (`PID 18684`, `studio_id = 74bba38f-b117-4009-bfc4-9e1aa256a2e0`) and exited, leaving only one connected Studio process (`list_roblox_studios` returned 1 instance). Live Roblox cloud servers on `91883509902622` still run the older `2026-12-13T06:07:42Z` published build (predating commit `0a86d4d` and uncommitted fail-closed shutdown fixes), and publishing is not approved yet. Requires publishing the current staging build and running two independent live staging server processes (with distinct `JobId`s).
  - **Check B — Real-player controlled server shutdown (Pending):** Triggering a controlled server shutdown via Roblox server-management controls (`Shut Down All Servers` / `Migrate to Latest Update` / Open Cloud `restartServers`) requires (1) publishing the latest staging build to private staging Place `91883509902622` (currently `updateTime = 2026-12-13T06:07:42.085Z`), (2) a live staging server joined by a dedicated staging test account (keeping `Player_3423150293` untouched per staging rules), and (3) Creator Dashboard shutdown action or granted Open Cloud write scope (`open_cloud_invoke` currently lacks `universe-place:read` / server-restart scopes). Studio Play Solo Stop always fires `PlayerRemoving` ahead of `BindToClose` for real `Players` instances and cannot prove `BindToClose`-first ordering.
  - Shutdown and player-leave diagnostics count successful flush/release callback returns (`flushCallsSucceeded` / `releaseCallsSucceeded`). A successful flush callback can be a no-op when the profile is clean, so those counters do not represent the number of DataStore writes.
  - On a failed leave/shutdown flush, the session lease is retained until its 180-second expiry rather than released immediately. This avoids another session loading the older snapshot while the previous server still has an unsaved profile; the player may need to reconnect after the lease expires.

---

<!-- SOURCE: myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md -->

---
title: RemoteEvent Contracts
status: active
area: tech
updated: 2026-12-09
---

# RemoteEvent Contracts

Architecture and client/server networking contracts for the codebase. Per project rules, full Luau scripts live on disk in `src/` synced to Roblox Studio—this note documents structure, schemas, validation, and message flow only.

---

## 1. Networking Principles & Folder Layout
- **Server-Authoritative:** The client handles input capture, HUD updates, and local VFX/net arc interpolation. The server owns the casting state machine, auto-aim validation, soak/haul timers, fish/mutation RNG, and inventory updates.
- **Studio Hierarchy:**
  - `ReplicatedStorage/Remotes/NetCasting/` — Net casting & auto-recast remotes
  - `ReplicatedStorage/Remotes/FishShadows/` — Fish shadow snapshot, spawn, roam, stock, and despawn sync
  - `ReplicatedStorage/Remotes/Economy/` — Inventory sync, Selling NPC, Showcase Slots, and Net Shop
  - `ReplicatedStorage/Remotes/Boats/` — Boat purchasing, equipping, and spawn/despawn
  - `ReplicatedStorage/Remotes/World/` — Day/Night clock, Tide, and Weather state sync
  - `ReplicatedStorage/Remotes/Story/` — Season 1 story episode sync, completion, and Journal replay
  - `ReplicatedStorage/Shared/` — Shared read-only config tables (`NetConfig`, `CastingConstants`, `FishConfig`, `EconomyConstants`, `BoatConfig`, `DailyTasksConfig`, `WeeklyTasksConfig`, `WorldEnvironmentConfig`, `WorldEventConfig`, `NpcQuestsConfig`, `CosmeticsConfig`, `UpgradesConfig`, `EnchantsConfig`, `BaitConfig`, `StoryEpisodesConfig`)

---

## 2. Net Casting RemoteEvents (`ReplicatedStorage/Remotes/NetCasting`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestCast` | `Client → Server` | Request a new net cast from dock or boat. | `mode: "Easy" \| "Challenge"`, `targetPos: Vector3?`, `suggestedShadowId: string?`, `aimDirection: Vector3?` |
| `RequestCancelCast` | `Client → Server` | Cancel an active `Casting` or `Soaking` session. | `reason: "PlayerCancel" \| "Unequip"?` |
| `SetAutoCast` | `Client → Server` | Toggle the AFK auto-recast loop on or off. | `enabled: boolean` |
| `SubmitChallengeTiming` | `Client → Server` | Submit timing-bar release during a `Challenge` cast. | `cycleId: number` |
| `CastStateChanged` | `Server → Client` *(owner)* | Sync authoritative state, timing window/grade, resisting flag, co-op bonus, and error codes to owner HUD. | `state`, `mode?`, `cycleId?`, `targetPos?`, `duration?`, `caughtCount?`, `capacity?`, `autoCastEnabled`, `isResisting?`, `challengeWindow?`, `challengeGrade?`, `coop?`, `errorCode?` |
| `HaulCompleted` | `Server → Client` *(owner)* | Notify owner of committed catches after `Hauling` finishes. | `catches: CatchEntry[]`, `usedPity: boolean`, `mode?`, `challengeGrade?`, `bonusCatches?`, `autoSoldCount?`, `autoSoldCoins?` |
| `NetVisualSync` | `Server → AllClients` | Replicate lightweight cast/splash/haul animations across all nearby players. | `playerId: number`, `action`, `netId: string`, `originPos?`, `targetPos?`, `duration?`, `previewCatches?` |

### Payload Schemas

#### `RequestCast` (`Client → Server`)
- `mode`: `"Easy" | "Challenge"` (`"Challenge"` disables `autoCastEnabled` and opens a server-validated timing window).
- `targetPos` *(optional)*: World position from the client's landing-zone preview; server validates finiteness, clamps horizontal distance to `[MIN_CAST_DISTANCE, net.Reach]`, snaps to nearby shadows within `AIM_SHADOW_SNAP_RADIUS`, and verifies water surface hit.
- `suggestedShadowId` *(optional)*: ID of the shadow the client noticed; server verifies existence and range.
- `aimDirection` *(optional)*: Unit hint vector for forward bias; server clamps/normalizes and falls back to character/boat look vector.

#### `SubmitChallengeTiming` (`Client → Server`)
- `cycleId`: Finite integer matching the player's active `Challenge` cast cycle. Evaluated server-side against `workspace:GetServerTimeNow()` to grade `"Perfect" | "Good" | "Miss"` once per cast.

#### `RequestCancelCast` (`Client → Server`)
- `reason` *(optional)*: `"PlayerCancel"` or `"Unequip"`. Valid only during `Casting` or `Soaking`.

#### `SetAutoCast` (`Client → Server`)
- `enabled`: `boolean`. Server updates player session flag and emits `CastStateChanged` with the current state and updated `autoCastEnabled`.

#### `CastStateChanged` (`Server → Client`, owner only)
- `state`: `"Idle" | "Casting" | "Soaking" | "Hauling" | "Cooldown"`
- `mode` *(optional)*: `"Easy" | "Challenge"`
- `cycleId` *(optional)*: `number` monotonic cycle ID for the active cast
- `targetPos` *(optional)*: `Vector3` resolved water splash point.
- `duration` *(optional)*: `number` (seconds) for current phase (`CastDuration`, `MaxSoakTime`, `HaulDuration`, or `Cooldown`).
- `caughtCount` *(optional)*: `number` updated on each catch tick during `Soaking`.
- `capacity` *(optional)*: `number` equipped net capacity.
- `autoCastEnabled`: `boolean`
- `isResisting` *(optional)*: `boolean` (`true` when targeting a resisting predator shadow in Challenge Mode)
- `challengeWindow` *(optional)*: `{ startTime: number, duration: number, targetCenter: number, perfectHalfWidth: number, goodHalfWidth: number, isResisting?: boolean }`
- `challengeGrade` *(optional)*: `"Perfect" | "Good" | "Miss"`
- `coop` *(optional)*: `{ crewAllies: number, sameBoatAllies: number, sharedAllies: number, bonusLuckPct: number, intervalReductionPct: number, mutChanceBonusPct: number }` *(refreshed for the owner and affected boatmates on cast/soak/haul/idle or seat transitions and when live bonuses change; `crewAllies` equals `sameBoatAllies`)*
- `errorCode` *(optional)*: `"NO_WATER_IN_RANGE" | "BOAT_MOVING_TOO_FAST" | "BUSY" | "INVALID_NET" | "INVENTORY_FULL" | "TETHER_BROKEN"`

#### `HaulCompleted` (`Server → Client`, owner only)
- `catches`: array of `{ uid: string, fishId: string, rarity: string, weight: number, mutations: string[], estimatedValue: number }`
- `usedPity`: `boolean` (`true` if the pity floor awarded 1 Common fish on an empty soak).
- `mode` *(optional)*: `"Easy" | "Challenge"`
- `challengeGrade` *(optional)*: `"Perfect" | "Good" | "Miss"`
- `bonusCatches` *(optional)*: `number` bonus catches rolled from Challenge Mode timing rewards.
- `autoSoldCount` *(optional)*: `number` unmutated `Common`/`Uncommon` fish auto-sold on haul via `AutoSellWeave`.
- `autoSoldCoins` *(optional)*: `number` Coins credited from `AutoSellWeave` on haul.

#### `NetVisualSync` (`Server → AllClients`)
- `playerId`: `number` (`Player.UserId`)
- `action`: `"Cast" | "Splash" | "Haul" | "Cancel"`
- `netId`: `string` (`"Twine" | "Rope" | "Reed"`, extensible to all 7 launch nets in [[Concept_Summary]])
- `originPos` *(optional)*: `Vector3`
- `targetPos` *(optional)*: `Vector3`
- `duration` *(optional)*: `number`
- `previewCatches` *(optional, included on `action == "Haul"`)*: array of up to `3` `{ fishId: string, sizeTier?: string, mutations?: string[] }` entries used by `NetVisualController` to render 3D caught fish crossfading `Swim_Loop → Flop_Loop` as the net rises above `Y = 0`.

---

## 3. Fish Shadow RemoteEvents (`ReplicatedStorage/Remotes/FishShadows`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestShadowSnapshot` | `Client → Server` | Request active shadow & hotspot state once client listeners are ready. | *(empty / optional `{}`)* |
| `ShadowSnapshot` | `Server → Client` *(owner)* | Hydrate all currently active shadows and hotspots for a joining client. | `serverTime: number`, `shadows: ShadowSyncEntry[]`, `hotspots: HotspotSyncEntry[]` |
| `ShadowSpawned` | `Server → AllClients` | Broadcast a newly spawned fish shadow (or Roaming Trophy) and its initial swim path. | `ShadowSyncEntry` |
| `ShadowUpdated` | `Server → AllClients` | Replicate a new roam waypoint or stock change on catch. | `shadowId`, `startPos?`, `endPos?`, `moveStartTime?`, `moveDuration?`, `stock?`, `caughtEffect?` |
| `ShadowDespawned` | `Server → AllClients` | Remove a depleted or expired shadow from clients. | `shadowId: string`, `reason: "Depleted" \| "Expired"` |
| `HotspotSpawned` | `Server → AllClients` | Broadcast a newly spawned Dynamic Fishing Hotspot surface ring & particle emitter. | `HotspotSyncEntry` |
| `HotspotDespawned` | `Server → AllClients` | Fade out and remove an expired Dynamic Fishing Hotspot. | `hotspotId: string`, `reason: "Expired"` |

### Payload Schemas

#### `ShadowSyncEntry` (used in `ShadowSnapshot` and `ShadowSpawned`)
- `shadowId`: `string`
- `zoneId`: `string` (`"SunnyIsland" | "LanternHarbor" | "Driftshore" | "Bluewide" | "DeepReef" | "SunkenReach"`)
- `rarity`: `string` (`"Common"` through `"SuperRare"`; see [[Rarity_Tiers]])
- `sizeClass`: `"S" | "M" | "L"`
- `shadowGroup` *(optional)*: `"Oval" | "Slender" | "Disky" | "Bottom"` (set for modeled Common species so `FishShadowVisualController` clones the matching `ReplicatedStorage/Assets/ShadowModels/Shadow_<Group>` proxy; omitted for unmodeled tiers)
- `isTrophy` *(optional)*: `boolean` (`true` on Roaming Trophy Shadows)
- `hotspotId` *(optional)*: `string` (present when spawned inside a Dynamic Fishing Hotspot)
- `stock`: `number` (remaining catches before depletion; `1` for Trophy shadows)
- `maxStock`: `number`
- `startPos`: `Vector3` (water surface XZ + submerged offset)
- `endPos`: `Vector3`
- `moveStartTime`: `number` (`workspace:GetServerTimeNow()` timestamp)
- `moveDuration`: `number` (seconds to travel from `startPos` to `endPos`)

#### `HotspotSyncEntry` (used in `ShadowSnapshot.hotspots` and `HotspotSpawned`)
- `hotspotId`: `string`
- `zoneId`: `string`
- `hotspotType`: `"FeedingFrenzy" | "ShimmeringSchool"`
- `centerPos`: `Vector3` (anchored at `Water` surface `Y = 0`)
- `radius`: `number` (`14` in starter zones, `16` in outer zones)
- `spawnedAt`: `number` (`workspace:GetServerTimeNow()`)
- `expiresAt`: `number` (`workspace:GetServerTimeNow()` timestamp)

#### `HotspotDespawned` (`Server → AllClients`)
- `hotspotId`: `string`
- `reason`: `"Expired"`

#### `RequestShadowSnapshot` (`Client → Server`)
- No required fields; server enforces a `2.0s` per-player debounce and replies with `ShadowSnapshot`.

#### `ShadowUpdated` (`Server → AllClients`)
- `shadowId`: `string`
- `startPos`, `endPos`, `moveStartTime`, `moveDuration` *(optional)*: included whenever the shadow begins a new swim segment.
- `stock` *(optional)*: updated remaining stock after a net catch.
- `caughtEffect` *(optional)*: `boolean` (`true` triggers a brief client splash/dart feedback).

#### `ShadowDespawned` (`Server → AllClients`)
- `shadowId`: `string`
- `reason`: `"Depleted" | "Expired"`

```mermaid
sequenceDiagram
    participant C as Client
    participant S as Server (FishSpawner + NetCasting)
    participant O as All Clients

    C->>S: RequestShadowSnapshot
    S-->>C: ShadowSnapshot { serverTime, shadows[] }

    loop Roaming Segment Complete
        S->>S: Pick next valid in-water waypoint
        S-->>O: ShadowUpdated { shadowId, startPos, endPos, moveStartTime, moveDuration }
    end

    Note over C,O: Catch Tick Inside Net Radius
    S->>S: Decrement shadow stock (stock -> 0)
    alt stock > 0
        S-->>O: ShadowUpdated { shadowId, stock, caughtEffect: true }
    else stock == 0
        S-->>O: ShadowDespawned { shadowId, reason: "Depleted" }
    end
```

---

## 4. Economy & Showcase RemoteEvents (`ReplicatedStorage/Remotes/Economy`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestEconomySync` | `Client → Server` | Hydrate coins, bag, showcase slots, and nets on client ready. | *(empty / optional `{}`)* |
| `EconomyStateChanged` | `Server → Client` *(owner)* | Sync authoritative coins, bag fish, showcase slots, nets, boats, Fish Book, License, Rebirths, Daily/Weekly Tasks, Quests, Cosmetics, Upgrades, Net Enchants, Bait, and Career Records. | `coins`, `bagCapacity`, `fish?`, `showcase?`, `ownedNets?`, `equippedNetId?`, `ownedBoats?`, `equippedBoatId?`, `fishBook?`, `license?`, `highestLicenseLevel?`, `rebirths?`, `dailyTasks?`, `weeklyTasks?`, `quests?`, `cosmetics?`, `netUpgrades?`, `boatUpgrades?`, `showcaseUpgradeLevel?`, `netEnchants?`, `records?`, `baitCharges?`, `equippedBaitId?` |
| `SellFish` | `Client → Server` | Sell all or selected bag fish at the Selling NPC. | `mode: "All" \| "Selected"`, `fishUids?: string[]` |
| `SellCompleted` | `Server → Client` *(owner)* | Confirm sale totals for UI feedback. | `soldCount: number`, `coinsEarned: number`, `newCoins: number` |
| `SetShowcaseSlot` | `Client → Server` | Place, swap, or remove a showcased fish in `Slot1`–`Slot3`. | `slotIndex: 1 \| 2 \| 3`, `fishUid: string?` |
| `ClaimShowcaseCoins` | `Client → Server` | Collect accrued passive coins from a showcase slot. | `slotIndex: 1 \| 2 \| 3` |
| `BuyNet` | `Client → Server` | Purchase and auto-equip a net upgrade at the Fish Market. | `netId: string` |
| `EquipNet` | `Client → Server` | Equip an already-owned net anywhere on the map. | `netId: string` |
| `NetShopResult` | `Server → Client` *(owner)* | Confirm net purchase/equip result or validation error. | `action: "Buy" \| "Equip"`, `ok: boolean`, `netId: string`, `coinsSpent?`, `errorCode?` |
| `ClaimFishBookReward` | `Client → Server` | Claim a species discovery reward, milestone reward, or all unclaimed Fish Book rewards. | `claimType: "Species" \| "Milestone" \| "All"`, `targetId?: string` |
| `FishBookRewardResult` | `Server → Client` *(owner)* | Confirm Fish Book reward claim payout or validation error. | `ok: boolean`, `claimType`, `targetId?`, `claimedCount`, `coinsEarned`, `newCoins`, `errorCode?` |
| `LicenseLevelUp` | `Server → Client` *(owner)* | Notify owner of Fishing License level-ups, rank promotion, and automatic rewards. | `oldLevel`, `newLevel`, `rankTitle`, `rankChanged`, `coinsAwarded`, `newBagCapacity`, `luckBonus` |
| `ClaimDailyTaskReward` | `Client → Server` | Claim a completed Daily Task reward, the 3/3 Daily Bonus, or all unclaimed Daily rewards. | `claimType: "Task" \| "Bonus" \| "All"`, `targetId?: string` |
| `DailyTaskRewardResult` | `Server → Client` *(owner)* | Confirm Daily Task claim payout or validation error. | `ok: boolean`, `claimType`, `targetId?`, `claimedCount`, `coinsEarned`, `xpEarned`, `newCoins`, `errorCode?` |
| `AcceptNpcQuest` | `Client → Server` | Accept the next available quest from a nearby Island Quest NPC. | `questId: string` |
| `TurnInNpcQuest` | `Client → Server` | Turn in required bag fish to complete an active Island NPC quest. | `questId: string` |
| `NpcQuestActionResult` | `Server → Client` *(owner)* | Confirm quest acceptance, completion payout, or validation error. | `action: "Accept" \| "TurnIn"`, `ok: boolean`, `questId: string`, `coinsEarned?`, `xpEarned?`, `consumedCount?`, `errorCode?` |
| `BuyCosmetic` | `Client → Server` | Purchase a Coin cosmetic or initiate a Robux GamePass cosmetic purchase. | `cosmeticId: string` |
| `EquipCosmetic` | `Client → Server` | Equip or unequip an owned cosmetic item (`netSkin`, `boatTrim`, or `title`). | `slot: "netSkin" \| "boatTrim" \| "title"`, `cosmeticId?: string` |
| `CosmeticActionResult` | `Server → Client` *(owner)* | Confirm cosmetic buy/equip/unequip, GamePass prompt request, or validation error. | `action: "Buy" \| "Equip" \| "Unequip" \| "PromptPass"`, `ok: boolean`, `cosmeticId?`, `slot?`, `coinsSpent?`, `gamePassId?`, `isMockRobux?`, `errorCode?` |
| `BuyNetUpgrade` | `Client → Server` | Purchase the next tier-capped level of a stat upgrade on an owned net at the Fish Market / Gear Stall. | `netId: string`, `statId: "Size" \| "Reach" \| "HaulSpeed" \| "Luck"` |
| `BuyBoatUpgrade` | `Client → Server` | Purchase the next tier-capped level of an upgrade on an owned boat at a Boat Dock. | `boatId: string`, `upgradeId: "Engine" \| "CargoHold" \| "Cabin"` |
| `BuyShowcaseUpgrade` | `Client → Server` | Purchase the next level (`1..5`) of Home Dock `ShowcasePools` at the Fish Market / Gear Stall. | *(empty / optional `{}`)* |
| `UpgradeActionResult` | `Server → Client` *(owner)* | Confirm net, boat, or showcase upgrade purchase or validation error. | `category: "Net" \| "Boat" \| "Showcase"`, `action: "Buy"`, `ok: boolean`, `targetId?: string`, `upgradeId: string`, `level: number`, `cost?: number`, `errorCode?: string` |
| `BuyBait` | `Client → Server` | Purchase a Coin-priced Bait/Chum charge pack at the Fish Market or Gear Stall. | `baitId: string` |
| `EquipBait` | `Client → Server` | Equip an owned bait (`charges > 0`) or pass `nil` to unequip anywhere on the map. | `baitId?: string` |
| `BaitActionResult` | `Server → Client` *(owner)* | Confirm bait purchase/equip/unequip result or validation error. | `action: "Buy" \| "Equip" \| "Unequip"`, `ok: boolean`, `baitId?: string`, `charges?: number`, `coinsSpent?: number`, `errorCode?: string` |
| `ClaimWeeklyTaskReward` | `Client → Server` | Claim a completed Weekly Task reward, the 3/3 Weekly Bonus, or all unclaimed Weekly rewards. | `claimType: "Task" \| "Bonus" \| "All"`, `targetId?: string` |
| `WeeklyTaskRewardResult` | `Server → Client` *(owner)* | Confirm Weekly Task claim payout or validation error. | `ok: boolean`, `claimType`, `targetId?`, `claimedCount`, `coinsEarned`, `xpEarned`, `newCoins`, `errorCode?` |
| `UnlockNetEnchantSlot` | `Client → Server` | Unlock the next Enchant Slot (`1`–`3`) on an owned net at the Fish Market / Gear Stall. | `netId: string` |
| `RollNetEnchant` | `Client → Server` | Roll or reroll a passive Enchant in an unlocked slot (`1`–`3`) on an owned net. | `netId: string`, `slotIndex: number` |
| `EnchantActionResult` | `Server → Client` *(owner)* | Confirm net enchant slot unlock or roll result or validation error. | `action: "UnlockSlot" \| "Roll"`, `ok: boolean`, `netId: string`, `slotIndex?: number`, `enchantId?: string`, `unlockedSlots?: number`, `coinsSpent?: number`, `errorCode?: string` |
| `RequestRebirth` | `Client → Server` | Trigger a Rebirth once License Level & Total Catches milestones are met. | *(empty / optional `{}`)* |
| `RebirthResult` | `Server → Client` *(owner)* | Confirm Rebirth completion or validation error. | `ok`, `rebirths?`, `highestLicenseLevel?`, `rebirthLuckBonus?`, `extraUpgradeLevels?`, `bagCapacity?`, `requiredLicenseLevel?`, `requiredTotalCatches?`, `errorCode?` |
| `RequestRecordBoardSync` | `Client → Server` | Request latest live server Career Record Board snapshot (`2.0s` debounce). | *(empty / optional `{}`)* |
| `RecordBoardUpdated` | `Server → Client` *(owner / all)* | Push cached 4 Server Crowns + Top-5 standings snapshot (throttled `>= 2.0s` on updates). | `totalSpecies`, `updatedAt`, `crowns: { heaviest?, bestValue?, perfectChallenges?, fishBook? }`, `standings: ServerStandingEntry[]` |

### Payload Schemas

#### `FishInstance`
- `uid`: `string`
- `fishId`: `string`
- `rarity`: `string`
- `weight`: `number`
- `sizeTier`: `"Small" | "Normal" | "Big" | "Huge" | "Colossal"`
- `oddsDenom`: `number`
- `mutations`: `string[]`
- `value`: `number`

#### `ShowcaseSlotSync`
- `slotIndex`: `1 | 2 | 3`
- `fish`: `FishInstance?`
- `coinsPerSecond`: `number` *(odds-linked `ComputeCoinsPerSecond(oddsDenom) * yieldMult`, `1..25000` base C/sec; client falls back to `ComputeCoinsPerSecond(fish.oddsDenom)` if absent, with `coinsPerMinute = coinsPerSecond * 60` compatibility alias)*
- `storedCoins`: `number`
- `maxStoredCoins`: `number` *(40-minute fill cap: `math.max(500, coinsPerSecond * 2400)`)*

#### `RequestEconomySync` (`Client → Server`)
- Debounced `2.0s` per player; server responds with full `EconomyStateChanged`.

#### `SellFish` (`Client → Server`)
- `mode`: `"All"` or `"Selected"`.
- `fishUids` *(required when `mode == "Selected"`)*: array of `string` UIDs (validated non-empty, bounded length).
- Server enforces `0.3s` debounce and proximity `<= 16` studs to `SellingNpcAnchor`.

#### `SetShowcaseSlot` & `ClaimShowcaseCoins` (`Client → Server`)
- `slotIndex`: integer `1`, `2`, or `3`.
- `fishUid` *(for `SetShowcaseSlot`, optional)*: `string` UID from active bag to place/swap, or `nil` to remove back to bag (auto-claims accrued `storedCoins` on swap/remove).
- Server enforces `0.3s` debounce and proximity `<= 14` studs to the target `SlotN` pool.

#### `BuyNet` & `EquipNet` (`Client → Server`)
- `netId`: `string` (canonical ID in `NetConfig`: ladder `Twine`..`Silver` and special side nets `LanternNet`, `NightNet`, `TideNet`, `BubbleNet`, `MagnetNet`, `StormNet`, `ChainNet`, `GoldenNet`).
- `BuyNet`: enforces `0.3s` debounce, valid `NetConfig` entry (`INVALID_NET`), proximity within `MaxBuyDistance` (`16` studs at island stalls, `36` studs at outer-zone Floating Supply Rafts) of a `"NetShopAnchor"` whose `ShopZoneId == NetConfig[netId].ShopZoneId` (`WRONG_SHOP_ZONE` if at a different zone's shop; `TOO_FAR` if not near any net shop), ownership check (`not owned`), and `coins >= NetConfig[netId].Price`. Deducts coins, unlocks net, and auto-equips (`EquippedNet` attribute + `EconomyStateChanged` + `NetShopResult`).
- `EquipNet`: enforces `0.3s` debounce and ownership (`ownedNets[netId] == true`); allowed anywhere on the map.

#### `NetShopResult` (`Server → Client`, owner only)
- `action`: `"Buy" | "Equip"`
- `ok`: `boolean`
- `netId`: `string`
- `coinsSpent` *(optional)*: `number`
- `errorCode` *(optional)*: `"ALREADY_OWNED" | "INSUFFICIENT_COINS" | "NOT_OWNED" | "TOO_FAR" | "WRONG_SHOP_ZONE" | "INVALID_NET"`

#### `FishBookEntrySync` & `FishBookSync` (embedded in `EconomyStateChanged.fishBook`)
- `FishBookEntrySync`: `{ count: number, bestWeight: number, bestSizeTier?: string, mutations: string[], rewardClaimed: boolean }`
- `FishBookSync`: `{ entries: { [fishId: string]: FishBookEntrySync }, claimedMilestones: { [milestoneId: string]: boolean } }`

#### `ClaimFishBookReward` (`Client → Server`)
- `claimType`: `"Species" | "Milestone" | "All"`
- `targetId` *(required for `"Species"` and `"Milestone"`, omitted for `"All"`)*: canonical `fishId` across the 65 species (`Minnow`–`Coelacanth` in `FishConfig.Order`) or milestone ID (`"SunnyIsland" | "LanternHarbor" | "AllStarter"`).
- Server enforces `0.3s` per-player debounce, alive player, canonical target validation, discovery/unlock verification, and anti-double-claim checks (no world proximity requirement; see [[Fish Book]]).

#### `FishBookRewardResult` (`Server → Client`, owner only)
- `ok`: `boolean`
- `claimType`: `"Species" | "Milestone" | "All"`
- `targetId` *(optional)*: `string`
- `claimedCount`: `number` (total species + milestone rewards granted)
- `coinsEarned`: `number`
- `newCoins`: `number`
- `errorCode` *(optional)*: `"NOT_DISCOVERED" | "ALREADY_CLAIMED" | "INVALID_TARGET" | "NOTHING_TO_CLAIM"`

#### `LicenseSync` (embedded in `EconomyStateChanged.license`, alongside `highestLicenseLevel?` & `rebirths?`)
- `level`: `number` (`1..50`)
- `xp`: `number` (XP toward next level; `0` at `maxLevel`)
- `xpToNext`: `number` (`0` at `maxLevel`)
- `rankTitle`: `string` (`"Deckhand" | "Netter" | "Skiffhand" | "Tidecaster" | "Seaweaver" | "Driftfarer" | "Current Runner" | "Squallhand" | "Wayfinder" | "Open-Sea Hand"`)
- `luckBonus`: `number` (passive License luck bonus, `0.00..0.24`; stacks with `+0.03 * rebirths`)
- `maxLevel`: `number` (`50`)

#### `RequestRebirth` (`Client → Server`) & `RebirthResult` (`Server → Client`, owner only)
- Server validates `0.3s` debounce, alive character, `license.level >= GetRebirthRequiredLicenseLevel(rebirths)` (`10, 15, 20, 25...`), and `records.totalCatches >= GetRebirthRequiredTotalCatches(rebirths)` (`120, 350, 750, 1350, 2200...`).
- Resets `coins = 0` and `license = { level = 1, xp = 0 }` while keeping equipment/upgrades/Fish Book/quests/bag/showcase/tasks/records, preserving `highestLicenseLevel` for Bag Capacity, incrementing `rebirths`, and granting `+0.03x` permanent luck + `+1` extra max upgrade level per Rebirth.
- `RebirthResult.errorCode` *(optional)*: `"NO_PROFILE" | "NOT_ALIVE" | "LICENSE_LEVEL_TOO_LOW" | "TOTAL_CATCHES_TOO_LOW"`.

#### `RequestRecordBoardSync` (`Client → Server`) & `RecordBoardUpdated` (`Server → AllClients / owner`)
- `ServerCrownEntry`: `{ userId: number, displayName: string, valueText: string, numericValue: number }`
- `ServerStandingEntry`: `{ userId: number, displayName: string, rankTitle: string, licenseLevel: number, rebirths: number, discoveredCount: number, totalCatches: number, heaviestWeightKg: number, bestValueCoins: number, perfectChallenges: number }`
- `RecordBoardUpdated`: `{ totalSpecies: number, updatedAt: number, crowns: { heaviest: ServerCrownEntry?, bestValue: ServerCrownEntry?, perfectChallenges: ServerCrownEntry?, fishBook: ServerCrownEntry? }, standings: ServerStandingEntry[] }` *(aggregated purely in memory from active players, throttled `>= 2.0s` on broadcasts, `2.0s` per-player debounce on `RequestRecordBoardSync`)*.

#### `LicenseLevelUp` (`Server → Client`, owner only)
- `oldLevel`: `number`
- `newLevel`: `number`
- `rankTitle`: `string`
- `rankChanged`: `boolean`
- `coinsAwarded`: `number`
- `newBagCapacity`: `number`
- `luckBonus`: `number`

#### `DailyTaskSyncEntry` & `DailyTasksSync` (embedded in `EconomyStateChanged.dailyTasks`)
- `DailyTaskSyncEntry`: `{ id: string, progress: number, claimed: boolean }`
- `DailyTasksSync`: `{ dayKey: number, resetAtUnix: number, tasks: DailyTaskSyncEntry[], bonusClaimed: boolean }`

#### `ClaimDailyTaskReward` (`Client → Server`)
- `claimType`: `"Task" | "Bonus" | "All"`
- `targetId` *(required for `"Task"`, omitted for `"Bonus"` and `"All"`)*: active daily task ID (e.g., `"CatchAny_8"`).
- Server enforces `0.3s` per-player debounce, alive player, UTC day rollover check (`dayKey`), completion check (`progress >= target` or all 3 completed for `"Bonus"`), and anti-double-claim checks (no world proximity gate; see [[Daily Tasks]]).

#### `DailyTaskRewardResult` (`Server → Client`, owner only)
- `ok`: `boolean`
- `claimType`: `"Task" | "Bonus" | "All"`
- `targetId` *(optional)*: `string`
- `claimedCount`: `number` (total tasks + bonus rewards granted)
- `coinsEarned`: `number`
- `xpEarned`: `number`
- `newCoins`: `number`
- `errorCode` *(optional)*: `"NOT_COMPLETED" | "ALREADY_CLAIMED" | "INVALID_TARGET" | "NOTHING_TO_CLAIM"`

#### `NpcQuestsSync` (embedded in `EconomyStateChanged.quests`)
- `activeQuestIds`: `string[]` (at most 1 active quest per NPC)
- `completedQuestIds`: `string[]` (completed quest IDs in the NPC starter chains)

#### `AcceptNpcQuest` & `TurnInNpcQuest` (`Client → Server`)
- `questId`: `string` canonical quest ID (`"Sunny_Perch3"`..`"Sunny_SunkenSuperRare1"` for Barnaby and `"Harbor_Anchovy3"`..`"Harbor_SunkenMutated1"` for Mira — 14 total sequential quests in `NpcQuestsConfig`, see [[Island NPC Quests]]).
- Both enforce `0.3s` per-player debounce, alive player character, canonical quest/chain unlock validation, and proximity `<= 16` studs to the quest's NPC anchor (`QuestNpcId`).
- `TurnInNpcQuest` verifies an active quest match and selects required fish from `fishBag` (unmutated first when mutation isn't required, lowest Coin value first, lightest weight tiebreaker; never touches `showcaseSlots`), consumes them, awards Coins + License XP, marks profile dirty, and pushes `EconomyStateChanged` + `NpcQuestActionResult`.

#### `NpcQuestActionResult` (`Server → Client`, owner only)
- `action`: `"Accept" | "TurnIn"`
- `ok`: `boolean`
- `questId`: `string`
- `coinsEarned` *(optional)*: `number`
- `xpEarned` *(optional)*: `number`
- `consumedCount` *(optional)*: `number`
- `errorCode` *(optional)*: `"INVALID_QUEST" | "LOCKED" | "ALREADY_ACTIVE" | "ALREADY_COMPLETED" | "NOT_ACTIVE" | "MISSING_FISH" | "TOO_FAR"`

#### `CosmeticsSync` (embedded in `EconomyStateChanged.cosmetics`)
- `ownedCosmetics`: `string[]` (unlocked cosmetic IDs)
- `equippedCosmetics`: `{ netSkin?: string, boatTrim?: string, title?: string }` (mirrored to `EquippedNetSkin`, `EquippedBoatTrim`, `EquippedTitle` player attributes)

#### `BuyCosmetic` & `EquipCosmetic` (`Client → Server`)
- Both enforce `0.3s` per-player debounce, alive character check, and canonical ID/slot validation against `CosmeticsConfig` (accessible via the HUD `Shop` pill or Lantern Harbor's `HarborGearStallPad`).
- `BuyCosmetic`: For Coin items, verifies non-ownership and `coins >= Price`, deducts Coins, unlocks, and auto-equips. For Robux items (`GamePassId > 0`), checks `UserOwnsGamePassAsync` or responds with `action = "PromptPass", gamePassId` so the client invokes `MarketplaceService:PromptGamePassPurchase`. When `GamePassId == 0`, only grants via Studio mock when `RunService:IsStudio() and CosmeticsConfig.ALLOW_STUDIO_MOCK_ROBUX == true` (`isMockRobux = true`); live servers reject with `"PASS_NOT_CONFIGURED"`.
- `EquipCosmetic`: Pass `cosmeticId` to equip an owned item matching `slot`, or `nil` to unequip `slot`.

#### `CosmeticActionResult` (`Server → Client`, owner only)
- `action`: `"Buy" | "Equip" | "Unequip" | "PromptPass"`
- `ok`: `boolean`
- `cosmeticId` *(optional)*: `string`
- `slot` *(optional)*: `"netSkin" | "boatTrim" | "title"`
- `coinsSpent` *(optional)*: `number`
- `gamePassId` *(optional)*: `number`
- `isMockRobux` *(optional)*: `boolean`
- `errorCode` *(optional)*: `"INVALID_COSMETIC" | "INVALID_SLOT" | "ALREADY_OWNED" | "NOT_OWNED" | "INSUFFICIENT_COINS" | "PASS_NOT_CONFIGURED"`

#### `UpgradesSync` (`EconomyStateChanged.netUpgrades`, `boatUpgrades`, `showcaseUpgradeLevel`)
- `netUpgrades`: `{ [netId: string]: { Size?: number, Reach?: number, HaulSpeed?: number, Luck?: number } }`
- `boatUpgrades`: `{ [boatId: string]: { Engine?: number, CargoHold?: number, Cabin?: number } }`
- `showcaseUpgradeLevel`: `number` (`0..5`)

#### `CareerRecordsSync` (embedded in `EconomyStateChanged.records`)
- `totalHauls`: `number`
- `totalCatches`: `number`
- `perfectChallenges`: `number`
- `heaviestWeightKg`: `number`
- `heaviestSpeciesId` *(optional)*: `string`
- `bestValueCoins`: `number`
- `bestValueLabel` *(optional)*: `string`

#### `BuyNetUpgrade`, `BuyBoatUpgrade`, `BuyShowcaseUpgrade` (`Client → Server`)
- All 3 enforce `0.3s` per-player debounce, alive player character, canonical `UpgradesConfig` validation, tier-cap check (`lv < tierCap`), and `coins >= NextLevelPrice`.
- `BuyNetUpgrade`: `{ netId: string, statId: "Size" | "Reach" | "HaulSpeed" | "Luck" }`; enforces `<= 16` studs proximity to a Fish Market / Gear Stall (`IsNearFishBuyer` / `IsNearGearStall`) and net ownership (`NOT_OWNED`, `TIER_CAPPED`).
- `BuyBoatUpgrade`: `{ boatId: string, upgradeId: "Engine" | "CargoHold" | "Cabin" }`; enforces `<= 16` studs proximity to a registered Boat Dock (`SunnyIsland.ReservedPads.BoatDockPad` or `LanternHarbor.HarborBoatDock`) and boat ownership (`NOT_OWNED`, `TIER_CAPPED`), increments `BoatUpgradesVersion` (updating any active boat live), and recomputes `bagCapacity` for `CargoHold`.
- `BuyShowcaseUpgrade`: `{}`; enforces `<= 16` studs proximity to Fish Market / Gear Stall, increments `showcaseUpgradeLevel` (`0..5`, `MAX_LEVEL`), recomputes Showcase slot rates/caps live, and syncs `showcase`.

#### `UpgradeActionResult` (`Server → Client`, owner only)
- `category`: `"Net" | "Boat" | "Showcase"`
- `action`: `"Buy"`
- `ok`: `boolean`
- `targetId` *(optional)*: `netId` or `boatId`
- `upgradeId`: `string`
- `level`: `number`
- `cost` *(optional)*: `number`
- `errorCode` *(optional)*: `"INVALID_UPGRADE" | "NOT_OWNED" | "TIER_CAPPED" | "MAX_LEVEL" | "INSUFFICIENT_COINS" | "TOO_FAR"`

#### `BuyBait`, `EquipBait` & `BaitActionResult`
- `BuyBait`: `{ baitId: string }`; enforces `0.3s` debounce, alive player, proximity `<= 16` studs to Fish Market / Gear Stall (`TOO_FAR`), canonical `BaitConfig` ID (`INVALID_BAIT`), stack limit `< MaxStack` (`STACK_FULL`), and `coins >= Price` (`INSUFFICIENT_COINS`). Auto-equips if no bait is equipped.
- `EquipBait`: `{ baitId?: string }`; enforces `0.3s` debounce, alive player (allowed anywhere). Passing `nil` unequips (`action = "Unequip"`); otherwise verifies `charges > 0` (`NO_CHARGES`).
- `BaitActionResult` *(owner only)*: `{ action: "Buy" | "Equip" | "Unequip", ok: boolean, baitId?: string, charges?: number, coinsSpent?: number, errorCode?: "INVALID_BAIT" | "STACK_FULL" | "INSUFFICIENT_COINS" | "NO_CHARGES" | "TOO_FAR" }`.

#### `WeeklyTasksSync`, `ClaimWeeklyTaskReward` & `WeeklyTaskRewardResult`
- `WeeklyTasksSync` *(embedded in `EconomyStateChanged.weeklyTasks`)*: `{ weekKey: number, resetAtUnix: number, tasks: DailyTaskSyncEntry[], bonusClaimed: boolean }`.
- `ClaimWeeklyTaskReward`: `{ claimType: "Task" | "Bonus" | "All", targetId?: string }`; enforces `0.3s` debounce, alive player, UTC 7-day rollover check (`weekKey`), completion verification, and anti-double-claim checks (no proximity gate).
- `WeeklyTaskRewardResult` *(owner only)*: `{ ok: boolean, claimType, targetId?, claimedCount, coinsEarned, xpEarned, newCoins, errorCode? }`.

#### `NetEnchantsSync`, `UnlockNetEnchantSlot`, `RollNetEnchant` & `EnchantActionResult`
- `NetEnchantsSync` *(embedded in `EconomyStateChanged.netEnchants`)*: `{ [netId: string]: { unlockedSlots: number, slots: { [slotKey: string]: string } } }`.
- `UnlockNetEnchantSlot`: `{ netId: string }`; enforces `0.3s` debounce, alive player, proximity `<= 16` studs to Fish Market / Gear Stall (`TOO_FAR`), net ownership (`NOT_OWNED`), `unlockedSlots < MaxSlotsForNet` (`MAX_SLOTS`), and `coins >= SlotUnlockCost` (`INSUFFICIENT_COINS`).
- `RollNetEnchant`: `{ netId: string, slotIndex: number }`; enforces `0.3s` debounce, alive player, proximity `<= 16` studs (`TOO_FAR`), net ownership (`NOT_OWNED`), `1 <= slotIndex <= MaxSlots` (`INVALID_SLOT`), `slotIndex <= unlockedSlots` (`SLOT_LOCKED`), and `coins >= RollCost(netId)` (`INSUFFICIENT_COINS`). Prevents duplicate enchants on the same net.
- `EnchantActionResult` *(owner only)*: `{ action: "UnlockSlot" | "Roll", ok: boolean, netId: string, slotIndex?: number, enchantId?: string, unlockedSlots?: number, coinsSpent?: number, errorCode?: "INVALID_NET" | "NOT_OWNED" | "MAX_SLOTS" | "INVALID_SLOT" | "SLOT_LOCKED" | "INSUFFICIENT_COINS" | "TOO_FAR" }`.

```mermaid
sequenceDiagram
    participant C as Client (Owner)
    participant S as Server (PlayerInventory + Economy)

    Note over C,S: Selling NPC Flow
    C->>S: SellFish { mode: "Selected", fishUids: [...] }
    S->>S: Validate debounce, distance <= 16 studs, server fish values
    S-->>C: SellCompleted { soldCount, coinsEarned, newCoins }
    S-->>C: EconomyStateChanged { coins, bagCapacity, fish }

    Note over C,S: Showcase Place & Claim Flow
    C->>S: SetShowcaseSlot { slotIndex: 1, fishUid }
    S->>S: Validate distance <= 14 studs, move fish to slot 1
    S-->>C: EconomyStateChanged { coins, bagCapacity, fish, showcase }

    Note over S: Passive 10s accrual ticks storedCoins
    C->>S: ClaimShowcaseCoins { slotIndex: 1 }
    S->>S: Add storedCoins -> coins, reset storedCoins = 0
    S-->>C: EconomyStateChanged { coins, bagCapacity, showcase }

    Note over C,S: Net Shop Purchase & Equip Flow
    C->>S: BuyNet { netId: "Rope" }
    S->>S: Validate <= 16 studs, price <= coins -> deduct & set EquippedNet
    S-->>C: NetShopResult { action: "Buy", ok: true, netId: "Rope", coinsSpent: 250 }
    S-->>C: EconomyStateChanged { coins, ownedNets, equippedNetId }
```

---

## 5. Boat RemoteEvents (`ReplicatedStorage/Remotes/Boats`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `BuyBoat` | `Client → Server` | Purchase and auto-equip a boat at the Boat Dock. | `boatId: string` |
| `EquipBoat` | `Client → Server` | Equip an already-owned boat. | `boatId: string` |
| `SpawnBoat` | `Client → Server` | Spawn an owned boat at `BoatSpawnMarker`. | `boatId?: string` |
| `DespawnBoat` | `Client → Server` | Despawn the caller's active boat. | *(empty / optional `{}`)* |
| `FastTravelDock` | `Client → Server` | Instantly travel from a nearby dock to another registered dock. | `dockId: string` |
| `BoatActionResult` | `Server → Client` *(owner)* | Confirm boat/dock action result, active boat flag, or error code. | `action`, `ok`, `boatId?`, `dockId?`, `hasActiveBoat`, `errorCode?` |

### Payload Schemas

#### `BuyBoat` & `EquipBoat` (`Client → Server`)
- `boatId`: `string` (`"Rowboat" | "Dinghy" | "Sailboat" | "FishingSkiff" | "Trawler" | "LanternGalleon"`).
- `BuyBoat`: enforces `0.3s` debounce, proximity `<= 16` studs to the nearest registered boat dock (`SunnyIsland` `BoatDockPad` or `LanternHarbor` `HarborBoatDock`), ownership check (`not owned`), and `coins >= BoatConfig[boatId].Price`. Deducts coins, unlocks boat, auto-equips, marks profile dirty, and emits `EconomyStateChanged` + `BoatActionResult`.
- `EquipBoat`: enforces `0.3s` debounce and ownership (`ownedBoats[boatId] == true`).

#### `SpawnBoat` & `DespawnBoat` (`Client → Server`)
- `SpawnBoat`: accepts optional `boatId` (defaults to `equippedBoatId`); enforces `0.5s` debounce, proximity `<= 16` studs to the nearest registered boat dock (`SunnyIsland` `BoatDockPad` or `LanternHarbor` `HarborBoatDock`), and ownership. Cleanly despawns any existing active boat owned by the player before spawning at that dock's `BoatSpawnMarker` (`Workspace.ActiveBoats`).
- `DespawnBoat`: enforces `0.5s` debounce and removes the caller's active boat if present.

#### `FastTravelDock` (`Client → Server`)
- `dockId`: `string` (`"SunnyIsland" | "LanternHarbor"`).
- Enforces `1.5s` per-player debounce, alive player character, canonical dock validation (`INVALID_DOCK`), proximity `<= 16` studs to any registered boat dock (`TOO_FAR`), and rejects traveling to the dock the player is already standing at (`ALREADY_AT_DOCK`).
- Cleanly unseats if seated, despawns any active boat owned by the player, zeroes character velocities, and safely teleports (`PivotTo`) the player to the destination dock's arrival pad.

#### `BoatActionResult` (`Server → Client`, owner only)
- `action`: `"Buy" | "Equip" | "Spawn" | "Despawn" | "FastTravel"`
- `ok`: `boolean`
- `boatId` *(optional)*: `string`
- `dockId` *(optional)*: `string`
- `hasActiveBoat`: `boolean`
- `errorCode` *(optional)*: `"ALREADY_OWNED" | "INSUFFICIENT_COINS" | "NOT_OWNED" | "TOO_FAR" | "INVALID_BOAT" | "NO_ACTIVE_BOAT" | "INVALID_DOCK" | "ALREADY_AT_DOCK"`

```mermaid
sequenceDiagram
    participant C as Client (Owner)
    participant S as Server (Boats + PlayerInventory)

    C->>S: BuyBoat { boatId: "Rowboat" }
    S->>S: Validate <= 16 studs, price <= coins -> deduct & unlock
    S-->>C: BoatActionResult { action: "Buy", ok: true, boatId: "Rowboat", hasActiveBoat: false }
    S-->>C: EconomyStateChanged { coins, ownedBoats, equippedBoatId }

    C->>S: SpawnBoat { boatId: "Rowboat" }
    S->>S: Despawn prior boat -> spawn Rowboat at BoatSpawnMarker
    S-->>C: BoatActionResult { action: "Spawn", ok: true, boatId: "Rowboat", hasActiveBoat: true }

    C->>S: DespawnBoat
    S->>S: Remove active boat from Workspace.ActiveBoats
    S-->>C: BoatActionResult { action: "Despawn", ok: true, hasActiveBoat: false }
```

---

## 6. World State & Event RemoteEvents (`ReplicatedStorage/Remotes/World`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestWorldState` | `Client → Server` | Request initial or refreshed world clock, tide, and weather state. | *(empty / optional `{}`)* |
| `WorldStateChanged` | `Server → Client` / `AllClients` | Sync canonical clock anchor, tide phase, and weather state. | `serverTime`, `clockTime`, `dayLengthSeconds`, `timePhase`, `tide`, `tidePhase`, `weather`, `weatherEndsAt` |
| `RequestWorldEventSync` | `Client → Server` | Request initial or refreshed server-wide ocean surge event state. | *(empty / optional `{}`)* |
| `WorldEventStateChanged` | `Server → Client` / `AllClients` | Sync active/warning server-wide Ocean Surge event phase (`GlowtideSurge`, `NightDrift`, `DeepFrenzy`, `StormSurge`), server-clock timestamps, and countdown anchor. | `serverTime`, `phase`, `eventId?`, `displayName?`, `phaseStartedAt`, `phaseEndsAt`, `nextEventAt` |

### Payload Schemas

#### `RequestWorldState` (`Client → Server`)
- No required fields; server enforces a `2.0s` per-player debounce and replies to the caller with `WorldStateChanged`.

#### `WorldStateChanged` (`Server → Client` / `AllClients`)
- `serverTime`: `number` (`workspace:GetServerTimeNow()` anchor timestamp)
- `clockTime`: `number` (`0..24` at `serverTime`)
- `dayLengthSeconds`: `number` (`900` seconds per full in-game day)
- `timePhase`: `"Dawn" | "Day" | "Dusk" | "Night"`
- `tide`: `"Low" | "Mid" | "High"`
- `tidePhase`: `number` (`0..1` cycle progress inside `TIDE_CYCLE_SECONDS = 450`)
- `weather`: `"Clear" | "Breezy" | "LightRain" | "Misty" | "Squall"`
- `weatherEndsAt`: `number` (`workspace:GetServerTimeNow()` timestamp when current weather ends)

#### `RequestWorldEventSync` (`Client → Server`)
- No required fields; server enforces a `2.0s` per-player debounce and replies to the caller with `WorldEventStateChanged`.

#### `WorldEventStateChanged` (`Server → Client` / `AllClients`)
- `serverTime`: `number` (`workspace:GetServerTimeNow()` anchor timestamp)
- `phase`: `"Idle" | "Warning" | "Active"`
- `eventId` *(optional)*: `"GlowtideSurge" | "NightDrift" | "DeepFrenzy" | "StormSurge"` (`nil` when `"Idle"`)
- `displayName` *(optional)*: `string` (`"Glowtide Surge"`, `"Night Drift"`, `"Deep Frenzy"`, or `"Storm Surge"`)
- `phaseStartedAt`: `number` (`workspace:GetServerTimeNow()` timestamp)
- `phaseEndsAt`: `number` (`workspace:GetServerTimeNow()` timestamp used by client `MM:SS` countdown; `0` when `"Idle"`)
- `nextEventAt`: `number` (`workspace:GetServerTimeNow()` timestamp of next scheduled surge warning)

- **Server Authority:** World clock, tide cycle, weather transitions (`WorldEnvironmentService`), and Ocean Surge events (`WorldEventService`) are strictly server-owned. Clients interpolate `Lighting` and VFX locally from synced anchors. (Fair-Odds Pity counters live strictly server-side in `PlayerProfile_v1.pity` with no extra remote fields.)

---

## 6.5 Story RemoteEvents (`ReplicatedStorage/Remotes/Story`)

| RemoteEvent | Direction | Purpose | Key Payload Fields |
|---|---|---|---|
| `RequestStorySync` | `Client → Server` | Request initial Season 1 story state and run server catch-up sweep. | *(empty / optional `{}`)* |
| `StoryStateChanged` | `Server → Client` *(owner)* | Push unlocked, completed, and pending Season 1 episode lists (plus banner/replay triggers). | `unlockedIds`, `completedIds`, `pendingIds`, `newlyUnlockedId?`, `replayEpisodeId?` |
| `CompleteStoryEpisode` | `Client → Server` | Mark an unlocked episode watched or skipped. | `episodeId: string`, `skipped: boolean?` |
| `ReplayStoryEpisode` | `Client → Server` | Request replay of an already-unlocked episode from the Journal. | `episodeId: string` |

### Payload Schemas & Server Validation
- **`RequestStorySync` (`Client → Server`):** Enforces a `2.0s` per-player debounce, runs `evaluateCatchUp` across persistent profile milestones & Fish Book entries, and replies to the caller with `StoryStateChanged`.
- **`StoryStateChanged` (`Server → Client`, owner only):**
  - `unlockedIds`: `string[]` (canonical ordered `"S1_E01"`..`"S1_E24"`)
  - `completedIds`: `string[]` (episodes finished or skipped)
  - `pendingIds`: `string[]` (`unlockedIds` minus `completedIds`, driving `FishBookPill`'s gold `NotifyDot` & Journal tab badge)
  - `newlyUnlockedId` *(optional)*: `string` (earliest newly unlocked episode ID for `StoryUnlockBanner`)
  - `replayEpisodeId` *(optional)*: `string` (triggers `StoryDialogueModal` in replay mode when set)
- **`CompleteStoryEpisode` (`Client → Server`):** Enforces a `0.3s` per-player debounce, validates `typeof(payload) == "table"`, `typeof(payload.episodeId) == "string"` against `StoryEpisodesConfig.Get`, and optional `typeof(payload.skipped) == "boolean"`. Verifies the episode is already unlocked, records completion in `PlayerProfile_v1.story.completedIds`, runs a follow-up catch-up sweep (immediately unlocking `S1_E24` when `S1_E23` finishes), and fires `StoryStateChanged`.
- **`ReplayStoryEpisode` (`Client → Server`):** Enforces a `0.5s` per-player debounce, validates `episodeId` against `StoryEpisodesConfig.Get`, verifies ownership in `unlockedIds`, and replies with `StoryStateChanged { ..., replayEpisodeId = episodeId }`.

---

## 7. Net Casting Client–Server Flow

```mermaid
sequenceDiagram
    participant C as Client (Owner)
    participant S as Server
    participant O as All Clients

    Note over C,O: Happy Path (Easy AFK Cast & Auto-Haul)
    C->>S: RequestCast { mode: "Easy", suggestedShadowId?, aimDirection? }
    S->>S: Validate debounce, Idle state, net, boat speed, water target
    S-->>C: CastStateChanged { state: "Casting", targetPos, duration: 0.5, autoCastEnabled }
    S-->>O: NetVisualSync { playerId, action: "Cast", netId, originPos, targetPos, duration: 0.5 }

    S->>S: Wait CastDuration -> Enter Soaking
    S-->>C: CastStateChanged { state: "Soaking", duration: MaxSoakTime, caughtCount: 0, capacity }
    S-->>O: NetVisualSync { playerId, action: "Splash", netId, targetPos }

    loop Every CatchInterval until full or MaxSoakTime
        S->>S: Roll catch & mutations -> increment caughtCount
        S-->>C: CastStateChanged { state: "Soaking", caughtCount, capacity, autoCastEnabled }
    end

    S->>S: Trigger Auto-Haul -> Enter Hauling
    S-->>C: CastStateChanged { state: "Hauling", duration: HaulDuration, caughtCount, capacity }
    S-->>O: NetVisualSync { playerId, action: "Haul", netId, originPos, targetPos, duration: HaulDuration }

    S->>S: Commit catches to inventory
    S-->>C: HaulCompleted { catches, usedPity }
    S-->>C: CastStateChanged { state: "Cooldown", duration: 0.6, autoCastEnabled }

    alt autoCastEnabled == true and still valid
        S->>S: Auto-start next Casting cycle
    else
        S-->>C: CastStateChanged { state: "Idle", autoCastEnabled: false }
    end

    Note over C,O: Rejection / Cancel Branch
    C->>S: RequestCast { mode: "Easy" }
    S-->>C: CastStateChanged { state: "Idle", autoCastEnabled: false, errorCode: "NO_WATER_IN_RANGE" }
```

---

## 8. Server Validation & Security Rules
- **Type & Sanity Checks:** Validate every incoming argument with `typeof`; drop malformed packets or `NaN`/infinite vectors silently.
- **Rate Limiting:** Enforce a `0.3s` per-player debounce on `RequestCast` and `SetAutoCast`; reject casts when `state ~= "Idle"` with `BUSY`.
- **Origin & Range Authority:** Never trust client-supplied positions. Derive origin from server-side `HumanoidRootPart` or boat seat, verify boat speed `<= 6 studs/s`, and verify water target `<= net.Reach`.
- **Server-Only RNG & Inventory:** Fish species, rarity, mutations, and inventory persistence are rolled and written exclusively on the server.
- **Lifecycle Cleanup:** Connect `PlayerRemoving` and `Humanoid.Died` on the server to immediately cancel active timers/tasks and clear player casting sessions.

---

## 9. Upcoming Update 1+ Contract Sections
- **Persistence:** See [[DataStore Persistence]] *(server-only `PlayerProfile_v1` hydration & save lifecycle; reuses `EconomyStateChanged`)*.
- **Update 1+ Comfort Passes & Home Dock ([[Monetization]], [[Roadmap]]):** Future deterministic comfort passes, base/dock decorating, and helper companion/pet remotes.
- **Outer-Island Fast Docks:** `FastTravelDock` currently supports `SunnyIsland` ↔ `LanternHarbor`; future outer-island docks (`Driftshore`+ / Season 2+) remain reserved.

---

<!-- SOURCE: myrobloxgame/docs/04_Tech/Unusual Fish Production Spec.md -->

---
title: Unusual Fish Production Spec
status: active
area: tech
updated: 2026-12-10
---

# Unusual Fish Production Spec (9-Species Batch 3)

End-to-end production specification for all **9 Unusual fish species** (`RarityRank = 3`: `Tilapia`, `Crappie`, `Whitefish`, `Grayling`, `Pickerel`, `Shad`, `Flounder`, `Cod`, `Sole`) covering game systems, economy & Showcase math, biomechanical swimming kinematics, stylized 3D archetypes & 5-role palettes, and shared 4-bone rig/animation wiring (including `Flounder` & `Sole` dorsoventral flatfish overrides and `Shadow_Flat`).

See [[Fish_Roster]], [[Rarity_Tiers]], [[Fish Spawner System]], [[Economy and Showcase System]], [[Common Fish Blender Batch Spec]], [[Uncommon Fish Production Spec]], [[Fish Animation and Locomotion Reference]], and [[Cute Stylized Fantasy Fish Design Reference]].

> [!IMPORTANT]
> **Binary Asset Boundary & Lore Guardrails:** All `.blend`, `.fbx`, `.png`, and manifest files live strictly outside Obsidian under `assets/blender/unusual_fish/`—never inside `myrobloxgame/`. Keep all canonical `FishConfig` IDs, `ZoneId`s, `PlayerProfile_v1`, and `RemoteEvent` contracts unchanged (canonical setting is the **Drift Isles** / *Nori's List*).

---

## 1. Roster Identity, Zones, Nets & Progression Hooks

### Canonical Unusual Roster (`FishConfig.Order` Indices `21–29`)
All values verified directly against `src/ReplicatedStorage/Shared/FishConfig.luau` (`Rarity = "Unusual"`, `RarityRank = 3`, mean `BaseValue = 3,000 C`):

| Order | Id | Display Name | Zones | `SizeClass` | Base Value (C) | Weight (kg) | `SpawnWeight` | Flavor |
| :---: | :--- | :--- | :--- | :---: | ---: | :---: | :---: | :--- |
| 21 | `Tilapia` | Tilapia | `Driftshore` | `M` | `2,700` | `0.9–2.6` | `15` | Warm-water coastal cousin cruising the sheltered inlets of Driftshore. |
| 22 | `Crappie` | Crappie | `Driftshore` | `S` | `2,850` | `0.7–2.1` | `15` | Dappled little schooler hovering quietly beneath drifting foam lines. |
| 23 | `Whitefish` | Whitefish | `Driftshore` | `M` | `3,000` | `1.4–3.8` | `14` | Clean, silver-flanked swimmer favoring the crisp outer Driftshore currents. |
| 24 | `Grayling` | Grayling | `Driftshore` | `M` | `3,150` | `1.2–3.4` | `13` | Carries a sailboat dorsal fin that glints sapphire when breaking the surface. |
| 25 | `Pickerel` | Pickerel | `Driftshore` | `M` | `3,300` | `1.8–4.8` | `12` | Patient ambush swimmer tucked along the sunlit sandbar drop-offs. |
| 26 | `Shad` | Shad | `Driftshore` | `M` | `2,750` | `1.8–4.5` | `16` | Silver coastal runners that ride the breezy Driftshore swells. |
| 27 | `Flounder` | Flounder | `Driftshore` | `M` | `2,900` | `2.0–5.2` | `15` | Rests flat along sunlit sandbars until a net drifts overhead. |
| 28 | `Cod` | Cod | `Driftshore` | `L` | `3,100` | `3.2–7.8` | `14` | A hearty cold-current traveler prized by harbor kitchens. |
| 29 | `Sole` | Sole | `Driftshore` | `M` | `3,250` | `2.4–6.0` | `13` | Glides silently across the outer shelf with ribbon-smooth fins. |

> [!NOTE]
> **Tier Boundary Clarification:** `Pike` belongs to the **Fine** tier (`RarityRank = 4`, `Order = 30`, `Bamboo` Net, `7,500 C`, `IsResisting = true`, Season 1 `S1_E09`), not Unusual. All 9 active Unusual species are `Driftshore`-exclusive and non-resisting (`IsResisting = false`).

### Outer Zone Pool, Net Gate & Progression Integration
- **Starter-Zone Exclusion:** `SunnyIsland` (`SunnyCoveWater`) and `LanternHarbor` (`LanternHarborWater`) strictly exclude `Unusual` (`RarityRank = 3`) and higher tiers; all 9 Unusual species spawn exclusively in **`Driftshore`**.
- **Net Gate (`NetConfig`):** Unlocked by the **Reed Net** (`Reed`, `Price = 110,000 C`, `ShopZoneId = "LanternHarbor"` at `HarborGearStallPad`, `RarityCap = "Unusual"`, `RarityCapRank = 3`, `Capacity = 11`, `Reach = 44`, `MaxSoakTime = 14s`, `CatchInterval = 1.8s`, `HaulDuration = 1.2s`, `Luck = 1.3`, `RingDiameter = 8.5`), and catchable by all higher main-ladder (`Bamboo` through `Silver`) and inherited special side nets.
- **`AutoSellWeave` Enchant Protection:** Unlike `Common` and `Uncommon` catches, `Unusual` (`RarityRank >= 3`) catches are exempt from automatic `AutoSellWeave` liquidation so they remain safely in the player's bag.
- **Quest, Task, Story & Fish Book Hooks:**
  - **Story Episodes (`Story System`):**
    - `Whitefish` → Season 1 episode `S1_E06` (*Slow Water*, `Driftshore` / M6 Willowbend sub-zone).
    - `Crappie` → Season 1 episode `S1_E07` (*Rain Day*, `Driftshore` / M6 Willowbend sub-zone).
    - `Sole` → Season 1 episode `S1_E08` (*Open Water*, `Driftshore`).
  - **Island NPC Quests (`Island NPC Quests`):**
    - `OldManBarnaby` Quest #4 (`Sunny_DriftshoreUnusual3` — *Where the Land Fades*): Deliver **3 Unusual Driftshore Fish** → `+37,500 C`, `+160 License XP`.
    - `HarborKeeperMira` Quest #4 (`Harbor_DriftshoreCod3` — *Supplies for the Outer Run*): Deliver **3 Cod** (`Driftshore`) → `+42,500 C`, `+175 License XP`.
  - **Daily & Weekly Tasks (`Daily Tasks`):** Drives Mid-pool `CatchUnusual_3` (Lv. 5+, `11,000 C` + `85 XP`), `DeepZoneCatch_Driftshore_6` (Lv. 7+), `Weekly_CatchUnusual_10` (Lv. 5+, `42,500 C` + `240 XP`), and `Weekly_DeepZone_25` (Lv. 7+).
  - **Fish Book (`Fish Book`):** First-discovery reward of **`4,500 C`** per Unusual species (`EconomyConstants.FISH_BOOK_DISCOVERY_REWARDS.Unusual = 4500`).

---

## 2. Economy, Size Tiers, `1 in X` Odds & Showcase Output

### Value Scaling & Unified Luck
- **Tier Baseline (`+5x` scale stacked on `10x` economy baseline):** Unusual mean `BaseValue = 3,000 C` (`2.4x` Uncommon mean `1,250 C`), spanning `2,700 C` (`Tilapia`) to `3,300 C` (`Pickerel`).
- **Catch Value Formula (`FishConfig.ComputeEstimatedValue`):**
  - `withinTierWeightMult = 0.90 + 0.20 * ((weight - tierMin) / (tierMax - tierMin))`
  - `estimatedValue = max(1, round(BaseValue * withinTierWeightMult * SizeTier.ValueMult * totalMutationMult))`
- **Unified Luck Scaling (`luckDelta = max(0, effectiveLuck - 1.0)`):**
  - **Rarity Weight:** Unusual (`RarityRank = 3`) scales by `effectiveLuck ^ ((3 - 1) * 0.45) = effectiveLuck ^ 0.90`.
  - **Size Tier Tilt:** Higher Luck suppresses `Small` (`0.85x` value, `0.80x` Showcase scale, divided by `1 + 0.35 * luckDelta`) and boosts `Big` (`1.35x` value, `1.22x` scale, `1 + 0.45 * luckDelta`), `Huge` (`2.00x` value, `1.50x` scale, `1 + 0.85 * luckDelta`), and `Colossal` (`3.50x` value, `1.85x` scale, `min(5.0, 1 + 1.40 * luckDelta)`).
  - **Roaming Trophy Floor:** Roaming Trophy shadows exclude `Small` and `Normal`, guaranteeing `Big+` rolls in the top `35%` weight range.

### `1 in X` Odds & Showcase Pool Income (`EconomyConstants` / `FishConfig.ComputeCatchOdds`)
- **Base Rarity Denominator:** `RARITY_ODDS_DENOM.Unusual = 15`.
- **Gold Single-Mutation Denominator (`totalMutWeight = 212`, `Gold.Weight = 22`):** `mutDenom = 1 / (0.14 * 22 / 212) ≈ 68.831`.
- **Showcase Per-Second Formula:**
  - `baseCPS = clamp(floor(sqrt(oddsDenom) + 0.5), 1, 25000)`
  - `rate = max(1, floor(baseCPS * yieldMult + 0.5))`
  - 40-minute storage cap: `cap = max(500, rate * 2400)` (`Lv. 5` Showcase Pool applies `1.5x` rate multiplier).

| Example Unusual Catch | `oddsDenom` (`1 in X`) | Lv. 0 Rate (`Coins/sec`) | Lv. 0 Cap (40m) | Lv. 5 Rate (`1.5x`) | Lv. 5 Cap (40m) |
| :--- | :---: | ---: | ---: | ---: | ---: |
| **Normal Unmutated Unusual** (`Cod`, etc.) | `1 in 15` | `4 /sec` | `9,600 C` | `6 /sec` | `14,400 C` |
| **Big Gold Unusual** (`15 * 68.831 * 8.33`) | `1 in 8,600` | `93 /sec` | `223,200 C` | `140 /sec` | `336,000 C` |

> [!NOTE]
> Always treat `src/ReplicatedStorage/Shared/FishConfig.luau` as the single source of truth whenever rebalancing per-species `[MinWeight, MaxWeight]`, `BaseValue` overrides, or `SpawnWeight` values.

---

## 3. Swimming Kinematics & Behavior by Species

### Biomechanical BCF Scaling Laws (Ground Truth for Rig & Runtime Tuning)
- **Velocity–Frequency Relation (Bainbridge / Wardle):** Wave speed $V = \lambda f > U$, with traveling midline wave $Y(x, t) = A(x)\,\sin(2\pi(x/\lambda - ft))$ and progressive trailing amplitude growth from steady head recoil to peak caudal sweep.
- **Amplitude & Strouhal Scaling:** Peak tail amplitude scales proportionally with body length ($A \propto L$, dimensionless $a/L$ tapering from `0.24` in small nimble swimmers down to `0.13` in larger cruisers); maximum tail-beat frequency scales inversely with length ($f_{\max} \propto L^{-0.51}$); efficient cruising clusters near Strouhal number $\mathrm{St} = fA/U \in [0.22, 0.40]$ (`~0.30` subcarangiform, `~0.34` carangiform).
- **Acceleration, Burst-and-Coast & Schooling:** Burst starts trigger a ~`+34%` tail-beat amplitude jump with phase-locked head yaw; alternating `AdjustSpeed()` bursts with coasting glides eliminates robotic loops, while schooling cruisers (`Shad`, `Crappie`, `Whitefish`) draft in neighboring wakes with gentle cohesion oscillation.

### 9-Species Kinematics & Roblox Spawner Translation

| Species | Biological Counterpart | Locomotion Mode | Quantitative Kinematic Baseline | Roblox Spawner & Runtime Translation (`FishConfig` / `FishShadowVisualController`) |
| :--- | :--- | :--- | :--- | :--- |
| **`Tilapia`** | *Oreochromis niloticus* / *O. mossambica* | Carangiform BCF + labriform pectoral hover | Linear TBF rise to burst-glide near $U_{\text{crit}}$; adult caudal aspect ratio `1.9 ± 0.20` | Calm warm-water hover (`0.42–0.65` cadence) with low-speed inlet cruising (`1.9–2.3 studs/s`), `8–12` stud paths, gentle burst-glide transitions |
| **`Crappie`** | *Pomoxis nigromaculatus* / *P. annularis* | Labriform pectoral hover → carangiform | Open-water centrarchid hoverer; compact deep torso with stiffer mid-body flex | Suspended slow-water hovering (`1.6–2.0 studs/s`), `3.0–4.5s` pauses beneath foam lines, short evasive darts (`S1_E07`) |
| **`Whitefish`** | *Coregonus clupeaformis* / *Prosopium williamsoni* | Subcarangiform BCF | Lake whitefish $U_{\text{crit}}$ `1.3–1.4 BL/s` (`50–55 cm/s`), burst `91–122 cm/s` | Graceful steady cool-current patrol (`2.3–2.7 studs/s`), `10–14` stud smooth sinusoidal legs, `1.8–2.6s` coast glides (`S1_E06`) |
| **`Grayling`** | *Thymallus arcticus* / *T. thymallus* | Subcarangiform BCF | Agile current swimmer (`213–426 cm/s` burst on `20–30 cm` adults), deftly rides eddies | Brisker subcarangiform cruise (`2.7–3.2 studs/s`), agile channel-edge banking, stronger burst legs than `Whitefish` |
| **`Pickerel`** | *Esox niger* (Chain Pickerel) | Esocid ambush fast-start + subcarangiform cruise | Slender esocid (`32–39` precaudal vertebrae); stationary hover → snappy C-start strike | Stationary sandbar-edge ambush pauses (`3.0–4.8s`) followed by snappy straight darts (`3.2–3.8 studs/s` burst) and crisp turns |
| **`Shad`** | *Alosa sapidissima* (Coastal Shad) | Carangiform BCF schooling runner | Continuous high-cadence open-swell cruising (`2.5–4.0 BL/s`), tight polarized schooling | Brisk coastal runner (`2.6–3.2 studs/s`), long `11–16` stud Driftshore swell legs, short `1.0–1.8s` pauses, wake drafting |
| **`Flounder`** | *Pleuronectiformes* (*Platichthys* / *Parophrys*) | Dorsoventral flatfish undulation + benthic bounding | Water-column skim `0.91–0.96 BL/s` (`>1.25 BL/s` burst); benthic rest pauses `0.5–3.6s` | Low steady sandbar skim (`1.5–2.0 studs/s`), `1.5–3.6s` benthic rest pauses, `PreSimulation` dorsoventral pitch wave |
| **`Cod`** | *Gadus morhua* (Atlantic Cod) | Subcarangiform BCF | Stride length `0.5–1.0 BL/beat`, up to `10 BL/s` burst; weighty $L^{-0.51}$ tail-beat cadence | Heavy rhythmic groundfish patrol (`1.9–2.4 studs/s`), slower commanding tail beats, steady `10–15` stud legs |
| **`Sole`** | *Solea solea* (Common / Dover Sole) | Dorsoventral flatfish ribbon-fin glide | Smooth undulating perimeter ribbon wave across sandy shelves (`0.7–1.1 BL/s`), calm stops | Silky shelf glide (`1.6–2.1 studs/s`), smooth curved `8–13` stud arcs, `1.4–3.2s` sandy pauses, `PreSimulation` dorsoventral pitch wave (`S1_E08`) |

---

## 4. Stylized 3D Design, 5-Role Palettes & Export Contract

### Proportions, Hygiene & Export Rules
- **Moderated `2.5-to-3-Head` Stylized Proportions:** Keep silhouettes expressive and readable (`15–20%` softer and rounder than strict realism) without ballooning into oversized spheres or bug-eyed globes, matching our refined Common and Uncommon batches.
- **Geometry & Hygiene:** Closed watertight manifold 14-ring lofted body (`≥ 3` transverse edge loops per spine joint), longitudinally segmented beveled solid-thickness fins (`add_segmented_medial_fin`, zero single-sided planes, zero coplanar overlapping faces), tucked glossy eyes with crisp off-white catchlights, hero target **`480–660` tris** (hard cap `< 900` tris), shadow proxy **`110–145` tris** (hard cap `< 180` tris).
- **Scale & Coordinate Contract:** `1 BU = 1 stud`, Blender **`-Y` nose (front)** / `+Y` tail / `+Z` dorsal → FBX export with `axis_forward='-Z', axis_up='Y'` so Studio imports **nose directly at `-Z`**, tail at `+Z`, dorsal at `+Y` (`MODEL_FORWARD_OFFSET = CFrame.identity`), verified via headless FBX round-trip re-import.

### 4 Blender Archetype Templates & 4 Shadow Proxies (`1 New` + `3 Reused`)
1. **Deep / Compressed Panfish & Cichlid (`Shadow_Disky` — reused):**
   - `Tilapia` *(plump continuous oval profile, single long continuous dorsal fin, rounded terminal snout, vertical flank bars)*
   - `Crappie` *(compact `SizeClass = S` deep compressed disc, concave S-curve forehead dip above upturned mouth, tall mirrored dorsal & anal fins, calico speckles)*
2. **Streamlined & Multi-Fin Cruisers (`Shadow_Oval` — reused):**
   - `Whitefish` *(streamlined silver salmonid, compact dorsal + rear adipose fin, small downward subterminal snout, deeply forked tail)*
   - `Grayling` *(streamlined salmonid crowned by an unmistakable tall 5–6-segment sapphire sailboat dorsal fin + adipose fin + vivid pelvic fins)*
   - `Shad` *(sleek laterally compressed silver coastal runner with deeper keel belly, single crisp dorsal, deeply forked tail, dark shoulder spot behind operculum)*
   - `Cod` *(heavy-shouldered `SizeClass = L` groundfish tapering to narrow peduncle, **three separate dorsal fins**, **two anal fins**, squared/broom-cut tail, single `Spine_Head`-locked chin barbel, pale curved lateral line)*
3. **Elongated Esocid Ambush (`Shadow_Spear` — reused from Uncommon batch):**
   - `Pickerel` *(slender tubular body, duckbill snout, bold dark vertical teardrop bar beneath the eye, interlocking chain-link flank bands, rear-set opposing dorsal & anal fins)*
4. **Asymmetrical Flatfish (`Shadow_Flat` — NEW shadow proxy, shared by both Unusual flatfish):**
   - `Flounder` *(broad rounded-diamond flatfish laid in the horizontal XZ plane with both eyes migrated onto the colored `+Y` ocular upper side, pure pale blind underside, continuous perimeter dorsal/anal fringe, tangerine ocellated spots, and wide notched/V tail)*
   - `Sole` *(graceful elongated tongue-oval flatfish in the horizontal XZ plane, both eyes on the `+Y` ocular upper side, continuous smooth ribbon dorsal/anal fringe wrapping smoothly into a rounded fan tail, warm coastal taupe mottling, and dark-tipped pectoral accent)*

### Complete 5-Role Cozy Fantasy Palette Table

| Species | Archetype | Shadow Proxy | `SizeClass` | Target Length (studs) | Dorsal Anchor | Mid Flank | Light Belly | Fin Tone | Focal / Glow Accent & Low-Poly Markings |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| **`Tilapia`** | Deep / Compressed | `Shadow_Disky` | `M` | `3.5` | `#4A5D4E` | `#A8B89A` | `#F4EFE0` | `#D97F62` | `#364238` vertical bars + `#F0B854` golden cheek/iris glint |
| **`Crappie`** | Deep / Compressed | `Shadow_Disky` | `S` | `2.8` | `#2E473B` | `#9CB8AC` | `#F2F7F4` | `#5A7D72` | `#1E2B26` calico blotches + `#E6C25C` gold eye ring |
| **`Whitefish`** | Streamlined Cruiser | `Shadow_Oval` | `M` | `3.8` | `#3D5B78` | `#D0DFEB` | `#F7FAFC` | `#8FA9C2` | `#A3D9E8` ice-aqua lateral sheen + `#243647` crisp iris |
| **`Grayling`** | Streamlined Cruiser | `Shadow_Oval` | `M` | `3.9` | `#3A3E6B` | `#9BA8D4` | `#F2F3FA` | `#5E5494` | `#5EE0D4` aqua sail-dorsal spots + `#F29B7E` rose fin rim |
| **`Pickerel`** | Elongated Ambush | `Shadow_Spear` | `M` | `4.4` | `#3D5428` | `#B8C769` | `#F5F2D6` | `#8FA154` | `#233318` chain-link flank bands + dark vertical eye teardrop |
| **`Shad`** | Streamlined Cruiser | `Shadow_Oval` | `M` | `3.7` | `#2A4D6E` | `#C4D9E8` | `#F5FAFC` | `#7A9DB8` | `#1B3047` dark shoulder spot + `#7FD3F0` silver-aqua sheen |
| **`Flounder`** | Asymmetrical Flatfish | `Shadow_Flat` *(NEW)* | `M` | `3.8` | `#7A6348` | `#C7AD84` | `#F5F0E6` | `#A88B63` | `#E87A3D` tangerine ocellated spots on `+Y` ocular upper side |
| **`Cod`** | Multi-Fin Cruiser | `Shadow_Oval` | `L` | `4.7` | `#5E503F` | `#B59E7A` | `#F5EEDF` | `#8A7356` | `#F7F1E3` pale curved lateral line + `#D4A55D` chin barbel |
| **`Sole`** | Asymmetrical Flatfish | `Shadow_Flat` *(NEW)* | `M` | `3.9` | `#5C4D42` | `#A8957E` | `#F2ECE1` | `#7E6C5A` | `#302721` dark pectoral tip & speckles + `#D9C39E` ribbon edge |

### Color Encoding & Mutation Survival
- Write vertex colors to `mesh.color_attributes["Col"]` (`BYTE_COLOR`, `CORNER`) strictly via **`.color_srgb`** alongside a shared `512×256` flat-swatch PNG atlas (`Closest` interpolation, `MAT_UnusualFishPalette`, embedded in `.fbx` via `embed_textures=True`).
- Keep Studio templates strictly at **`MeshPart.Color = Color3.new(1, 1, 1)`** and **`Material = Enum.Material.SmoothPlastic`** so Roblox never double-darkens textures.
- Represent bold species markings (chain links, calico blotches, sapphire sail spots, ocellated flatfish spots, pale lateral lines) via clean faceted vertex/UV zones rather than coplanar decals so all 10 mutations, dual-mutation blends (`Highlight` + sparkle particles), and Squall lighting remain crisp.

---

## 5. Shared 4-Bone Rig, Animation Tuning & Studio Runtime Guardrails

### Shared 4-Bone Spine Rig (`FishRig_<Id>`)
- **Exact Bone Chain:** `Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin` (`CFrame.identity` rest pose at frame `0`, `add_leaf_bones = False`, `use_armature_deform_only = True`, rotation-only curves, `bake_anim_simplify_factor = 0.0`).
- **Topology & Skinning Hygiene:**
  - `≥ 3` evenly spaced transverse edge loops straddling every bone joint seam (`Head/Mid`, `Mid/Tail`, `Tail/Fin`).
  - Unified C0-continuous longitudinal spine weights shared identically across torso and all segmented fins (`Auto Normalize`, `Limit Total = 4`, `Normalize All`, `Clean (0.001)`). Crucially, `Pickerel`'s rear dorsal/anal fins skin continuously across `Spine_Tail` and `Tail_Fin`, `Grayling`'s tall sail dorsal segments across 5–6 longitudinal spans, and `Cod`'s triple dorsals + twin anals follow the spine seamlessly.
  - Strict **`Spine_Head = 1.0`** weight lock on eyes, off-white catchlights, `Pickerel`'s duckbill snout, `Cod`'s chin barbel, and `Flounder`/`Sole` migrated upper-side ocular eyes.

### Archetype Animation Envelopes (`Swim_Loop` 30f / `Flop_Loop` 24f)

| Archetype | Species | `Swim_Loop` (30f = `1.0s`) Amps (`Head / Mid / Tail / Fin`) | `Swim_Loop` Phase Lag | `Flop_Loop` (24f = `0.8s`, Rotation-Only C-Start) |
| :--- | :--- | :--- | :--- | :--- |
| **Deep / Compressed** | `Tilapia`, `Crappie` | Yaw `2.6° / 7.2° / 15.5° / 24.8°` *(Crappie stiffer mid `6.4°`)* | `0° / -58° / -122° / -188°` | Tighter torso curl, strong lateral flank roll + crisp caudal follow-through |
| **Streamlined / Multi-Fin** | `Whitefish`, `Grayling`, `Shad`, `Cod` | Yaw `3.2° / 8.8° / 17.2° / 26.2°` *(Cod heavier `2.8° / 8.0° / 16.5° / 25.5°`)* | `0° / -60° / -125° / -190°` | Short coil (`f1–5`) → explosive asymmetric whip (`yaw ±15°→±50°`, `pitch ±13°..±20°`, `roll ±40°→±4°`) + trailing tail lag (`+1.6f` / `+2.8f`) |
| **Elongated Ambush** | `Pickerel` | Yaw `2.4° / 9.8° / 18.8° / 27.2°` *(rigid `Spine_Head` snout)* | `0° / -65° / -132° / -198°` | Powerful esocid C-start whip with posterior dorsal/anal fin sync and clamped snout yaw (`±6°`) |
| **Asymmetrical Flatfish** | `Flounder`, `Sole` | Stiffened in-plane perimeter weights + `PreSimulation` **dorsoventral pitch wave** (`±4° / ±11° / ±18°`) | `0° / -62° / -128° / -194°` | Suspend dorsoventral override during `Flop_Loop` to restore full multi-axis flatfish slap and roll rebound |

### Studio Runtime Pipeline & Non-Negotiable Guardrails
- **Flatfish Dorsoventral Pitch Override (`RunService.PreSimulation`):** Because `Flounder` and `Sole` rest horizontally in XZ (`+Y` ocular side up) and real flatfish undulate dorsoventrally perpendicular to their flattened plane, rigs flagged `Flatfish = true` damp local horizontal yaw from `Swim_Loop` inside `RunService.PreSimulation` (after `Animator` evaluates `PreAnimation`) and inject a proportional local pitch wave across `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (`Bone.Transform` remains client-local and non-replicated). Suspending the override in `Flop_Loop` restores normal multi-axis flopping.
- **Dynamic Speed & Size Scaling (`FishVisualRigUtil.ComputeSwimSpeed`):** Drives `AnimationTrack:AdjustSpeed` from the `0.42` idle/hover floor up through cruise (`1.00`) and burst/dart (`1.95+` for `Pickerel`/`Grayling`), scaled by species `BaseAnimSpeed` (`Grayling 1.22`, `Shad 1.15`, `Whitefish 1.05`, `Tilapia 0.98`, `Crappie 0.92`, `Sole 0.92`, `Flounder 0.88`, `Cod 0.86`, `Pickerel 0.85` stalk / `2.10` dart) and inversely by size tier (`Small 1.14x` → `Colossal 0.74x`) and Trophy (`0.80x`).
- **Priority Crossfading (`AdjustWeight`):** `Swim_Loop` on `Movement`, `Flop_Loop` on `Action`; smooth `0.15–0.22s` crossfades when hauled fish clear `Y = 0`.
- **Zero Bone-Fighting (`RunService.PreSimulation`):** All root `MeshPart` transforms batch through `workspace:BulkMoveTo` in `RenderStepped`; additive rotation-only turn curvature (`CFrame.Angles(0, 0, flexRad)`) runs strictly inside `RunService.PreSimulation` on `Spine_Mid`, `Spine_Tail`, and `Tail_Fin` (leaving `Spine_Head` locked `0°`, auto-damped to `0` in `Flop` mode).
- **Streaming, Mobile Budgets & Water Rules:**
  - `ModelStreamingMode = Enum.ModelStreamingMode.Atomic` on all 9 Unusual hero templates (`ReplicatedStorage/Assets/FishModels/Unusual/Fish_<Id>`) and `Shadow_Flat` (`ReplicatedStorage/Assets/ShadowModels/Shadow_Flat`); `CanCollide = false`, `CanQuery = false`, `CanTouch = false`, `CastShadow = false`.
  - Respect `MAX_VISIBLE_HERO_SWIMMERS = 6` + Showcase + active Haul cap.
  - Keep `Y = 0` `SmoothPlastic` water planes and `Y = -0.20` `OceanBackdrop` untouched; seat shadows flush at `SHADOW_SURFACE_Y = 0.015` (level `pitch = 0 / roll = 0`, zero detached XZ offset) with hero swimmers seated cleanly beneath (`heroY = -(heroHalfH + shadowHalfH) + bobY`).

### External Generator & Asset Paths
- **Generator Script:** `assets/blender/unusual_fish/generate_unusual_fish.py`
- **Palette Texture:** `assets/blender/unusual_fish/textures/unusual_fish_palette.png`
- **Hero FBXs (×9):** `assets/blender/unusual_fish/fbx/hero/Fish_<Id>.fbx` (`Fish_Tilapia`, `Fish_Crappie`, `Fish_Whitefish`, `Fish_Grayling`, `Fish_Pickerel`, `Fish_Shad`, `Fish_Flounder`, `Fish_Cod`, `Fish_Sole`)
- **Shadow Proxy FBX (×1 new):** `assets/blender/unusual_fish/fbx/shadow/Shadow_Flat.fbx` *(reusing `Shadow_Oval`, `Shadow_Disky`, and `Shadow_Spear`)*
- **Master Scene & QA Outputs:** `assets/blender/unusual_fish/unusual_fish_batch.blend`, `unusual_fish_manifest.json`, `renders/unusual_fish_contact_sheet.png`, `renders/unusual_fish_animation_qa.png`

## Related Docs
- [[Fish_Roster]]
- [[Rarity_Tiers]]
- [[Fish Spawner System]]
- [[Economy and Showcase System]]
- [[Story System]]
- [[Island NPC Quests]]
- [[Daily Tasks]]
- [[Fish Book]]
- [[Common Fish Blender Batch Spec]]
- [[Uncommon Fish Production Spec]]
- [[Fish Animation and Locomotion Reference]]
- [[Cute Stylized Fantasy Fish Design Reference]]
- [[Sprint Board]]

---

<!-- SOURCE: myrobloxgame/docs/05_Production/Phase 2 Fresh-Profile 45-Minute Progression Report.md -->

---
title: Phase 2 Fresh-Profile 45-Minute Progression Report
status: active
area: production
updated: 2026-12-13
---

# Phase 2 Fresh-Profile 45-Minute Progression Report

Observational, real-time 45-minute fresh-profile balance playthrough for **Open-World Net Fishing** (`Phase 2 — Gameplay Verification`). See [[Release Validation Phases]], [[Sprint Board]], [[Net Progression and Shop]], [[Boats and Travel]], and [[Economy and Showcase System]].

---

## 1. Run Metadata & Safety Confirmation

| Field | Recorded Value |
| --- | --- |
| **Date / Window** | `2026-12-13`, `18:31:31`–`19:16:54` (`+08:00`) (`unix 1797157891` → `1797160614`, `2,723s` / `45m23s`, `Auto` toggled off at `45m02s`) |
| **Local Place / Session** | `C:\Users\Felix\Documents\NET FISHING GAME DEV.rbxl` (`Studio PID 22672`, `studio_id: 48c6b779-869b-4ccd-8582-87991c8e2bd3`, Play Solo) |
| **GameId / PlaceId** | `GameId = 0`, `PlaceId = 0`, `persistedToCloud = false` |
| **Persistence Mode** | Confirmed **Memory-Only Studio Mode** (`memoryOnlyMode = true`, console: `[DataStorePersistence] Running in Memory-Only Studio Mode`); zero Cloud DataStore reads/writes |
| **Test Player** | `Michi4s` (`UserId = 3423150293`, temporary in-memory profile) |
| **Synced Source Parity** | Verified byte-for-byte before Play Solo: `NetCastingService = 62,699 B`, `PlayerInventoryService = 129,431 B`, `NetConfig = 10,207 B`, `BoatConfig = 7,227 B`, `EconomyConstants = 10,417 B`, `BaitConfig = 2,744 B` |
| **Pre-Test Cleanup** | Gracefully closed 3 leftover Server & Clients child processes (`PID 16464`, `11152`, `16212`) via `CloseMainWindow()`; verified single Edit Studio (`PID 22672`) remained before starting |
| **Interruptions** | `0` technical interruptions (`0s` paused/excluded); full uninterrupted `45:00` real-time run |
| **Post-Test State** | Play Solo stopped cleanly; Studio confirmed in `Edit` mode. **No code/config edits, no Cloud DataStore writes, no `save_place`, no publish, no commit, and no push occurred.** |

### Source-of-Truth Config Audit (Before Play)
All live configs under `src/ReplicatedStorage/Shared/` (`NetConfig`, `BoatConfig`, `EconomyConstants`, `BaitConfig`, `DailyTasksConfig`, `WeeklyTasksConfig`, `NpcQuestsConfig`) matched the active values documented in [[Net Progression and Shop]], [[Boats and Travel]], and [[Economy and Showcase System]]. No config discrepancy was found.

---

## 2. Starting State (`t = 0:00`) vs. Final State (`t = 45:00`)

| Metric | Fresh Baseline (`t = 0:00`) | Final Endpoint (`t = 45:00`) | Net Change |
| --- | --- | --- | --- |
| **Coins (Liquid)** | `0 C` | `33,651 C` | `+33,651 C` |
| **Unsold Bag Value** | `0 C` (`0/100`) | `668,907 C` (`63/120`, all `Fine`) | `+668,907 C` |
| **Unclaimed Fish Book** | `0 C` (`0/65`) | `55,000 C` (`5` new `Fine` × `11,000 C`) | `+55,000 C` |
| **Spent on Nets & Boats** | `0 C` | `594,000 C` (`509,000` nets + `85,000` boats) | `+594,000 C` |
| **Total Gross Value Generated** | `0 C` | **`1,351,558 C`** *(liquid + bag + unclaimed book + spend)* | `+1,351,558 C` |
| **Owned / Equipped Net** | `Twine` / `Twine` | `Twine, Rope, Reed, Bamboo` / **`Bamboo`** | `4/7` main ladder |
| **Owned / Equipped Boat** | None / `nil` | `Rowboat, Dinghy` / **`Dinghy`** | `2/6` boats |
| **License & Bag Cap** | `Lv. 1 Deckhand (0/240 XP)`, `100` cap, `0` Rebirths | **`Lv. 11 Tidecaster (3,182/3,240 XP)`**, `120` cap, `0` Rebirths | `+10` levels *(Rebirth #1 level-eligible)* |
| **Fish Book** | `0 / 65` | **`32 / 65`** (`49.2%` of launch roster) | `+32` species |
| **Daily / Weekly Tasks** | `0/3` Daily (`SellFish_5`, `CatchAny_8`, `CatchUncommon_2`), `0/3` Weekly (`Weekly_CatchAny_45`, `Weekly_HaulNets_15`, `Weekly_CatchMutated_5`) | **`3/3` Daily + Bonus claimed**; **`3/3` Weekly + Bonus claimed** | `100%` of rolled tasks |
| **NPC Quests Completed** | `0 / 14` | **`5 / 14`** (`Sunny_Perch3`, `Harbor_Anchovy3`, `Harbor_LanternFish1`, `Harbor_MutatedHarbor1`, `Harbor_DriftshoreCod3`) | `+5` quests |
| **Zones Reached** | `SunnyIsland` | **`SunnyIsland → LanternHarbor → Driftshore → Bluewide`** | `4/6` zones |
| **Bait Used** | None (`0` charges) | None (`0` charges; player saved Coins for nets/boats) | — |

---

## 3. Timestamped Progression Table (`0 / 5 / 10 / 15 / 20 / 30 / 45m`)

| Elapsed | Coins (Liquid) | Bag Count / Value | Equipped Net (Owned) | Equipped Boat (Owned) | License | Book / Tasks | Zone & How Reached | Mode, Conditions & Notable Events |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **`0m00s`** | `0 C` | `0/100` (`0 C`) | `Twine` (`Twine`) | None | `Lv. 1 Deckhand (0/240)` | `0/65` · `0/3` | Sunny Island (spawn) | Fresh profile verified (`P2_Prog_00m_Start`); walked to Barnaby (`Sunny_Perch3`), started `Auto` Easy fishing on `MainDock` (`0m50s`); `Day · Clear · High → Mid Tide`. |
| **`5m11s`** | `7,625 C` | `32/102` (`18,052 C`) | `Twine` (`Twine`) | None | `Lv. 2 Deckhand (245/378)` | `7/65` · `1/3` | Sunny Island (`SellingNpcPad`) | Liquid Coins plus bag value totaled `25,677 C` at `4m29s`, but most value remained in unsold fish and was not spendable; the player had also claimed `7` Common Book rewards (`+4,375 C`), `CatchAny_8` (`+1,750 C`), and `Lv. 2` (`+1,500 C`). `Ch. 1 · Ep. 1` story dialogue overlapped `Sell All` (`P2_Prog_05m_RopeNet`). `Night · Breezy · Mid Tide`. |
| **`10m12s`** | `6,618 C` | `23/104` (`27,350 C`) | `Rope` (`Twine, Rope`) | None | `Lv. 3 Netter (420/552)` | `10/65` · `3/3` | Sunny Island (`MainDock`) | Bought `Rope Net` (`24k C`) at `8m09s`; fished `MainDock` with `Auto` through natural **`Glowtide Surge`** (`+7` Uncommon, `6` mutated in ~90s; latest `+4 fish · 2,448 C [Frost]`, `P2_Prog_10m_Snapshot`). |
| **`15m25s`** | `50,647 C` | `18/106` (`16,167 C`) | `Rope` (`Twine, Rope`) | `Rowboat` (`Rowboat`) | `Lv. 4 Netter (526/762)` | `14/65` · `3/3` | **Lantern Harbor** (`Rowboat` Set-Course `14m26s`) | Claimed Book + all `3/3` Daily Tasks/Bonus, turned in `Sunny_Perch3` (`+3,250 C`), sold Sunny haul (`65,647 C`), bought `Rowboat` (`15k C` at `12m49s`), sailed to Lantern Harbor (`P2_Prog_14m_LanternHarbor`), `Auto` boat-fishing (`14` Common, `4` Uncommon, `4` mutated; `+4 fish · 3,313 C [Huge · 2x Moss]`); `Day · Clear · High Tide`. |
| **`19m45s`** | `193,522 C` | `60/110` (`59,153 C`) | `Rope` (`Twine, Rope`) | `Rowboat` (`Rowboat`) | `Lv. 6 Skiffhand (517/1,290)` | `18/65` · `3/3` | Lantern Harbor (swimming to `BoatPier`) | Claimed `4` Harbor Book species + `LanternHarbor Explorer` (`+22,000 C`), all `3` Weekly Tasks + `60k` Bonus (`+109,000 C`), and `Lv. 6` (`+4,500 C`) = **`+135,500 C` burst** at `18m39s`. `39` Common, `21` Uncommon, `10` mutated in bag; `Night · Misty · Mid Tide`. |
| **`29m57s`** | `78,522 C` | `101/114` (`210,167 C`) | `Reed` (`Twine, Rope, Reed`) | `Dinghy` (`Rowboat, Dinghy`) | `Lv. 8 Skiffhand (908/1,962)` | `27/65` · `3/3` | Driftshore → Lantern Harbor (`Dinghy` Set-Course) | Bought `Reed Net` (`110k C`, `21m36s`), turned in `Harbor_Anchovy3` + `Harbor_LanternFish1`, bought `Dinghy` (`70k C`, `23m08s`), reached **Driftshore** (`24m13s`), caught `45` Unusual (`+140k+ C` in ~3m), claimed `9` Unusual Book rewards (`+40,500 C`). Snagged on `DriftshoreSupplyRaft` during return auto-sail (`28m22s`, cleared manually). Natural **`Storm Surge 01:36 · Day`** active. |
| **`45m23s`** *(Auto off `45m02s`)* | `33,651 C` | `63/120` (`668,907 C`) | **`Bamboo`** (`Twine, Rope, Reed, Bamboo`) | **`Dinghy`** (`Rowboat, Dinghy`) | **`Lv. 11 Tidecaster (3,182/3,240)`** | **`32/65`** · `3/3` | **Bluewide** (`Dinghy` Set-Course `41m04s`) | Sold Driftshore bag (`+199,814 C`), completed `Harbor_MutatedHarbor1` + `Harbor_DriftshoreCod3`, closed final `39k` off Harbor Pier, bought `Bamboo Net` (`375k C`, `39m14s`), reached **Bluewide** (`41m04s`), caught `63` `Fine` fish (`668,907 C` in ~4m; best catch `Huge Star KelpEel 49,476 C`, `1 in 144,210`); `Day · Clear · High Tide` (`P2_Prog_45m_End`). |

---

## 4. Net, Boat & Zone Unlock Timeline

| Elapsed | Event Type | Milestone | Cost / Source | Balance After | Evidence |
| --- | --- | --- | --- | --- | --- |
| `0m00s` | Zone (Start) | **Sunny Island** (`Twine Net` starter) | `0 C` | `0 C` | `P2_Prog_00m_Start` |
| `4m29s` | Combined-Value Threshold | Liquid Coins plus unsold bag value reached `25,677 C` (`7,625` liquid + `18,052` bag), exceeding the `24,000 C` Rope price only when bag value is included; this was **not confirmed spendable balance** | `24,000 C` listed price | — | Server `GetProfileSummary` |
| `8m09s` | Net Unlock | **`Rope Net`** bought & auto-equipped at Sunny Island Fishmonger. Purchase time is confounded by ~`45s` of Ep. 1 story UI overlap and ~`2m50s` of MCP mouse-input calibration; exact time liquid Coins first reached `24,000 C` was not captured. | `-24,000 C` | `2,743 C` | `P2_Prog_08m_RopeNetUnlocked` |
| `12m49s` | Boat Unlock | **`Rowboat`** bought & spawned at Sunny Island Marina | `-15,000 C` | `50,647 C` | `P2_Prog_12m_RowboatUnlocked` |
| `14m26s` | Zone Reached | **Lantern Harbor** first reached via `Rowboat` Set-Course auto-sail | — | `50,647 C` | `P2_Prog_14m_LanternHarbor` |
| `21m36s` | Net Unlock | **`Reed Net`** bought & auto-equipped at Lantern Harbor Gear Stall (Pip) | `-110,000 C` | `83,522 C` | `P2_Prog_21m_ReedNetUnlocked` |
| `23m08s` | Boat Unlock | **`Dinghy`** bought & spawned at Lantern Harbor Dock | `-70,000 C` | `26,772 C` | `P2_Prog_23m_DinghyUnlocked` |
| `24m13s` | Zone Reached | **Driftshore** first reached via `Dinghy` Set-Course auto-sail | — | `26,772 C` | `P2_Prog_24m_Driftshore` |
| `39m14s` | Net Unlock | **`Bamboo Net`** bought & auto-equipped at Lantern Harbor Gear Stall (Pip) | `-375,000 C` | `17,901 C` | `P2_Prog_38m_BambooNetUnlocked` |
| `41m04s` | Zone Reached | **Bluewide** first reached via `Dinghy` Set-Course auto-sail | — | `17,901 C` | `P2_Prog_41m_Bluewide` |

*Note on `45:00` headroom:* The combined value of liquid Coins, the unsold Bluewide bag, and unclaimed Fine Fish Book rewards was `757,558 C`; only `33,651 C` was liquid at the endpoint. After selling the bag and claiming rewards, the next boat (**`Coastal Sailboat`**, `275,000 C`) would be affordable at `2.75x` its cost. **`Iron Net`** (`1,200,000 C`) / **`Fishing Skiff`** (`925,000 C`) were within ~`2–3` more minutes of Bluewide `Bamboo Net` fishing, based on the observed haul value.

---

## 5. Earnings, Spending & Key Player Choices

- **Gameplay Style:** Played entirely in **Easy (`Auto`)** mode (zero Challenge casts, zero Bait purchased, zero per-net/per-boat/enchant upgrades bought) to represent a realistic casual first-time player discovering docks, quests, Fish Book, Daily/Weekly tasks, and Set-Course sailing.
- **Major Non-Sale Coin Injections Observed:**
  - **Fish Book discoveries & milestones:** `~+73,875 C` claimed during the run (`7` Common, `11` Uncommon/Harbor + `LanternHarbor Explorer` `+15,000 C`, `9` Unusual `+40,500 C`), plus `+55,000 C` unclaimed (`5` Fine) at `45:00`.
  - **Daily Tasks (`3/3` + Bonus):** `+12,625 C` (`CatchAny_8` `1,750` + `SellFish_5` `1,625` + `CatchUncommon_2` `3,250` + `DAILY_BONUS` `6,000`).
  - **Weekly Tasks (`3/3` + Bonus) at `18m39s`:** **`+109,000 C`** (`Weekly_CatchAny_45` `15,000` + `Weekly_HaulNets_15` `13,000` + `Weekly_CatchMutated_5` `21,000` + `WEEKLY_BONUS` `60,000`).
  - **NPC Quests (`5` turned in):** `+74,000 C` (`3,250 + 4,250 + 9,000 + 15,000 + 42,500`).
  - **License Level-Up Bonuses (`Lv. 2 → Lv. 11`):** `+48,750 C` (`750 × (2+3+4+5+6+7+8+9+10+11)`).
  - **Fish Sales + Final Bag:** `~315,000 C` sold during the run + `668,907 C` unsold Bluewide bag = `~984,000 C` from fishing hauls.
- **Showcase Attempt Note:** Visited Sunny Island's West Promenade Showcase Slot 1 at `11m24s` and clicked the top picker row, but the slot remained empty through `45:00` (test UI-click interaction did not commit `SetShowcaseSlot`); therefore Showcase passive income contributed **`0 C`** in this run.

---

## 6. Runtime Errors, Gameplay Friction & Tool Limitations

- **Console Errors:** **`0` game script errors or `WaitForChild` warnings** across the full 45-minute session. The only console line was the expected `[DataStorePersistence] Running in Memory-Only Studio Mode` warning.
- **Genuine Gameplay / UX Observations:**
  1. **Set-Course Auto-Sail Snag on `DriftshoreSupplyRaft` (`28m22s`):** Selecting `Set Course → Lantern Harbor` from Driftshore (`(15, 3, -675)`) steered the Dinghy toward Lantern Harbor's east bypass leg (`X = 122, Z = -645`) directly into `DriftshoreSupplyRaft` (`(68, 2, -680)`), stopping the boat nose-first against the raft (`P2_Prog_28m_DinghyStuck`). Required manual reverse/steer clear before re-engaging Set Course.
  2. **Story UI Overlapping Active Shop/Dock Modals (Desktop):** `StoryDialogueModal` (`Ch. 1 · Ep. 1`, `P2_Prog_05m_RopeNet`) rendered directly over `MarketModal`'s `Sell All` button, and `StoryUnlockBanner` (`Ep. 04`, `Ep. 06`, `P2_Prog_12m_RowboatUnlocked`) rendered over `BoatDockModal`'s `Fast Travel` button and lower `MarketModal` cards.
  3. **Lantern Harbor `PierDeck` Water Climb Height (`31m15s`):** Swimming players (`Y = 0`) could not jump directly onto `PierDeck` (top at `Y = 4`) and had to swim over to `BoatPier`/`BoardwalkToQuay` (top at `Y = 3`) to re-enter the harbor on foot.
- **Distinguished Tool / Test-Control Overhead (Not Gameplay Gating):**
  - At `4m29s`, combined liquid Coins and unsold bag value reached `25,677 C`, but the bag value was not spendable until fish were sold. At the `5m11s` snapshot, liquid Coins were `7,625 C` and the bag was worth `18,052 C`. Rope Net was purchased at `8m09s`; story UI overlap and MCP mouse-input calibration make that purchase timestamp unsuitable as a normal-player pacing measurement. The exact time the liquid balance crossed `24,000 C` was not recorded.
  - Unfamiliar swimming/camera orientation added `~1m30s` across the two Lantern Harbor dismounts.
  - Showcase Slot 1 click did not register (`0 C` passive income tested).

---

## 7. Pacing Evaluation & Classification

| Progression Segment | Observed Result | Classification | Rationale & Caveats |
| --- | --- | --- | --- |
| **First Net (`Rope Net`, `24,000 C`) vs. `3–5 min` target** | Combined liquid + unsold bag value reached `25,677 C` at **`4m29s`**, but only `7,625 C` was liquid at the `5m11s` snapshot. Purchased at `8m09s`, with story UI and MCP input overhead; exact liquid-affordability time was not captured. | **Inconclusive** | The test did not record when spendable Coins first reached `24,000 C`, so it neither validates nor refutes the 3–5 minute purchase target. A follow-up must time the liquid balance or the actual purchase after ordinary fish sales, without MCP interaction delay. |
| **Early Boat + Harbor (`Rowboat 15k` → `Lantern Harbor`)** | `Rowboat` unlocked at **`12m49s`**; **Lantern Harbor** reached at **`14m26s`**, earlier than the documented ~`30–45m` target. | **Possible pacing concern (faster than target)** | A natural `Glowtide Surge` occurred at `~8m30s–11m30s`, and Book/task/level rewards also contributed. This is one run; review whether the intended Harbor target still applies before changing rewards or prices. |
| **Mid-Game Jump (`Reed Net 110k` + `Dinghy 70k` + `Driftshore`)** | Unlocked **`Reed Net`** (`21m36s`), **`Dinghy`** (`23m08s`), and reached **Driftshore** (`24m13s`) in rapid succession. | **Possible pacing concern** | Driven primarily by the **`+109,000 C` Weekly Tasks + Bonus burst** at `18m39s` (`45` catches / `15` hauls / `5` mutated completed naturally within `18` minutes of a brand-new profile). Combined with `LanternHarbor Explorer` (`+15k`), a brand-new player effectively skips the intended `Rope Net` Lantern Harbor farming phase and buys both `Reed Net` (`110k`) and `Dinghy` (`70k`) almost immediately upon arriving. |
| **Outer-Zone Acceleration (`Bamboo Net 375k` → `Bluewide`)** | **`Bamboo Net`** at **`39m14s`**, **Bluewide** at **`41m04s`**, and **`668,907 C` in `~4m`** of Bluewide `Auto` fishing (`~167k C/min` raw haul value, matching the same order of magnitude as the analytical `EasyShadow`/`EasyOpen` range). | **Inconclusive / Possible pacing concern** | Reached `4/7` main nets, `4/6` zones, `32/65` Fish Book, and **`Lv. 11` (Rebirth #1 eligible)** in a single `45`-minute casual `Auto`-only session without using Challenge mode, Bait, Showcase passive income, or Net/Boat Upgrades. If an active player uses Challenge mode (`~3x` EPM per the analytical model) plus Showcase slots, `Steel`/`Silver` may be reached within ~`60–90` minutes. Whether `45m → Bamboo/Bluewide/Rebirth-1` is the intended cozy pacing or too fast is a **design decision**, not a proven defect from one run. |

### Open Questions for Design Decision / Potential Second Run (No Economy Changes Applied)
1. **Starter Weekly Task Targets & `+60,000 C` Bonus:** Should `Weekly_CatchAny_45` / `Weekly_HaulNets_15` / `Weekly_CatchMutated_5` + `60k` Bonus remain completable in ~`18` minutes on Day 1 (acting as an intentional Day-1 hook into Lantern Harbor & Driftshore), or should starter weekly targets/rewards be scaled so Weekly Tasks span multiple sessions?
2. **Casual vs. Active Target Session Length:** In `45` minutes of `Auto`-only fishing (with ~`5m` of test/snag friction and `0` Challenge casts), the player reached `Bamboo Net`, `Bluewide`, and `Lv. 11`. Should a second validation run test **Challenge-active play** + **Showcase slots** + **No-Glowtide RNG** before making any balance decisions?
3. **Navigation & UI Polish Backlog Items Found During Play:**
   - Offset `DriftshoreSupplyRaft` (or adjust `BoatDriveController` bypass waypoints) so `Set Course → Lantern Harbor` from Driftshore does not collide with the raft.
   - Ensure `StoryDialogueModal` / `StoryUnlockBanner` do not occlude `MarketModal` / `BoatDockModal` action buttons.
   - Check Lantern Harbor `PierDeck` water-exit height or add a water ladder/low landing step.

---

<!-- SOURCE: myrobloxgame/docs/05_Production/Release Validation Phases.md -->

---
title: Release Validation Phases
status: active
area: production
updated: 2026-12-13
---

# Release Validation Phases

This is the single status overview for the four stabilization and release-readiness phases from the repository audit. [[Sprint Board]] holds the task-level queue; this note groups the work by exit goal. Feature development in [[Season 1 Mechanics Plan]] and post-launch content in [[Roadmap]] remain separate.

## Phase 1 — Stability

**Goal:** Make persistence, server-authoritative systems, and the project build safe and repeatable.

**Status: In progress — core fixes and controlled verification are complete; final independent-server and real-player shutdown checks remain open.**

### Completed
- Fixed production persistence fail-closed behavior, profile readiness gating, and cross-server session lease protections.
- Passed `14/14` isolated persistence unit tests, profile serialization/migration checks, staging profile round-trip/reconnect, 68-second autosave and lease renewal, controlled lease conflict/recovery checks, and a `BindToClose` flush using a dedicated staging proxy key. See [[DataStore Persistence]].
- Passed Play Solo boat movement correction and finite ocean-bound checks. See [[Boats and Travel]].
- Passed the local Argon build with `59/59` source scripts included; added the root developer README, reconciled asset inventory, and read-only GitHub validation workflow.

### Remaining
- [ ] Test a real lease conflict between **two independent live staging servers** with distinct `JobId`s.
- [ ] Verify controlled real-player server shutdown and cloud flush ordering on the latest staging build.
- [ ] Run the first GitHub Actions workflow and record its result; it requires the current workflow and source changes to be pushed.
- [ ] Decide whether to configure a meaningful Roblox-aware semantic Luau analysis toolchain; standalone analyzer output without Roblox definitions is not a valid substitute.
- [ ] Reconstruct and verify Studio-only world/assets from a clean checkout, if clean-clone reconstruction is required for release.

**Exit when:** Both live staging checks pass on the latest approved build, the validation workflow has a recorded successful run, and the release build/world reconstruction path is documented.

## Phase 2 — Gameplay Verification

**Goal:** Verify the existing fishing loop, progression, multiplayer behavior, and supported device input.

**Status: In progress — Play Solo, 2-player co-op, bounded 2-player remote stress, Studio local-server Luau RNG telemetry, and the uninterrupted 45-minute fresh-profile progression playtest passed/completed; mobile `TouchGui`/modal overlaps found in Device Simulator, physical touch-gesture playtest, and deployed-server RNG telemetry remain open.**

### Completed
- Play Solo coverage passed for Easy, Auto-Cast, Challenge outcomes, cancellation and rejection cases, all `15` nets, all `6` zones, and all `6` boats. The seeded economy simulator passed `18/18` source-parity checks; it models expected results and is not deployed-server RNG telemetry. See [[Net Casting System]], [[Fish Spawner System]], and [[Economy and Showcase System]].
- A Server & Clients test with two players ran in memory-only Studio (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, `PlaceId = 0`, `memoryOnlyMode = true`):
  - **A — separate profiles and simultaneous casts:** Pass.
  - **D — seating and player-leave cleanup:** Pass; the non-owner left during a cast and the owner later left, with expected seat/boat cleanup.
  - **E — profile isolation and Career Record Board:** Pass for the temporary in-memory players.
  - **B — same-boat crew aura (retested after status-sync fix):** Pass; both clients symmetrically reported `crewAllies = 1`, `sameBoatAllies = 1`, `sharedAllies = 0`, `bonusLuckPct = 12`, `intervalReductionPct = 6`, `mutChanceBonusPct = 0` when fishing on the same boat (`>14` studs apart and during `Hauling` transitions) in both cast orders.
  - **C — shared-net synergy & boundary checks (retested after status-sync fix):** Pass; both clients symmetrically reported `sharedAllies = 1`, `bonusLuckPct = 24`, `intervalReductionPct = 6`, `mutChanceBonusPct = 15` when both were `Soaking` within `14` studs XZ (`6.0` studs and `13.5` studs) in both cast orders, cleared `sharedAllies` to `0` on both clients as soon as either entered `Hauling`, and returned `0` bonuses for `14.5` studs XZ (`>14`), idle boatmate, unseated/on-foot teammate (`3.0` studs away), and separate boats (`Rowboat_-1` vs `Rowboat_-2`, `9.3` studs away). Zero game script errors across Server, Client 1, and Client 2.
- **Retest provenance:** The synced server script matched disk byte-for-byte (`62,699` bytes; blob `5dce85e`). Test used local players `-1` and `-2`; no cloud experience or Cloud DataStore was touched. Source fix remained uncommitted and unpublished.
- **Bounded 2-player multi-client remote/load stress (memory-only Server & Clients, `GameId = 0`):** Pass — sent `2,254` bounded requests across all `37` client-to-server remote entries (`214` Stage 1 control+malformed + `240` Step 2A + `600` Step 2B + `1,200` Step 2C across 2 concurrent clients). Every `2.0s`-debounced sync remote responded once per client per burst, malformed payloads (NaN/Inf/bad Vector3/oversized strings/invalid enums) caused `0` profile mutations (`P1`/`P2` coins, fish, nets, boats invariant), server Heartbeat stayed smooth (`5,366` frames, `maxDt = 0.0213s`), `0` game script errors, and post-stress valid casts passed cleanly on both clients.
- **Roblox Studio local-server Luau RNG telemetry (`FishSpawnerService` live `Random.new()`, non-mutating, chunked):** Pass — sampled `220,000` live Luau server rolls (`N = 20,000`/case across all `6` zones, Open-Water vs. Shadow boost, `Luck = 1.00 / 2.20 / 2.65`, size tiers, and single/dual mutations; fixed `Day/Clear/NoBait`). All `14/14` goodness-of-fit checks passed at $\alpha = 0.01$ ($\chi^2 \in [0.00, 4.17]$, $\max|z| = 1.64$). *Note: Studio local-server VM sampling only—not deployed public-server telemetry.*
- **Uninterrupted 45-minute fresh-profile progression playtest (Play Solo, `NET FISHING GAME DEV.rbxl`, `GameId = 0`, memory-only):** Completed — full real-time Easy/`Auto` playthrough (`0` errors, `0` interruptions) from `0 C` / `Twine` / `Lv. 1` to `Bamboo Net`, `Dinghy`, **Bluewide** (`4/6` zones), `32/65` Fish Book, `5/14` NPC quests, `Lv. 11 Tidecaster`, and `1,351,558 C` total gross value (`33,651 C` liquid + `668,907 C` bag + `55,000 C` unclaimed book + `594,000 C` spent). At `4m29s`, liquid Coins plus unsold bag value totaled `25,677 C`, but the test did not capture when spendable Coins first reached the `24,000 C` Rope Net price; purchase at `8m09s` was confounded by UI and MCP input overhead, so the `3–5m` purchase target remains unverified. The run flagged a `+109,000 C` Day-1 weekly task/bonus burst at `18m39s`, Lantern Harbor reached at `14m26s` versus the documented `30–45m` target, Set Course snagging on `DriftshoreSupplyRaft` (`28m22s`), and desktop Story modal overlaps. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].

### Remaining
- [ ] **Fix mobile `TouchGui`/modal UI defects caught in Device Simulator (`iPhone 17 Pro` `750×381` & `iPhone 7` `666×374`, landscape) and run a real physical touch-gesture playtest:**
  - `TouchGui.JumpButton` overlaps `CosmeticShopHUD.ShopPill` (`47×14px` on `iPhone 17 Pro`; `46×14px` on `iPhone 7`) and `PhotoModeHUD.PhotoPill` (`19×14px` on `iPhone 7`).
  - `FishBookModal` header & close `X` button are overlapped by higher-`DisplayOrder` top pills (`WorldStatusPill`, `Tasks · 1/3`), and `StoryUnlockBanner` overlaps the bottom of `FishBookModal` and the haul summary toast (`+2 fish · 905 C` on `iPhone 7`).
  - `17` visible interactive buttons scale below `44px` height (`17–27px` tall); all `12` game `ScreenGui`s use `ScreenInsets = CoreUISafeInsets` instead of `DeviceSafeInsets`; desktop hotkey hints (`Photo [P]`, `Manual Helm (WASD)`) remain visible when `TouchEnabled = true`.
  - Studio Device Simulator resizes the viewport and enables `TouchGui` but does not inject real physical touch gestures; real touch-device playtesting remains open.
- [ ] **Blocked (requires approved publish):** Gather deployed public-server Roblox RNG/economy telemetry on an approved staging/release server (Studio local-server Luau VM sampling passed `14/14` checks above, but deployed-server telemetry cannot run without publishing).
- [ ] **Design decision / optional follow-up:** Review [[Phase 2 Fresh-Profile 45-Minute Progression Report]] findings (starter Weekly Tasks `+109k C` Day-1 burst, `DriftshoreSupplyRaft` auto-sail snag, Story modal overlap over shop/dock modals, and Lantern Harbor `PierDeck` water-exit height) before deciding on any economy/UX adjustments.

**Exit when:** Mobile `TouchGui`/modal overlap defects are fixed and verified on a real touch device, deployed-server RNG telemetry is collected (if required for balance decisions), and any economy changes are based on an explicit design decision plus runtime evidence. The co-op status-sync retest, bounded 2-player remote stress, Studio local-server Luau RNG checks, and the 45-minute fresh-profile progression playtest are complete.

## Phase 3 — Presentation

**Goal:** Complete the visual, animation, audio, and optional narrative layers that make the implemented mechanics feel finished.

**Status: In progress for fish art; other presentation work remains planned or parked.**

### Completed
- Common fish and shadow batch rebuilt and wired into the Studio workflow.
- Uncommon fish and `Shadow_Spear` batch imported and integrated.
- Core world blockout and mechanics polish pass completed.

### Remaining
- [ ] Finish and import the nine Unusual Driftshore fish and `Shadow_Flat` batch.
- [ ] Publish final live `Swim_Loop` and `Flop_Loop` animation assets, replace placeholder IDs, and verify permissions/loading in a live server.
- [ ] Complete the custom island, harbor, boat, and environmental art polish pass.
- [ ] Decide when to resume parked audio work (`D1`), Nori companion/ritual (`M2`), sub-zone anchors (`M6`), climax story scenes, and home-dock keepsakes/helper pets (`D4`).
- [ ] Review UI, visual effects, and asset performance on target devices.

**Exit when:** Required launch assets and animations have verified live IDs and permissions, launch-critical visual/audio feedback is complete, and optional story work is either completed or explicitly kept out of launch scope.

## Phase 4 — Release Preparation

**Goal:** Prepare an approved, reproducible release candidate and verify its live configuration.

**Status: Not started; gated by Phase 1/2 sign-off and explicit publishing approval.**

### Remaining
- [ ] Finalize the game title and release scope.
- [ ] Verify Creator Dashboard ownership/permissions for imported asset IDs and resolve animation IDs and GamePass placeholders.
- [ ] Configure and verify live GamePass IDs, purchase ownership behavior, and Paid Random Items compliance.
- [ ] Complete production DataStore and server-shutdown sign-off on the latest staging build.
- [ ] Reconstruct the release place from documented source/assets, then create a clean release build and rollback plan.
- [ ] Run final multi-player, mobile, persistence, monetization, and visual QA against the release candidate.
- [ ] Publish only after the release checklist is reviewed and publishing is explicitly approved.

**Exit when:** The release candidate has a reproducible build path, all production services and monetization settings are verified, final QA is recorded, and a rollback path is ready.

## Current Next Task

1. Fix the mobile `TouchGui`/modal UI overlap defects caught in Device Simulator (`JumpButton` vs `ShopPill`/`PhotoPill`, `FishBookModal` z-order vs top HUD pills & `StoryUnlockBanner`, `<44px` tap targets, `DeviceSafeInsets`), then re-verify in Device Simulator and on a physical touch device.
2. Keep the Phase 1 live-server checks (two-server lease conflict, controlled real-player shutdown), deployed-server RNG telemetry, and first GitHub Actions CI run tracked as blockers until publishing/pushing is approved.
3. Review [[Phase 2 Fresh-Profile 45-Minute Progression Report]] to decide whether starter Weekly Task targets/rewards, `DriftshoreSupplyRaft` auto-sail clearance, Story modal z-order over shop/dock modals, and Lantern Harbor `PierDeck` water climb height warrant follow-up fixes.

See [[Sprint Board]] for current ownership and task status. Post-launch expansions remain listed in [[Roadmap]].

---

<!-- SOURCE: myrobloxgame/docs/05_Production/Roadmap.md -->

---
title: Roadmap
status: active
area: production
updated: 2026-12-13
---

# Roadmap

Fishing is the game. Story stays optional, skippable, and lightweight. Features ship in clean vertical phases so every release feels complete. See [[Concept_Summary]], [[Season 1 Mechanics Plan]], [[Release Validation Phases]], [[Sprint Board]], and [[Story_Bible]].

## Implemented Launch Foundation *(Live in `src/`)*
- **Core Loop & Modes:** Easy (AFK + Auto-Recast) and optional Challenge Mode (`Perfect` / `Good` / `Miss` timing bar + `12` Resisting Fish predator species).
- **World & Zones:** `SunnyIsland` starter cove, `LanternHarbor` hub, and `4` connected outer zones (`Driftshore`, `Bluewide`, `DeepReef`, `SunkenReach`) with `4` Floating Supply Rafts, day/night/tide/weather (`Clear`–`Squall`), and server-wide `GlowtideSurge` world events.
- **Fish, Hotspots & Pity:** `65` species across `7` active tiers (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`, `Normal`, `Big`, `Huge`, `Colossal`) with `1 in X` odds, `10` mutations (up to 2 per catch), unified **Luck** scaling across rarity/mutation/size, `FeedingFrenzy` / `ShimmeringSchool` Hotspots, Roaming Trophy schools, and Fair-Odds Pity (`PlayerProfile_v1.pity`).
- **Gear, Boats & Upgrades:** `7` main ladder nets (`Twine` → `Silver`) + `8` special side nets (`LanternNet` → `GoldenNet`), `6` drivable boats (`Rowboat` → `LanternGalleon`) with passive perks, Set-Course Auto-Sail & Fast-Travel docks, Co-op Crew Aura & Shared Net Casting, per-net/per-boat/per-second Showcase upgrades (`+5x` scale), `1–3` Enchant slots (`AutoSellWeave`), and Coin-only Bait & Chum.
- **Meta & Social Features:** Fishing License Lv. `1–50` + **Rebirths starting at Lv. 10**, **Fish Book** (`Book • X/65` + Harbor Light milestones + optional Season 1 Replay Journal backend), Daily (`16` pool) & Weekly (`12` pool) Tasks, `14` Barnaby/Mira NPC Quests, Cosmetic Shop (Coins + `GamePassId = 0` Robux placeholders), Career Record Boards (4 Server Crowns + Top-5), Photo Mode, and `PlayerProfile_v1` DataStore saving.

---

## Release Validation

The project audit's four delivery phases and their current status are tracked in [[Release Validation Phases]]; task-level details remain on [[Sprint Board]].

1. **Phase 1 — Stability:** Persistence fixes and controlled staging checks, boat movement validation, and Argon build checks are complete; two independent live-server persistence checks, first CI run, and clean reconstruction follow-ups remain.
2. **Phase 2 — Gameplay Verification:** Core Play Solo checks, two-player co-op verification, bounded two-player remote/load stress (`2,254` requests across `37` client-to-server remotes), Studio local-server Luau RNG telemetry (`220,000` rolls; `14/14` checks), and the real-time 45-minute fresh-profile progression run passed in memory-only Studio. Device Simulator exposed mobile HUD/modal overlap and undersized touch targets; physical touch-device QA and deployed public-server RNG telemetry remain open. The progression run flagged a Day-1 weekly reward burst and Set-Course/UI/world-access issues; balance and fix decisions remain open. See [[Phase 2 Fresh-Profile 45-Minute Progression Report]].
3. **Phase 3 — Presentation:** Common/Uncommon fish asset batches are integrated. Unusual fish work, live animation IDs, world-art polish, and parked story/audio content remain.
4. **Phase 4 — Release Preparation:** Not started. Final title, asset and monetization configuration, production sign-off, release build/recovery plan, and final QA are gated on earlier phases and explicit publishing approval.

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

---

<!-- SOURCE: myrobloxgame/docs/05_Production/Season 1 Mechanics Plan.md -->

---
title: Season 1 Mechanics Plan
status: approved
area: production
updated: 2026-12-13
---

# Season 1 Mechanics Plan (*Nori's List* — 1-Month Sprint)

> [!NOTE] Pure Gameplay Mechanics Pivot (Story & Audio Paused)
> **Option A**, **M3** (`Squall` + `StormNet`), **M5** (Fair-Odds Pity), **M1** (Story Episode Engine & Replay Journal), **D2** (Dynamic Hotspots & Roaming Trophy Schools), **M4-Lite** (Glowtide Surge Mechanics), **D3** (Co-op Crew Bonuses & Shared Net Casting), **D5** (Career Record Board, Photo Mode & `BubbleNet`/`ChainNet`), and **Core Blockout & Mechanics Polish Passes** are implemented. **M4** Multi-Event Ocean Surges (`Glowtide Surge`, `Night Drift`, `Deep Frenzy`, `Storm Surge`) remains in progress. The two-player verification run and follow-up co-op status-sync retest passed for simultaneous casts/profile isolation, seating/leave cleanup, record-board updates, symmetric Crew Aura and Shared Net results, both cast orders, and distance/seating boundaries in memory-only Studio. Bounded two-player remote/load stress (`2,254` requests across `37` client-to-server remotes), Studio local-server Luau RNG telemetry (`220,000` rolls; `14/14` checks), and the 45-minute fresh-profile progression run also completed in memory-only Studio. Mobile HUD/modal defects found in Device Simulator, physical touch-device playtesting, and deployed public-server RNG telemetry remain open. The progression run flagged the Day-1 Weekly Task reward burst and navigation/UI/world-access issues; economy and UX decisions remain open pending review of [[Phase 2 Fresh-Profile 45-Minute Progression Report]]. All story/dialogue work (**M2**, **M6**, **M4 climax story scenes**, **D4**) and audio (**D1**) remain parked. See [[Release Validation Phases]], [[Sprint Board]], [[Story_Bible]], [[Roadmap]], [[RemoteEvent Contracts]], and [[DataStore Persistence]].

## 1. Goal & Guardrails
- **Target:** Finish all gameplay mechanics required to play **Season 1 (*Nori's List*, Episodes 1–24)** start-to-finish within **1 month**.
- **Firm Commitment vs. Stretch:** **M1–M6 + D1 + D2** were scoped as the core Season 1 commitment, alongside stretch items **D3–D5**. In the current pure-mechanics baseline, **Option A**, **M1**, **M3**, **M4-Lite**, **M5**, **D2**, **D3**, **D5**, and **Polish** are complete; **M2**, **M4 Climax Story**, **M6**, **D1**, and **D4** remain parked.
- **Scope Boundary:** Publishing setup, live monetization/GamePass wiring, and 3D/voice art polish are **paused** for this sprint—focus strictly on server-authoritative gameplay systems, blockout anchors, and clean UI/audio hooks.
- **Architecture Guardrail:** Keep `PlayerInventoryService.luau` thin (additive `PlayerProfile_v1` fields + minimal accessors only); isolate new mechanics in dedicated modules (`StoryService.luau`, `CompanionService.luau`, `WorldEventService.luau`, `SoundController.luau`).
- **Asset & Placeholder Guardrail:** Keep `AudioConfig.luau` tolerant of blank/placeholder `SoundId`s, and keep **M2**, **M6**, and **D4** strictly greybox blockout parts.
- **Compatibility:** Keep all existing `PlayerProfile_v1` save keys and IDs backwards-compatible using additive schema updates.

---

## 2. Already Built Baseline (`src/` Audit)
- **Core Loop & Modes:** Easy (AFK) + Challenge mode (aim/timing bar + 12 resisting fish), 7 active rarity tiers (`Common` → `SuperRare`), **5 Fish Size tiers** (`Small`–`Colossal`) + `1 in X` odds + unified **Luck** alignment, all **65 launch species** across 6 zones (`SunnyIsland` → `SunkenReach`), and all **10 mutations** (with dual-mutation rolls).
- **Progression & Economy (`+5x` scale):** All 7 main nets (`Twine` → `Silver`) + 8 special side nets (`LanternNet` → `GoldenNet`), 6 boats (`Rowboat` → `LanternGalleon`) with passive perks, set-course auto-sail & fast-travel docks, per-net/per-boat/per-second Showcase (`Coins/sec`) upgrades, 1–3 Enchant slots + Auto-Sell Weave, Bait/Chum, Fishing License Lv. 1–50 (10 ranks) + Rebirths (Lv. 10+), **Fish Book**, Daily/Weekly tasks, 14 Barnaby/Mira quests (with `TurnInDialogue` & `VoiceLineId` hooks), Cosmetic Shop, Career Record Boards, Photo Mode, and `PlayerProfile_v1` persistence.
- **World Baseline:** Day/Night (`Dawn`/`Day`/`Dusk`/`Night`), Tides (`Low`/`Mid`/`High`), 4 calm weathers (`Clear`, `Breezy`, `LightRain`, `Misty`), and waypoint-roaming fish shadows.

---

## 3. Must-Have Mechanics *(Required to Play Season 1 Start-to-Finish)*

- [x] **M1 — Story Episode Engine & Replay Journal (S1 Eps 1–24)**
  - **Why:** Zero story progression or dialogue-beat code exists yet; [[Story_Bible]] requires optional, skippable 20–40s episodes unlocked via gameplay milestones (first haul → License/Fish Book/zone milestones → Ep 24).
  - **Scope:** `StoryEpisodesConfig.luau` (all 24 S1 beats mapped onto the 6 existing zones + optional `VoiceLineId` keys), `StoryService.luau` (unlock triggers & server validation), `PlayerProfile_v1.story` additive persistence, and `StoryUiController.luau` (compact skippable dialogue bubble overlay + Journal replay tab).
- [ ] **M2 — Nori Companion & Ritual Loop *(Parked · Story Pending)***
  - **Why:** Nori is the emotional core of Season 1 (*Nori's List*, Eps 1–24), yet has no companion/behavioral system in `src/`.
  - **Scope:** `CompanionService.luau` + `CompanionVisualController.luau` (blockout rig/marker that follows on docks & rides on boats), **The Ritual** (2 float taps + *"Cast it, Knots!"* on first cast of a trip), reactive quips/bubbles on rare catches, mutations, rain, and night, plus stat-free **Bond levels** unlocking emotes and *Nori's Corner* keepsakes.
- [x] **M3 — Squall / Storm Weather, Outer-Sea Feel & `StormNet`**
  - **Why:** `WorldEnvironmentConfig.luau` currently stops at `LightRain` / `Misty`; Season 1 needs storms for Ep 7 (*Rain Day*), Ep 17 (*Braving the Storm* Marlin), Ep 18 (*Storm Eel*), and `Storm` mutation gating, plus a storm-tuned side net.
  - **Scope:** Add `Squall` weather state to `WorldEnvironmentConfig` & `WorldEnvironmentService` (lightning flash/thunder cues, stronger boat wave sway in outer zones while keeping `SunnyIsland` / `LanternHarbor` cozy/safe, boosted `Storm` mutation & luck), and ship **`StormNet`** in `NetConfig.luau` alongside it in Week 1.
- [ ] **M4 — Multi-Event Ocean Surges (`In Progress`) & S1 Climax (Surge Mechanics *In Progress* / Story Scenes *Parked · Story Pending*)**
  - **Why:** [[Story_Bible]] §12 & Eps 22–24 center on **Glowtide Surge** (`Star` + `Rainbow` mutation surge) plus **The Hum**, and expanding M4 with rotating ocean surges (`Night Drift`, `Deep Frenzy`, `Storm Surge`) gives every server cycle distinct biome/gameplay boosts.
  - **Scope:** Expand `WorldEventConfig.luau`, `WorldEventService.luau`, `FishSpawnerService.luau`, `NetCastingService.luau`, and `WorldStatusPill` / `WorldStatusPopover` with `GlowtideSurge`, `NightDrift`, `DeepFrenzy`, and `StormSurge` (reusing `Remotes/World` with zero new RemoteEvents or `PlayerProfile_v1` changes; `M4_Glowtide` triggers strictly on `GlowtideSurge`); **S1 Climax Story Scenes (Eps 22–24)** remain parked.
- [x] **M5 — Fair-Odds Pity Timer**
  - **Why:** Promised in [[Concept_Summary]] & [[Roadmap]] and currently missing (`0` refs in `src/`); essential so players can reliably finish late-S1 catches (`Marlin`, `Coelacanth`, `SuperRare`) without RNG walls.
  - **Scope:** Server-tracked dry-streak counters in `NetCastingService` / `PlayerInventoryService` (gradual luck ramp toward higher-tier/mutated catches, reset on hit, persisted or session-safe).
- [ ] **M6 — Season 1 Sub-Zone Anchors & Supporting Cast Triggers *(Parked · Story Pending)***
  - **Why:** Season 1's 12 story zones map onto the 6 existing water zones ([[Story_Bible]] §6 note); episodes referencing sub-areas (e.g., Pike Challenge in Ep 9, Moon Carp at night in Ep 14, wreck spot in Ep 19) need lightweight zone/time/weather hooks.
  - **Scope:** Add lightweight water-buoy sub-zone markers and condition checks (time-of-day/weather tags on specific S1 milestone catches + minimal blockout NPCs or postcard/radio beats for key S1 cast like Juno & Captain Ro) without building 6 new islands.

---

## 4. High-Impact Depth Mechanics *(Pure Mechanics Active + Parked Audio/Story)*

### Pure-Mechanics Queue (`D2`, `D3`, `D5`)
- [ ] **D1 — Core Audio / SFX & Ambient Soundscape *(Parked · Skipped for Now)***
  - **Why:** `src/` currently has `0` `Sound` instances; audio feedback drastically improves casting/hauling feel without 3D art changes.
  - **Scope:** `SoundController.luau` + `AudioConfig.luau` (centralized `SoundId` table tolerant of blank/placeholder `SoundId`s for cast splash, float-tap ritual, bite chime, Challenge tick/perfect ding, haul pop, coin clink, rain/thunder, and **The Hum**, with mute/volume toggle).
- [x] **D2 — Dynamic Fish Hotspots & Roaming Trophy Schools *(Done)***
  - **Why:** Rewards active boat sailing & scouting beyond static zone farming; matches Update 2 roadmap cleanly.
  - **Scope:** Extend `FishSpawnerService.luau`, `FishShadowVisualController.luau`, and `NetCastingService.luau` with timed **`FeedingFrenzy`** and **`ShimmeringSchool`** hotspots (Neon water rings, extra stock, faster bites, boosted luck/mutation odds) and rare **Roaming Trophy Shadows** (`isTrophy`, long sweeping paths, boosted rarity/weight/mutation rolls, Challenge resisting timing).
- [x] **D3 — Co-op Crew Bonuses & Shared Net Casting *(Done)***
  - **Why:** Boats already support 2–6 seats (`BoatConfig.luau`), and crew synergy/shared nets directly expand multiplayer gameplay.
  - **Scope:** Proximity/same-boat crew aura (`+haul speed` / `+luck` scaling with nearby casters) + lightweight **Shared Net** bonus when 2+ players cast into the same hotspot/school simultaneously.
- [ ] **D4 — *Nori's Corner* Home Dock Keepsakes & Helper Pets *(Parked · Story Pending)***
  - **Why:** Directly supports Ep 11 (*Nori's Corner*) and cozy retention from [[Concept_Summary]].
  - **Scope:** Unlockable greybox dock keepsake toggles/slots on `SunnyIsland` dock tied to S1 episodes/bond levels, plus 1–2 lightweight greybox helper pets (seagull/otter blockout) for cozy haul/flavor animations.
- [x] **D5 — Career Record Board, Photo Mode & Remaining Side Nets *(Done)***
  - **Why:** Career records are already saved in `PlayerProfile_v1`; surfacing them and rounding out remaining side nets adds late-month replayability.
  - **Scope:** In-world/HUD **Record Board** (heaviest catch, Challenge streaks, Fish Book %), **Photo Mode** toggle (hide HUD + camera framing), and `BubbleNet` / `ChainNet` in `NetConfig.luau`.

---

## 5. Explicitly Deferred to Season 2+ *(Cut to Protect the 1-Month Timeline)*
- **Season 2–6 Story, Antagonists & Endgame Bosses:** *The Dredge* (16 eps), Vane & Edda, Dredgeport / Ember Shoals / Crystal Reach / Glowtide Gate, *The First Weavers*, **The Keeper** co-op world boss (S4), *Skyward* (S5), and *The Last Net* (S6).
- **Reserved Rarity Tiers (#8–#37), Gear & Boats:** `UltraRare` through `Glitch/Paradox/Unobtainable`, Coral/Pearl/Starweave/Ancient nets, Boats #7–#12 (beyond `Rowboat` → `LanternGalleon`), and reserved mutations (`Ember`, `Crystal`, `Pearl`, `Ghost`, `Neon`, `Candy`, `Sand`, `Ink`).
- **Separate Sculpted Islands for Sub-Zones:** Building 6 brand-new 3D islands (`Willowbend`, `Coral Gardens`, `Kelpwood`, `Moonwake Bay`, `Icebreak Strait`, `Stormwake Sea`, `Pearl Deep`) — keep S1 mapped onto the 6 existing zones + lightweight buoy sub-spots during this mechanics sprint.
- **Net Crafting & Player Trading:** Recipe/material crafting loops and player-to-player trade systems.
- **Publishing, Live Monetization & 3D/Voice Art Polish:** Live DataStore API Services publish setup, live Robux GamePass IDs / Paid Random Items compliance cleanup ([[Monetization]]), Season Pass, Blender meshes/animations, and recorded voice clips (keep `VoiceLineId` hooks ready).

---

## 6. Pure-Mechanics Execution Queue
- [x] **Completed:** **Option A** (Zone-gated `ShopZoneId` net unlocks + 4 greybox Floating Supply Rafts) + **M3** (`Squall` weather + `StormNet`) + **M5** (Fair-Odds Pity Timer) + **M1** (Story Episode Engine & Journal Replay UI, S1 Eps 1–24) + **D2** (Dynamic Fish Hotspots & Roaming Trophy Schools) + **M4-Lite** (Server-Wide Glowtide Surge Mechanics) + **D3** (Co-op Crew Bonuses & Shared Net Casting) + **D5** (Career Record Board, Photo Mode & `BubbleNet`/`ChainNet`) + **Core Blockout & Mechanics Polish Passes**
- [ ] **In Progress:** **M4 — Multi-Event Ocean Surges (`Glowtide Surge`, `Night Drift`, `Deep Frenzy`, `Storm Surge`)** ([[Release Validation Phases]], [[Sprint Board]])
- [ ] **Parked *(Story & Audio Pending)*:** **M2** (Nori Companion), **M6** (Sub-Zone Cast Triggers), **M4 S1 Climax Story Scenes**, **D4** (*Nori's Corner*/Pets), **D1** (Core Audio/SFX)
- [ ] **Post-Mechanics:** **3D World Art & Blender Asset Polish Pass** → **Pre-Publish Setup** (`.rbxl` save, Studio API Services, live Robux GamePass IDs, Paid Random Items compliance, final title)

---

<!-- SOURCE: myrobloxgame/docs/05_Production/Sprint Board.md -->

---

kanban-plugin: board

---

Phase status overview: [[Release Validation Phases]]. This board is the task queue; the phase note is the consolidated release-validation plan.

## Backlog

- [ ] [Stability · P1] Reproducible project validation — **Completed:** Argon 2.0.29 build verified (`59/59` `src/` `.luau` scripts included, `0` omitted), local seeded simulator run passed (`py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`, `18/18` parity checks, Python 3.13.13), root `README.md`, reconciled `ASSET_OWNERSHIP.md` (35 FBX + terrain sources + Studio-only asset/world gap inventory), and `.github/workflows/validate.yml` (verified pinned Argon 2.0.29 & Luau 0.750 URLs/SHA-256 digests, read-only). **Pending:** first remote GitHub Actions pass (requires push), local `luau-compile` (not installed locally), semantic Luau type analysis (needs `luau-lsp` + `globalTypes.d.luau` + `sourcemap.json`; 54/59 scripts use Roblox APIs), Creator Dashboard asset ownership verification & animation/GamePass ID resolution, and Studio-only world reconstruction if clean-clone builds are required ([[DataStore Persistence]])
- [ ] [Stability · QA] Persistence regression verification — live cloud `DataStoreService` sign-off — **Completed on staging (`Universe 10786649887` / `Place 91883509902622`):** `14/14` isolated Studio unit tests (`0` failed, incl. shutdown ordering, in-flight save coordination, and retaining the lease after a failed flush), VM serialization/migration round-trip, real staging cloud player-profile round-trip & `PlayerRemoving` reconnect (`Player_3423150293` at `coins = 2185`, `2` Perch, `UNLOCKED`), real 60s cloud autosave & lease renewal (`68s` run: `coins 2125 -> 2185`, `savedAt 1797144520 -> 1797144821`, `lockExpiresAt 1797144940 -> 1797145001`), Studio `game:BindToClose` callback flushing a dedicated proxy key (`Player_-902413`, `coins = 902`, `UNLOCKED`), and Play Solo join-conflict kick + active-session `onSessionLost` kick + expired-lease recovery + stale-token write rejection (`P1C2_2c44578a`, `UNLOCKED`). **Pending (blocked on publish + live servers):** (A) true two-server lease test — launching a 2nd local `RobloxStudioBeta.exe` on `91883509902622` handed off to the existing Studio process (`PID 18684`), so two distinct server `JobId`s require publishing to staging and running two live servers; (B) controlled real-player server shutdown — published staging place (`06:07:42Z`) predates latest fixes, publishing is not approved yet, and Open Cloud server-management scopes are not granted ([[DataStore Persistence]])
- [ ] [Balance · QA] Progression economy design review — analytical bait ROI and RNG/economy simulator checks are documented (`tools/phase2_rng_economy_sim.py`, `18/18` parity checks). The real-time 45-minute fresh-profile run is complete: at `4m29s`, liquid Coins plus unsold bag value exceeded the Rope price, but spendable-currency timing was not captured; Lantern Harbor was reached at `14m26s` (earlier than the documented `30–45m` target), Reed at `21m36s`, Dinghy at `23m08s`, Bamboo at `39m14s`, and Bluewide at `41m04s`. The `+109,000 C` Day-1 weekly payout occurred at `18m39s`. Review the weekly payout and mid-game pace; no economy changes have been applied. One Auto-only run included a natural Glowtide Surge, so consider a second run only if the design decision needs more evidence ([[Phase 2 Fresh-Profile 45-Minute Progression Report]], [[Net Progression and Shop]], [[Economy and Showcase System]], [[Fish Spawner System]])
- [ ] [QA · P2] Fix and retest Driftshore → Lantern Harbor Set-Course snag on `DriftshoreSupplyRaft` (observed `28m22s`; evidence `P2_Prog_28m_DinghyStuck`) ([[Boats and Travel]], [[Phase 2 Fresh-Profile 45-Minute Progression Report]])
- [ ] [UI · P2] Fix StoryDialogueModal / StoryUnlockBanner z-order so story UI does not cover Fish Market `Sell All`, BoatDockModal `Fast Travel`, or MarketModal cards ([[Story System]], [[Phase 2 Fresh-Profile 45-Minute Progression Report]])
- [ ] [World · P2] Review Lantern Harbor water-to-pier access: swimming at `Y = 0` could not climb directly to `PierDeck` top `Y = 4`, and required the lower `BoatPier` / `BoardwalkToQuay` route ([[Lantern Harbor]], [[Phase 2 Fresh-Profile 45-Minute Progression Report]])
- [ ] [QA · Mobile & Remotes] Mobile `TouchGui`/modal fixes, physical touch playtest & deployed RNG telemetry — **Completed checks (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, memory-only):** bounded 2-player remote stress passed (`2,254` requests across all `37` C->S remotes, `maxDt = 0.0213s`, `0` mutations, `0` game errors, post-stress casts passed); Studio local-server Luau `Random.new()` RNG telemetry passed `14/14` $\chi^2$/$z$ checks (`220,000` chunked rolls across all `6` zones, Open vs Shadow, size tiers & mutations, $\chi^2 \le 4.17$, $\max|z| \le 1.64$). **Open / Failed in Device Simulator (`iPhone 17 Pro` `750×381` & `iPhone 7` `666×374` landscape):** `TouchGui.JumpButton` overlaps `ShopPill` (`46–47×14px`) & `PhotoPill` (`19×14px` on iPhone 7), top HUD pills overlap `FishBookModal` header/close `X`, `StoryUnlockBanner` overlaps `FishBookModal` bottom & haul toast, `17` buttons `< 44px` tall, `CoreUISafeInsets` instead of `DeviceSafeInsets`, desktop keybind hints shown on touch. **Still open:** fix mobile HUD/modal layout, run physical touch-gesture playtest, and collect deployed-server RNG telemetry after approved publish ([[Release Validation Phases]], [[RemoteEvent Contracts]], [[Net Casting System]])

- [ ] [Parked · Story Pending · M2] Nori Companion, Ritual & Stat-Free Bond Loop (greybox rig, `CompanionService`) ([[Season 1 Mechanics Plan]], [[Story_Bible]])
- [ ] [Parked · Story Pending · M6] Season 1 Sub-Zone Anchors & Supporting Cast Triggers (greybox buoys & milestone hooks) ([[Season 1 Mechanics Plan]], [[Story_Bible]])
- [ ] [Parked · Story Pending · M4 Story] Season 1 Climax Story Scenes & Glowtide Narrative Hooks (Eps 22–24) ([[Season 1 Mechanics Plan]], [[Story_Bible]], [[Story System]])
- [ ] [Parked · Story Pending · D4] Nori's Corner Home Dock Keepsakes & Greybox Helper Pets ([[Season 1 Mechanics Plan]], [[Story_Bible]])
- [ ] [Parked · Skipped for Now · D1] Core Audio / SFX & Hum framework (`AudioConfig` tolerant of blank SoundIds + `SoundController`) ([[Season 1 Mechanics Plan]])
- [ ] [Parked · Post-Mechanics] 3D World Art & Blender Asset Polish Pass (models, animations, textures, & recorded voice clips) ([[Season 1 Mechanics Plan]], [[Island Blockout and Map Spec]], [[Sunny Island]], [[Lantern Harbor]])
- [ ] [Parked · Post-Mechanics] Pre-publish setup: save AutoRecovery over main .rbxl, enable Studio API Services for live DataStore, configure live Robux GamePass IDs, Paid Random Items compliance, and finalize game title ([[DataStore Persistence]], [[Cosmetic Shop]], [[Monetization]])


## Post-Launch (Update 1+)

- [ ] Update 1: Sculpted sub-zone islands (Willowbend, Coral Gardens, Kelpwood), 16-player home dock/land base plots, & dock decorating ([[Lore_and_Concept]], [[Story_Bible]], [[Upgrades]], [[Roadmap]])
- [ ] Update 1: Helper pet companions, Net Crafting, deterministic Comfort Passes & rotating cosmetic shop ([[Roadmap]], [[Monetization]])
- [ ] Update 2: Expanded co-op roles, message in a bottle, fish moods, & remaining Boats #4 / #7–#8 (`Canoe`, `Speedboat`, `Catamaran`) ([[Boats and Travel]], [[Roadmap]])
- [ ] Game Polish (Pre-Launch) ([[Story_Bible]], [[Boats and Travel]], [[Net Casting System]], [[Island Blockout and Map Spec]], [[Sunny Island]], [[Lantern Harbor]])
- [ ] Update 3+: Season Pass (6–8 week track), seasonal events & trading policy review ([[Concept_Summary]], [[Roadmap]], [[Monetization]])
- [ ] Update 3+: Season 2–6 realms & tiers #13–#37 (`UltraRare`–`Glitch`), Boats #9–#11 (`Storm Cutter`, `Ice Breaker`, `Deep Diver`), `GhostNet`, remaining mutations, & The Keeper co-op boss ([[Story_Bible]], [[Fish_Roster]], [[Rarity_Tiers]], [[Upgrades]])


## In Progress

- [ ] [Art · Blender Batch 3] Build & import 9 Unusual Driftshore fish & `Shadow_Flat` batch ([[Unusual Fish Production Spec]], [[Fish_Roster]], [[Common Fish Blender Batch Spec]])
- [ ] [Art · Blender Batch 1] Common Fish 10-Species Final Live Animation Publish (rebuilt & wired in Studio with `Atomic` streaming + Studio `RegisterKeyframeSequence` fallback; remaining: publish final `Swim_Loop` / `Flop_Loop` numeric `rbxassetid://` IDs into `FishConfig.Animations` for live servers & Play Solo verification) ([[Common Fish Blender Batch Spec]], [[Fish_Roster]], [[Fish Animation and Locomotion Reference]])
- [ ] [Mechanics · M4] Multi-Event Ocean Surges (`Glowtide Surge`, `Night Drift`, `Deep Frenzy`, `Storm Surge`) ([[Season 1 Mechanics Plan]], [[World Events]], [[Tides, Day-Night, and Weather]], [[RemoteEvent Contracts]])


## Done

- [x] [QA · P2] Completed uninterrupted 45-minute real-time fresh-profile progression playtest (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, memory-only, `0` errors): unlocked `4/7` main nets (`Twine → Bamboo`), `2/6` boats (`Rowboat`, `Dinghy`), `4/6` zones (`SunnyIsland → Bluewide`), `32/65` Fish Book, `5/14` NPC quests, `Lv. 11 Tidecaster`, and `1,351,558 C` total gross value. At `4m29s`, combined liquid Coins + bag value crossed the Rope Net price, but spendable-currency timing was not captured; Lantern Harbor was reached at `14m26s` versus the documented `30–45m` target. Also documented the Day-1 Weekly Tasks `+109k C` burst, `DriftshoreSupplyRaft` Set-Course snag, Story modal overlaps, and water-to-pier access friction ([[Phase 2 Fresh-Profile 45-Minute Progression Report]], [[Release Validation Phases]])
- [x] [QA · P2] Phase 2 core Play Solo verification, co-op status-sync retest, bounded 2-player remote/load stress, and Studio local-server Luau RNG telemetry completed. Mobile UI defects remain open from Device Simulator; physical touch-device QA and deployed public-server RNG telemetry remain open ([[Release Validation Phases]], [[Net Casting System]], [[Boats and Travel]], [[Economy and Showcase System]], [[Fish Spawner System]])
- [x] [QA · P2] Co-op aura/shared-net status retest passed in 2-player Server & Clients (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, `PlaceId = 0`, memory-only): synced `NetCastingService` cast-start/`Hauling` co-op sync fix passed symmetrically in both cast orders for **A** close `Soaking` (`crew=1 same=1 shared=1 luck=24 int=6 mut=15`), **B** far `Soaking` (`28` studs XZ -> `shared=0 luck=12`), **C** `Hauling` transition (`shared` cleared to `0` on both clients while `same=1` crew aura stayed active), **D** swapped cast order, and **E** boundaries (`13.5` vs `14.5` studs XZ cutoff, idle boatmate, unseated/on-foot teammate, different boats `Rowboat_-1`/`Rowboat_-2`) with zero game script errors ([[Release Validation Phases]], [[Net Casting System]], [[Boats and Travel]])
- [x] [QA · P2] Ran Server & Clients with 2 players: **A** separate profile/simultaneous casts, **D** seat and leave cleanup, and **E** profile isolation/Record Board passed in memory-only Studio; **B/C** crew aura/shared-net retest subsequently passed above ([[Release Validation Phases]], [[Net Casting System]], [[Boats and Travel]], [[DataStore Persistence]])

- [x] [Stability · QA] Verified server boat movement correction in Play Solo (`Rowboat`: zero false positives on normal `W` sailing, `+120` stud horizontal spike & client vertical fly-hack corrected with velocity zero + `0.5s` ownership reclaim) and added ocean world-bound checks (`X[-540..540], Z[-1440..240], Y[-20..30]`, verified in Play Solo) ([[Boats and Travel]])
- [x] [Stability · P1] Added server-side boat displacement/speed validation, safe-pivot correction, and per-player sample cleanup ([[Boats and Travel]])
- [x] [QA · P1] Added isolated inventory transaction and profile lease unit tests; Studio rerun passed `11/11` (`0` failed) after session-release fix ([[DataStore Persistence]])
- [x] [Art · Blender Batch 2] Built, imported & wired 10 Uncommon fish (`Fish_Mullet`…`Fish_LanternFish`) + `Shadow_Spear` (`Atomic` streaming, `FishConfig` visuals/archetypes, `Spear` `PreSimulation` turn curvature & rarity-matched shadow swimmer display) ([[Uncommon Fish Production Spec]], [[Fish_Roster]], [[Common Fish Blender Batch Spec]])
- [x] [Art · Blender & Client Anim] Rebuilt 10 Common Fish + 4 Shadow Proxies (`-Z` nose, 5-role `.color_srgb` palettes, 14 rings, segmented spine-synced fins), replaced in Studio (`Atomic` streaming + `ReplicatedStorage.Assets.Animations` Studio fallback), wired idle/hover cadence + `PreSimulation` turn curvature + flush `Y = 0` shadow alignment, and populated `06_References` + `FULL_GDD.md` ([[Common Fish Blender Batch Spec]], [[Fish Spawner System]], [[Fish Animation and Locomotion Reference]], [[Cute Stylized Fantasy Fish Design Reference]], [[Hybrid World Art and Asset Pipeline Reference]])

- [x] [Mechanics · Polish] Core Blockout & Mechanics Polish Passes (edge cases, balance, & blockout flow) ([[Season 1 Mechanics Plan]], [[Boats and Travel]], [[Net Casting System]], [[DataStore Persistence]])
- [x] [Mechanics · D5] Career Record Board, Photo Mode & Remaining Side Nets (`BubbleNet`, `ChainNet`) ([[Season 1 Mechanics Plan]], [[Net Progression and Shop]])
- [x] [Mechanics · D3] Co-op Crew Bonuses & Shared Net Casting ([[Season 1 Mechanics Plan]], [[Boats and Travel]], [[Net Casting System]], [[RemoteEvent Contracts]])
- [x] [Mechanics · M4-Lite] Server-Wide Ocean Event (Surge mechanics only: periodic/triggerable ocean surge, water/sky cues, Star/Rainbow mutation surge & bonus luck, zero story/dialogue) ([[Season 1 Mechanics Plan]], [[World Events]], [[Tides, Day-Night, and Weather]], [[RemoteEvent Contracts]])
- [x] [Mechanics · D2] Dynamic Fish Hotspots & Roaming Trophy Schools (`FishSpawnerService`, `FishShadowVisualController`, `NetCastingService`) ([[Season 1 Mechanics Plan]], [[Fish Spawner System]], [[RemoteEvent Contracts]])
- [x] [Week 2 · M1] Story Episode Engine & Replay Journal (S1 Eps 1–24, `StoryService`, `PlayerProfile_v1.story`) ([[Season 1 Mechanics Plan]], [[Story_Bible]], [[Story System]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] [Week 1 · M3] Squall / Storm weather + StormNet side net ([[Season 1 Mechanics Plan]], [[Tides, Day-Night, and Weather]], [[Net Progression and Shop]])
- [x] [Week 1 · M5] Fair-Odds Pity Timer in NetCastingService / PlayerInventoryService ([[Season 1 Mechanics Plan]], [[Net Casting System]], [[DataStore Persistence]])
- [x] [Week 1 · Option A] Island & Outer-Zone Net Unlocks (`ShopZoneId`, `NetShopAnchor` validation, & 4 Greybox Floating Supply Rafts) ([[Season 1 Mechanics Plan]], [[Net Progression and Shop]], [[RemoteEvent Contracts]])
- [x] Sync `Story_Bible.md`, Obsidian vault lore (`Nori's List` / `Drift Isles` / `Glowtide`), and canonical NPC names (`Barnaby`, `Mira`, `Pip`, `Fishmonger`) ([[Story_Bible]], [[Fish Book]], [[Island NPC Quests]], [[Sprint Board]])
- [x] Update: Boat Names, License Lv. 1–50 & Ranks, and Rebirth System ([[Fishing License]], [[Island NPC Quests]], [[Boats and Travel]], [[Upgrades]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core Blockout & Core Mechanics Polish (Pass 1) ([[Boats and Travel]], [[Net Casting System]], [[DataStore Persistence]], [[Island NPC Quests]])
- [x] Core System: Full 10-Mutation Pool & Special Side Nets ([[Fish_Roster]], [[Net Progression and Shop]], [[Upgrades]], [[DataStore Persistence]])
- [x] Core System: Complete 65-Species Launch Roster & Rarity/Zone Pools ([[Fish_Roster]], [[Fish Book]], [[Rarity_Tiers]])
- [x] Core System: Net Enchant Slots (1–3) & Auto-Sell Weave ([[Upgrades]], [[Net Progression and Shop]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core System: Coin-Purchased Bait & Chum + Weekly Tasks ([[Economy and Showcase System]], [[Daily Tasks]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core System: Challenge Resisting Fish, Dual-Mutation Rolls & Career Records ([[Net Casting System]], [[Fish_Roster]], [[Fishing License]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Core System: Mid/Endgame Quests, Expanded Daily Tasks & Signature Boat Perks ([[Daily Tasks]], [[Island NPC Quests]], [[Boats and Travel]], [[Upgrades]])
- [x] Core System: Set-Course Auto-Sail & Fast-Travel Docks ([[Boats and Travel]], [[Upgrades]], [[RemoteEvent Contracts]])
- [x] Core Endgame Progression: Steel & Silver Nets, Endgame Boats, and Double Rare / Super Rare Species ([[Net Progression and Shop]], [[Boats and Travel]], [[Upgrades]], [[Fish_Roster]])
- [x] Core Mid-Game Progression: Bamboo & Iron Nets, Sailboat & Fishing Skiff, and Unusual/Fine/Rare Fish Zones ([[Net Progression and Shop]], [[Boats and Travel]], [[Upgrades]], [[Fish_Roster]])
- [x] Challenge mode (aim & timing bar) ([[Net Casting System]], [[RemoteEvent Contracts]], [[Concept_Summary]])
- [x] Core Loop & Edge-Case Stress Test (Net Casting, Boat Fishing & Persistence Integrity) ([[Net Casting System]], [[Boats and Travel]], [[DataStore Persistence]])
- [x] Decide & implement per-boat / per-net upgrade UI placement (kept shared Upgrades tabs) ([[Upgrades]])
- [x] Add Fish Book species flavor descriptions & License-rank NPC greetings ([[Lore_and_Concept]], [[Fish Book]], [[Fishing License]])
- [x] Add Fish Book milestone harbor light VFX & flavor text ([[Lore_and_Concept]], [[Fish Book]])
- [x] Add Lore & Concept doc and sync Concept Summary (retired Lantern Tides pitch superseded by Story_Bible.md) ([[Lore_and_Concept]], [[Concept_Summary]])
- [x] Refactor upgrades to per-net, per-boat & showcase pool tiers per Upgrades.md ([[Upgrades]], [[DataStore Persistence]], [[RemoteEvent Contracts]])
- [x] Add upgradeable Fishing Stats & Boat Upgrades ([[Upgrades]], [[Boats and Travel]], [[Net Progression and Shop]])
- [x] Rebalance economy (10x scale, slower early income & longer progression) + slower License XP curve ([[Rarity_Tiers]], [[Fishing License]], [[Economy and Showcase System]])
- [x] Build Cosmetic Shop & fair Robux store framework ([[Cosmetic Shop]], [[Monetization]], [[Roadmap]])
- [x] Build Island NPC quests (e.g. "bring me 3 Perch") ([[Island NPC Quests]], [[Roadmap]])
- [x] Build Tides, Day/Night cycle & simple weather ([[Tides, Day-Night, and Weather]], [[Roadmap]])
- [x] Build Daily Tasks system & rewards ([[Daily Tasks]], [[Roadmap]])
- [x] Build Fishing License XP & level progression ([[Fishing License]], [[Roadmap]])
- [x] Build Fish Book collection UI & basic rewards ([[Fish Book]], [[Fish_Roster]], [[Roadmap]])
- [x] Sync NetConfig, shop & DataStore migration from Bamboo to Reed Net #3 ([[Net Progression and Shop]])
- [x] Sync FishConfig & spawner to 20 starter species & 2.5x tier pricing ([[Fish_Roster]], [[Rarity_Tiers]])
- [x] Blockout Lantern Harbor hub & multi-dock boat spawning ([[Lantern Harbor]], [[Boats and Travel]])
- [x] Build Easy (AFK) net casting & auto-haul
- [x] Add 2 MVP boats (Rowboat, Dinghy)
- [x] Build fish shadow spawner (initial 9-species prototype)
- [x] Add 3 MVP mutations (Gold, Bubble, Moss)
- [x] Blockout Sunny Island dock & water
- [x] Build selling NPC & 3 showcase slots
- [x] Add 3 starter nets prototype (Twine, Rope, Bamboo)
- [x] Set up DataStore saving




%% kanban:settings
```
{"kanban-plugin":"board"}
```
%%

---

<!-- SOURCE: myrobloxgame/docs/06_References/Cute Stylized Fantasy Fish Design Reference.md -->

---
tags: [reference, art-direction, fish, character-design, blender]
status: active
related:
  - "[[Common Fish Blender Batch Spec]]"
  - "[[Fish_Roster]]"
---

# Cute Stylized Fantasy Low-Poly Fish Design Reference

Visual and technical guidelines for modeling all 65 launch fish species so players immediately love catching, collecting, and displaying them—while keeping every species readable both as a `Y = 0` underwater shadow and under all 10 mutations.

---

## 1. Silhouette-First Readability (Underwater Shadow + Showcase)

Every fish is seen first from above/angled as a dark silhouette beneath `Y = 0` and later up close in Showcase pools and net hauls. Differentiate species inside the same rarity tier using three bold structural landmarks:
1. **Snout & Head Profile:** Contrast stubby, rounded faces (*Goby*, *Pufferfish*, *Sunfish*) against exaggerated elongated bills, rostrums, and flat hammers (*Swordfish*, *Marlin*, *Garfish*, *Sawfish*, *Hammerhead*).
2. **Caudal Tail Cut:** Give each species an unmistakable tail silhouette—broad rounded paddle (*Goby*, *Carp*), deep crescent (*Tuna*, *Mako*), dramatic elongated scythe (*Thresher Shark*), or trailing ribbon (*Oarfish*).
3. **Sculpted Static Fin Signatures:** Even without extra fin bones, bold solid-thickness crests—twin spiky dorsals (*Perch*, *Lionfish*), huge sail crests (*Sailfish*), or wide wing/fan pectorals (*Goby*, *Stingray*, *Manta Ray*)—separate species at a glance.
- **Mesh Hygiene:** Zero single-sided planes (which backface-cull in Roblox), zero coplanar overlapping faces (which render black), and clean outward normals (`250–650` tris for standard hero fish; up to `1,000–1,500` tris max for complex Super Rare/boss fish).

---

## 2. Cute Chibi Creature Proportions (Making Even Predators Endearing)

Apply **chibi creature design** rather than shrunk anatomical realism so even top predators (*Great White*, *Anglerfish*, *Hammerhead*) feel charming and collectible:
- **Rounded 2-to-3-Head Proportions:** Compress body length relative to head volume—use rounder, chunkier torsos and shorter, softer muzzles that read as friendly and toy-like. Oversize iconic predator landmarks (chunky *Hammerhead* brow, chubby *Whale Shark* snout) so silhouettes stay iconic while looking adorable.
- **Lower-Set Glossy Eyes with Catchlights:** Place facial features slightly **below the horizontal midline** of the head with oversized dark glossy eyes and crisp off-white catchlight highlights—giving caught and Showcase fish instant personality.
- **Exaggerated Rounded Fins:** Slightly oversize pectoral, dorsal, and caudal fins with softly beveled low-poly corners so `Swim_Loop` and `Flop_Loop` silhouettes pop in hand and in Showcase pools.

---

## 3. Cozy Fantasy Palettes & Survival Under 10 Mutations

- **5-Role Palette Discipline:** Limit each species' base palette to ~5 intentional color roles:
  1. **Dark Anchor Hue** (so pastels never wash out)
  2. **Mid-Tone Surface Color**
  3. **Light Belly / Highlight Tone** (strong counter-shading keeps silhouettes legible)
  4. **1–2 Bright Glow / Focal Accents** reserved strictly for small details (lures, gill flaps, fin tips, whisker barbels, moon crests) rather than full-body neon fills.
- **Survival Under Dual Mutations:** Because players can roll up to 2 of our 10 mutations (*Moss*, *Bubble*, *Frost*, *Coral*, *Lantern*, *Gold*, *Storm*, *Star*, *Shadow*, *Rainbow*) and `ShowcaseVisualController` applies outline/tint accents, strong light-belly-to-dark-back value contrast and crisp white eye catchlights keep every species recognizable even under dark *Shadow* or vivid *Rainbow* overlays.

---

## 4. Blender `bpy` Color & Export Rules

- **Palette-Atlas UV PNG (Preferred):** Map UV islands with inset padding onto a shared `512×256` or `1024×1024` flat swatch atlas embedded in `.fbx` so an entire rarity tier shares 1 material / 1 draw call.
- **Vertex Colors (`Mesh.color_attributes`):** When writing `Col` in Blender 3.4+ via `bpy`, always assign `.color_srgb` (not linear `.color`) so colors aren't double-gamma-darkened, set `render_color_index` / `active_color`, and keep `MeshPart.Color = Color3.new(1, 1, 1)` + `SmoothPlastic` in Studio (since Roblox multiplies `Color × TextureID × VertexColor`).

## Takeaways for Our Game
- Apply these chibi proportions, lower-set catchlight eyes, and 5-role palettes when generating the remaining **Uncommon through Super Rare** species batches (55 remaining species).
- Keep `MeshPart.Color = (1, 1, 1)` and `Material = SmoothPlastic` standardized in `FishVisualRigUtil.luau`.

---

<!-- SOURCE: myrobloxgame/docs/06_References/Fish Animation and Locomotion Reference.md -->

---
tags: [reference, animation, fish, blender, roblox]
status: active
related:
  - "[[Common Fish Blender Batch Spec]]"
  - "[[Fish_Roster]]"
---

# Fish Animation & Locomotion Reference (65-Species Roster)

Reference guide for animating and steering all 65 fish species across a shared **4-bone horizontal spine rig** (`Spine_Head → Spine_Mid → Spine_Tail → Tail_Fin`) using two shared rotation-only clips (`Swim_Loop` and `Flop_Loop`) plus lightweight Roblox client motion.

---

## 1. Blender Animation & Rigging Rules

### Traveling-Wave Swimming (`Swim_Loop`, 30f @ 30 FPS)
- **Horizontal Plane Only:** Keep `Swim_Loop` strictly in the horizontal yaw plane (`pitch = 0°`, `roll = 0°`) so runtime banking roll (`BulkMoveTo` / `PreSimulation`) never fights baked curves.
- **Progressive Amplitude & Phase Lag:** Keep `Spine_Head` yaw very small (`~2.6°–4.2°`) so eyes and snout stay steady, increasing amplitude progressively through `Spine_Mid` and `Spine_Tail` into `Tail_Fin` (`~24.5°–27.5°`), with cumulative phase lag (`0° → ~-60° → ~-125° → ~-190°`) so a continuous S-wave travels from head to tail.
- **Seamless Loop Tangents:** Use `BEZIER` interpolation with analytic periodic tangents across exact frames `1..30` (frame 30 at `348°` wrapping cleanly into frame 1 at `0°`, zero duplicate frame 31) and `bake_anim_simplify_factor = 0.0`.

### Expressive Flopping (`Flop_Loop`, 24f @ 30 FPS)
- **Grounded in C-Start Escape Biomechanics:**
  1. **Short Anticipation Coil:** Compress wind-up into fewer frames than the main snap so the fish feels taut and explosive.
  2. **Asymmetric Multi-Axis Snap & Rebound:** Combine a strong lateral C-whip (`yaw`) with dorsal-ventral arch (`pitch`) and side-to-side body tilt (`roll`) so landed/netted fish slap asymmetrically rather than swimming through air.
  3. **Overlapping Tail Follow-Through:** Offset `Spine_Tail` and `Tail_Fin` keys behind `Spine_Mid` so the tail whips through after torso reversal.
- **Rotation-Only Curves & Identity Rest Pose:** Roblox `CurveAnimation` validation forbids `Bone` translation tracks. Bake rotation tracks only, drive vertical hop/bounce arcs on the root `MeshPart` in Luau, and verify `CFrame.identity` on all pose bones before `.fbx` export.

### Topology & `bpy` Skinning Rules
- **3 Edge Loops Per Joint:** Place at least 3 evenly spaced transverse edge loops around every bone seam (`Head/Mid`, `Mid/Tail`, `Tail/Fin`) so Linear Blend Skinning never pinches.
- **Strict Normalization:** Keep `Auto Normalize` on, limit to max 4 weights per vertex, run `Normalize All` + `Clean (0.001)`, and lock `Head` weights (`1.0`) around oversized eyes and snouts on blunt/round fish so facial features never warp.

---

## 2. Roblox Studio Runtime Playback & Mobile Budgets

- **Dynamic Speed & Size Scaling (`AnimationTrack:AdjustSpeed`):** Scale `Swim_Loop` playback speed to instantaneous swim velocity (preventing ice-skating across idle, cruise, and burst states) and scale inversely across the 5 size tiers (`Small 0.80x` → `Colossal 1.85x`) so huge catches beat with commanding weight.
- **Priority Crossfading (`AdjustWeight`):** Keep `Swim_Loop` on `Movement` priority and `Flop_Loop` on `Action` priority; crossfade smoothly (`fadeTime ~0.18–0.22s`) when hauled fish clear `Y = 0`.
- **Zero Bone-Fighting:**
  - Batch root transforms (`CFrame.lookAt` + `MODEL_FORWARD_OFFSET`, climb pitch, turn banking) via `workspace:BulkMoveTo` in `RenderStepped`.
  - If applying additive procedural spine curvature, mutate `Bone.Transform` **only** inside `RunService.PreSimulation` (after `Animator` updates in `PreAnimation`).
- **Mobile LOD & Water Readability:**
  - Cap active skinned `Animator` hero rigs on screen (`<= 1,000–1,500` tris each; e.g., `MAX_VISIBLE_HERO_SWIMMERS = 6` + Showcase + active Haul) and enable `Workspace.ClientAnimatorThrottling`.
  - Distance-cull `ParticleEmitter`s (each active emitter costs 1 draw call).
  - Because `Terrain.WaterTransparency` turns opaque on low graphics settings, pair underwater shadows with lightweight `Y = 0` surface wake ripples so hotspots and Trophy paths stay readable on all devices.

---

## 3. Biomechanical Locomotion Modes Across 65 Species

| Locomotion Mode | Real-World Kinematics | Game Species Examples | Rig & Runtime Tuning |
| :--- | :--- | :--- | :--- |
| **Anguilliform** | Uniform-amplitude wave travels along the full slender body | *Kelp Eel*, *Moray Eel*, *Electric Eel*, *Storm Eel*, *Oarfish* | Broad overlapping weights across all 4 bones; larger `Head`/`Mid` undulation and sinuous pathing |
| **Subcarangiform** | Wave amplitude grows sharply across the rear half of the body | *Minnow*, *Trout*, *Salmon*, *Cod*, *Perch*, *Carp*, *Pike* | Classic traveling wave peaking at `Tail`/`TailFin` + intermittent burst-and-coast glides |
| **Carangiform** | Stiffer anterior torso; propulsion concentrated in rear third | *Sardine*, *Herring*, *Mackerel*, *Snapper*, *Bluegill*, *Sunfish* | Stiffer `Head`/`Mid` weights, brisker `AdjustSpeed` cadence, tight schooling cohesion |
| **Thunniform** | High-speed cruising with crescent tail; motion focused at peduncle | *Tuna*, *Bluefin Tuna*, *Swordfish*, *Marlin*, *Sailfish*, *Mako*, *Great White* | Minimal `Head`/`Mid` flex, crisp peduncle/tail strokes, wide turning radii |
| **Ostraciiform & MPF** | Rigid trunk with rapid tail flutter, or fin/wing undulation | *Pufferfish*, *Mola Mola*, *Anglerfish*, *Stingray*, *Manta Ray*, *Flounder* | *Puffer/Mola*: rigid torso + rapid `TailFin` flutter; *Rays/Flatfish*: calm hover glide & gentle pitch wave |

### Behavior, Schooling & Predator Telegraphs
- **Burst-and-Coast Pacing:** Alternate short accelerated `AdjustSpeed` bursts with relaxed low-speed glides to avoid robotic metronomic movement.
- **Schooling & Hotspots:** Orient boids primarily along their own velocity vector (preventing side-slip), oscillate cohesion gently so schools breathe organically, and use circular **milling** formations for *Feeding Frenzy* / *Shimmering School* hotspots.
- **Resisting Predators & Roaming Trophies:** Telegraph predators and Roaming Trophy shadows (`1.45x` scale) via straighter stalking paths, ambush pauses followed by C-start bursts, and periodic `0.9s` surface wake ripples. In **Challenge mode**, use a telegraphed burst-and-rest cycle with bonus rolls and `+0.25x` luck; in **Easy/Auto mode**, keep zero penalty.

## Takeaways for Our Game
- Reuse our 2 shared animation IDs across all rarity batches while tuning per-archetype `BaseAnimSpeed`, `TurnRate`, `CruiseSpeed`, and `BurstSpeed` in `FishConfig.luau`.
- Keep `MAX_VISIBLE_HERO_SWIMMERS` capped and `BulkMoveTo` batched so adding Uncommon–Super Rare meshes never hurts mobile frame times.

---

<!-- SOURCE: myrobloxgame/docs/06_References/Hybrid World Art and Asset Pipeline Reference.md -->

---
tags: [reference, world-design, art-style, pipeline, blender, studio]
status: active
related:
  - "[[Island Blockout and Map Spec]]"
  - "[[Common Fish Blender Batch Spec]]"
---

# Hybrid World Art & Asset Pipeline Reference

Reference guide capturing our **Cozy Stylized Low-Poly + Painterly Landmark Hybrid** visual direction, Batch 1 modular terrain rules, and our token-efficient Blender + Obsidian + Studio pipeline.

---

## 1. Visual Direction: Cozy Low-Poly + Painterly Landmark Hybrid

- **Core Gameplay Zones (Docks, Coves & Casting Water):** Keep playable coves, piers, market pads, and boat lanes in **clean, readable stylized low-poly** (`SmoothPlastic`, warm timber, sandy shores, cozy lanterns) so underwater fish shadows, aim rings, and sailing paths are never visually cluttered.
- **Outer Islands, Cliffs & Ruins:** Layer in **sculpted/faceted painterly landmarks**—stepped sandstone/slate cliff faces, ancient stone arches, tiered bonsai-style coastal trees, glowing braziers, and cascading waterfall ribbons—especially on outer/deep zones (*Driftshore*, *Bluewide*, *DeepReef*, *SunkenReach*) and upper island ridges.
- **Modular Meshes Over Micro-Parts:** Build cliffs, arches, rocks, and foliage as reusable modular `MeshPart` pieces that can be rotated and snapped rather than dense micro-part clusters, keeping mobile draw calls and memory low.

---

## 2. Batch 1 Modular Reference (Terrain, Cliffs, Waterfall & Twin Arches)

Reference pieces established for island art passes:
- **Modular Cliffs & Stepped Terraces:** Faceted sandstone/slate cliff rocks (`#5E6B7A – #7B8794`) and stepped grass/sand tiers (`#4E9E56 – #6DBE63`) that wrap around existing blockout cylinders/pads without altering dock heights or `probeWaterPoint` clearances.
- **Cove Water & Stepped Waterfall:** Flat turquoise cove water aligned strictly at `Y = 0`, paired with stepped waterfall ribbons, foam splash rings, and plunge pools (`CanQuery = false`, `CanCollide = false`).
- **Twin Stone Arches & Foliage:** Ridge stone arches/pillars, curved dirt path segments, stepping stones, coastal palms, and layered shrubs.

---

## 3. Non-Negotiable Technical & Workflow Guardrails

1. **Water & Collision Rules:**
   - Keep all castable water planes aligned at `Y = 0` (`SmoothPlastic`, never `Enum.Material.Water` on `Part`s).
   - Keep `OceanBackdrop` slightly below `Y = 0` (`-0.15`) to prevent Z-fighting.
   - Set all decorative/visual emitters, waterfall foam, and surface ripples to `CanQuery = false` and `CanCollide = false`.
2. **Obsidian + Blender + Studio Pipeline:**
   - **Zero Binaries in Vault:** Keep all `.blend`, `.fbx`, `.png`, and `.rbxl` files in Studio/Git asset folders (`assets/blender/...`), never inside `myrobloxgame/`.
   - **Headless `bpy` + Contact Sheets:** Generate assets in archetype/zone batches with automated QA manifests (0 manifold errors, outward normals, `1 BU = 1 stud`, `-Z` forward / `+Y` up) and render multi-angle contact sheets before Studio import.
   - **Safe Studio Discipline:** Keep `PlayerInventoryService.luau` thin, preserve `PlayerProfile_v1` save compatibility, verify `.Source` parity in Edit mode, and never run Play Solo or `save_place` unless explicitly requested.

## Takeaways for Our Game
- Use Batch 1's modular cliff/arch/waterfall approach when transitioning from blockout to 3D world art on *Sunny Island*, *Lantern Harbor*, and outer islands, while keeping `Y = 0` casting water and dock anchors completely unobstructed.
