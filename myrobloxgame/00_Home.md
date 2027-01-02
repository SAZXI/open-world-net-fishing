---
title: Fishnett — Home
status: active
area: index
updated: 2026-12-27
---

# Fishnett — Home

**Fishnett** is the semi-final game title. Horizon is the world setting, and Nori’s List is the in-game Fish Book.

### Vision (`01_Vision`)
- [[Story_Bible]] *(canonical story, Horizon & Glowtide lore, locked cast)*
- [[Concept_Summary]] *(core pillars, loop & design guardrails)*
- [[Lore_and_Concept]] *(aligned Horizon & Nori's List lore and world overview)*

### Systems (`02_Systems`)

**Core Gameplay**
- [[ALL_MECHANICS_REFERENCE]] *(live `src/` master reference for mechanics, formulas and 65 species)*
- [[Net Casting System]] *(Easy/Challenge casting, soak, haul & pity)*
- [[Fish Spawner System]] *(zones, shadows, hotspots & roaming trophy schools)*
- [[Fish_Roster]] *(65 launch species across 6 zones)*
- [[Rarity_Tiers]] *(rarity ranks, size tiers & mutations)*
- [[Boats and Travel]] *(6 boats, Set-Course auto-sail, fast-travel & crew aura)*

**Progression & Economy**
- [[Net Progression and Shop]] *(7 main + 8 special side nets & supply rafts)*
- [[Economy and Showcase System]] *(selling, showcase pools, bait, record boards & photo mode)*
- [[Sunny Island Player Base Layout Study]] *(release stations, centered entrance and two expansion areas)*
- [[Upgrades]] *(per-net, per-boat, enchant slots & showcase pools)*
- [[Fishing License]] *(Lv. 1–50 ranks & Lv. 10+ rebirths)*
- [[Seasonal Ranked Fishing]] *(monthly UTC Bronze 1 → Netmaster ladder, RP, shields & Top 100)*
- [[Fish Book]] *(Book • X/65, discovery rewards & milestones)*
- [[Daily Tasks]] *(daily & weekly tasks)*
- [[Cosmetic Shop]] *(cosmetic unlocks & equip system)*
- [[Monetization]] *(fair store & Paid Random Items compliance)*

**World & Narrative Systems**
- [[Tides, Day-Night, and Weather]] *(day/night cycle, tides & squall weather)*
- [[World Events]] *(ocean surges — M4)*
- [[Story System]] *(Season 1 episode engine & replay journal)*
- [[Island NPC Quests]] *(Barnaby & Mira 14-quest chains)*

### World (`03_World`)
- [[Island Blockout and Map Spec]] (current layout and gameplay anchors)
- [[Horizon Map Redesign Brief]] (current visual direction and shoreline pilot)
- [[Sunny Island]] and [[Lantern Harbor]] (paths, plots and arrivals)
- [[Horizon Map Reference Index]] (methods and historical maps)

### Tech (`04_Tech`)
- [[RemoteEvent Contracts]] *(canonical C↔S RemoteEvent schemas)*
- [[DataStore Persistence]] *(PlayerProfile_v1 schema, session locking & migrations)*
- [[Common Fish Blender Batch Spec]] *(10 Common Fish silhouettes, swatches & 4-bone spine rig)*
- [[Uncommon Fish Production Spec]] *(10 Uncommon Fish: systems, kinematics, 5-role palettes & `Shadow_Spear`)*
- [[Unusual Fish Production Spec]] *(9 Unusual Driftshore Fish: systems, kinematics, 5-role palettes, flatfish override & `Shadow_Flat`)*

### Production (`05_Production`)
- [[Current Build and Next Steps]] *(start here for the authored place, completed work and release gates)*
- [[Sprint Board]] *(active backlog, in-progress & done Kanban)*
- [[Roadmap]] *(launch & post-launch update plan)*
- [[Season 1 Mechanics Plan]] *(approved 1-month Season 1 mechanics plan)*
- [[Release Validation Phases]] *(four-phase stability, gameplay, presentation & release plan)*
- [[Phase 2 Fresh-Profile 45-Minute Progression Report]] *(real-time 45-minute fresh-profile balance playthrough)*

### References (`06_References`)

- [[Reference Index]] — Browse art, gameplay interfaces and design methods.
- [[VFX Learning Reference]] *(VFX principles, Roblox tools, production workflows and practice lab)*
- [[Design and Game Research Reference]] *(visual fundamentals, cast-net construction & Roblox low-poly guidance)*
- [[Net Design Collection]] *(all 15 net silhouettes, palettes, fittings & Luau visual profiles)*
- [[Low Poly Design Learning Workbook]] *(Blender low-poly practice exercises & workflow)*
- [[Low Poly Studio Practice Guide]] *(in-Studio low-poly geometry, color, lighting & modular practice)*
- [[Blender Practice in Studio]] *(local Studio gallery previewing Blender lesson meshes & lighting)*
- [[Fish Animation and Locomotion Reference]] *(4-bone spine rig, BCF swim/flop curves, 5 locomotion modes & mobile budgets)*
- [[Cute Stylized Fantasy Fish Design Reference]] *(chibi proportions, silhouette readability, 5-role palettes & mutation survival)*
- [[Underwater Scene Art Practice Guide]] *(seabed forms, reef composition, depth atmosphere & visual review workflow)*

---

### AI & Documentation Rules
Always read `00_Home` and `Concept_Summary` before making major design or architecture changes.
1. Do not create new top-level folders; use the existing `docs/` structure (`00_Inbox`, `01_Vision`, `02_Systems`, `03_World`, `04_Tech`, `05_Production`, `06_References`).
2. Keep docs atomic, scannable, and tied to actual code (`src/`) and Studio blockout anchors.
3. Prioritize blockout geometry/anchors, core concept, and core gameplay mechanics before UI redesigns or 3D world art polish.
4. Never duplicate full Luau scripts in Obsidian—document architecture and RemoteEvent contracts in `04_Tech` instead.
5. Do not launch Play Solo, run automated game tests, or call `save_place` unless explicitly requested.
6. Whenever given a reference image, video, or link, save a note for it in `06_References` breaking down how it works in Roblox (mechanics, UI, layout, style), add a "Takeaways for My Game" section, and link it to related notes in `02_Systems`.
7. When asked to "wrap up session," update `Sprint Board` and note any new bugs or next steps.
