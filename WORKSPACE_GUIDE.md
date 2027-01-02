# Fishnett workspace guide

Use this guide to find project files. The complete path listing is in [workspace_inventory.csv](tools/workspace_inventory.csv). Open it in a spreadsheet and filter by category or extension. Rebuild it with `./tools/organize_workspace.ps1` after adding or removing files.

## Where to work

| Work | Location |
| --- | --- |
| Roblox scripts and configuration | `src/` — mapped by `robloxgame.project.json` |
| Server gameplay | `src/ServerScriptService/` |
| Client UI, input and effects | `src/StarterPlayer/StarterPlayerScripts/` |
| Shared configuration | `src/ReplicatedStorage/Shared/` |
| Unit tests | `src/ServerStorage/UnitTest/` |
| Design and production notes | `myrobloxgame/00_Home.md` and `myrobloxgame/docs/` |
| Blender sources and exports | `assets/blender/` — keep batch files and manifests together |
| Map studies and placement scripts | `assets/map_design_study/` |
| Ocean, animation, UI, sound and VFX studies | `assets/*_study/` and `assets/ui_ux_design_plan/` |
| Roblox asset development | `assets/roblox/` |
| Simulators and utilities | `tools/` |
| Project skill instructions | `.agents/skills/README.md` |
| Asset provenance | `ASSET_OWNERSHIP.md` |

## Documentation

Inside `myrobloxgame/docs/`, use `01_Vision` for direction, `02_Systems` for mechanics, `03_World` for locations, `04_Tech` for implementation contracts, `05_Production` for progress, and `06_References` for studies. `00_Inbox` holds incoming notes and `99_Templates` holds templates.

## Files to handle carefully

- `Fishnett.rbxl` is a source-only place build. The separate `FishnettPilotTest_20261226/` folder contains pilot place files and a lock file. Do not remove a lock while the place is open.
- `assets/blender/` contains multiple iterations of fish and net designs. Keep each iteration with its exports and manifests until its usage and approval are confirmed.
- `assets/map_design_study/` contains historical build and recovery scripts. Their presence does not mean they are safe to rerun against the current world.
- `.obsidian/` stores editor settings. `.git/` stores version-control internals. `.agents/` contains project instructions. Preserve their paths.

The inventory lists files without changing their locations. It excludes Git internals, Python bytecode caches, symlinks and the inventory CSV itself. Binary files are indexed by name and size; their contents are not interpreted.
