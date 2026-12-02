---
name: remote-contract-sync
description: >-
  Use this skill whenever adding, renaming, removing, or modifying RemoteEvents
  or their payload schemas across NetCasting, FishShadows, Economy, or Boats.
---

# RemoteEvent Contract Sync

Keep shared constants, server bootstrap, server validation, client handlers, and Obsidian documentation synchronized whenever a `RemoteEvent` changes.

## Steps

1. **Update shared remote names**
   - Edit the frozen `REMOTE_NAMES` table in the matching module under `src/ReplicatedStorage/Shared/`:
     - `CastingConstants.luau` (`NetCasting`)
     - `FishConfig.luau` (`FishShadows`)
     - `EconomyConstants.luau` (`Economy`)
     - `BoatConfig.luau` (`Boats`)
2. **Register remotes in the server bootstrap**
   - Ensure `ensureRemoteEvent(...)` creates and wires the remote in `src/ServerScriptService/NetCasting/NetCastingServer.server.luau` under `ReplicatedStorage/Remotes/<Domain>/`.
3. **Update server service types and validation**
   - Update the exported `Remotes` type in the domain's `*Service.luau` under `src/ServerScriptService/<Domain>/`.
   - Enforce strict `OnServerEvent` validation: check `typeof(...)`, verify finite numbers/vectors (`n == n and math.abs(n) < math.huge`), clamp ranges, enforce per-player cooldowns/debounces, and verify state/ownership server-side.
4. **Update client listeners and senders**
   - Update the matching `*Controller.luau` / `*.client.luau` under `src/StarterPlayer/StarterPlayerScripts/<Domain>/` with defensive `typeof` payload guards.
5. **Sync Obsidian documentation**
   - Update `myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md` (summary table, payload schema, and `updated:` frontmatter date to `YYYY-MM-DD`).
   - Do not paste full Luau scripts into the Markdown note.
