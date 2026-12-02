# Open-World Net Fishing — Home

### Vision & Production
- [[Story_Bible]] *(canonical story, Drift Isles & Glowtide lore, locked cast)*
- [[Concept_Summary]]
- [[Lore_and_Concept]] *(aligned Drift Isles & Nori's List lore, pillars, and world overview)*
- [[Roadmap]]
- [[Season 1 Mechanics Plan]] *(approved 1-month Season 1 mechanics plan)*
- [[Sprint Board]]

### Systems (`02_Systems`)
- [[Net Casting System]]
- [[Fish Spawner System]]
- [[Fish_Roster]]
- [[Fish Book]]
- [[Story System]]
- [[Fishing License]]
- [[Daily Tasks]]
- [[Island NPC Quests]]
- [[Cosmetic Shop]]
- [[Tides, Day-Night, and Weather]]
- [[World Events]]
- [[Rarity_Tiers]]
- [[Net Progression and Shop]]
- [[Upgrades]]
- [[Economy and Showcase System]]
- [[Boats and Travel]]
- [[Monetization]]

### World (`03_World`)
- [[Sunny Island]]
- [[Lantern Harbor]]

### Tech (`04_Tech`)
- [[RemoteEvent Contracts]]
- [[DataStore Persistence]]

### AI & Documentation Rules
Always read `00_Home` and `Concept_Summary` before making major design or architecture changes.
1. Do not create new top-level folders; use the existing `docs/` structure (`00_Inbox`, `01_Vision`, `02_Systems`, `03_World`, `04_Tech`, `05_Production`, `06_References`).
2. Keep docs atomic, scannable, and tied to actual code (`src/`) and Studio blockout anchors.
3. Prioritize blockout geometry/anchors, core concept, and core gameplay mechanics before UI redesigns or 3D world art polish.
4. Never duplicate full Luau scripts in Obsidian—document architecture and RemoteEvent contracts in `04_Tech` instead.
5. Do not launch Play Solo, run automated game tests, or call `save_place` unless explicitly requested.
6. Whenever given a reference image, video, or link, save a note for it in `06_References` breaking down how it works in Roblox (mechanics, UI, layout, style), add a "Takeaways for My Game" section, and link it to related notes in `02_Systems`.
7. When asked to "wrap up session," update `Sprint Board` and note any new bugs or next steps.