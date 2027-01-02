# Fishnett workspace audit

## Verified on 27 December 2026

- All 140 mapped runtime Luau files compiled in Studio without executing them. A normalized source checksum comparison found no missing scripts or mismatches in the open Edit place.
- All 56 configured hero names resolved in their specified Studio folders with at least one MeshPart and four Bones each. The six shadow names were present.
- The 239 asset Luau files compiled after deduplicating identical contents. The five fish-color pilot scripts compiled too.
- Argon 2.0.29 built the source project into a temporary XML place. No place was saved or published through Studio.
- The seeded economy simulator passed 20 formula parity checks and completed its 200,000-sample run. It models the server formulas in Python.
- The 167 JavaScript study test files passed 570 tests. Task title measurements were refreshed with Studio TextService. Updated UI geometry studies use source offsets and viewport constraints.
- Blender 5.3.1 opened 178 blend files, including a backup, with automatic script execution disabled. The check found no missing image or library paths, nonfinite mesh coordinates, or zero-area polygons.
- Blender imported 248 FBX files in clean scenes. The checks found no missing meshes, nonfinite vertices, or zero-area faces. The Common, Uncommon and Unusual batches also passed the four-bone hierarchy and normalized skin-weight checks.
- Blender also imported 93 GLB files in clean scenes with no missing meshes, nonfinite vertices, or zero-area faces.
- JSON, local Markdown links, PNG checksums, common binary headers, JavaScript syntax and file readability were checked by `audit_workspace.mjs`. XML and PowerShell files were parsed separately.
- All 71 distinct remote names found in the server's named remote creation calls appear in the contract note. Explicit project paths in the vault were checked by `audit_source_links.mjs`.
- All 65 fish roster rows match `FishConfig` for names, rarity, zones, base value, weight range, spawn weight and base odds. The nine legacy fish ID mappings target active species without shadowing active IDs. `audit_document_constants.mjs` also found no differences in the 12 explicitly matched numeric constants it could compare.

## Corrections

Fourteen JPEG images named as PNGs were converted to PNG. Broken underwater guide links and renamed skill links were repaired. The compiled GDD was regenerated from the vault. UI study checks and measurements were updated to reflect current source. A collapsed kelp tip in the underwater study and its generator was repaired, with unchanged mesh surface area verified. One identical, untracked readback log was removed while retaining the final copy. Earlier cleanup removed nine regenerable Python caches.

## Limits

These checks cover file integrity, source syntax, selected source-to-document references and the tests described above. They do not establish visual approval, complete payload semantics, live DataStore behavior, multiplayer behavior, device performance, Roblox asset ownership, or the visual quality of every model and render. Studio gameplay and physical-device checks remain open. Historical asset iterations and cross-batch copies were retained where their dependencies or purpose could not be ruled out.

## Repeating checks

Run `node tools/audit_workspace.mjs`, `node tools/audit_source_links.mjs`, `node tools/audit_fish_roster.mjs`, `node tools/audit_document_constants.mjs`, and `./tools/organize_workspace.ps1` from the root. `audit_studio_map.mjs` emits disk checksums for comparison with Studio. The Blender audit scripts require Blender 5.3 and run in background mode with automatic execution disabled. Their JSON reports list the files checked and any findings.
