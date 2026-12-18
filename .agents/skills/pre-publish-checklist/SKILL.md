---
name: pre-publish-checklist
description: >-
  Use this skill before publishing, staging, cutting a release, or signing off
  on major gameplay/persistence changes in the Open-World Net Fishing project.
---

# Pre-Publish & Release Validation Checklist

Run this gate before any staging/live publish or milestone sign-off so broken syncs, persistence regressions, or unverified configs never reach live servers.

## Steps

1. **Check git & disk source of truth**
   - Run `git status -s` to inspect modified/untracked files under `src/`, `myrobloxgame/`, and `assets/`.
   - Confirm all Luau edits live on disk under `src/` (never Studio-only edits to synced scripts).
2. **Verify Argon build & script inclusion**
   - Confirm `robloxgame.project.json` builds cleanly with Argon and all `src/**/*.luau` scripts are included with zero syntax errors.
   - Check `.github/workflows/validate.yml` status if pushing to remote.
3. **Run Luau unit tests in Studio**
   - Execute the isolated unit test suite (`src/ServerStorage/UnitTest/RunUnitTest.luau` / `InventoryTransactionRules_Test.luau`) in Studio and confirm **0 failures** (transaction rules, lease/session locking, shutdown ordering, failed-flush lease retention).
4. **Verify `.Source` parity in Studio Edit mode**
   - Before Play Solo or publish, spot-check byte-for-byte `.Source` parity between `src/` on disk and live Studio scripts for any touched services/configs (especially `NetCastingService`, `PlayerInventoryService`, `DataStorePersistenceService`, `BoatService`).
5. **Audit persistence & RemoteEvent safety**
   - Confirm `PlayerProfile_v1` schema changes are strictly additive and backwards-compatible with existing saves.
   - Confirm every modified `OnServerEvent` validates types, finite numbers/vectors, ranges, cooldowns, and ownership server-side, and matches `myrobloxgame/docs/04_Tech/RemoteEvent Contracts.md`.
   - Confirm whether Studio is in **Memory-Only Mode** (`GameId == 0`) vs. **Staging/Live Cloud DataStore**—never write test mutations to production DataStores.
6. **Run Play Solo console smoke check**
   - Use `studio-playtest` to confirm **0 Luau runtime errors** and **0 `WaitForChild` infinite-yield warnings**.
7. **Require explicit user approval for destructive/release actions**
   - **Never** call `save_place`, publish to Roblox, or push to git remote unless the user explicitly approves it.
   - Report a concise Pass / Fail / Blocked summary table referencing `myrobloxgame/docs/05_Production/Release Validation Phases.md`.
