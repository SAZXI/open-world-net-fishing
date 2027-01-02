# Asset ownership and provenance

This inventory records assets tracked in this repository and asset references found in source. It does not assert that a Roblox-uploaded asset belongs to this Universe; verify ownership and permissions in Creator Dashboard before release or transfer.

## Tracked source assets

The three Common, Uncommon and Unusual batch manifests cover 29 hero and 6 shadow FBX files. Their referenced FBX files passed the current path and byte-size checks. The workspace also contains later design iterations and studies. See [the workspace audit](tools/WORKSPACE_AUDIT.md) for verification scope.

| Source group | Tracked content | Ownership/provenance |
| --- | --- | --- |
| `assets/blender/common_fish/` | Blender source (`common_fish_batch.blend`), generator (`generate_common_fish.py`), JSON manifest (`common_fish_manifest.json`), 10 hero FBX files, 4 shadow FBX files (`Shadow_Bottom`, `Shadow_Disky`, `Shadow_Oval`, `Shadow_Slender`), `.fbm` embedded palette copies, palette texture, and 2 QA/contact-sheet renders | Project source assets tracked in Git; manifest: `common_fish_manifest.json` |
| `assets/blender/uncommon_fish/` | Blender source (`uncommon_fish_batch.blend`), generator (`generate_uncommon_fish.py`), JSON manifest (`uncommon_fish_manifest.json`), 10 hero FBX files, 1 shadow FBX file (`Shadow_Spear`), `.fbm` embedded palette copies, palette texture, and 2 QA/contact-sheet renders | Project source assets tracked in Git; manifest: `uncommon_fish_manifest.json` |
| `assets/blender/unusual_fish/` | Blender source (`unusual_fish_batch.blend`), generator (`generate_unusual_fish.py`), JSON manifest (`unusual_fish_manifest.json`), 9 hero FBX files, 1 shadow FBX file (`Shadow_Flat`), `.fbm` embedded palette copies, palette texture, and 2 QA/contact-sheet renders | Project source assets tracked in Git; manifest: `unusual_fish_manifest.json` |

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
| Fish and shadow mesh assets | Studio `ReplicatedStorage/Assets/FishModels` & `ShadowModels` | Open Edit place contains 56 hero models and 6 shadow models. Ownership remains unknown; verify in Creator Dashboard before release or transfer. |
| `Lighting.Sky` textures (`rbxassetid://6412503613`, `rbxassetid://6444884337`, `rbxassetid://6444884785`) | Studio `Lighting.Sky` | Ownership unknown / unverified (check in Creator Dashboard or replace before release). |

Numeric IDs also occur in `AmbientLife.client.luau` and `WaterSwimController.luau` for ambient audio and fallback animations. Their usage permissions remain unverified.

## Studio-only world geometry and instances (absent from `robloxgame.project.json`)

The Argon build (`robloxgame.project.json`) maps 140 `.luau` scripts under `src/`. The following content is outside that source mapping. The open Edit place was inspected separately and was not saved:

- `Workspace/SunnyIsland` (`TerrainBlockout`, `SpawnLocation`, `MainDock`, `ReservedPads`, `QuestNpcs`)
- `Workspace/LanternHarbor` (`TerrainBlockout`, `Landmarks`, `ReservedPads`, `HarborPier`, `HarborBoatDock`, `QuestNpcs`)
- `Workspace/OuterWaters` (`DriftshoreWater`, `BluewideWater`, `DeepReefWater`, `SunkenReachWater`, plus 4 supply rafts)
- `ReplicatedStorage/Assets` (`FishModels` — 56 templates across `Common`, `Uncommon`, `Unusual`, `Rare`, `Fine` and `DoubleRare` in the open Edit place; `ShadowModels` — 6 templates)
- `Lighting` (`Sky`, `SunRays`, `Atmosphere`, `Bloom`, `DepthOfField`)

Non-runtime Studio editor artifacts also present in the local place (`Workspace.Camera.EclipseBlastDisplay`, `ServerStorage["Eclipse Animator Saves"]`, `ServerStorage.RBX_ANIMSAVES`) are not required for gameplay and should be excluded/cleaned before release. Document or import required Studio-only world content into the project tree before relying on a clean clone to reconstruct the full place.

## Before release

- Confirm the uploader/group owns or can use every referenced Roblox asset.
- Replace animation placeholders with published IDs and verify permissions in a live server.
- Keep Blender `.blend`, FBX, texture, and manifest sources together when updating a batch.
- Re-run the Argon build and Studio visual checks after importing assets.
