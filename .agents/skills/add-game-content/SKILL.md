---
name: add-game-content
description: >-
  Use this skill when adding, editing, or rebalancing fish species, mutations,
  nets, boats, or fishing zones in the Open-World Net Fishing project.
---

# Add or Rebalance Game Content

Follow this workflow when adding or tuning gameplay data so Luau configs, DataStore persistence, and GDD notes stay aligned.

## Steps

1. **Read the matching design document first**
   - Check the relevant note in `myrobloxgame/docs/`:
     - Fish or mutations: `02_Systems/Fish_Roster.md` and `02_Systems/Rarity_Tiers.md`
     - Nets: `02_Systems/Net Progression and Shop.md`
     - Boats: `02_Systems/Boats and Travel.md`
     - Zones: `03_World/*.md`
   - Also check `01_Vision/Concept_Summary.md` for global balance rules.
2. **Update the shared config module**
   - Edit `FishConfig.luau`, `NetConfig.luau`, or `BoatConfig.luau` under `src/ReplicatedStorage/Shared/`.
   - Preserve `--!strict`, `export type ...` definitions, and `table.freeze(...)` on all exported tables.
3. **Verify design and persistence invariants**
   - Maintain ~2.5x base value scaling per rarity tier unless intentionally overridden.
   - Respect net rarity caps and early-zone (`SunnyIsland`, `LanternHarbor`) Common/Uncommon restrictions.
   - If renaming or retiring an existing ID, verify `DataStorePersistenceService.luau` handles migration safely without breaking saved player inventories or unlocks.
4. **Check spawn weights, zones, and client lookups**
   - Verify `SpawnWeight` distributions, valid `Zones` IDs, and any client HUD/visual tables or icons referencing the new ID.
5. **Sync GDD docs and verify in Studio**
   - Update the matching `myrobloxgame/docs/02_Systems/` note if specs changed.
   - Use the `studio-playtest` skill to confirm no runtime errors or missing config entries.
