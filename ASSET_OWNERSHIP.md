# Asset ownership and provenance

This inventory records assets tracked in this repository and asset references found in source. It does not assert that a Roblox-uploaded asset belongs to this Universe; verify ownership and permissions in Creator Dashboard before release or transfer.

## Tracked source assets

90 files are tracked under `assets/` in Git (`*.blend1` backups are gitignored). All 35 fish/shadow FBX files (29 hero + 6 shadow) and palette textures reconcile cleanly against the three Blender batch manifests with 0 missing references and 0 byte-size mismatches.

| Source group | Tracked content | Ownership/provenance |
| --- | --- | --- |
| `assets/blender/common_fish/` | Blender source (`common_fish_batch.blend`), generator (`generate_common_fish.py`), JSON manifest (`common_fish_manifest.json`), 10 hero FBX files, 4 shadow FBX files (`Shadow_Bottom`, `Shadow_Disky`, `Shadow_Oval`, `Shadow_Slender`), `.fbm` embedded palette copies, palette texture, and 2 QA/contact-sheet renders | Project source assets tracked in Git; manifest: `common_fish_manifest.json` |
| `assets/blender/uncommon_fish/` | Blender source (`uncommon_fish_batch.blend`), generator (`generate_uncommon_fish.py`), JSON manifest (`uncommon_fish_manifest.json`), 10 hero FBX files, 1 shadow FBX file (`Shadow_Spear`), `.fbm` embedded palette copies, palette texture, and 2 QA/contact-sheet renders | Project source assets tracked in Git; manifest: `uncommon_fish_manifest.json` |
| `assets/blender/unusual_fish/` | Blender source (`unusual_fish_batch.blend`), generator (`generate_unusual_fish.py`), JSON manifest (`unusual_fish_manifest.json`), 9 hero FBX files, 1 shadow FBX file (`Shadow_Flat`), `.fbm` embedded palette copies, palette texture, and 2 QA/contact-sheet renders | Project source assets tracked in Git; manifest: `unusual_fish_manifest.json` |
| `assets/blender/starter_island_terrain.*` | Blender terrain source (`starter_island_terrain.blend`) and generator (`starter_island_terrain.py`) | Project source assets tracked in Git (no JSON manifest; `.blend1` backup is gitignored) |

The Blender manifests contain per-model geometry/animation QA metadata and file paths. Regenerate or update them with their batch generators when source assets change.

## Roblox asset references and placeholders

All numeric Roblox asset IDs below have **ownership unknown / unverified** until checked in Creator Dashboard.

| Reference | Location | Status |
| --- | --- | --- |
| `rbxassetid://PASTE_SWIM_LOOP_ID` | `src/ReplicatedStorage/Shared/FishConfig.luau` | Unresolved placeholder; live server animation ID not assigned (Studio falls back to `ReplicatedStorage/Assets/Animations/Swim_Loop`). |
| `rbxassetid://PASTE_FLOP_LOOP_ID` | `src/ReplicatedStorage/Shared/FishConfig.luau` | Unresolved placeholder; live server animation ID not assigned (Studio falls back to `ReplicatedStorage/Assets/Animations/Flop_Loop`). |
| `GamePassId = 0` (`NetSkin_LanternGold`, `BoatTrim_MidnightLantern`, `Title_HarborSupporter`) | `src/ReplicatedStorage/Shared/CosmeticsConfig.luau` | Unresolved Robux GamePass placeholders; live servers reject with `PASS_NOT_CONFIGURED` until published IDs are assigned. |
| `rbxassetid://124796133427181` (Common fish palette texture) | `myrobloxgame/docs/04_Tech/Common Fish Blender Batch Spec.md` & Studio `ReplicatedStorage/Assets` (14 refs) | Ownership unknown — verify in Creator Dashboard before release or transfer. |
| `rbxassetid://92681502944653` (Uncommon fish palette texture) | Studio `ReplicatedStorage/Assets` (11 refs: 10 Uncommon fish + `Shadow_Spear`) | Ownership unknown — verify in Creator Dashboard before release or transfer. |
| `rbxassetid://122626301704957` (Unusual fish palette texture) | Studio `ReplicatedStorage/Assets` (10 refs: 9 Unusual fish + `Shadow_Flat`) | Ownership unknown — verify in Creator Dashboard before release or transfer. |
| 35 imported fish/shadow `MeshId`s (29 hero + 6 shadow) | Studio `ReplicatedStorage/Assets/FishModels` & `ShadowModels` | Ownership unknown — verify in Creator Dashboard before release or transfer. |
| `Lighting.Sky` textures (`rbxassetid://6412503613`, `rbxassetid://6444884337`, `rbxassetid://6444884785`) | Studio `Lighting.Sky` | Ownership unknown / unverified (check in Creator Dashboard or replace before release). |

No numeric Roblox asset IDs are currently embedded in `src/` scripts.

## Studio-only world geometry and instances (absent from `robloxgame.project.json`)

The Argon build (`robloxgame.project.json`) compiles all 59 `.luau` scripts under `src/`, but the following runtime instances currently exist only in the local Studio place (`NET FISHING GAME DEV.rbxl`, `GameId = 0`, `PlaceId = 0`) and are not yet reconstructed from Git:

- `Workspace/SunnyIsland` (`TerrainBlockout`, `SpawnLocation`, `MainDock`, `ReservedPads`, `QuestNpcs`)
- `Workspace/LanternHarbor` (`TerrainBlockout`, `Landmarks`, `ReservedPads`, `HarborPier`, `HarborBoatDock`, `QuestNpcs`)
- `Workspace/OuterWaters` (`DriftshoreWater`, `BluewideWater`, `DeepReefWater`, `SunkenReachWater`, plus 4 supply rafts)
- `ReplicatedStorage/Assets` (`FishModels` — 29 templates across `Common`/`Uncommon`/`Unusual`, `ShadowModels` — 6 templates, `Animations` — `Swim_Loop` & `Flop_Loop` `KeyframeSequence`s)
- `Lighting` (`Sky`, `SunRays`, `Atmosphere`, `Bloom`, `DepthOfField`)

Non-runtime Studio editor artifacts also present in the local place (`Workspace.Camera.EclipseBlastDisplay`, `ServerStorage["Eclipse Animator Saves"]`, `ServerStorage.RBX_ANIMSAVES`) are not required for gameplay and should be excluded/cleaned before release. Document or import required Studio-only world content into the project tree before relying on a clean clone to reconstruct the full place.

## Before release

- Confirm the uploader/group owns or can use every referenced Roblox asset.
- Replace animation placeholders with published IDs and verify permissions in a live server.
- Keep Blender `.blend`, FBX, texture, and manifest sources together when updating a batch.
- Re-run the Argon build and Studio visual checks after importing assets.
