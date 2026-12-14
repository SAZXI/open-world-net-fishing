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
- [[ALL_MECHANICS_REFERENCE]] *(complete live `src/` master reference of all mechanics, formulas, 65 species, & 64 remotes)*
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
