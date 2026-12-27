# Fishnett — Workspace Rules

## Project Context
- This is the **Fishnett** Roblox project synced via `robloxgame.project.json` (Argon/Rojo) with an Obsidian GDD in `myrobloxgame/`.
- Before making major design or gameplay architecture changes, read `myrobloxgame/00_Home.md` and `myrobloxgame/docs/01_Vision/Concept_Summary.md`.

## Project Skills
- For Fishnett work, Mir and Codex should start at the [project skill index](.agents/skills/README.md), then read the relevant `SKILL.md` files before the steps they govern. If the skill picker does not list a skill, open the file directly.
- Use only skills that match the task. A skill never expands the user-approved scope or grants permission to save, sync, upload, publish, or run a playtest. Report which skills were used and what could not be verified.

## Source of Truth (Argon/Rojo + Roblox Studio MCP)
- **Disk (`src/`) is the source of truth for all Luau scripts.** Always edit `.luau` files on disk under `src/` rather than editing synced scripts directly inside Studio via MCP (sync will overwrite Studio-only edits).
- Use the `Roblox_Studio` MCP for world geometry/instances not synced from `src/`, Play Solo testing, console inspection, and visual verification (`screen_capture`).
- Never call `save_place` unless the user explicitly asks to save the `.rbxl` place file.

## Codebase Layout & Architecture
- `src/ReplicatedStorage/Shared/*.luau` — Shared read-only configuration modules (`BoatConfig`, `CastingConstants`, `EconomyConstants`, `FishConfig`, `NetConfig`), wrapped with `table.freeze`.
- `src/ServerScriptService/<Domain>/*Service.luau` — Server-authoritative services, bootstrapped by `src/ServerScriptService/NetCasting/NetCastingServer.server.luau` (which creates `ReplicatedStorage/Remotes/{NetCasting, FishShadows, Economy, Boats}`).
- `src/StarterPlayer/StarterPlayerScripts/<Domain>/*Controller.luau` — Client controllers bootstrapped by `*.client.luau` (`NetCastingClient`, `EconomyClient`, `BoatsClient`).

## Visual Design
- When improving map, HUD or VFX visuals, identify what the player should notice first. Use light and dark contrast, color, shape and motion to support it. Reduce competing accents where needed.
- Consult `myrobloxgame/docs/06_References/Pixar Color and Attention Study.md` for examples and review steps. Preserve approved ground palettes and existing rarity meanings unless the requested change calls for a revision.
- Check gameplay views at different distances and in different lighting. Keep important information readable without relying on color alone.

## Luau Coding Standards
- Begin every `.luau` file with `--!strict`.
- Export shared/public payload and config types with `export type ...`.
- Fetch Roblox services with `game:GetService(...)` at the top of the file; resolve replicated or synced dependencies with `WaitForChild`.
- Prevent memory and thread leaks: track `RBXScriptConnection`s and active `thread`s per player/character session and clean them up on `PlayerRemoving` and `CharacterRemoving`.
- Keep client code focused on input, HUD, and local VFX/interpolation; keep state machines, RNG, cooldowns, and currency/inventory mutations strictly on the server.

## Server-Authoritative Security & Persistence
- Validate every `OnServerEvent` payload on the server: check `typeof(...)`, validate finite numbers and `Vector3` components (`n == n and math.abs(n) < math.huge`), clamp distances/ranges, enforce per-player debounces/cooldowns, and verify ownership/currency/inventory server-side.
- Keep `DataStorePersistenceService` schemas backwards-compatible and handle item ID migrations safely when renaming or retiring configs.

## Obsidian GDD Sync (`myrobloxgame/`)
- Never create new top-level folders in `myrobloxgame/docs/`; use existing folders (`00_Inbox` through `06_References` and `99_Templates`).
- Never duplicate full Luau scripts in Obsidian—document architecture and RemoteEvent schemas in `myrobloxgame/docs/04_Tech/` instead.
- Whenever adding, removing, or changing a `RemoteEvent` or payload schema, update `myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md`.
