# Fishnett

**Fishnett** is the semi-final game title. Horizon is the world setting, and Nori’s List is the in-game Fish Book.

Roblox project built from the file-backed Argon project in `robloxgame.project.json`. Luau source under `src/` is the script source of truth; Studio-only world content remains in the local place unless it is brought into the project tree.

The authored local place, `Documents/NET FISHING GAME DEV.rbxl`, includes Studio-only world geometry and imported fish. The repository-root `Fishnett.rbxl` is a source-only build, not a replacement for that place. See [Current Build and Next Steps](myrobloxgame/docs/05_Production/Current%20Build%20and%20Next%20Steps.md) for the audited baseline and open checks.

## Prerequisites

- Roblox Studio
- Argon CLI **2.0.29** (the project build tool; Rojo is not required)
- Python **3.10+** for `tools/phase2_rng_economy_sim.py`
- Optional: Argon Roblox Studio plugin for live file-to-Studio sync

## Build a place file

From the repository root:

```powershell
argon build robloxgame.project.json -o OpenWorldNetFishing.rbxl
```

The output `.rbxl` is ignored by Git. Do not commit generated place files unless the project owner explicitly requests it.

## Sync source with Studio

1. Open Roblox Studio with the intended place.
2. Install or enable the Argon Studio plugin (`argon plugin install` installs the local plugin when needed).
3. From the repository root, run:

   ```powershell
   argon serve robloxgame.project.json
   ```

4. Connect the Argon plugin to the running local server. Edit scripts on disk under `src/`; synced Studio script edits can be overwritten by the file source.

## Local validation

```powershell
argon build robloxgame.project.json -o OpenWorldNetFishing.rbxl
py tools/phase2_rng_economy_sim.py --seed 42 --samples 200000
```

On macOS/Linux (or environments where `python` is on `PATH` instead of the Windows Store alias), run `python tools/phase2_rng_economy_sim.py --seed 42 --samples 200000`.

The simulator parses current Luau config values and checks selected formula patterns before running. It is an analytical Python mirror, not a Roblox runtime RNG or multiplayer test. Roblox Studio verification is still required for physics, touch input, live DataStores, and multiplayer behavior.

GitHub Actions runs a pinned Argon build, Luau syntax compilation (`luau-compile`, syntax-only—not semantic Roblox type checking), and the seeded simulator on pushes and pull requests. Semantic Luau type analysis requires Roblox API type definitions (`globalTypes.d.luau`) and a DataModel `sourcemap.json` (e.g., via `luau-lsp`) and remains a separate follow-up. The workflow does not publish the game or access Roblox DataStores.

## Project map

- `src/ReplicatedStorage/Shared/` — shared configs
- `src/ServerScriptService/` — server services and bootstrap
- `src/StarterPlayer/StarterPlayerScripts/` — client controllers
- `src/ServerStorage/UnitTest/` — isolated Luau unit test harness
- `assets/blender/` — Blender sources, FBX exports, textures, renders, generators, and per-batch manifests
- `myrobloxgame/` — Obsidian GDD and production tracking; current phase overview: `docs/05_Production/Release Validation Phases.md`, task board: `docs/05_Production/Sprint Board.md`
- `ASSET_OWNERSHIP.md` — tracked source and Roblox asset reference inventory

See `AGENTS.md` for project-specific editing and security rules.
