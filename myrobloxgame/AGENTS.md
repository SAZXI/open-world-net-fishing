# Obsidian GDD Rules (`myrobloxgame/`)

- Always read `00_Home.md` and `docs/01_Vision/Concept_Summary.md` before making design changes.
- Do not create new top-level folders; use the existing `docs/` structure (`00_Inbox`, `01_Vision`, `02_Systems`, `03_World`, `04_Tech`, `05_Production`, `06_References`, `99_Templates`).
- Use standard Obsidian YAML frontmatter (`title`, `status`, `area`, `updated: YYYY-MM-DD`) and `[[Wikilinks]]` to connect related notes.
- Never paste full Luau scripts into Obsidian notes; document architecture, state flows, and RemoteEvent contracts in `docs/04_Tech/` instead.
- When modifying `docs/05_Production/Sprint Board.md`, preserve the Obsidian Kanban plugin format (`kanban-plugin: board` frontmatter and the trailing `%% kanban:settings ... %%` block).
- Use the `reference-breakdown` skill whenever the user sends a reference image, video, link, or Roblox game example.
- Use the `wrap-up-session` skill whenever the user says "wrap up session".
